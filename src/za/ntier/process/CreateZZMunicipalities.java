package za.ntier.process;

import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.model.MColumn;
import org.compiere.model.MProcessPara;
import org.compiere.model.MRefList;
import org.compiere.model.MReference;
import org.compiere.model.MRegion;
import org.compiere.model.MTable;
import org.compiere.model.M_Element;
import org.compiere.model.PO;
import org.compiere.model.Query;
import org.compiere.process.ProcessInfoParameter;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;
import org.compiere.util.DisplayType;
import org.compiere.util.Env;

import za.co.ntier.learner.process.AddColumnsSupport;

/**
 * Creates (if missing) and loads the ZZ_Municipalities master table: every current South
 * African municipality, linked to its province (C_Region) and, for local municipalities, to
 * its district municipality.
 *
 * <p>Columns, on top of the standard ones:
 * <ul>
 *   <li>Value - Municipal Demarcation Board code, e.g. CPT, DC2, WC024 (unique)</li>
 *   <li>Name</li>
 *   <li>C_Region_ID - province</li>
 *   <li>ZZ_Municipality_Category - list: A Metropolitan, B Local, C District</li>
 *   <li>ZZ_Parent_Municipality_ID - the district a local municipality belongs to (empty for
 *       metros and districts)</li>
 *   <li>ZZ_MIIF_Category - Treasury's finer grouping (A, B1-B4, C1, C2), for reference</li>
 * </ul>
 *
 * <p>Rows are shared reference data, kept in the System client (AD_Client_ID=0), so this must
 * be run logged in with a System role. Safe to run again: the table/columns are only created
 * when missing, rows are matched on Value and updated, and any row whose code is no longer in
 * {@link ZZMunicipalitiesData} is deactivated, never deleted (it may be referenced already).
 *
 * <p>Also adds a ZZ_Municipalities_ID column to the address tables the web forms save to
 * ({@link #ADDRESS_TABLES}).
 *
 * <p>Separate from, and does not touch, the older ZZ_Municipality_Ref table.
 */
@Process(name = "za.ntier.process.CreateZZMunicipalities")
public class CreateZZMunicipalities extends SvrProcess {

    static final String TABLE_NAME = "ZZ_Municipalities";
    static final String COL_CATEGORY = "ZZ_Municipality_Category";
    static final String COL_PARENT = "ZZ_Parent_Municipality_ID";
    static final String COL_MIIF = "ZZ_MIIF_Category";
    static final String CATEGORY_LIST_NAME = "ZZ_Municipality_Category";
    /** Municipality chosen on an address: added to every address table the web forms save to. */
    static final String COL_MUNICIPALITY = "ZZ_Municipalities_ID";
    /**
     * Address tables that get a {@link #COL_MUNICIPALITY} column. ZZPersonAddress: SDF and
     * Maintain Organisation forms. C_Location: Learner and Assessor/Moderator forms, and the
     * business partner addresses Maintain Organisation keeps in step. ZZ_FormContact: DG and
     * EDP applications.
     */
    static final String[] ADDRESS_TABLES = { "ZZPersonAddress", "C_Location", "ZZ_FormContact" };

    private static final String ENTITY_TYPE = "U";
    /** System+Client - same as C_Region. */
    private static final String ACCESS_LEVEL = "6";
    /** South Africa - same constant MasterUtil.getRegions() uses. */
    private static final int C_COUNTRY_ID_ZA = 305;

    @Override
    protected void prepare() {
        for (ProcessInfoParameter para : getParameter()) {
            MProcessPara.validateUnknownParameter(getProcessInfo().getAD_Process_ID(), para);
        }
    }

    @Override
    protected String doIt() throws Exception {
        if (Env.getAD_Client_ID(getCtx()) != 0) {
            throw new AdempiereException("Run this process logged in with a System role: "
                    + TABLE_NAME + " rows are shared reference data in the System client.");
        }

        MTable table = ensureTable();
        ensureAddressColumns();
        return loadData(table);
    }

    // ------------------------------------------------------------------ dictionary

    private MTable ensureTable() {
        String trx = get_TrxName();
        MTable table = AddColumnsSupport.findTable(getCtx(), TABLE_NAME, trx);
        if (table == null) {
            table = AddColumnsSupport.createReferenceTableSchema(getCtx(), TABLE_NAME,
                    "South African municipalities (metropolitan, district and local), linked to province "
                            + "and parent district. Value = demarcation code.",
                    ENTITY_TYPE, ACCESS_LEVEL, trx, this::addLog);
            // createReferenceTableSchema always adds an "id" source-row column for the SDR
            // migration tables; this table has no source system ids, so drop it.
            AddColumnsSupport.dropColumnIfExists(table, "id", trx, this::addLog);
            table.setName("Municipality");
            table.saveEx();
        } else {
            addLog(TABLE_NAME + " already exists - checking columns only.");
        }

        // Readable labels for the new columns (addColumn would otherwise name each element
        // after its column name, e.g. "ZZ Municipality Category").
        ensureElement(COL_CATEGORY, "Municipality Category", "A Metropolitan, B Local, C District");
        ensureElement(COL_PARENT, "District Municipality", "District municipality this local municipality belongs to");
        ensureElement(COL_MIIF, "MIIF Category", "National Treasury MIIF category (A, B1-B4, C1, C2)");

        AddColumnsSupport.addColumn(getCtx(), table, "C_Region_ID", DisplayType.TableDir, 10,
                "Province", ENTITY_TYPE, trx, this::addLog);

        int categoryRefId = ensureCategoryList();
        AddColumnsSupport.addColumn(getCtx(), table, COL_CATEGORY, DisplayType.List, categoryRefId, 1,
                "Municipality category: A Metropolitan, B Local, C District", ENTITY_TYPE, trx, this::addLog);

        int parentRefId = AddColumnsSupport.findOrCreateTableReference(getCtx(), TABLE_NAME, ENTITY_TYPE, trx,
                this::addLog);
        AddColumnsSupport.addColumn(getCtx(), table, COL_PARENT, DisplayType.Table, parentRefId, 10,
                "District municipality this local municipality belongs to", ENTITY_TYPE, trx, this::addLog);

        AddColumnsSupport.addColumn(getCtx(), table, COL_MIIF, DisplayType.String, 10,
                "National Treasury MIIF category (A, B1-B4, C1, C2)", ENTITY_TYPE, trx, this::addLog);

        // Value (the demarcation code) and Name are required for this table.
        setMandatory(table, "Value");
        setMandatory(table, COL_CATEGORY);
        setMandatory(table, "C_Region_ID");

        DB.executeUpdateEx("CREATE UNIQUE INDEX IF NOT EXISTS zz_municipalities_value ON "
                + TABLE_NAME + " (AD_Client_ID, Value)", trx);
        DB.executeUpdateEx("CREATE INDEX IF NOT EXISTS zz_municipalities_region ON "
                + TABLE_NAME + " (C_Region_ID)", trx);
        return table;
    }

    /** Adds ZZ_Municipalities_ID (Table Direct, optional) to each address table. */
    private void ensureAddressColumns() {
        String trx = get_TrxName();
        // The key column's element was named after the table when it was created
        // ("ZZ_Municipalities"); give it a readable label for the address windows.
        M_Element element = M_Element.get(getCtx(), COL_MUNICIPALITY, trx);
        if (element != null && element.getName() != null && element.getName().startsWith("ZZ")) {
            element.setName("Municipality");
            element.setPrintName("Municipality");
            element.saveEx();
        }
        for (String tableName : ADDRESS_TABLES) {
            MTable addressTable = AddColumnsSupport.findTable(getCtx(), tableName, trx);
            if (addressTable == null) {
                throw new AdempiereException("Address table " + tableName + " not found");
            }
            AddColumnsSupport.addColumn(getCtx(), addressTable, COL_MUNICIPALITY, DisplayType.TableDir, 10,
                    "Local or metropolitan municipality of this address", ENTITY_TYPE, trx, this::addLog);
        }
    }

    private void ensureElement(String columnName, String name, String description) {
        if (M_Element.get(getCtx(), columnName, get_TrxName()) != null) {
            return;
        }
        M_Element element = new M_Element(getCtx(), columnName, ENTITY_TYPE, get_TrxName());
        element.setName(name);
        element.setPrintName(name);
        element.setDescription(description);
        element.saveEx();
    }

    /** Dictionary-only: the physical column stays nullable so existing rows never block a re-run. */
    private void setMandatory(MTable table, String columnName) {
        MColumn column = table.getColumn(columnName);
        if (column != null && !column.isMandatory()) {
            column.setIsMandatory(true);
            column.saveEx();
        }
    }

    private int ensureCategoryList() {
        String trx = get_TrxName();
        MReference ref = new Query(getCtx(), MReference.Table_Name, "Name=? AND ValidationType=?", trx)
                .setParameters(CATEGORY_LIST_NAME, MReference.VALIDATIONTYPE_ListValidation).first();
        if (ref == null) {
            ref = new MReference(getCtx(), 0, trx);
            ref.setName(CATEGORY_LIST_NAME);
            ref.setDescription("South African municipality category (Constitution s155)");
            ref.setValidationType(MReference.VALIDATIONTYPE_ListValidation);
            ref.setEntityType(ENTITY_TYPE);
            ref.saveEx();
            addLog("Created List reference " + CATEGORY_LIST_NAME + " (AD_Reference_ID=" + ref.getAD_Reference_ID() + ")");
        }
        ensureListValue(ref.getAD_Reference_ID(), "A", "Metropolitan");
        ensureListValue(ref.getAD_Reference_ID(), "B", "Local");
        ensureListValue(ref.getAD_Reference_ID(), "C", "District");
        return ref.getAD_Reference_ID();
    }

    private void ensureListValue(int referenceId, String value, String name) {
        int existing = new Query(getCtx(), MRefList.Table_Name, "AD_Reference_ID=? AND Value=?", get_TrxName())
                .setParameters(referenceId, value).firstId();
        if (existing > 0) {
            return;
        }
        MRefList item = new MRefList(getCtx(), 0, get_TrxName());
        item.setAD_Reference_ID(referenceId);
        item.setValue(value);
        item.setName(name);
        item.setEntityType(ENTITY_TYPE);
        item.saveEx();
    }

    // ------------------------------------------------------------------ data

    private String loadData(MTable table) {
        String trx = get_TrxName();
        Map<String, Integer> regionIds = loadProvinces();

        // Pass 1: metros and districts (no parent); pass 2: locals, which need their district's id.
        Map<String, Integer> idsByCode = new HashMap<>();
        Set<String> codes = new HashSet<>();
        int created = 0;
        int updated = 0;
        for (int pass = 1; pass <= 2; pass++) {
            for (String[] row : ZZMunicipalitiesData.ROWS) {
                String code = row[0];
                String name = row[1];
                String category = row[2];
                String parentCode = row[3];
                String province = row[4];
                String miif = row[5];
                boolean isLocal = "B".equals(category);
                if (isLocal != (pass == 2)) {
                    continue;
                }
                codes.add(code);

                Integer regionId = regionIds.get(normalise(province));
                if (regionId == null) {
                    throw new AdempiereException("No C_Region for province '" + province + "' (municipality " + code + ")");
                }
                Integer parentId = null;
                if (isLocal) {
                    parentId = idsByCode.get(parentCode);
                    if (parentId == null) {
                        throw new AdempiereException("Parent district " + parentCode + " not loaded for " + code);
                    }
                }

                PO po = new Query(getCtx(), TABLE_NAME, "AD_Client_ID=0 AND Value=?", trx)
                        .setParameters(code).first();
                boolean isNew = po == null;
                if (isNew) {
                    po = table.getPO(0, trx);
                    po.set_ValueOfColumn("AD_Client_ID", 0);
                    po.set_ValueOfColumn("AD_Org_ID", 0);
                    po.set_ValueOfColumn("Value", code);
                }
                po.set_ValueOfColumn("Name", name);
                po.set_ValueOfColumn("C_Region_ID", regionId);
                po.set_ValueOfColumn(COL_CATEGORY, category);
                po.set_ValueOfColumn(COL_PARENT, parentId);
                po.set_ValueOfColumn(COL_MIIF, miif.isEmpty() ? null : miif);
                po.set_ValueOfColumn("IsActive", Boolean.TRUE);
                if (isNew) {
                    po.saveEx();
                    created++;
                } else if (po.is_Changed()) {
                    po.saveEx();
                    updated++;
                }
                idsByCode.put(code, po.get_ID());
            }
        }

        int deactivated = 0;
        List<PO> existing = new Query(getCtx(), TABLE_NAME, "AD_Client_ID=0 AND IsActive='Y'", trx).list();
        for (PO po : existing) {
            String code = po.get_ValueAsString("Value");
            if (!codes.contains(code)) {
                po.set_ValueOfColumn("IsActive", Boolean.FALSE);
                po.saveEx();
                addLog("Deactivated " + code + " " + po.get_ValueAsString("Name") + " (no longer in master list)");
                deactivated++;
            }
        }

        String counts = DB.getSQLValueStringEx(trx,
                "SELECT string_agg(ZZ_Municipality_Category || '=' || n, ', ' ORDER BY ZZ_Municipality_Category) FROM ("
                        + "SELECT ZZ_Municipality_Category, count(*) n FROM " + TABLE_NAME
                        + " WHERE AD_Client_ID=0 AND IsActive='Y' GROUP BY ZZ_Municipality_Category) x");
        return TABLE_NAME + ": " + created + " created, " + updated + " updated, " + deactivated
                + " deactivated. Active by category: " + counts + " (expected A=8, B=205, C=44). Source: "
                + ZZMunicipalitiesData.SOURCE_SNAPSHOT;
    }

    /** South African provinces keyed by name with case, spaces and punctuation ignored. */
    private Map<String, Integer> loadProvinces() {
        List<MRegion> regions = new Query(getCtx(), MRegion.Table_Name, "C_Country_ID=?", get_TrxName())
                .setParameters(C_COUNTRY_ID_ZA).setOnlyActiveRecords(true).list();
        Map<String, Integer> byName = new HashMap<>();
        for (MRegion region : regions) {
            byName.put(normalise(region.getName()), region.getC_Region_ID());
        }
        return byName;
    }

    static String normalise(String provinceName) {
        return provinceName == null ? "" : provinceName.toLowerCase().replaceAll("[^a-z]", "");
    }
}
