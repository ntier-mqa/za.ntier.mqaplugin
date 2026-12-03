package za.co.ntier.wsp_atr.repo;

import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;

import org.compiere.model.MAttachment;
import org.compiere.util.DB;
import org.compiere.util.Util;

import za.co.ntier.api.model.X_ZZSdfOrganisation;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Report;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Submitted;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Uploads;

public class WspAtrUploadsRepository {

    private final Properties ctx;

    public WspAtrUploadsRepository(Properties ctx) {
        this.ctx = ctx;
    }

    public List<List<Object>> rawSubmittedRowsForUser(int adUserId) {
        String sql =
            "SELECT s.ZZ_WSP_ATR_Submitted_ID, s.SubmittedDate, (v.zz_sdl_no || '-' || v.orgname), s.ZZ_DocStatus " +
            "FROM ZZ_WSP_ATR_Submitted s " +
            "LEFT JOIN adempiere.zzsdforganisation_v v ON v.zzsdforganisation_v_id = s.ZZSDFOrganisation_ID " +
            "WHERE v.ad_user_id = ? " +
            " And s.zz_docstatus in ('" + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Imported + "'"
            		+ ",'" + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Uploaded + "','"
            		+ X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Query + "') " +
            "ORDER BY s.ZZ_WSP_ATR_Submitted_ID DESC";

        return DB.getSQLArrayObjectsEx(null, sql, adUserId);
    }

    public Integer findExistingUploadId(int submittedId, String uploadType, String trxName) {
        int id = DB.getSQLValueEx(trxName,
            "SELECT ZZ_WSP_ATR_Uploads_ID " +
            "FROM ZZ_WSP_ATR_Uploads " +
            "WHERE ZZ_WSP_ATR_Submitted_ID=? " +
            "AND ZZ_WSP_ATR_Upload_Type=? " +
            "ORDER BY Updated DESC NULLS LAST, Created DESC NULLS LAST, ZZ_WSP_ATR_Uploads_ID DESC " +
            "FETCH FIRST 1 ROWS ONLY",
            submittedId, uploadType
        );
        return id > 0 ? Integer.valueOf(id) : null;
    }

    public String findFirstAttachmentFileName(int tableId, int recordId) {
        if (recordId <= 0) return null;
        MAttachment att = MAttachment.get(ctx, tableId, recordId);
        if (att == null || att.getEntryCount() <= 0) return null;

        for (var e : att.getEntries()) {
            if (e == null) continue;
            String n = e.getName();
            if (!Util.isEmpty(n, true)) return n;
        }
        return null;
    }

    public boolean columnExists(String tableName, String columnName) {
        int cnt = DB.getSQLValueEx(null,
            "SELECT COUNT(1) " +
            "FROM AD_Column c " +
            "JOIN AD_Table t ON t.AD_Table_ID=c.AD_Table_ID " +
            "WHERE t.TableName=? AND c.ColumnName=? AND c.IsActive='Y'",
            tableName, columnName
        );
        return cnt > 0;
    }

    public boolean hasReportLinkColumn() {
        return columnExists(X_ZZ_WSP_ATR_Report.Table_Name, "ZZ_WSP_ATR_Submitted_ID");
    }

    public int findLatestReportIdForSubmitted(int submittedId) {
        if (hasReportLinkColumn()) {
            return DB.getSQLValueEx(null,
                "SELECT ZZ_WSP_ATR_Report_ID " +
                "FROM ZZ_WSP_ATR_Report " +
                "WHERE ZZ_WSP_ATR_Submitted_ID=? " +
                "ORDER BY Created DESC, ZZ_WSP_ATR_Report_ID DESC " +
                "FETCH FIRST 1 ROWS ONLY",
                submittedId
            );
        }

        return DB.getSQLValueEx(null,
            "SELECT ZZ_WSP_ATR_Report_ID " +
            "FROM ZZ_WSP_ATR_Report " +
            "ORDER BY Created DESC, ZZ_WSP_ATR_Report_ID DESC " +
            "FETCH FIRST 1 ROWS ONLY"
        );
    }

    public boolean hasAnyReportForSubmitted(int submittedId) {
        if (hasReportLinkColumn()) {
            int cnt = DB.getSQLValueEx(null,
                "SELECT COUNT(1) FROM ZZ_WSP_ATR_Report WHERE ZZ_WSP_ATR_Submitted_ID=?",
                submittedId
            );
            return cnt > 0;
        }
        int any = DB.getSQLValueEx(null, "SELECT COUNT(1) FROM ZZ_WSP_ATR_Report");
        return any > 0;
    }

    /**
     * Whether the consolidated print dialog should be offered for this submission.
     *
     * Being typed as a PARENT business partner is not enough on its own: the consolidated report
     * is driven by ZZ_WSP_ATR_Sub_Levy_Orgs, which only contains children whose linkage is
     * flagged ZZ_Parent_Uploads = 'Y'. A parent with no flagged children would be offered a
     * consolidation that comes back empty, so we require at least one.
     *
     * Note this is an EXISTS test, not an "all children" test: a parent with a mix of flagged
     * and unflagged children still gets the dialog, and the consolidation simply covers the
     * flagged subset.
     */
    public boolean isParentOrganisationTypeForSubmitted(int submittedId) {
        int isParent = DB.getSQLValueEx(null,
            "SELECT CASE "
            + "WHEN UPPER(COALESCE(bp.zzorganisationtype, '')) = 'PARENT' "
            + " AND EXISTS ( "
            + "       SELECT 1 "
            + "       FROM adempiere.zzorganisationlinkage l "
            // Childhood comes from the linkage alone - the child's SDF organisation may not
            // exist (or be approved) yet.
            + "       JOIN adempiere.c_bpartner child_bp "
            + "         ON child_bp.c_bpartner_id = l.c_bpartner_id "
            + "       WHERE l.bpartner_parent_id = bp.c_bpartner_id "
            + "         AND l.isactive = 'Y' "
            + "         AND child_bp.isactive = 'Y' "
            // Stored 'N' = "Separate WSP-ATR? = Yes" - the children that file their own returns
            // and are therefore what a consolidation is made of.
            + "         AND COALESCE(l.zz_parent_uploads, 'N') = 'N' "
            + "     ) THEN 1 "
            + "ELSE 0 END "
            + "FROM adempiere.zz_wsp_atr_submitted s "
            + "JOIN adempiere.zzsdforganisation so "
            + "  ON so.zzsdforganisation_id = s.zzsdforganisation_id "
            + "JOIN adempiere.c_bpartner bp "
            + "  ON bp.c_bpartner_id = so.c_bpartner_id "
            + "WHERE s.zz_wsp_atr_submitted_id = ?",
            submittedId
        );
        return isParent == 1;
    }

    public void deleteAttachment(int tableId, int recordId, String trxName) {
        MAttachment att = MAttachment.get(ctx, tableId, recordId);
        if (att != null) att.delete(true);
    }
    
    public static SdrWindowConfig getSdrWindowConfig(int adClientId) {
        // choose the “active” configuration row; if you have multiple per org, adjust filters
        List<List<Object>> rows = DB.getSQLArrayObjectsEx(null,
            "SELECT zz_wsp_atr_sub_start_date, zz_wsp_atr_sub_end_date, " +
            "       zz_wsp_atr_ext_start_date, zz_wsp_atr_ext_end_date " +
            "FROM zz_sdr_configuration " +
            "WHERE ad_client_id=? AND isactive='Y' " +
            "ORDER BY updated DESC " +
            "FETCH FIRST 1 ROWS ONLY",
            adClientId
        );
        if (rows == null || rows.isEmpty())
            return null;

        List<Object> r = rows.get(0);
        return new SdrWindowConfig(
            (Timestamp) r.get(0),
            (Timestamp) r.get(1),
            (Timestamp) r.get(2),
            (Timestamp) r.get(3)
        );
    }

    public int getSubmittedOrgId(int submittedId) {
    	X_ZZ_WSP_ATR_Submitted x_ZZ_WSP_ATR_Submitted = new X_ZZ_WSP_ATR_Submitted(ctx,submittedId,null);
    	return x_ZZ_WSP_ATR_Submitted.getZZSdfOrganisation_ID();
        // this is AD_Org_ID or your org link; adjust if needed
       // return DB.getSQLValueEx(null,
          //  "SELECT ad_org_id FROM zz_wsp_atr_submitted WHERE zz_wsp_atr_submitted_id=?",
         //   submittedId);
    }

    public boolean hasSubmittedTemplateAttachment(int submittedId) {
        // template is on ZZ_WSP_ATR_Submitted table attachments
        MAttachment att = MAttachment.get(ctx, X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
        if (att == null || att.getEntryCount() <= 0) return false;

        // Must be non-error and must be xlsm
        for (var e : att.getEntries()) {
            if (e == null) continue;
            String n = e.getName();
            if (Util.isEmpty(n, true)) continue;
            String upper = n.toUpperCase();
            if (upper.startsWith("ERROR")) continue;
            if (!upper.endsWith(".XLSM") && !upper.endsWith(".XLSX") ) continue;
            return true;
        }
        return false;
    }

    public boolean hasUploadTypeAttachment(int submittedId, String uploadType) {
        Integer uploadId = findExistingUploadId(submittedId, uploadType, null);
        if (uploadId == null) return false;
        String file = findFirstAttachmentFileName(X_ZZ_WSP_ATR_Uploads.Table_ID, uploadId.intValue());
        return !Util.isEmpty(file, true);
    }

    /**
     * TODO: implement this based on your “Requests for Extensions (Batch) - WSP-ATR” tables
     */
    public boolean isOrgInApprovedWspAtrExtensionBatch(int zzSdfOrganisationId) {
        return isOrgInApprovedWspAtrExtensionBatch(zzSdfOrganisationId, null);
    }

    public boolean isOrgInApprovedWspAtrExtensionBatch(int zzSdfOrganisationId, String trxName) {

        // Query the base table directly to avoid issues with the view-backed X_ZZSdfOrganisation PO.
        // Pass trxName so records created earlier in the same import txn are visible.
        int c_BPartner_ID = DB.getSQLValueEx(trxName,
                "SELECT C_BPartner_ID FROM ZZSdfOrganisation WHERE ZZSdfOrganisation_ID = ?",
                zzSdfOrganisationId);
        if (c_BPartner_ID <= 0) {
            return false;
        }

        String sql =
            "SELECT CASE WHEN COUNT(1) > 0 THEN 1 ELSE 0 END " +
            "FROM adempiere.c_bpartner bp " +
            "JOIN adempiere.zz_wsp_atr_extension e " +
            "  ON e.zz_sdl_no = bp.value " +
            "JOIN adempiere.zz_wsp_atr_extension_batch b " +
            "  ON b.zz_wsp_atr_extension_batch_id = e.zz_wsp_atr_extension_batch_id " +
            "WHERE bp.c_bpartner_id = ? " +
            "  AND bp.isactive = 'Y' " +
            "  AND e.isactive = 'Y' " +
            "  AND b.isactive = 'Y' " +
            "  AND b.zz_docstatus IN ('AP') " +  // <-- adjust if your "approved" code differs
            "  AND b.zz_wsp_atr_ext_start_date IS NOT NULL " +
            "  AND b.zz_wsp_atr_ext_end_date IS NOT NULL " +
            "  AND CURRENT_TIMESTAMP BETWEEN b.zz_wsp_atr_ext_start_date AND b.zz_wsp_atr_ext_end_date ";

        int withinWindow = DB.getSQLValueEx(trxName, sql, c_BPartner_ID);
        return withinWindow == 1;
    }

    /**
     * “Uploaded” status check — YOU must map this to your real status values/column.
     * If you already have a ZZ_WSP_ATR_Submission_Status column, use that instead.
     */
    public String getDocStatus(int submittedId) {
        return DB.getSQLValueStringEx(null,
            "SELECT ZZ_DocStatus FROM zz_wsp_atr_submitted WHERE zz_wsp_atr_submitted_id=?",
            submittedId);
    }

    public boolean isSubmissionStatusUploaded(int submittedId) {
        String status = DB.getSQLValueStringEx(null,
            "SELECT ZZ_DocStatus FROM zz_wsp_atr_submitted WHERE zz_wsp_atr_submitted_id=?",
            submittedId);

        // TODO: change to your real value for “Uploaded”
        return X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Uploaded.equalsIgnoreCase(status);
    }

    /**
     * True when the user holds an active Primary SDF link (Approved or Pending) to the organisation
     * this submission belongs to. Only then may they upload, submit or print for it - a Secondary
     * SDF of the organisation may view the submission and nothing more.
     *
     * Checked against the organisation (C_BPartner_ID) rather than the submission's own
     * ZZSdfOrganisation row, because that row is per SDF: a replacement Primary has a different one.
     * Whether a Pending Primary may actually submit is a separate rule (isEligibleToSubmit).
     */
    public boolean isPrimarySdfForSubmitted(int submittedId, int adUserId) {
        final String sql =
                "SELECT COUNT(1) "
                + "FROM adempiere.zz_wsp_atr_submitted s "
                + "JOIN adempiere.zzsdforganisation so ON so.zzsdforganisation_id = s.zzsdforganisation_id "
                + "JOIN adempiere.zzsdforganisation_v v ON v.c_bpartner_id = so.c_bpartner_id "
                + "WHERE s.zz_wsp_atr_submitted_id = ? "
                + "  AND v.ad_user_id = ? "
                + "  AND v.isactive = 'Y' "
                + "  AND v.zzsdfroletype = ? "
                + "  AND COALESCE(v.zz_docstatus, '') IN ('AP', 'PE')";
        return DB.getSQLValueEx(null, sql, submittedId, adUserId,
                X_ZZSdfOrganisation.ZZSDFROLETYPE_PrimarySDF) > 0;
    }

    /**
     * True while the SDF's link request to this organisation is still Pending approval.
     */
    public boolean isSdfLinkPending(int zzSdfOrganisationId) {
        String status = DB.getSQLValueStringEx(null,
                "SELECT zz_docstatus FROM adempiere.zzsdforganisation WHERE zzsdforganisation_id = ?",
                zzSdfOrganisationId);
        return X_ZZSdfOrganisation.ZZ_DOCSTATUS_Pending.equals(status);
    }

    /**
     * True when this organisation is a child whose parent uploads and submits on its behalf
     * (linkage flagged ZZ_Parent_Uploads = 'Y', shown as "Separate WSP-ATR? = No" on the SDR
     * form). Such an organisation may neither upload nor submit in its own right - the parent
     * includes its figures.
     *
     * Keyed on the organisation rather than a submission, because the upload path chooses an
     * organisation before any ZZ_WSP_ATR_Submitted record exists.
     */
    public boolean isChildWithParentUploads(int zzSdfOrganisationId) {
        final String sql =
            "SELECT 1 "
            + "FROM adempiere.zzsdforganisation child_so "
            + "JOIN adempiere.zzorganisationlinkage l "
            + "  ON l.c_bpartner_id = child_so.c_bpartner_id "
            // Childhood comes from the linkage alone: neither this org's approval status nor the
            // parent's SDF organisation decides it. child_so is only used to reach the BP.
            + "JOIN adempiere.c_bpartner parent_bp "
            + "  ON parent_bp.c_bpartner_id = l.bpartner_parent_id "
            + "WHERE child_so.zzsdforganisation_id = ? "
            + "  AND l.isactive = 'Y' "
            + "  AND parent_bp.isactive = 'Y' "
            + "  AND COALESCE(l.zz_parent_uploads, 'N') = 'Y' "
            + "LIMIT 1";

        return DB.getSQLValueEx(null, sql, zzSdfOrganisationId) > 0;
    }

    /**
     * SDL numbers of this parent's separate-WSP-ATR children that have not yet SUBMITTED.
     *
     * The children come straight from ZZOrganisationLinkage - links stored ZZ_Parent_Uploads = 'N'
     * ("Separate WSP-ATR? = Yes"). Deliberately NOT from ZZ_WSP_ATR_Sub_Levy_Orgs: that table holds
     * SDF organisations, so a child whose SDF organisation has not been created yet would be
     * missing from it and would silently stop blocking the parent. Such a child has not submitted
     * and must be listed. Its submission, once it exists, is found through any of its SDF orgs.
     *
     * Children the parent uploads for (stored 'Y') are irrelevant here: their figures already sit
     * inside the parent's own return. A non-parent has no 'N' links, so this returns empty without
     * needing an "is this a parent" test.
     *
     * "Submitted" is deliberately STRICTER than the status set the consolidated report itself
     * uses to pull child data (AbstractReportSectionBuilder, which also accepts Imported and
     * Uploaded). SDR requires the child to have actually lodged its WSP-ATR - not merely loaded
     * it - before the parent may consolidate. So a child sitting at Imported now blocks the
     * parent even though its figures would have been included.
     *
     * The SDL number is C_BPartner.Value - the same lookup ImportWspApprovalList uses.
     */
    public List<String> findChildOrgsNotSubmitted(int parentSubmittedId) {
        String sql =
            // DISTINCT: the same parent/child pair can be linked more than once.
            "SELECT DISTINCT bp.value "
            + "FROM adempiere.zz_wsp_atr_submitted ps "
            + "JOIN adempiere.zzsdforganisation pso "
            + "  ON pso.zzsdforganisation_id = ps.zzsdforganisation_id "
            + "JOIN adempiere.zzorganisationlinkage l "
            + "  ON l.bpartner_parent_id = pso.c_bpartner_id "
            + "JOIN adempiere.c_bpartner bp "
            + "  ON bp.c_bpartner_id = l.c_bpartner_id "
            + "WHERE ps.zz_wsp_atr_submitted_id = ? "
            + "  AND l.isactive = 'Y' "
            + "  AND bp.isactive = 'Y' "
            + "  AND COALESCE(l.zz_parent_uploads, 'N') = 'N' "
            + "  AND NOT EXISTS ( "
            + "        SELECT 1 "
            + "        FROM adempiere.zz_wsp_atr_submitted s "
            + "        JOIN adempiere.zzsdforganisation so "
            + "          ON so.zzsdforganisation_id = s.zzsdforganisation_id "
            + "        WHERE so.c_bpartner_id = l.c_bpartner_id "
            + "          AND s.isactive = 'Y' "
            // Same financial year as the parent's submission - a child's submission from a
            // previous year must not count as submitted for this one.
            + "          AND s.zz_finyear_id = ps.zz_finyear_id "
            // "Submitted or beyond". Imported/Uploaded deliberately do NOT count: the child has
            // loaded its data but has not lodged it, and SDR requires an actual submission before
            // the parent may consolidate. RE/RA/AP are only reachable after SU, so a child that
            // has moved on through evaluation still qualifies. Verified/Evaluated are listed for
            // completeness in case the workflow routes through them.
            + "          AND s.zz_docstatus IN ('"
            + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Submitted + "','"
            + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Verified + "','"
            + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Evaluated + "','"
            + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_RecommendedForEvaluation + "','"
            + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_RecommendedForApproval + "','"
            + X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Approved + "') "
            + "      ) "
            + "ORDER BY bp.value";

        List<String> pending = new ArrayList<>();
        List<List<Object>> rows = DB.getSQLArrayObjectsEx(null, sql, parentSubmittedId);
        if (rows == null) {
            return pending;
        }

        for (List<Object> row : rows) {
            Object v = row.get(0);
            if (v != null && !Util.isEmpty(v.toString(), true)) {
                pending.add(v.toString().trim());
            }
        }
        return pending;
    }

    // small DTO inside repo package
    public static class SdrWindowConfig {
        public final Timestamp subStart, subEnd, extStart, extEnd;
        public SdrWindowConfig(Timestamp subStart, Timestamp subEnd, Timestamp extStart, Timestamp extEnd) {
            this.subStart = subStart;
            this.subEnd = subEnd;
            this.extStart = extStart;
            this.extEnd = extEnd;
        }
    }
}
