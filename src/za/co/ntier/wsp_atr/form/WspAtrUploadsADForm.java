package za.co.ntier.wsp_atr.form;

import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Properties;
import java.util.stream.Collectors;

import org.adempiere.exceptions.AdempiereException;
import org.adempiere.webui.component.Borderlayout;
import org.adempiere.webui.component.ListCell;
import org.adempiere.webui.component.ListHead;
import org.adempiere.webui.component.ListHeader;
import org.adempiere.webui.component.ListItem;
import org.adempiere.webui.component.Listbox;
import org.adempiere.webui.panel.ADForm;
import org.adempiere.webui.util.ZKUpdateUtil;
import org.adempiere.webui.window.Dialog;
import org.compiere.model.MRefList;
import org.compiere.model.MReference;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.compiere.util.Util;
import org.zkoss.util.media.Media;
import org.zkoss.zk.ui.event.Event;
import org.zkoss.zk.ui.event.EventListener;
import org.zkoss.zk.ui.event.UploadEvent;
import org.zkoss.zk.ui.util.Clients;
import org.zkoss.zul.Center;

import za.co.ntier.wsp_atr.ui.WspAtrRowUiBuilder;
import za.ntier.models.MZZWSPATRSubmitted;
import za.co.ntier.api.model.X_ZZSdfOrganisation;
import za.co.ntier.wsp_atr.domain.UploadTypeDef;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Submitted;
import za.co.ntier.wsp_atr.repo.WspAtrUploadsRepository;
import za.co.ntier.wsp_atr.service.WspAtrUploadsService;

@org.idempiere.ui.zk.annotation.Form(name = "za.co.ntier.wsp_atr.form.WspAtrUploadsADForm")
public class WspAtrUploadsADForm extends ADForm implements EventListener<Event> {

    private static final long serialVersionUID = 1L;

    private static final String PROCESS_GENERATE_REPORT_UU = "2760c2cf-56ad-405e-92fe-86b873b81025";

    private static final String ZZ_DOCSTATUS_REF_UU = "98479fb5-df5d-440d-86aa-92d77a320857";
    private static int docStatusRefId = 0;

    private final Properties ctx = Env.getCtx();
    private final WspAtrUploadsRepository repo = new WspAtrUploadsRepository(ctx);
    private final WspAtrUploadsService service = new WspAtrUploadsService(ctx, repo, PROCESS_GENERATE_REPORT_UU);
    private final WspAtrRowUiBuilder ui = new WspAtrRowUiBuilder(this, repo, service);

    private Borderlayout layout = new Borderlayout();
    private Center center = new Center();
    private Listbox list = new Listbox();
    
    private static final DateTimeFormatter TS_FORMAT =
	        DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    @Override
    protected void initForm() {
        ZKUpdateUtil.setWidth(layout, "100%");
        ZKUpdateUtil.setHeight(layout, "100%");
        appendChild(layout);

        layout.appendChild(center);

        buildList();
        refreshList();
        
        Clients.evalJavaScript(
        	    "var s=document.createElement('style');" +
        	    "s.innerHTML=`" +
        	    ".wsp-edit-purple{background:#2f2d8f!important;border-color:#2f2d8f!important;color:#fff!important;}" +
        	    ".wsp-edit-purple:hover{background:#262372!important;border-color:#262372!important;color:#fff!important;}" +
        	    ".wsp-edit-purple[disabled], " +
        	    ".wsp-edit-purple.z-button-disabled{background:#d3d3d3!important;border-color:#c0c0c0!important;color:#888!important;cursor:not-allowed!important;opacity:0.7!important;}" +
        	    "`;" +
        	    "document.head.appendChild(s);"
        	);
    }

    private void buildList() {
        center.appendChild(list);
        list.setVflex("1");
        list.setHflex("1");
        list.setMultiple(false);

        ListHead head = new ListHead();
        list.appendChild(head);

        head.appendChild(new ListHeader("Organisation"));
        head.appendChild(new ListHeader("Submitted Date"));
        head.appendChild(new ListHeader("Status"));
        head.appendChild(new ListHeader("Actions"));
    }

    @Override
    public void onEvent(Event event) throws Exception {
        if (event instanceof UploadEvent) {
            handleUploadEvent((UploadEvent) event);
        }
    }

    private void handleUploadEvent(UploadEvent ue) throws Exception {
        Media media = ue.getMedia();
        if (media == null) return;

        Object submittedIdObj = ue.getTarget().getAttribute("SubmittedId");
        Object uploadTypeObj  = ue.getTarget().getAttribute("UploadType");

        if (!(submittedIdObj instanceof Integer) || !(uploadTypeObj instanceof String)) {
            throw new AdempiereException("Upload button is missing SubmittedId/UploadType attributes.");
        }

        int submittedId = ((Integer) submittedIdObj).intValue();
        String uploadType = (String) uploadTypeObj;

        service.uploadReplace(submittedId, uploadType, media);
        boolean isWspAtrReport = UploadTypeDef.WSP_ATR_REPORT.code.equals(uploadType);

        // Immediate UI feedback (row will rebuild after refresh)
        if (ue.getTarget() instanceof org.adempiere.webui.component.Button) {
            org.adempiere.webui.component.Button b = (org.adempiere.webui.component.Button) ue.getTarget();
            b.setLabel("Upload again");

            Object fileLblObj = b.getAttribute("FileLabel");
            if (fileLblObj instanceof org.adempiere.webui.component.Label) {
                ((org.adempiere.webui.component.Label) fileLblObj).setValue(media.getName());
            }
            if (!isWspAtrReport)
                Clients.showNotification("File Uploaded", "info", b, "top_center", 2500);
        } else if (!isWspAtrReport) {
            Clients.showNotification("File Uploaded", "info", null, "top_center", 2500);
        }

        // Rebuild only this organisation's row so the list keeps its scroll position;
        // clearing and refilling the whole list sends the user back to the top.
        refreshRow(submittedId);

        // The WSP-ATR Report is the upload that makes Submit available, so remind the SDF
        // with a message box that stays until it is acknowledged.
        if (isWspAtrReport) {
            Dialog.info(getWindowNo(), "File Uploaded", "\nPlease remember to click Submit", "WSP-ATR Report");
        }
    }

    private void refreshList() {
        list.getItems().clear();

        List<SdfOrgRow> orgs = getSdfOrganisationsForUser();
        for (SdfOrgRow org : orgs) {
            MZZWSPATRSubmitted submitted = getOrCreateSubmittedForOrg(org);
            if (submitted == null || submitted.get_ID() <= 0) {
                continue;
            }

            resyncSubLevyOrgs(submitted);

            list.appendChild(buildRow(submitted, org.zzSdfOrganisationId, org.displayName));
        }

        // Organisations where this user is a Secondary SDF: status only, nothing else.
        for (Object[] sec : getSecondarySubmissionsForUser()) {
            list.appendChild(buildReadOnlyRow(
                    new MZZWSPATRSubmitted(ctx, (Integer) sec[0], null), (String) sec[1]));
        }
    }

    /**
     * Latest displayable submission of each organisation the user is linked to as a Secondary SDF
     * (link Approved or Pending), as {submittedId, displayName}.
     *
     * The submission belongs to the Primary SDF's own ZZSdfOrganisation row, so it is found via the
     * organisation (C_BPartner_ID). Nothing is ever created here - unlike getOrCreateSubmittedForOrg,
     * which may create a parent's Draft - and Draft submissions are not shown, matching what the
     * Primary sees for a non-parent. An organisation the user also holds a Primary link to is
     * already listed by refreshList and is skipped.
     */
    private List<Object[]> getSecondarySubmissionsForUser() {
        final String sql =
                "SELECT DISTINCT ON (bp.c_bpartner_id) s.zz_wsp_atr_submitted_id, "
                + "       (bp.value || ' - ' || bp.name) AS display_name "
                + "FROM adempiere.zzsdforganisation_v sec "
                + "JOIN adempiere.c_bpartner bp ON bp.c_bpartner_id = sec.c_bpartner_id "
                + "JOIN adempiere.zzsdforganisation so ON so.c_bpartner_id = sec.c_bpartner_id "
                + "JOIN adempiere.zz_wsp_atr_submitted s ON s.zzsdforganisation_id = so.zzsdforganisation_id "
                + "WHERE sec.ad_user_id = ? "
                + "  AND sec.isactive = 'Y' "
                + "  AND sec.zzsdfroletype = ? "
                + "  AND COALESCE(sec.zz_docstatus, '') IN ('AP', 'PE') "
                + "  AND COALESCE(s.zz_docstatus, '') <> ? "
                + "  AND NOT EXISTS (SELECT 1 FROM adempiere.zzsdforganisation_v pri "
                + "                  WHERE pri.c_bpartner_id = sec.c_bpartner_id "
                + "                    AND pri.ad_user_id = sec.ad_user_id "
                + "                    AND pri.isactive = 'Y' "
                + "                    AND pri.zzsdfroletype = ? "
                + "                    AND COALESCE(pri.zz_docstatus, '') IN ('AP', 'PE')) "
                + "ORDER BY bp.c_bpartner_id, s.created DESC";

        List<List<Object>> rows = DB.getSQLArrayObjectsEx(null, sql,
                Env.getAD_User_ID(ctx),
                X_ZZSdfOrganisation.ZZSDFROLETYPE_SecondarySDF,
                X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Draft,
                X_ZZSdfOrganisation.ZZSDFROLETYPE_PrimarySDF);

        List<Object[]> result = new ArrayList<>();
        if (rows == null) {
            return result;
        }
        for (List<Object> r : rows) {
            result.add(new Object[] { Integer.valueOf(((Number) r.get(0)).intValue()), (String) r.get(1) });
        }
        result.sort((x, y) -> String.valueOf(x[1]).compareToIgnoreCase(String.valueOf(y[1])));
        return result;
    }

    /**
     * Row for a Secondary SDF: organisation, date, status and the names of the files the Primary
     * has uploaded. No Print Report, upload or submit buttons - a Secondary may only read.
     */
    private ListItem buildReadOnlyRow(MZZWSPATRSubmitted submitted, String displayName) {
        Timestamp submittedDate = submitted.getSubmittedDate();

        ListItem item = new ListItem();
        item.setValue(Integer.valueOf(submitted.getZZ_WSP_ATR_Submitted_ID()));
        item.appendChild(new ListCell(!Util.isEmpty(displayName, true) ? displayName : ""));
        item.appendChild(new ListCell(submittedDate != null ? submittedDate.toLocalDateTime().format(TS_FORMAT) : ""));
        item.appendChild(new ListCell(statusLabel(submitted.getZZ_DocStatus())));

        ListCell actionsCell = new ListCell();
        org.zkoss.zul.Vlayout v = new org.zkoss.zul.Vlayout();
        v.setSpacing("6px");

        org.adempiere.webui.component.Label viewOnly =
                new org.adempiere.webui.component.Label("View only (Secondary SDF)");
        viewOnly.setStyle("font-weight:bold; color:#555;");
        v.appendChild(viewOnly);

        for (UploadTypeDef typeDef : UploadTypeDef.values()) {
            Integer uploadId = repo.findExistingUploadId(submitted.getZZ_WSP_ATR_Submitted_ID(), typeDef.code, null);
            String fileName = uploadId != null
                    ? repo.findFirstAttachmentFileName(za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Uploads.Table_ID, uploadId.intValue())
                    : null;
            String what = typeDef.initialLabel.replaceFirst("^Upload ", "");
            org.adempiere.webui.component.Label lbl = new org.adempiere.webui.component.Label(
                    what + ": " + (!Util.isEmpty(fileName, true) ? fileName : "not uploaded"));
            lbl.setStyle("color:#555;");
            v.appendChild(lbl);
        }

        actionsCell.appendChild(v);
        item.appendChild(actionsCell);
        return item;
    }

    /**
     * Replaces the row for one submission in place, leaving every other row (and the list's
     * scroll position) untouched. Falls back to a full refresh if the row cannot be found.
     */
    private void refreshRow(int submittedId) {
        org.zkoss.zul.Listitem oldItem = null;
        for (org.zkoss.zul.Listitem item : list.getItems()) {
            if (Integer.valueOf(submittedId).equals(item.getValue())) {
                oldItem = item;
                break;
            }
        }

        Object orgIdObj = oldItem != null ? oldItem.getAttribute(ATTR_SDF_ORG_ID) : null;
        if (!(orgIdObj instanceof Integer)) {
            refreshList();
            return;
        }

        MZZWSPATRSubmitted submitted = new MZZWSPATRSubmitted(ctx, submittedId, null);
        if (submitted.get_ID() <= 0) {
            refreshList();
            return;
        }

        resyncSubLevyOrgs(submitted);

        ListItem newItem = buildRow(submitted, (Integer) orgIdObj, (String) oldItem.getAttribute(ATTR_ORG_NAME));
        list.insertBefore(newItem, oldItem);
        list.removeChild(oldItem);
    }

    /**
     * Re-derives this submission's consolidation set (ZZ_WSP_ATR_Sub_Levy_Orgs) from the current
     * linkage before the row is drawn.
     *
     * rebuildSubLevyOrgLinks otherwise only runs when a submission is created or when the model
     * validator sees a linkage change. Anything that bypasses both - a direct data fix, a restore,
     * or a change to the membership rule itself - leaves stale rows behind, and the consolidated
     * report is then silently built from the wrong children. Doing it on refresh means the set
     * cannot drift from the flag for longer than one page load.
     *
     * Draft/Imported only: once a submission is lodged its consolidation is part of that lodgement
     * and must not be re-scoped underneath it. Failures are logged, never thrown - a stale set is
     * recoverable, a form that will not render is not.
     */
    private void resyncSubLevyOrgs(MZZWSPATRSubmitted submitted) {
        String status = submitted.getZZ_DocStatus();
        if (!X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Draft.equals(status)
                && !X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Imported.equals(status)) {
            return;
        }

        try {
            WspAtrSubmittedADForm.rebuildSubLevyOrgLinks(submitted.getZZ_WSP_ATR_Submitted_ID(), null);
        } catch (Exception e) {
            logger.warning("Failed to rebuild sub levy orgs for submitted "
                    + submitted.getZZ_WSP_ATR_Submitted_ID() + ": " + e.getMessage());
        }
    }

    private String statusLabel(String code) {
        if (Util.isEmpty(code, true)) return "Draft";
        if (docStatusRefId == 0) {
            MReference ref = MReference.get(Env.getCtx(), ZZ_DOCSTATUS_REF_UU);
            if (ref != null)
                docStatusRefId = ref.getAD_Reference_ID();
        }
        if (docStatusRefId == 0) return code;
        String name = MRefList.getListName(Env.getCtx(), docStatusRefId, code);
        return Util.isEmpty(name, true) ? code : name;
    }

    private static final String ATTR_SDF_ORG_ID = "ZZSdfOrganisationId";
    private static final String ATTR_ORG_NAME = "OrgName";

    private ListItem buildRow(MZZWSPATRSubmitted submitted, int zzSdfOrganisationId, String displayName) {
        int submittedId = submitted.getZZ_WSP_ATR_Submitted_ID();
        String orgName = !Util.isEmpty(displayName, true) ? displayName : "";
        Timestamp submittedDate = submitted.getSubmittedDate();
        String status = statusLabel(submitted.getZZ_DocStatus());

        ListItem item = new ListItem();
        item.setValue(Integer.valueOf(submittedId));
        // Kept on the row so refreshRow can rebuild it without reloading the organisation list
        item.setAttribute(ATTR_SDF_ORG_ID, Integer.valueOf(zzSdfOrganisationId));
        item.setAttribute(ATTR_ORG_NAME, orgName);
        String formattedDate = "";
	    if (submittedDate != null) {
	        formattedDate = submittedDate.toLocalDateTime().format(TS_FORMAT);
	    }

        item.appendChild(new ListCell(orgName));
        item.appendChild(new ListCell(submittedDate != null ? formattedDate : ""));
        item.appendChild(new ListCell(status));

        ListCell actionsCell = new ListCell();
        org.zkoss.zul.Vlayout v = new org.zkoss.zul.Vlayout();
        v.setSpacing("6px");

        v.appendChild(ui.buildPrintLine(submittedId));

        // A child whose parent uploads and submits for it may do neither itself, so its upload
        // buttons are disabled. Resolved once per row rather than per button.
        boolean parentManaged = repo.isChildWithParentUploads(zzSdfOrganisationId);

        v.appendChild(ui.buildUploadLine(submittedId, UploadTypeDef.WSP_ATR_REPORT, parentManaged));
        v.appendChild(ui.buildUploadLine(submittedId, UploadTypeDef.SIGNED_MINUTES, parentManaged));
        v.appendChild(ui.buildUploadLine(submittedId, UploadTypeDef.ATTENDANCE_REGISTER, parentManaged));
        v.appendChild(ui.buildSubmitLine(submittedId, zzSdfOrganisationId, status));

        actionsCell.appendChild(v);
        item.appendChild(actionsCell);

        return item;
    }
    
    private static class SdfOrgRow {
        private final int zzSdfOrganisationId;
        private final String displayName;

        private SdfOrgRow(int zzSdfOrganisationId, String displayName) {
            this.zzSdfOrganisationId = zzSdfOrganisationId;
            this.displayName = displayName;
        }
    }
    
    private List<SdfOrgRow> getSdfOrganisationsForUser() {
        int adUserId = Env.getAD_User_ID(ctx);

        String sql =
                "SELECT zzsdforganisation_v_id, (zz_sdl_no || ' - ' || orgname) AS display_name " +
                "FROM adempiere.zzsdforganisation_v " +
                "WHERE ad_user_id = ? " +
                "AND isactive = 'Y' " +
                "AND zzsdfroletype = ? " +
            //    "AND COALESCE(zz_docstatus, '') <> 'DR' " +
                // Approved links, plus Pending link requests: a Pending organisation is still
                // listed, but its Submit button stays disabled until the link is approved
                // (see WspAtrUploadsService.isEligibleToSubmit).
                "AND COALESCE(zz_docstatus, '') IN ('AP', 'PE') " + // <> 'UnSdfOrg' "  Unlinked
                "ORDER BY orgname";

        List<List<Object>> rows = DB.getSQLArrayObjectsEx(null, sql,
                adUserId,
                X_ZZSdfOrganisation.ZZSDFROLETYPE_PrimarySDF);

        if (rows == null || rows.isEmpty()) {
            return new ArrayList<>();
        }

        return rows.stream()
                .map(r -> new SdfOrgRow(
                        ((Number) r.get(0)).intValue(),
                        (String) r.get(1)))
                .collect(Collectors.toList());
    }
    
    private MZZWSPATRSubmitted getOrCreateSubmittedForOrg(SdfOrgRow org) {
        String trxName = null;

        int submittedId = DB.getSQLValueEx(trxName,
                "SELECT zz_wsp_atr_submitted_id " +
                "FROM zz_wsp_atr_submitted " +
                "WHERE zzsdforganisation_id = ? " +
                "ORDER BY created DESC " +
                "LIMIT 1",
                org.zzSdfOrganisationId);

        boolean parentOrganisation = isParentOrganisation(org.zzSdfOrganisationId, trxName);
        boolean showAsParent = parentOrganisation && hasImportedStatus(org.zzSdfOrganisationId, trxName);
        MZZWSPATRSubmitted submitted;
        int clientID = Env.getAD_Client_ID(Env.getCtx());
        if (submittedId > 0) {
            submitted = new MZZWSPATRSubmitted(ctx, submittedId, trxName);
            if (!showAsParent && !isDisplayableExistingStatus(submitted.getZZ_DocStatus())) {
                return null;
            }
        } else {
            if (!showAsParent) {
                return null;
            }
            submitted = new MZZWSPATRSubmitted(ctx, 0, trxName);
            submitted.setName("WSP/ATR " + new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
            submitted.setSubmittedDate(new Timestamp(System.currentTimeMillis()));
            submitted.setZZ_Import_Submitted_Data("N");
            submitted.setZZSdfOrganisation_ID(org.zzSdfOrganisationId);
            submitted.setZZ_DocAction(null);
            submitted.setZZ_DocStatus(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Draft);
            submitted.setZZ_FinYear_ID(WspAtrSubmittedADForm.getFiscalYear(clientID));
            submitted.setZZ_Submission_Due_Date(WspAtrSubmittedADForm.getWSPATR_Due_Date(clientID,org.zzSdfOrganisationId));
            submitted.saveEx();
            WspAtrSubmittedADForm.rebuildSubLevyOrgLinks(submitted.getZZ_WSP_ATR_Submitted_ID(), trxName);
        }

        return submitted;
    }

    private boolean isDisplayableExistingStatus(String status) {
        return X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Submitted.equals(status)
                || X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Uploaded.equals(status)
                || X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_RecommendedForEvaluation.equals(status)
                || X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_RecommendedForApproval.equals(status)
                || X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Approved.equals(status)
                || X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Imported.equals(status)
                ||X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Query.equals(status);
    }

    /**
     * An organisation counts as a (consolidating) parent for WSP/ATR upload purposes when it has
     * at least one active child linked to it whose linkage is stored ZZ_Parent_Uploads = 'N'
     * ("Separate WSP-ATR? = Yes").
     *
     * Childhood is decided by ZZOrganisationLinkage alone. The child's own SDF organisation is
     * NOT consulted: it may not exist yet, or not be approved yet, and the child is still a child.
     *
     * ZZ_Parent_Uploads is a nullable Yes/No list column, so NULL is read as 'N'.
     */
    public boolean isParentOrganisation(int zzSdfOrganisationId, String trxName) {
        final String sql =
                "SELECT 1 "
                + "FROM adempiere.zzsdforganisation parent_so "
                + "JOIN adempiere.zzorganisationlinkage l "
                + "  ON l.bpartner_parent_id = parent_so.c_bpartner_id "
                + "JOIN adempiere.c_bpartner child_bp "
                + "  ON child_bp.c_bpartner_id = l.c_bpartner_id "
                + "WHERE parent_so.zzsdforganisation_id = ? "
                + "  AND parent_so.isactive = 'Y' "
                + "  AND COALESCE(parent_so.zz_docstatus, '') = 'AP' "
                + "  AND l.isactive = 'Y' "
                + "  AND child_bp.isactive = 'Y' "
                // Stored 'N' = "Separate WSP-ATR? = Yes" - a child that submits its own return
                // for the parent to consolidate. Children the parent uploads for (stored 'Y')
                // are already covered by the parent's own figures and do not make it a
                // consolidating parent.
                + "  AND COALESCE(l.zz_parent_uploads, 'N') = 'N' "
                + "LIMIT 1";

        return DB.getSQLValueEx(trxName, sql, zzSdfOrganisationId) > 0;
    }

    private boolean hasImportedStatus(int zzSdfOrganisationId, String trxName) {
        return orgHasImportedStatus(zzSdfOrganisationId, trxName)
                || anyChildHasImportedStatus(zzSdfOrganisationId, trxName);
    }

    private boolean orgHasImportedStatus(int zzSdfOrganisationId, String trxName) {
        String status = DB.getSQLValueStringEx(trxName,
                "SELECT zz_docstatus " +
                "FROM zz_wsp_atr_submitted " +
                "WHERE zzsdforganisation_id = ? " +
                "ORDER BY created DESC " +
                "LIMIT 1",
                zzSdfOrganisationId);
        return X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Imported.equals(status);
    }

    /**
     * Only separate-WSP-ATR children (stored ZZ_Parent_Uploads = 'N') may trigger the
     * creation/display of the parent's upload row - see isParentOrganisation above.
     *
     * Submissions hang off an SDF organisation, so the child's SDF org is joined here only to find
     * its submissions. Its approval status is not checked: an imported submission is evidence
     * enough. A child with no SDF org has no submission and is simply skipped.
     */
    private boolean anyChildHasImportedStatus(int zzSdfOrganisationId, String trxName) {
        final String sql =
                "SELECT child_so.zzsdforganisation_id "
                + "FROM adempiere.zzsdforganisation parent_so "
                + "JOIN adempiere.zzorganisationlinkage l "
                + "  ON l.bpartner_parent_id = parent_so.c_bpartner_id "
                + "JOIN adempiere.zzsdforganisation child_so "
                + "  ON child_so.c_bpartner_id = l.c_bpartner_id "
                + "WHERE parent_so.zzsdforganisation_id = ? "
                + "  AND parent_so.isactive = 'Y' "
                + "  AND COALESCE(parent_so.zz_docstatus, '') = 'AP' "
                + "  AND l.isactive = 'Y' "
                // Separate-WSP-ATR children only - see isParentOrganisation above.
                + "  AND COALESCE(l.zz_parent_uploads, 'N') = 'N'";

        List<List<Object>> rows = DB.getSQLArrayObjectsEx(trxName, sql, zzSdfOrganisationId);
        if (rows == null || rows.isEmpty()) {
            return false;
        }

        for (List<Object> row : rows) {
            int childOrgId = ((Number) row.get(0)).intValue();
            if (orgHasImportedStatus(childOrgId, trxName)) {
                return true;
            }
        }
        return false;
    }
}
