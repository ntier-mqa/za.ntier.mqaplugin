package za.ntier.process;

import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.logging.Level;

import org.adempiere.base.annotation.Process;
import org.apache.commons.lang3.StringUtils;
import org.compiere.model.MBPartnerLocation;
import org.compiere.model.MLocation;
import org.compiere.process.ProcessInfoParameter;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;
import org.compiere.util.Trx;

/**
 * MQA-470: one-off / repeatable backfill. For every organisation business partner whose latest
 * active ZZPersonAddress of type Physical or Postal has no matching active BP location, create one:
 * Physical becomes "Business Address", Postal becomes "Postal Address". Existing BP locations are
 * never changed.
 * <p>
 * Mapping matches the Maintain Organisation form (OrgAddressLocationSync in za.co.ntier.webform):
 * Address1 → Address1, Complex/Section/Farm → Address2, ZZPersonAddress.Address2/3 → Address3/4,
 * area (C_City_ID) → C_City_ID + City text, Postal → Postal, province → C_Region_ID (from
 * C_Region_ID, else the ZZProvince text, else the area's region), Country = South Africa.
 * <p>
 * Parameters (both optional): C_BPartner_ID to limit to one organisation, IsSimulation = Y to only
 * list what would be created.
 * Each organisation address is committed on its own, so one bad row does not stop the run.
 */
@Process
public class CreateBPLocationFromPersonAddress extends SvrProcess {

	private int p_C_BPartner_ID = 0;
	private boolean p_IsSimulation = false;

	@Override
	protected void prepare() {
		for (ProcessInfoParameter para : getParameter()) {
			String name = para.getParameterName();
			if (para.getParameter() == null)
				continue;
			if ("C_BPartner_ID".equals(name))
				p_C_BPartner_ID = para.getParameterAsInt();
			else if ("IsSimulation".equals(name))
				p_IsSimulation = para.getParameterAsBoolean();
		}
	}

	@Override
	protected String doIt() throws Exception {
		final String sql =
				"SELECT DISTINCT ON (pa.C_BPartner_ID, pa.ZZAddressType) "
				+ "  pa.ZZPersonAddress_ID, pa.C_BPartner_ID, pa.ZZAddressType, bp.Value, bp.AD_Org_ID, "
				+ "  pa.ZZComplexSectionFarm, pa.Address1, pa.Address2, pa.Address3, "
				+ "  pa.C_City_ID, pa.Postal, pa.C_Region_ID, pa.ZZProvince "
				+ "FROM ZZPersonAddress pa "
				+ "JOIN C_BPartner bp ON bp.C_BPartner_ID = pa.C_BPartner_ID "
				+ "WHERE pa.IsActive = 'Y' "
				+ "  AND bp.AD_Client_ID = ? "
				// organisation addresses only - SDF personal addresses are keyed by user/SDF
				+ "  AND pa.AD_User_ID IS NULL AND pa.ZZSdf_ID IS NULL "
				+ "  AND pa.ZZAddressType IN ('Physical','Postal') "
				+ "  AND NULLIF(TRIM(pa.Address1),'') IS NOT NULL "
				+ "  AND (? = 0 OR pa.C_BPartner_ID = ?) "
				+ "  AND NOT EXISTS (SELECT 1 FROM C_BPartner_Location bl "
				+ "      WHERE bl.C_BPartner_ID = pa.C_BPartner_ID AND bl.IsActive = 'Y' "
				+ "        AND UPPER(TRIM(bl.Name)) = CASE pa.ZZAddressType "
				+ "            WHEN 'Physical' THEN 'BUSINESS ADDRESS' ELSE 'POSTAL ADDRESS' END) "
				+ "ORDER BY pa.C_BPartner_ID, pa.ZZAddressType, pa.Created DESC, pa.ZZPersonAddress_ID DESC";

		int countryId = DB.getSQLValueEx(get_TrxName(), "SELECT C_Country_ID FROM C_Country WHERE CountryCode='ZA'");
		int created = 0, failed = 0;

		try (PreparedStatement pstmt = DB.prepareStatement(sql, get_TrxName())) {
			pstmt.setInt(1, getAD_Client_ID());
			pstmt.setInt(2, p_C_BPartner_ID);
			pstmt.setInt(3, p_C_BPartner_ID);
			try (ResultSet rs = pstmt.executeQuery()) {
				while (rs.next()) {
					String bpValue = rs.getString("Value");
					String type = rs.getString("ZZAddressType");
					String locationName = "Physical".equals(type) ? "Business Address" : "Postal Address";
					String label = bpValue + " / " + locationName + ": " + rs.getString("Address1");

					if (p_IsSimulation) {
						addLog("Would create " + label);
						created++;
						continue;
					}

					String trxName = Trx.createTrxName("BPLocFromAddr");
					Trx trx = Trx.get(trxName, true);
					try {
						int bpLocationId = createLocation(rs, locationName, countryId, trxName);
						trx.commit(true);
						addBufferLog(bpLocationId, null, null, "Created " + label,
								MBPartnerLocation.Table_ID, bpLocationId);
						created++;
					} catch (Exception e) {
						trx.rollback();
						log.log(Level.WARNING, label, e);
						addLog("FAILED " + label + " - " + e.getLocalizedMessage());
						failed++;
					} finally {
						trx.close();
					}
				}
			}
		}

		return (p_IsSimulation ? "Simulation - would create " : "Created ")
				+ created + " BP location(s)" + (failed > 0 ? ", " + failed + " failed" : "");
	}

	private int createLocation(ResultSet rs, String locationName, int countryId, String trxName) throws Exception {
		int bpartnerId = rs.getInt("C_BPartner_ID");
		int orgId = rs.getInt("AD_Org_ID");
		int cityId = rs.getInt("C_City_ID");

		int regionId = rs.getInt("C_Region_ID");
		if (regionId <= 0 && StringUtils.isNotBlank(rs.getString("ZZProvince")))
			regionId = DB.getSQLValueEx(trxName,
					"SELECT C_Region_ID FROM C_Region WHERE C_Country_ID=? AND IsActive='Y' "
					+ "AND UPPER(TRIM(Name))=UPPER(TRIM(?)) FETCH FIRST 1 ROWS ONLY",
					countryId, rs.getString("ZZProvince"));
		if (regionId <= 0 && cityId > 0)
			regionId = DB.getSQLValueEx(trxName,
					"SELECT COALESCE(C_Region_ID,0) FROM C_City WHERE C_City_ID=?", cityId);

		MLocation location = new MLocation(getCtx(), 0, trxName);
		location.setAD_Org_ID(orgId);
		location.setC_Country_ID(countryId);
		location.setAddress1(StringUtils.trimToNull(rs.getString("Address1")));
		location.setAddress2(StringUtils.trimToNull(rs.getString("ZZComplexSectionFarm")));
		location.setAddress3(StringUtils.trimToNull(rs.getString("Address2")));
		location.setAddress4(StringUtils.trimToNull(rs.getString("Address3")));
		if (cityId > 0) {
			location.setC_City_ID(cityId);
			location.setCity(DB.getSQLValueStringEx(trxName, "SELECT Name FROM C_City WHERE C_City_ID=?", cityId));
		}
		location.setPostal(StringUtils.trimToNull(rs.getString("Postal")));
		if (regionId > 0)
			location.setC_Region_ID(regionId);
		location.saveEx(trxName);

		MBPartnerLocation bpLocation = new MBPartnerLocation(getCtx(), 0, trxName);
		bpLocation.setAD_Org_ID(orgId);
		bpLocation.setC_BPartner_ID(bpartnerId);
		bpLocation.setC_Location_ID(location.getC_Location_ID());
		bpLocation.setName(locationName);
		bpLocation.setIsShipTo(true);
		bpLocation.setIsBillTo(true);
		bpLocation.setIsPayFrom(true);
		bpLocation.setIsRemitTo(true);
		bpLocation.saveEx(trxName);
		return bpLocation.getC_BPartner_Location_ID();
	}
}
