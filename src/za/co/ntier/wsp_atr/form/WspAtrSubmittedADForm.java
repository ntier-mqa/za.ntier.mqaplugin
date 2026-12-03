package za.co.ntier.wsp_atr.form;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.time.format.DateTimeFormatter;
import java.util.Arrays;
import java.util.Comparator;
import java.util.Date;
import java.util.List;
import java.util.Objects;
import java.util.Properties;
import java.util.stream.Collectors;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

import org.adempiere.exceptions.AdempiereException;
import org.adempiere.webui.AdempiereWebUI;
import org.adempiere.webui.ISupportMask;
import org.adempiere.webui.LayoutUtils;
import org.adempiere.webui.component.Borderlayout;
import org.adempiere.webui.component.Label;
import org.adempiere.webui.component.ListCell;
import org.adempiere.webui.component.ListHead;
import org.adempiere.webui.component.ListHeader;
import org.adempiere.webui.component.ListItem;
import org.adempiere.webui.component.Listbox;
import org.adempiere.webui.component.Window;
import org.adempiere.webui.event.DialogEvents;
import org.adempiere.webui.panel.ADForm;
import org.adempiere.webui.util.ZKUpdateUtil;
import org.apache.poi.EncryptedDocumentException;
import org.apache.poi.poifs.crypt.Decryptor;
import org.apache.poi.poifs.crypt.EncryptionInfo;
import org.apache.poi.poifs.filesystem.DirectoryNode;
import org.apache.poi.poifs.filesystem.OfficeXmlFileException;
import org.apache.poi.poifs.filesystem.POIFSFileSystem;
import org.apache.poi.ss.usermodel.Workbook;
import org.apache.poi.ss.usermodel.WorkbookFactory;
import org.compiere.model.MAttachment;
import org.compiere.model.MAttachmentEntry;
import org.compiere.model.MProcess;
import org.compiere.model.MRefList;
import org.compiere.model.MReference;
import org.compiere.model.MStorageProvider;
import org.compiere.model.MSysConfig; // [WSP-ATR-WINDOW-GATE] used to toggle the upload window gate via AD_SysConfig
import org.compiere.model.MTable;
import org.compiere.util.CLogger;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.compiere.util.Trx;
import org.compiere.util.Util;
import org.zkoss.util.media.Media;
import org.zkoss.zk.ui.Component;
import org.zkoss.zk.ui.event.Event;
import org.zkoss.zk.ui.event.EventListener;
import org.zkoss.zk.ui.event.Events;
import org.zkoss.zk.ui.event.UploadEvent;
import org.zkoss.zul.Center;
import org.zkoss.zul.Div;
import org.zkoss.zul.Filedownload;
import org.zkoss.zul.Hbox;
import org.zkoss.zul.North;
import org.zkoss.zul.Separator;
import org.zkoss.zul.Toolbarbutton;
import org.zkoss.zul.Vlayout;

import za.co.ntier.api.model.X_ZZSdfOrganisation;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Sub_Levy_Orgs;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Submitted;
import za.co.ntier.wsp_atr.models.I_ZZ_WSP_ATR_Uploads;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Uploads;
import za.co.ntier.wsp_atr.repo.WspAtrUploadsRepository;
import za.ntier.models.MZZWSPATRSubmitted;

@org.idempiere.ui.zk.annotation.Form(name = "za.co.ntier.wsp_atr.form.WspAtrSubmittedADForm")
public class WspAtrSubmittedADForm extends ADForm implements EventListener<Event> {

	private static final String EXCEL_PASSWORD = "Learning2026";

	private static final long serialVersionUID = 1L;

	// TODO: set to AD_Process_ID of ValidateAndImportWspAtrDataFromTemplate
	private static final String PROCESS_VALIDATE_IMPORT_UU = "09da67a2-963d-4663-8484-f0b1d4fc6820";

	private static final String ZZ_DOCSTATUS_REF_UU = "98479fb5-df5d-440d-86aa-92d77a320857";
	private static int docStatusRefId = 0;

	// ===== [WSP-ATR-WINDOW-GATE] BEGIN constant =====
	// AD_SysConfig name that toggles the upload window gate. Value "Y"/"N";
	// no AD_SysConfig record for a client => treated as "Y" (enforced).
	private static final String GATE_SYSCONFIG_NAME = "ZZ_WSP_ATR_ENFORCE_UPLOAD_WINDOW";
	// ===== [WSP-ATR-WINDOW-GATE] END constant =====

	private Borderlayout layout = new Borderlayout();
	private North north = new North();
	private Center center = new Center();

	private Hbox actions = new Hbox();
	private Toolbarbutton btnUpload = new Toolbarbutton("Upload .xlsm");
	private Toolbarbutton btnRefresh = new Toolbarbutton("Refresh");
	private Label lblInfo = new Label("");
	private Label lblSelectedOrg = new Label("");
	private Media pendingUploadMedia;

	private static final CLogger log = CLogger.getCLogger(WspAtrSubmittedADForm.class);




	private Listbox list = new Listbox();

	private static final DateTimeFormatter TS_FORMAT =
			DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

	@Override
	protected void initForm() {

		ZKUpdateUtil.setWidth(layout, "100%");
		ZKUpdateUtil.setHeight(layout, "100%");
		this.appendChild(layout);

		layout.appendChild(north);
		layout.appendChild(center);

		buildNorth();
		buildList();
		refreshList();
		this.addEventListener("onDownloadError", this);
		this.addEventListener("onRunProcess", this);
		org.zkoss.zk.ui.util.Clients.evalJavaScript(
				"var s=document.createElement('style');" +
						"s.innerHTML=`" +

			    /* Normal */
			    ".wsp-edit-purple{" +
			    "background:#2f2d8f!important;" +
			    "border-color:#2f2d8f!important;" +
			    "color:#fff!important;" +
			    "transition:all .15s ease-in-out;" +
			    "}" +

			    /* Hover */
			    ".wsp-edit-purple:hover{" +
			    "background:#3d3ab0!important;" +
			    "border-color:#3d3ab0!important;" +
			    "color:#fff!important;" +
			    "}" +

			    /* Pressed (mouse down) */
			    ".wsp-edit-purple:active{" +
			    "background:#ffffff!important;" +
			    "border-color:#2f2d8f!important;" +
			    "color:#2f2d8f!important;" +
			    "box-shadow:inset 0 2px 6px rgba(0,0,0,.25)!important;" +
			    "}" +

			    /* Focus */
			    ".wsp-edit-purple:focus{" +
			    "outline:none!important;" +
			    "box-shadow:0 0 0 2px rgba(47,45,143,.4)!important;" +
			    "}" +

			    "`;" +
			    "document.head.appendChild(s);"
				);

	}

	private void buildNorth() {
		btnUpload.setSclass("btn btn-sm btn-primary wsp-edit-purple");
		btnRefresh.setSclass("btn btn-sm btn-primary wsp-edit-purple");
		north.setSplittable(false);
		north.setCollapsible(false);
		north.setSize("110px"); // a bit taller

		Div northDiv = new Div();
		north.appendChild(northDiv);

		actions.setSpacing("12px");
		actions.appendChild(btnUpload);
		//    actions.appendChild(btnSubmit);
		actions.appendChild(btnRefresh);

		// IMPORTANT: use ON_UPLOAD for upload button if you're using UploadEvent
		btnUpload.setUpload(AdempiereWebUI.getUploadSetting());
		btnUpload.addEventListener(Events.ON_UPLOAD, this);

		// btnSubmit.addEventListener(Events.ON_CLICK, this);
		btnRefresh.addEventListener(Events.ON_CLICK, this);

		northDiv.appendChild(actions);
		northDiv.appendChild(new Separator());

		// show selected org
		northDiv.appendChild(lblSelectedOrg);
		northDiv.appendChild(new Separator());

		// your info label
		northDiv.appendChild(lblInfo);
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
		head.appendChild(new ListHeader("Uploaded File"));
		head.appendChild(new ListHeader("Latest Error File"));
		head.appendChild(new ListHeader("Status"));
		head.appendChild(new ListHeader("Actions"));
	}

	@Override
	public void onEvent(Event event) throws Exception {				

		if (event instanceof UploadEvent && event.getTarget() == btnUpload) {
			UploadEvent ue = (UploadEvent) event;

			Media media = ue.getMedia(); // single upload
			if (media == null)
				return;

			pendingUploadMedia = media;   // STORE IT
			promptForOrganisationThenUpload();
			return;
		}
		if (event.getTarget() == btnRefresh) {
			refreshList();
			return;
		}

		if ("onDownloadError".equals(event.getName())) {
			int submittedId = (Integer) event.getData();
			downloadLatestError(submittedId);
			return;
		}
	}


	// ---------------- UI Actions ----------------
	private void promptForOrganisationThenUpload() {

		List<SdfOrgRow> orgs = getSdfOrganisationsForUser();
		if (orgs == null || orgs.isEmpty())
			throw new AdempiereException("No organisations are linked to your user.");

		Window win = new Window();
		win.setTitle("Select Organisation");
		win.setBorder("normal");
		win.setClosable(true);
		win.setSizable(false);

		// IMPORTANT: use highlighted, not modal
		win.setAttribute(Window.MODE_KEY, Window.MODE_HIGHLIGHTED);

		Vlayout body = new Vlayout();
		body.setSpacing("10px");
		body.setStyle("padding:12px; min-width:360px;");
		win.appendChild(body);

		// Combo
		Listbox lb = new Listbox();
		lb.setMold("select");
		lb.setRows(0);
		ZKUpdateUtil.setHflex(lb, "1");
		body.appendChild(lb);

		for (SdfOrgRow r : orgs) {
			// iDempiere ListItem(label,value)
			org.adempiere.webui.component.ListItem li =
					new org.adempiere.webui.component.ListItem(r.orgName, r);
			lb.appendChild(li);
		}
		lb.setSelectedIndex(0);

		// Buttons below combo
		Hbox buttons = new Hbox();
		buttons.setSpacing("10px");
		buttons.setPack("end");
		body.appendChild(buttons);

		org.adempiere.webui.component.Button ok = new org.adempiere.webui.component.Button("OK");
		org.adempiere.webui.component.Button cancel = new org.adempiere.webui.component.Button("Cancel");
		buttons.appendChild(ok);
		buttons.appendChild(cancel);

		// Show with mask (pseudo-modal)
		final ISupportMask mask = LayoutUtils.showWindowWithMask(win, (Component) this, LayoutUtils.OVERLAP_PARENT);

		// Ensure mask removed when window closes
		win.addEventListener(DialogEvents.ON_WINDOW_CLOSE, e -> mask.hideMask());

		ok.addEventListener(Events.ON_CLICK, e -> {
			org.adempiere.webui.component.ListItem sel =
					(org.adempiere.webui.component.ListItem) lb.getSelectedItem();
			if (sel == null)
				throw new AdempiereException("Please select an organisation.");

			SdfOrgRow chosen = (SdfOrgRow) sel.getValue();

			win.detach();        // triggers ON_WINDOW_CLOSE -> hides mask

			doUploadWithOrganisation(chosen, pendingUploadMedia);
			pendingUploadMedia = null;
		});

		cancel.addEventListener(Events.ON_CLICK, e -> win.detach());
	}

	private void doUploadWithOrganisation(SdfOrgRow org, Media media) throws Exception {
		if (media == null)
			return;

		String filename = media.getName();
		if (filename == null || !filename.toLowerCase().endsWith(".xlsm"))
			throw new AdempiereException("Please upload an .xlsm file");

		if (filename.toLowerCase().startsWith("error")) {
			throw new AdempiereException("File Name cannot start with Error, please rename and try again");
		}

		// Uploads are for the user's own Primary links only (Secondary SDFs are view-only).
		List<SdfOrgRow> allowedOrgs = getSdfOrganisationsForUser();
		if (allowedOrgs == null || allowedOrgs.stream().noneMatch(o -> o.zzSdfOrganisationId == org.zzSdfOrganisationId)) {
			throw new AdempiereException("Upload not allowed: only the Primary SDF of " + org.orgName + " may upload.");
		}

		// A child organisation whose linkage is flagged ZZ_Parent_Uploads = 'Y' ("Separate
		// WSP-ATR? = No" on the SDR form) does not submit a WSP-ATR of its own - its parent
		// includes its figures. getSdfOrganisationsForUser() already keeps it out of the picker;
		// this is the enforcement, so the rule holds regardless of how the organisation got here.
		if (new WspAtrUploadsRepository(Env.getCtx()).isChildWithParentUploads(org.zzSdfOrganisationId)) {
			throw new AdempiereException("Upload not allowed: " + org.orgName
					+ " does not submit a separate WSP-ATR. Its parent organisation uploads and submits on its behalf.");
		}

		// ===== [WSP-ATR-WINDOW-GATE] BEGIN =====
		// Blocks .xlsm uploads unless "now" falls inside the configured WSP-ATR
		// submission window (zz_sdr_configuration), or inside the extension window
		// AND the org is in an approved extension batch.
		// Toggle via AD_SysConfig entry "ZZ_WSP_ATR_ENFORCE_UPLOAD_WINDOW" = Y/N
		// (client-level). No AD_SysConfig record found => defaults to Y (enforced).
		// TO REMOVE THIS GATE: delete this block, the GATE_SYSCONFIG_NAME constant,
		// the MSysConfig import above, and the isBetween(...) helper method below
		// (search the file for "WSP-ATR-WINDOW-GATE").
		{
			int gateClientId = Env.getAD_Client_ID(Env.getCtx());
			boolean gateEnabled = MSysConfig.getBooleanValue(GATE_SYSCONFIG_NAME, true, gateClientId);

			if (gateEnabled) {
				WspAtrUploadsRepository gateRepo = new WspAtrUploadsRepository(Env.getCtx());
				WspAtrUploadsRepository.SdrWindowConfig gateCfg = WspAtrUploadsRepository.getSdrWindowConfig(gateClientId);

				Timestamp gateNow = new Timestamp(System.currentTimeMillis());
				boolean inMainWindow = gateCfg != null && isBetween(gateNow, gateCfg.subStart, gateCfg.subEnd);
				boolean inExtWindow = gateCfg != null && isBetween(gateNow, gateCfg.extStart, gateCfg.extEnd)
						&& gateRepo.isOrgInApprovedWspAtrExtensionBatch(org.zzSdfOrganisationId, null);

				if (!(inMainWindow || inExtWindow)) {
					throw new AdempiereException("Upload not allowed: outside the WSP-ATR submission window.");
				}
			}
		}
		// ===== [WSP-ATR-WINDOW-GATE] END =====

		byte[] data = getMediaBytes(media);

		if (data == null || data.length == 0) {
			throw new AdempiereException("Uploaded file is empty: " + filename);
		}
				
		

		// Validate the uploaded file before saving
		//assertZipLooksFullyValid(data, filename);
		
		assertExcelLooksValid(data, filename, EXCEL_PASSWORD);

		log.info("UPLOAD START | file=" + filename
				+ " | uploadedLen=" + data.length
				+ " | uploadedSha256=" + sha256Hex(data));
		logAttachmentStorageConfig("UPLOAD START | file=" + filename);

		String trxName = Trx.createTrxName("WSPATRUpload");
		Trx trx = Trx.get(trxName, true);

		int submittedId = 0;

		// Holds previous file data when re-uploading, so we can archive it as history after the trx commits
		String prevFileName = null;
		byte[] prevFileBytes = null;
		String prevErrorFileName = null;
		byte[] prevErrorFileBytes = null;
		Timestamp prevSubmittedDate = null;
		String prevDocStatus = null;

		try {
			int existingId = findExistingSubmittedIdForOrg(org.zzSdfOrganisationId, trxName);

			MZZWSPATRSubmitted submitted;
			int clientID = Env.getAD_Client_ID(Env.getCtx());
			if (existingId > 0) {
				submitted = new MZZWSPATRSubmitted(Env.getCtx(), existingId, trxName);

				String currentStatus = submitted.getZZ_DocStatus();
				if (currentStatus != null && (
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Submitted) ||
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Approved) ||
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Verified) ||
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Query) ||
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_RecommendedForEvaluation) ||
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_RecommendedForApproval) ||
						currentStatus.equals(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_NotRecommended))) {
					throw new AdempiereException("Upload not allowed. Submission is in status: " + statusLabel(currentStatus));
				}

				// Capture the previous file before deleting so we can archive it as history
				prevFileName = findUploadedFileName(existingId);
				prevFileBytes = extractCurrentSubmissionFileBytes(existingId);
				prevErrorFileName = findLatestErrorFileName(existingId);
				prevErrorFileBytes = extractCurrentErrorFileBytes(existingId);
				prevSubmittedDate = submitted.getSubmittedDate();
				prevDocStatus = submitted.getZZ_DocStatus();

				deleteAllAttachmentsForSubmitted(existingId);
				// deleteRelatedRecordsBeforeProcessing(existingId, trxName);

				submitted.setSubmittedDate(new Timestamp(System.currentTimeMillis()));
				submitted.setFileName(filename);
				submitted.setName("WSP/ATR " + new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
				submitted.setZZ_Import_Submitted_Data("N");
				submitted.setZZSdfOrganisation_ID(org.zzSdfOrganisationId);
				submitted.setZZ_DocAction(null);
				submitted.setZZ_DocStatus(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Validating);
				submitted.setZZ_FinYear_ID(getFiscalYear(clientID));
				submitted.setZZ_Submission_Due_Date(getWSPATR_Due_Date(clientID,org.zzSdfOrganisationId));
				submitted.saveEx();

				submittedId = existingId;
			} else {
				submitted = new MZZWSPATRSubmitted(Env.getCtx(), 0, trxName);
				submitted.setName("WSP/ATR " + new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
				submitted.setSubmittedDate(new Timestamp(System.currentTimeMillis()));
				submitted.setFileName(filename);
				submitted.setZZ_Import_Submitted_Data("N");
				submitted.setZZSdfOrganisation_ID(org.zzSdfOrganisationId);
				submitted.setZZ_DocAction(null);
				submitted.setZZ_DocStatus(X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Validating);
				submitted.setZZ_FinYear_ID(getFiscalYear(clientID));
				submitted.setZZ_Submission_Due_Date(getWSPATR_Due_Date(clientID,org.zzSdfOrganisationId));
				submitted.saveEx();

				submittedId = submitted.get_ID();
			}

			// rebuild child sub levy org rows for this parent submission
			rebuildSubLevyOrgLinks(submittedId, trxName);

			trx.commit(true);
			MAttachment att = submitted.createAttachment();
			att.addEntry(filename, data);
			att.saveEx();

			// Verify immediately inside the same transaction
			verifyAttachmentRoundTrip(submittedId, filename, data);

			//trx.commit(true);

		} catch (Exception e) {
			trx.rollback();
			throw e;
		} finally {
			trx.close();
		}

		// Archive the previous file as a history record now that the new file is committed
		if (prevFileBytes != null && prevFileName != null) {
			saveHistoryUpload(submittedId, prevFileName, prevFileBytes,
					prevErrorFileName, prevErrorFileBytes,
					prevSubmittedDate, prevDocStatus);
		}

		// Verify again after commit / fresh reload
		//  verifyAttachmentRoundTrip(submittedId, filename, data);

		lblSelectedOrg.setValue("Organisation: " + org.orgName);
		lblInfo.setValue("Uploaded: " + filename + " (ID " + submittedId + ")");
		refreshList();
		runValidateImportInBackground(submittedId);
	}

	// ===== [WSP-ATR-WINDOW-GATE] BEGIN helper =====
	// Used only by the upload window gate in doUploadWithOrganisation(...).
	// Safe to delete together with that block.
	private static boolean isBetween(Timestamp now, Timestamp start, Timestamp end) {
		if (start == null || end == null)
			return false;
		return !now.before(start) && !now.after(end);
	}
	// ===== [WSP-ATR-WINDOW-GATE] END helper =====


	public static int getFiscalYear(int adClientId) {
		int yearId = DB.getSQLValueEx(null,
			    "SELECT y.C_Year_ID " +
			    "FROM zz_sdr_configuration s " +
			    "JOIN C_Year y ON s.ZZ_FinYear_ID = y.C_Year_ID " +
			    "WHERE s.ad_client_id=? AND s.isactive='Y' " +
			    "ORDER BY s.updated DESC " +
			    "FETCH FIRST 1 ROWS ONLY",
			    adClientId
			);

			return yearId;
    }
	
	public static Timestamp getWSPATR_Due_Date(int adClientId, int zzSdfOrganisationId) {
	    return getWSPATR_Due_Date(adClientId, zzSdfOrganisationId, null);
	}

	public static Timestamp getWSPATR_Due_Date(int adClientId, int zzSdfOrganisationId, String trxName) {

	    WspAtrUploadsRepository.SdrWindowConfig cfg =
	            WspAtrUploadsRepository.getSdrWindowConfig(adClientId);

	    if (cfg == null) {
	        return null;
	    }

	    WspAtrUploadsRepository repo = new WspAtrUploadsRepository(Env.getCtx());

	    Timestamp subEnd = cfg.subEnd;
	    Timestamp extEnd = null;

	    // Only get extension end if org qualifies — pass trxName so newly-created orgs in this txn are visible
	    if (repo.isOrgInApprovedWspAtrExtensionBatch(zzSdfOrganisationId, trxName)) {
	        extEnd = cfg.extEnd;
	    }

	    // Return whichever is later
	    if (subEnd == null) return extEnd;
	    if (extEnd == null) return subEnd;

	    return subEnd.after(extEnd) ? subEnd : extEnd;
	}
	
	private void refreshList() {
		list.getItems().clear();

		int adUserId = Env.getAD_User_ID(Env.getCtx());

		// Only a Primary SDF may upload, so the button is disabled for a user with no organisation
		// to pick (e.g. a Secondary-only SDF). promptForOrganisationThenUpload() still refuses.
		List<SdfOrgRow> uploadOrgs = getSdfOrganisationsForUser();
		btnUpload.setDisabled(uploadOrgs == null || uploadOrgs.isEmpty());

		// A submission hangs off the uploading SDF's own ZZSdfOrganisation row, which is per SDF
		// per organisation. So besides the user's own submissions, a Secondary SDF (link Approved
		// or Pending) is shown the organisation's submissions by matching on C_BPartner_ID.
		// Those rows are view-only - see addRow(readOnly).
		String sql =
				"SELECT s.ZZ_WSP_ATR_Submitted_ID, s.SubmittedDate, s.FileName, " +
				"       s.ZZ_Import_Submitted_Data, (bp.value || '-' || bp.name), s.ZZ_DocStatus, " +
				"       CASE WHEN EXISTS (SELECT 1 FROM adempiere.zzsdforganisation_v own " +
				"                         WHERE own.zzsdforganisation_v_id = s.ZZSDFOrganisation_ID " +
				"                           AND own.ad_user_id = ?) " +
				"            THEN 'N' ELSE 'Y' END AS read_only " +
				"FROM ZZ_WSP_ATR_Submitted s " +
				"JOIN adempiere.zzsdforganisation so ON so.zzsdforganisation_id = s.ZZSDFOrganisation_ID " +
				"JOIN adempiere.c_bpartner bp ON bp.c_bpartner_id = so.c_bpartner_id " +
				"WHERE EXISTS (SELECT 1 FROM adempiere.zzsdforganisation_v own " +
				"              WHERE own.zzsdforganisation_v_id = s.ZZSDFOrganisation_ID " +
				"                AND own.ad_user_id = ?) " +
				"   OR EXISTS (SELECT 1 FROM adempiere.zzsdforganisation_v sec " +
				"              WHERE sec.c_bpartner_id = so.c_bpartner_id " +
				"                AND sec.ad_user_id = ? " +
				"                AND sec.isactive = 'Y' " +
				"                AND sec.zzsdfroletype = ? " +
				"                AND COALESCE(sec.zz_docstatus, '') IN ('AP', 'PE')) " +
				"ORDER BY s.ZZ_WSP_ATR_Submitted_ID DESC";


		List<List<Object>> rows = org.compiere.util.DB.getSQLArrayObjectsEx(null, sql,
				adUserId, adUserId, adUserId, X_ZZSdfOrganisation.ZZSDFROLETYPE_SecondarySDF);

		if (rows == null)
			return;

		for (List<Object> r : rows) {
			int id = ((Number) r.get(0)).intValue();
			Timestamp submittedDate = (Timestamp) r.get(1);

			String uploaded = findUploadedFileName(id);
			String latestError = findLatestErrorFileName(id);

			String orgName = (String) r.get(4);
			String statusCode = (String) r.get(5);

			String status = statusLabel(statusCode);
			boolean readOnly = "Y".equals(r.get(6));

			addRow(id, orgName, submittedDate, uploaded, latestError, status, readOnly);

			// Show history (previously uploaded) files beneath the current row
			List<List<Object>> histRows = DB.getSQLArrayObjectsEx(null,
					"SELECT u.ZZ_WSP_ATR_Uploads_ID, u.Date_Uploaded, u.Name, u.ZZ_DocStatus " +
					"FROM ZZ_WSP_ATR_Uploads u " +
					"WHERE u.ZZ_WSP_ATR_Submitted_ID = ? " +
					"  AND u.ZZ_WSP_ATR_Upload_Type = 'H' " +
					"ORDER BY u.Date_Uploaded DESC", id);

			if (histRows != null) {
				for (List<Object> h : histRows) {
					int uploadsId = ((Number) h.get(0)).intValue();
					Timestamp histDate = (Timestamp) h.get(1);
					String histFile = (String) h.get(2);
					String histDocStatus = (String) h.get(3);
					String histErrorFile = findHistoryErrorFileName(uploadsId);
					addHistoryRow(uploadsId, orgName, histDate, histFile, histErrorFile, histDocStatus);
				}
			}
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



	/**
	 * @param readOnly the row is shown to a Secondary SDF of the organisation, who may only see
	 *                 its status - no actions (not even Download Error) are offered.
	 */
	private void addRow(int id, String orgName, Timestamp submittedDate, String uploaded, String latestError, String status, boolean readOnly) {

		ListItem item = new ListItem();
		item.setValue(Integer.valueOf(id)); // keep ID as row value for actions

		String formattedDate = "";
		if (submittedDate != null) {
			formattedDate = submittedDate.toLocalDateTime().format(TS_FORMAT);
		}

		item.appendChild(new ListCell(!Util.isEmpty(orgName, true) ? orgName : ""));
		item.appendChild(new ListCell(submittedDate != null ? formattedDate : ""));
		item.appendChild(new ListCell(uploaded != null ? uploaded : ""));
		item.appendChild(new ListCell(latestError != null ? latestError : ""));
		item.appendChild(new ListCell(status));

		// actions cell stays the same...
		ListCell actions = new ListCell();
		Hbox hb = new Hbox();
		hb.setSpacing("8px");


		if (readOnly) {
			Label viewOnly = new Label("View only (Secondary SDF)");
			viewOnly.setStyle("color:#555;");
			hb.appendChild(viewOnly);
		} else if (!Util.isEmpty(latestError, true)) {
			org.adempiere.webui.component.Button dlBtn =
					new org.adempiere.webui.component.Button("Download Error");

			// these classes usually render like the standard purple “Edit” button in iDempiere themes
			dlBtn.setSclass("btn btn-sm btn-primary wsp-edit-purple");

			dlBtn.addEventListener(Events.ON_CLICK, (EventListener<Event>) e ->
			Events.postEvent(new Event("onDownloadError", this, Integer.valueOf(id))));

			hb.appendChild(dlBtn);
		}

		actions.appendChild(hb);
		item.appendChild(actions);

		list.appendChild(item);
	}

	private byte[] extractCurrentSubmissionFileBytes(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att == null || att.getEntryCount() <= 0)
			return null;
		for (MAttachmentEntry e : att.getEntries()) {
			if (e == null) continue;
			String n = e.getName();
			if (!Util.isEmpty(n, true) && !n.toUpperCase().startsWith("ERROR")) {
				try (InputStream is = e.getInputStream()) {
					return readAllBytes(is);
				} catch (Exception ex) {
					log.warning("Could not read existing submission file for history archive: " + ex.getMessage());
					return null;
				}
			}
		}
		return null;
	}

	private byte[] extractCurrentErrorFileBytes(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att == null || att.getEntryCount() <= 0)
			return null;
		MAttachmentEntry err = findLatestErrorEntry(att);
		if (err == null)
			return null;
		try (InputStream is = err.getInputStream()) {
			return readAllBytes(is);
		} catch (Exception ex) {
			log.warning("Could not read existing error file for history archive: " + ex.getMessage());
			return null;
		}
	}

	private void saveHistoryUpload(int submittedId, String filename, byte[] data,
			String errorFileName, byte[] errorData,
			Timestamp dateUploaded, String docStatus) {
		X_ZZ_WSP_ATR_Uploads hist = new X_ZZ_WSP_ATR_Uploads(Env.getCtx(), 0, null);
		hist.setZZ_WSP_ATR_Submitted_ID(submittedId);
		hist.setZZ_WSP_ATR_Upload_Type(X_ZZ_WSP_ATR_Uploads.ZZ_WSP_ATR_UPLOAD_TYPE_HistoryOfSubmissionFiles);
		hist.setDate_Uploaded(dateUploaded != null ? dateUploaded : new Timestamp(System.currentTimeMillis()));
		hist.setName(filename);
		if (!Util.isEmpty(docStatus, true))
			hist.setZZ_DocStatus(docStatus);
		hist.saveEx();

		MAttachment histAtt = hist.createAttachment();
		histAtt.addEntry(filename, data);
		if (errorData != null && !Util.isEmpty(errorFileName, true))
			histAtt.addEntry(errorFileName, errorData);
		histAtt.saveEx();
	}

	private void addHistoryRow(int uploadsId, String orgName, Timestamp dateUploaded,
			String filename, String errorFilename, String docStatusCode) {
		ListItem item = new ListItem();
		item.setValue(Integer.valueOf(uploadsId));

		String formattedDate = dateUploaded != null
				? dateUploaded.toLocalDateTime().format(TS_FORMAT) : "";

		item.appendChild(new ListCell("  ↳ " + (!Util.isEmpty(orgName, true) ? orgName : "")));
		item.appendChild(new ListCell(formattedDate));
		item.appendChild(new ListCell(filename != null ? filename : ""));
		item.appendChild(new ListCell(errorFilename != null ? errorFilename : ""));
		item.appendChild(new ListCell(statusLabel(docStatusCode)));
		item.appendChild(new ListCell(""));

		item.setStyle("background-color:#f5f5f5; color:#888;");

		list.appendChild(item);
	}

	private void runValidateImportInBackground(final int submittedId) {
		final Properties ctx = Env.getCtx();

		final MProcess proc = MProcess.get(ctx, PROCESS_VALIDATE_IMPORT_UU);
		if (proc == null || proc.getAD_Process_ID() <= 0) {
			throw new AdempiereException("Validate/Import process not found (UU=" + PROCESS_VALIDATE_IMPORT_UU + ")");
		}

		// Optional: prevent duplicate QUEUED for same record/process
		int exists = DB.getSQLValue(null,
				"SELECT COUNT(*) FROM zz_bg_job_queue " +
						"WHERE ad_client_id=? AND ad_process_id=? AND record_id=? " +
						"AND status IN ('Q','R') AND isactive='Y'",
						Env.getAD_Client_ID(ctx), proc.getAD_Process_ID(), submittedId);

		if (exists > 0) {
			lblInfo.setValue("Already queued/running for Submitted ID " + submittedId);
			return;
		}

		// Create queue record (Status='Q')
		int queueId = DB.getNextID(ctx, "ZZ_BG_Job_Queue", null);

		int adClientId = Env.getAD_Client_ID(ctx);
		int adOrgId    = Env.getAD_Org_ID(ctx);
		int adUserId   = Env.getAD_User_ID(ctx);
		int tableID = MTable.getTable_ID(X_ZZ_WSP_ATR_Submitted.Table_Name);

		DB.executeUpdateEx(
				"INSERT INTO zz_bg_job_queue " +
						"(zz_bg_job_queue_id, ad_client_id, ad_org_id, ad_user_id, ad_process_id, record_id, status, " +
						" created, createdby, updated, updatedby, isactive, ad_table_id, zz_bg_job_queue_uu) " +
						"VALUES (?, ?, ?, ?, ?, ?, 'Q', now(), ?, now(), ?, 'Y', ?, generate_uuid())",
						new Object[] {
								queueId,
								adClientId,
								adOrgId,
								adUserId,
								proc.getAD_Process_ID(),
								submittedId,
								adUserId,         // createdby
								adUserId,         // updatedby
								tableID                 // ad_table_id (optional) - set if you want
				},
						null
				);

		lblInfo.setValue("Queued Validate/Import for Submitted ID " + submittedId +
				" (Queue ID " + queueId + "). It will run on the next scheduler cycle.");
	}



	// ---------------- Download Error ----------------

	/*
	private void downloadLatestError(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att == null || att.getEntryCount() <= 0)
			throw new AdempiereException("No attachment found for record " + submittedId);

		MAttachmentEntry err = findLatestErrorEntry(att);
		if (err == null)
			throw new AdempiereException("No error file found for record " + submittedId);

		try (InputStream is = err.getInputStream()) {
			byte[] data = readAllBytes(is);
			Filedownload.save(
					data,
					"application/vnd.ms-excel.sheet.macroEnabled.12",
					err.getName());
		} catch (Exception e) {
			throw new AdempiereException("Download failed: " + e.getMessage());
		}
	}
	*/
	
	private void downloadLatestError(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att == null || att.getEntryCount() <= 0)
			throw new AdempiereException("No attachment found for record " + submittedId);

		MAttachmentEntry err = findLatestErrorEntry(att);
		if (err == null)
			throw new AdempiereException("No error file found for record " + submittedId);

		try (InputStream is = err.getInputStream()) {
			byte[] data = readAllBytes(is);

			log.warning	("DOWNLOAD CHECK | submittedId=" + submittedId
					+ " | file=" + err.getName()
					+ " | len=" + (data != null ? data.length : -1)
					+ " | sha256=" + sha256Hex(data));

			assertExcelLooksValid(data, err.getName(), EXCEL_PASSWORD);

			Filedownload.save(
					data,
					"application/vnd.ms-excel.sheet.macroEnabled.12",
					err.getName());

		} catch (Exception e) {
			throw new AdempiereException("Download failed: " + e.getMessage(), e);
		}
	}

	// ---------------- Attachments Helpers ----------------



	private String findUploadedFileName(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att == null || att.getEntryCount() <= 0)
			return null;

		for (MAttachmentEntry e : att.getEntries()) {
			if (e == null) continue;
			String n = e.getName();
			if (Util.isEmpty(n, true)) continue;
			if (n.toUpperCase().startsWith("ERROR")) continue;
			return n;
		}
		return null;
	}

	private String findHistoryErrorFileName(int uploadsId) {
		MAttachment att = MAttachment.get(Env.getCtx(), I_ZZ_WSP_ATR_Uploads.Table_ID, uploadsId);
		if (att == null || att.getEntryCount() <= 0)
			return null;
		MAttachmentEntry e = findLatestErrorEntry(att);
		return e != null ? e.getName() : null;
	}

	private String findLatestErrorFileName(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att == null || att.getEntryCount() <= 0)
			return null;

		MAttachmentEntry e = findLatestErrorEntry(att);
		return e != null ? e.getName() : null;
	}

	private MAttachmentEntry findLatestErrorEntry(MAttachment att) {
		List<MAttachmentEntry> errors = Arrays.stream(att.getEntries())
				.filter(Objects::nonNull)
				.filter(e -> !Util.isEmpty(e.getName(), true))
				.filter(e -> e.getName().toUpperCase().startsWith("ERROR"))
				.collect(Collectors.toList());

		if (errors.isEmpty())
			return null;

		// if your error name includes yyyyMMdd_HHmmss, lexical sort works
		errors.sort(Comparator.comparing(MAttachmentEntry::getName));
		return errors.get(errors.size() - 1);
	}

	private byte[] getMediaBytes(Media media) {
		try {
			// Always treat Excel as binary and read the stream fully
			try (InputStream is = media.getStreamData()) {
				if (is == null)
					throw new AdempiereException("Upload stream is null for " + media.getName());
				return readAllBytes(is);
			}
		} catch (Exception e) {
			throw new AdempiereException("Failed to read uploaded file: " + e.getMessage(), e);
		}
	}

	private byte[] readAllBytes(InputStream is) throws Exception {
		ByteArrayOutputStream bos = new ByteArrayOutputStream();
		byte[] buf = new byte[8192];
		int r;
		while ((r = is.read(buf)) > 0) {
			bos.write(buf, 0, r);
		}
		return bos.toByteArray();
	}
	
	private Workbook openWorkbook(byte[] data, String password) throws Exception {

	    try (POIFSFileSystem fs = new POIFSFileSystem(new ByteArrayInputStream(data))) {

	        EncryptionInfo info = new EncryptionInfo(fs);
	        Decryptor decryptor = Decryptor.getInstance(info);

	        if (!decryptor.verifyPassword(password)) {
	            throw new AdempiereException("Invalid Excel password");
	        }

	        try (InputStream decryptedStream = decryptor.getDataStream(fs)) {
	            return WorkbookFactory.create(decryptedStream);
	        }
	    }
	}

	private List<SdfOrgRow> getSdfOrganisationsForUser() {
		int adUserId = Env.getAD_User_ID(Env.getCtx());

		String sql =
				"SELECT zzsdforganisation_v_id, (zz_sdl_no || '-' || orgname) " +
						"FROM adempiere.zzsdforganisation_v " +
						"WHERE ad_user_id = ? " +
						"AND isactive = 'Y' " +
						"AND zzsdfroletype = '" + X_ZZSdfOrganisation.ZZSDFROLETYPE_PrimarySDF + "' " +
						" AND ZZ_DOCStatus <> 'DR' and ZZ_DOCStatus <> 'UnSdfOrg' " + 
						"ORDER BY orgname";

		List<List<Object>> rows =
				org.compiere.util.DB.getSQLArrayObjectsEx(null, sql, adUserId);
		if (rows != null) {
			WspAtrUploadsRepository listRepo = new WspAtrUploadsRepository(Env.getCtx());
			return rows.stream()
					.map(r -> new SdfOrgRow(
							((Number) r.get(0)).intValue(),
							(String) r.get(1)))
					// A child whose parent uploads for it never submits its own WSP-ATR, so it
					// must not be selectable here at all. doUploadWithOrganisation() enforces the
					// same rule again for any other route into the upload.
					.filter(o -> !listRepo.isChildWithParentUploads(o.zzSdfOrganisationId))
					.collect(Collectors.toList());
		} 
		return null;

	}



	private static class SdfOrgRow {
		final int zzSdfOrganisationId;
		final String orgName;

		SdfOrgRow(int id, String name) {
			this.zzSdfOrganisationId = id;
			this.orgName = name;
		}

		@Override
		public String toString() {
			return orgName;
		}
	}

	private int findExistingSubmittedIdForOrg(int zzSdfOrganisationId, String trxName) {
		// Prefer a draft/not imported record
		int id = org.compiere.util.DB.getSQLValueEx(
				trxName,
				"SELECT ZZ_WSP_ATR_Submitted_ID " +
						"FROM ZZ_WSP_ATR_Submitted " +
						"WHERE ZZSDFOrganisation_ID=? " +
						"AND COALESCE(ZZ_Import_Submitted_Data,'N')='N' " +
						"ORDER BY SubmittedDate DESC NULLS LAST, ZZ_WSP_ATR_Submitted_ID DESC " +
						"FETCH FIRST 1 ROWS ONLY",
						zzSdfOrganisationId
				);

		if (id > 0)
			return id;

		// Fallback: any latest record for the org
		return org.compiere.util.DB.getSQLValueEx(
				trxName,
				"SELECT ZZ_WSP_ATR_Submitted_ID " +
						"FROM ZZ_WSP_ATR_Submitted " +
						"WHERE ZZSDFOrganisation_ID=? " +
						"ORDER BY SubmittedDate DESC NULLS LAST, ZZ_WSP_ATR_Submitted_ID DESC " +
						"FETCH FIRST 1 ROWS ONLY",
						zzSdfOrganisationId
				);
	}


	private void deleteAllAttachmentsForSubmitted(int submittedId) {
		MAttachment att = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
		if (att != null) {
			att.deleteEx(true);
		}
	}


	private void verifyAttachmentRoundTrip(int submittedId, String filename, byte[] originalData) {
		try {
			MAttachment savedAtt = MAttachment.get(Env.getCtx(), X_ZZ_WSP_ATR_Submitted.Table_ID, submittedId);
			if (savedAtt == null || savedAtt.getEntryCount() <= 0) {
				throw new AdempiereException("Attachment was not found immediately after save for record " + submittedId);
			}

			MAttachmentEntry matched = null;
			for (MAttachmentEntry e : savedAtt.getEntries()) {
				if (e != null && filename.equals(e.getName())) {
					matched = e;
					break;
				}
			}

			if (matched == null) {
				throw new AdempiereException("Saved attachment entry not found: " + filename);
			}

			byte[] savedData;
			try (InputStream is = matched.getInputStream()) {
				savedData = readAllBytes(is);
			}

			int originalLen = originalData != null ? originalData.length : -1;
			int savedLen = savedData != null ? savedData.length : -1;

			String originalHash = sha256Hex(originalData);
			String savedHash = sha256Hex(savedData);

			log.info("UPLOAD VERIFY | submittedId=" + submittedId
					+ " | file=" + filename
					+ " | originalLen=" + originalLen
					+ " | savedLen=" + savedLen
					+ " | originalSha256=" + originalHash
					+ " | savedSha256=" + savedHash);

			if (originalLen != savedLen) {
				logFirstDifference(originalData, savedData, "original", "saved");
				throw new AdempiereException(
						"Attachment size mismatch after save. Original=" + originalLen + " bytes, Saved=" + savedLen + " bytes");
			}

			if (!originalHash.equals(savedHash)) {
				logFirstDifference(originalData, savedData, "original", "saved");
				throw new AdempiereException("Attachment content mismatch after save. SHA-256 differs.");
			}
			
			assertExcelLooksValid(savedData, filename, EXCEL_PASSWORD);

		} catch (Exception e) {
			throw new AdempiereException("Attachment verification failed: " + e.getMessage(), e);
		}
	}

	/**
	 * WSPATR-DEBUG helper: logs which attachment storage provider (DB vs FileSystem)
	 * and which host handled this request, to help correlate an "empty attachment"
	 * failure between the node that received the upload and the node that later
	 * reads it back for validation/import.
	 */
	private void logAttachmentStorageConfig(String label) {
		try {
			int spId = MStorageProvider.getDefaultStorageProviderID();
			MStorageProvider prov = spId > 0 ? MStorageProvider.get(spId) : null;
			log.warning("WSPATR-DEBUG | " + label
					+ " | AD_StorageProvider_ID=" + spId
					+ " | Method=" + (prov != null ? prov.getMethod() : "?")
					+ " | Folder=" + (prov != null ? prov.getFolder() : "?")
					+ " | host=" + safeHostname());
		} catch (Exception e) {
			log.warning("WSPATR-DEBUG | " + label + " | failed to read storage provider config: " + e.getMessage());
		}
	}

	private String safeHostname() {
		try {
			return java.net.InetAddress.getLocalHost().getHostName();
		} catch (Exception e) {
			return "unknown";
		}
	}

	private String sha256Hex(byte[] data) {
		try {
			java.security.MessageDigest md = java.security.MessageDigest.getInstance("SHA-256");
			byte[] digest = md.digest(data);

			StringBuilder sb = new StringBuilder(digest.length * 2);
			for (byte b : digest) {
				sb.append(String.format("%02x", b));
			}
			return sb.toString();
		} catch (Exception e) {
			throw new RuntimeException("Could not calculate SHA-256", e);
		}
	}

	
	
	private void assertExcelLooksValid(byte[] data, String name, String password) {
	    try {
	        if (data == null || data.length == 0) {
	            throw new AdempiereException("File is empty: " + name);
	        }

	        // Case 1: normal XLSX/XLSM ZIP package
	        if (looksLikeZip(data)) {
	            assertOpenXmlZipValid(data, name);
	            return;
	        }

	        // Case 2: encrypted Office OpenXML file (password protected .xlsx/.xlsm)
	        if (looksLikeOle2(data)) {
	            assertEncryptedOfficeFileValid(data, name, password);
	            return;
	        }

	        throw new AdempiereException("Unknown Excel file structure for " + name);

	    } catch (AdempiereException ex) {
	        throw ex;
	    } catch (Exception e) {
	        throw new AdempiereException("Excel validation failed for " + name + ": " + e.getMessage(), e);
	    }
	}
	
	private boolean looksLikeZip(byte[] data) {
	    return data != null
	        && data.length >= 4
	        && data[0] == 0x50
	        && data[1] == 0x4B
	        && data[2] == 0x03
	        && data[3] == 0x04;
	}

	private boolean looksLikeOle2(byte[] data) {
	    return data != null
	        && data.length >= 8
	        && (data[0] & 0xFF) == 0xD0
	        && (data[1] & 0xFF) == 0xCF
	        && (data[2] & 0xFF) == 0x11
	        && (data[3] & 0xFF) == 0xE0
	        && (data[4] & 0xFF) == 0xA1
	        && (data[5] & 0xFF) == 0xB1
	        && (data[6] & 0xFF) == 0x1A
	        && (data[7] & 0xFF) == 0xE1;
	}
	
	private void assertOpenXmlZipValid(byte[] data, String name) {
	    boolean foundContentTypes = false;

	    try (ZipInputStream zis = new ZipInputStream(new ByteArrayInputStream(data))) {
	        ZipEntry entry;
	        int entryCount = 0;

	        while ((entry = zis.getNextEntry()) != null) {
	            entryCount++;
	            if ("[Content_Types].xml".equals(entry.getName())) {
	                foundContentTypes = true;
	            }
	        }

	        if (entryCount == 0) {
	            throw new AdempiereException("ZIP has no entries: " + name);
	        }

	        if (!foundContentTypes) {
	            throw new AdempiereException("Not a valid Excel workbook ZIP: missing [Content_Types].xml in " + name);
	        }
	    } catch (Exception e) {
	        throw new AdempiereException("ZIP validation failed for " + name + ": " + e.getMessage(), e);
	    }
	}
	
	
	private void assertEncryptedOfficeFileValid(byte[] data, String name, String password) {
	    try (POIFSFileSystem fs = new POIFSFileSystem(new ByteArrayInputStream(data))) {

	        DirectoryNode root = fs.getRoot();

	        if (!root.hasEntry("EncryptionInfo")) {
	            throw new AdempiereException("Encrypted Office file missing EncryptionInfo: " + name);
	        }

	        if (!root.hasEntry("EncryptedPackage")) {
	            throw new AdempiereException("Encrypted Office file missing EncryptedPackage: " + name);
	        }

	        EncryptionInfo info = new EncryptionInfo(fs);
	        Decryptor decryptor = Decryptor.getInstance(info);

	        if (!decryptor.verifyPassword(password)) {
	            throw new AdempiereException("Excel password is invalid for " + name);
	        }

	        // Optional deeper validation: ensure decrypted package is really a valid OpenXML ZIP
	        try (InputStream decrypted = decryptor.getDataStream(fs)) {
	            byte[] decryptedBytes = readAllBytes(decrypted);
	            assertOpenXmlZipValid(decryptedBytes, name + " (decrypted)");
	        }

	    } catch (OfficeXmlFileException e) {
	        throw new AdempiereException("File is not an encrypted Office container: " + name, e);
	    } catch (EncryptedDocumentException e) {
	        throw new AdempiereException("Could not decrypt Office file " + name + ": " + e.getMessage(), e);
	    } catch (Exception e) {
	        throw new AdempiereException("Encrypted Excel validation failed for " + name + ": " + e.getMessage(), e);
	    }
	}

	private void logFirstDifference(byte[] a, byte[] b, String labelA, String labelB) {
		if (a == null || b == null) {
			log.warning("Cannot compare bytes: one array is null");
			return;
		}

		int min = Math.min(a.length, b.length);
		for (int i = 0; i < min; i++) {
			if (a[i] != b[i]) {
				log.warning("First byte difference between " + labelA + " and " + labelB
						+ " at offset " + i
						+ " | " + labelA + "=" + (a[i] & 0xff)
						+ " | " + labelB + "=" + (b[i] & 0xff));
				return;
			}
		}

		if (a.length != b.length) {
			log.warning("No byte difference in first " + min + " bytes, but lengths differ. "
					+ labelA + "=" + a.length + ", " + labelB + "=" + b.length);
		} else {
			log.info("No byte differences found between " + labelA + " and " + labelB);
		}
	}

	/**
	 * Rebuilds the sub levy organisation links that drive the parent's consolidated submission
	 * and consolidated report. Only children whose linkage is flagged ZZ_Parent_Uploads = 'Y'
	 * are uploaded/submitted by the parent; unflagged children submit on their own and are
	 * therefore excluded here.
	 */
	public static void rebuildSubLevyOrgLinks(int parentSubmittedId, String trxName) {
		// delete existing rows for this parent submission
		final String deleteSql =
				"DELETE FROM adempiere.zz_wsp_atr_sub_levy_orgs "
						+ "WHERE zz_wsp_atr_submitted_id = ?";

		DB.executeUpdateEx(deleteSql, new Object[] { parentSubmittedId }, trxName);

		// find child organisations only (do NOT include parent org)
		final String sql =
				"WITH parent AS ( "
						+ "   SELECT s.zz_wsp_atr_submitted_id AS parent_submitted_id, "
						+ "          so.c_bpartner_id AS parent_bp "
						+ "   FROM adempiere.zz_wsp_atr_submitted s "
						+ "   JOIN adempiere.zzsdforganisation so "
						+ "     ON so.zzsdforganisation_id = s.zzsdforganisation_id "
						+ "   WHERE s.zz_wsp_atr_submitted_id = ? "
						+ "), "
						+ "children_bp AS ( "
						+ "   SELECT l.c_bpartner_id AS child_bp "
						+ "   FROM adempiere.zzorganisationlinkage l "
						+ "   JOIN parent p "
						+ "     ON l.bpartner_parent_id = p.parent_bp "
						+ "   WHERE l.isactive = 'Y' "
						// Stored 'N' = "Separate WSP-ATR? = Yes": the child uploads and submits
						// its own return, which is exactly what the parent consolidates. A stored
						// 'Y' child has no return of its own - its figures are already inside the
						// parent's upload - so it is not part of the consolidation set.
						// Nullable Yes/No list column, so NULL is read as 'N'.
						+ "     AND COALESCE(l.zz_parent_uploads, 'N') = 'N' "
						+ "), "
						+ "children_orgs AS ( "
						+ "   SELECT DISTINCT so.zzsdforganisation_id "
						+ "   FROM adempiere.zzsdforganisation so "
						+ "   JOIN children_bp cb "
						+ "     ON cb.child_bp = so.c_bpartner_id "
						+ "   WHERE so.isactive = 'Y'"
						// COALESCE: a plain <> drops orgs whose status is NULL.
						+ "   and COALESCE(so.zz_docStatus, '') <> 'UnSdfOrg' "  // Unlinked
						+ ") "
						+ "SELECT zzsdforganisation_id "
						+ "FROM children_orgs "
						+ "ORDER BY zzsdforganisation_id";

		PreparedStatement pstmt = null;
		ResultSet rs = null;

		try {
			pstmt = DB.prepareStatement(sql, trxName);
			pstmt.setInt(1, parentSubmittedId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				int childOrgId = rs.getInt(1);

				X_ZZ_WSP_ATR_Sub_Levy_Orgs rec =
						new X_ZZ_WSP_ATR_Sub_Levy_Orgs(Env.getCtx(), 0, trxName);

				rec.setZZ_WSP_ATR_Submitted_ID(parentSubmittedId);
				rec.setZZSdfOrganisation_ID(childOrgId);
				rec.saveEx();
			}
		} catch (Exception e) {
			throw new AdempiereException("Failed to rebuild sub levy organisations for submitted ID " + parentSubmittedId, e);
		} finally {
			DB.close(rs, pstmt);
			rs = null;
			pstmt = null;
		}
	}
	
	
	




}
