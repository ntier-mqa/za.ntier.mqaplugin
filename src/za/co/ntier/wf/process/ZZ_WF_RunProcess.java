package za.co.ntier.wf.process;

import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.Set;
import java.util.stream.Collectors;

import org.adempiere.base.annotation.Parameter;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.model.I_AD_Table;
import org.compiere.model.I_R_MailText;
import org.compiere.model.MTable;
import org.compiere.model.MSysConfig;
import org.compiere.model.PO;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.apache.commons.lang3.StringUtils;

import za.co.ntier.api.model.I_ZZLearner;
import za.co.ntier.wf.model.MZZWFHeader;
import za.co.ntier.wf.model.MZZWFLines;
import za.co.ntier.wf.util.ADColumnUtil;
import za.co.ntier.wf.util.MailNoticeUtil;
import za.co.ntier.wf.util.MailNoticeUtil.NotificationFields;
import za.co.ntier.wsp_atr.models.I_ZZ_WSP_ATR_Submitted;
import za.ntier.models.I_ZZ_WF_Audit;
import za.ntier.models.I_ZZ_WF_Next_Node;
import za.ntier.models.X_ZZ_WF_Next_Node;

@org.adempiere.base.annotation.Process(name="za.co.ntier.wf.process.ZZ_WF_RunProcess")
public class ZZ_WF_RunProcess extends SvrProcess {
	@Parameter(name="Approve")
	private String pApprove; // 'Y' or 'N' or null
	@Parameter(name="Recommend")
	private String pRecommend;
	@Parameter(name="Verify")
	private String pVerify;
	@Parameter(name="Comment")
	private String pComment;
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Fin_CFO_Sign)
	private String pZZ_Missing_Senior_Finance_CFO_Signature = "N";
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Org_CEO_Sign)
	private String pZZ_Missing_Senior_Organisation_CEO_Signature = "N";
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Emp_Rep_Sign)
	private String pZZ_Missing_Employee_Representative_Signature = "N";
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_SDF_Signature)
	private String pZZ_Missing_SDF_Signature = "N";
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Union_Rep_Sign)
	private String pZZ_Missing_Union_Representative_Signature = "N";
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Person_Sign_Many_Times)
	private String pZZ_One_Person_Signed_More_Than_Once = "N";
	@Parameter(name=I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Sign_Pages_Not_Clear)
	private String pZZ_Signature_Pages_Not_Clear = "N";
	@Parameter(name=I_ZZLearner.COLUMNNAME_ZZ_Reason)
	private String pZZ_Reason = "";
	
	private PO po;
	private String trxName;
	private Properties ctx;
	private Timestamp now;
	List<Map<NotificationFields, Object>> queueNotifis = new ArrayList<>();

	@Override
	protected void prepare() {
		ctx = Env.getCtx();
		trxName = get_TrxName();
		now = new Timestamp(System.currentTimeMillis());
		MTable t = MTable.get(ctx, getTable_ID());
		if (t.isView())
		{
			String s = t.getTableName();
			if (s != null && s.length() > 2)
			{
				s = s.substring(0, s.length() - 2);
			}
			int recordID = getRecord_ID();
			
			MTable baseTable = MTable.get(ctx, s);
			if (baseTable != null && !baseTable.isView())
			{
				po = baseTable.getPO(recordID, trxName);
			}
			else
			{
				// Next depth: substring table doesn't exist (e.g. ZZ_LearnerInfo_V)
				// Fetch the view record 't' to read AD_Table_ID and Record_ID
				PO viewPO = t.getPO(recordID, trxName);
				if (viewPO != null)
				{
					int tableID = viewPO.get_ValueAsInt(I_AD_Table.COLUMNNAME_AD_Table_ID);
					int subRecordID = viewPO.get_ValueAsInt(I_ZZ_WF_Audit.COLUMNNAME_Record_ID);
					if (tableID > 0 && subRecordID > 0)
					{
						MTable targetTable = MTable.get(ctx, tableID);
						if (targetTable != null)
						{
							po = targetTable.getPO(subRecordID, trxName);
						}
					}
				}
			}
		}
		else
		{
			po = t.getPO(getRecord_ID(), trxName);
		}

		if (po == null)
		{
			throw new AdempiereException("Unable to resolve workflow document record for table: " + t.getTableName());
		}
	}

	@Override
	protected String doIt() {

		require(po, "ZZ_DocStatus");
		require(po, "ZZ_DocAction");

		String curStatus = po.get_ValueAsString("ZZ_DocStatus");
		String curAction = po.get_ValueAsString("ZZ_DocAction");

		MZZWFHeader hdr = MZZWFHeader.forTable(ctx, po, trxName);
		if (hdr == null || !hdr.isActive())
			throw new AdempiereException("No active workflow found for this table.");

		MZZWFLines currentStep = (curAction != null && !curAction.isBlank())
				? MZZWFLines.findByStatusAndAction(ctx, hdr.get_ID(), curStatus, curAction, trxName)
						: null;

		if (currentStep != null) {
			if ((pApprove == null || pApprove.isBlank()) && (pRecommend == null || pRecommend.isBlank()) && (pVerify == null || pVerify.isBlank())) {
				if (curAction != null && curAction.equals("S1")) {
					pApprove = "Y";  // no option for submit
				} else {
					throw new AdempiereException("Please indicate Approve=Y or Approve=N.");
				}
			} else {
				if (curAction != null && curAction.equals("S1")) {
					pApprove = "Y";  // no option for submit
				} 
			}
			boolean approve = "Y".equalsIgnoreCase(pApprove) || "Y".equalsIgnoreCase(pRecommend) || "Y".equalsIgnoreCase(pVerify);
			doApproveReject(hdr, currentStep, approve, pComment);
		} else {
			currentStep = doRequest(hdr, curStatus);
		}

		// Resolve CC email addresses from SysConfig keyed by "HeaderName_StepName"
		List<String> ccEmails = resolveCCEmails(hdr, currentStep);
		MailNoticeUtil.sentNotify(queueNotifis, po, get_TrxName(), ccEmails);
		return "@OK@";
	}

	private MZZWFLines doRequest(MZZWFHeader hdr, String curStatus) {
		MZZWFLines step = MZZWFLines.findFirstByAllowedFromStatus(ctx, hdr.get_ID(), curStatus, trxName);
		if (step == null)
			throw new AdempiereException("No workflow step matches current status: " + curStatus);

		String oldAction = po.get_ValueAsString("ZZ_DocAction");
		po.set_ValueOfColumn("ZZ_DocAction", step.getSetDocAction());
		po.saveEx();

		MailNoticeUtil.requestStepNotifyAll(queueNotifis,step, po, hdr, getTable_ID(),getRecord_ID(),MailNoticeUtil.setPOForMail(step.getMMailText_Approved(),po),ctx, trxName);
		AuditUtil.createAudit(ctx, trxName, po.get_Table_ID(), po.get_ID(), step.get_ID(),
				"REQUEST", curStatus, curStatus, oldAction, step.getSetDocAction(), null,Env.getAD_User_ID(ctx));
		return step;
	}

	private void doApproveReject(MZZWFHeader hdr, MZZWFLines step, boolean approve, String comment) {
		int actor = Env.getAD_User_ID(ctx);
		if (!AuthUtil.isActorAuthorized(ctx, trxName, step, po, actor))
			throw new AdempiereException("You are not authorized to approve/reject this step.");

		String curStatus = po.get_ValueAsString("ZZ_DocStatus");
		String curAction = po.get_ValueAsString("ZZ_DocAction");

		String nextStatus = approve ? step.getNextStatusOnApprove() : step.getNextStatusOnReject();
		String nextAction = approve ? step.getNextActionOnApprove() : step.getNextActionOnReject();

		// --- Option-based routing via ZZ_WF_Next_Node ---
		// Try each submitted parameter value independently so that e.g. pRecommend='R'
		// is not shadowed by a non-blank pApprove='N'.
		if (doNextNode(step, approve, curStatus, curAction, pApprove, comment))
			return;
		if (doNextNode(step, approve, curStatus, curAction, pRecommend, comment))
			return;		
		if (doNextNode(step, approve, curStatus, curAction, pVerify, comment))
			return;

		// --- Standard approval/rejection logic (no next node configured) ---
		validateChecklistPromptSetup(approve, nextStatus);
		updateSubmittedChecklistFields(approve, nextStatus);
		// reset values after a rejection and user starts first step
		resetDecisionStampsIfFirstNode(hdr, step, po);
		// Persist new state (both fields, as requested)
		po.set_ValueOfColumn("ZZ_DocStatus", nextStatus);
		po.set_ValueOfColumn("ZZ_DocAction", nextAction);
		if (approve) {
			setColumnIfConfigured(po, step.getZZ_Approved_User_COL_ID(), actor);
			setColumnIfConfigured(po, step.getZZ_Approved_TS_COL_ID(), now);
		} else {
			setColumnIfConfigured(po, step.getZZ_Rejected_User_COL_ID(), actor);
			setColumnIfConfigured(po, step.getZZ_Rejected_TS_COL_ID(), now);
			
			// Save ZZ_Reason if provided and the column exists on the current table
			if (po.get_ColumnIndex(I_ZZLearner.COLUMNNAME_ZZ_Reason) >= 0) {
				po.set_ValueOfColumn(I_ZZLearner.COLUMNNAME_ZZ_Reason, pZZ_Reason);
			}
		}
		po.saveEx();

		// --- Notifications ---
		int requesterUserId = resolveRequesterUserId(hdr, po);
		
		String respColumn = step.getResponsibleColumnName(step.getCtx(), step.get_TrxName());
		int responsibleID = (respColumn != null) ? step.get_ValueAsInt(respColumn) : -1;

		if (!approve) {
			// NEW: Always notify original requester on ANY REJECTION
			int tmplReject = step.getMMailText_Rejected_ID();
			if (requesterUserId > 0 && tmplReject > 0) {
				MailNoticeUtil.queueNotify(queueNotifis, requesterUserId, getTable_ID(), getRecord_ID(), MailNoticeUtil.setPOForMail(step.getMMailText_Rejected(),po));
			}
		} else {
			// On approve: normal “approved step” message (optional)
			if (responsibleID > 0) {
				// Optional: send per-step approval notice (keep if you like)
				MailNoticeUtil.queueNotify(queueNotifis, responsibleID, getTable_ID(), getRecord_ID(), MailNoticeUtil.setPOForMail(step.getMMailText_Approved(),po));
			}

			// NEW: If this approval ends the workflow, notify requester (final-approval template if you have one)
			if (isFinalTransition(hdr, nextStatus, nextAction)) {
				int tmplFinal = hdr.getMMailText_FinalApproved_ID(); // optional column on header
				if (tmplFinal > 0 && requesterUserId > 0) {
					MailNoticeUtil.queueNotify(queueNotifis, requesterUserId, getTable_ID(), getRecord_ID(), MailNoticeUtil.setPOForMail(hdr.getMMailText_FinalApproved(),po));
					MailNoticeUtil.requestStepNotifyAll(queueNotifis,step, po, hdr, getTable_ID(),getRecord_ID(),
							MailNoticeUtil.setPOForMail(hdr.getMMailText_FinalApproved(),po),
							ctx, trxName);
				}
			}
		}

		// Audit decision
		int currUserID = Env.getAD_User_ID(Env.getCtx());
		AuditUtil.createAudit(ctx, trxName, po.get_Table_ID(), po.get_ID(), step.get_ID(),
				approve ? "APPROVE" : "REJECT",
						curStatus, nextStatus, curAction, nextAction, comment,currUserID);

		// If there is a next action, auto-queue and notify responsible actors for that next step
		if (nextAction != null && !nextAction.isBlank()) {
			MZZWFLines nxt = MZZWFLines.findByStatusAndAction(ctx, hdr.get_ID(), nextStatus, nextAction, trxName);
			if (nxt != null) {				
				AuditUtil.createAudit(ctx, trxName, po.get_Table_ID(), po.get_ID(), nxt.get_ID(),
						"REQUEST", nextStatus, nextStatus, null, nextAction, "Auto-queued next step",currUserID);
			}
			I_R_MailText mailText = (approve) ? step.getMMailText_Approved() : step.getMMailText_Rejected();
			if (mailText != null && mailText.getR_MailText_ID() > 0) {
				MailNoticeUtil.requestStepNotifyAll(queueNotifis,step, po, hdr, getTable_ID(),getRecord_ID(),
					MailNoticeUtil.setPOForMail(mailText,po),ctx, trxName);
			}
		}

	}

	/**
	 * Resolves CC email addresses from SysConfig.
	 * The SysConfig key is built as: {@code ZZ_WF_Header.Name_ZZ_WF_Lines.Name}
	 * (e.g. {@code "My Workflow_Approval Step"}).
	 * The value is expected to be a comma-separated list of email addresses.
	 * Lookup checks client-level first, then falls back to system-level automatically
	 * via {@link MSysConfig#getValue(String, String, int)}.
	 *
	 * @param hdr  the workflow header (must not be null)
	 * @param step the current workflow step (may be null)
	 * @return a list of non-blank CC addresses, or an empty list when none configured
	 */
	private List<String> resolveCCEmails(MZZWFHeader hdr, MZZWFLines step) {
		if (hdr == null || step == null) {
			return new ArrayList<>();
		}
		String sysConfigKey = hdr.getName() + "_" + step.getName();
		int adClientId = Env.getAD_Client_ID(ctx);
		String rawValue = MSysConfig.getValue(sysConfigKey, null, adClientId);
		if (StringUtils.isBlank(rawValue)) {
			return new ArrayList<>();
		}
		return Arrays.stream(rawValue.split(","))
				.map(String::trim)
				.filter(s -> !s.isBlank())
				.collect(Collectors.toList());
	}

	private int resolveRequesterUserId(MZZWFHeader hdr, PO po) {
		MZZWFLines submitStep = hdr != null ? hdr.getFirstLine() : null;
		if (submitStep != null) {
			String approvedCol = ADColumnUtil.getColumnName(ctx, submitStep.getZZ_Approved_User_COL_ID(), trxName);
			int userId = approvedCol != null ? po.get_ValueAsInt(approvedCol) : 0;
			if (userId > 0) {
				return userId;
			}
			String rejectedCol = ADColumnUtil.getColumnName(ctx, submitStep.getZZ_Rejected_User_COL_ID(), trxName);
			userId = rejectedCol != null ? po.get_ValueAsInt(rejectedCol) : 0;
			if (userId > 0) {
				return userId;
			}
		}
		return po.getCreatedBy();
	}

	private static void require(PO po, String col) {
		if (po.get_ColumnIndex(col) < 0)
			throw new AdempiereException("Required column missing: " + col);
	}

	private static boolean isFinalTransition(MZZWFHeader hdr, String nextStatus, String nextAction) {
		// If explicit final status configured on header, prefer it
		String finalStatus = hdr.getZZ_FinalStatus();
		if (finalStatus != null && !finalStatus.trim().isEmpty()) {
			if (finalStatus.equals(nextStatus)) return true;
		}
		// Otherwise, treat no next action as final
		return nextAction == null || nextAction.trim().isEmpty();
	}
	
	private void setColumnIfConfigured(PO targetPo, int adColumnId, Object value) {
		if (adColumnId <= 0) {
			return;
		}
		String colName = ADColumnUtil.getColumnName(ctx, adColumnId, trxName);
		if (colName != null && !colName.isBlank()) {
			targetPo.set_ValueOfColumn(colName, value);
		}
	}

	private void resetDecisionStampsIfFirstNode(MZZWFHeader hdr, MZZWFLines step, PO po) {
	    if (hdr == null || step == null || po == null) return;

	    int minSeq = hdr.getMinSeqNo();
	    if (step.getSeqNo() != minSeq) return; // only clear on the very first node

	    // Load all active workflow lines for this header
	    List<MZZWFLines> lines = hdr.getLines();

	    java.util.Set<String> colsToClear = new java.util.HashSet<>();

	    for (MZZWFLines l : lines) {
	        addColName(colsToClear, l.getZZ_Approved_User_COL_ID());
	        addColName(colsToClear, l.getZZ_Approved_TS_COL_ID());
	        addColName(colsToClear, l.getZZ_Rejected_User_COL_ID());
	        addColName(colsToClear, l.getZZ_Rejected_TS_COL_ID());
	    }

	    // Clear them if they exist on the PO's table
	    for (String colName : colsToClear) {
	        if (colName != null && po.get_ColumnIndex(colName) >= 0) {
	            po.set_ValueOfColumn(colName, null);
	        }
	    }

	   
	}

	private void addColName(java.util.Set<String> set, int adColumnId) {
	    if (adColumnId <= 0) return;
	    String colName = ADColumnUtil.getColumnName(ctx, adColumnId, trxName);
	    if (colName != null && !colName.isBlank()) {
	        set.add(colName);
	    }
	}

	private void updateSubmittedChecklistFields(boolean approve, String nextStatus) {
		if (approve || !"QR".equalsIgnoreCase(nextStatus)) {
			return;
		}

		String adTableUU = DB.getSQLValueStringEx(trxName,
				"SELECT AD_Table_UU FROM AD_Table WHERE AD_Table_ID=?", po.get_Table_ID());
		if (!"419a40ec-6999-4c46-899d-422c3048c97d".equalsIgnoreCase(adTableUU)) {
			return;
		}

		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Fin_CFO_Sign, yesNo(pZZ_Missing_Senior_Finance_CFO_Signature));
		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Org_CEO_Sign, yesNo(pZZ_Missing_Senior_Organisation_CEO_Signature));
		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Emp_Rep_Sign, yesNo(pZZ_Missing_Employee_Representative_Signature));
		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_SDF_Signature, yesNo(pZZ_Missing_SDF_Signature));
		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Union_Rep_Sign, yesNo(pZZ_Missing_Union_Representative_Signature));
		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Person_Sign_Many_Times, yesNo(pZZ_One_Person_Signed_More_Than_Once));
		po.set_ValueOfColumn(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Sign_Pages_Not_Clear, yesNo(pZZ_Signature_Pages_Not_Clear));
	}

	private void validateChecklistPromptSetup(boolean approve, String nextStatus) {
		if (approve || !"QR".equalsIgnoreCase(nextStatus)
				|| !I_ZZ_WSP_ATR_Submitted.Table_Name.equalsIgnoreCase(po.get_TableName())) {
			return;
		}

		Set<String> presentParams = new HashSet<>();
		if (getParameter() != null) {
			for (org.compiere.process.ProcessInfoParameter p : getParameter()) {
				if (p != null && p.getParameterName() != null) {
					presentParams.add(p.getParameterName());
				}
			}
		}

		boolean hasChecklistPromptParams = presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Fin_CFO_Sign)
				|| presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Org_CEO_Sign)
				|| presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Emp_Rep_Sign)
				|| presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Union_Rep_Sign)
				|| presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_SDF_Signature)
				|| presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Person_Sign_Many_Times)
				|| presentParams.contains(I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Sign_Pages_Not_Clear);

		if (!hasChecklistPromptParams) {
			throw new AdempiereException(
					"Query checklist parameters are not configured on this process. "
					+ "Please add AD_Process_Para entries for "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Fin_CFO_Sign + ", "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Sen_Org_CEO_Sign + ", "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Emp_Rep_Sign + ", "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_Union_Rep_Sign + ", "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Missing_SDF_Signature + ", "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Person_Sign_Many_Times + ", and "
					+ I_ZZ_WSP_ATR_Submitted.COLUMNNAME_ZZ_Sign_Pages_Not_Clear + ".");
		}
	}

	private String yesNo(String value) {
		return "Y".equalsIgnoreCase(value) ? "Y" : "N";
	}

	/**
	 * Handles option-based routing when a matching ZZ_WF_Next_Node record exists.
	 * Derives the next status and action from the linked ZZ_WF_Lines record,
	 * persists the new state on the PO, sends the node's mail template to the
	 * responsible role, and audits the transition.
	 *
	 * @return true if a next node was found and processed (caller should return),
	 *         false if no next node matched (standard logic should proceed)
	 */
	private boolean doNextNode(MZZWFLines step, boolean approve,
			String curStatus, String curAction, String selectedValue, String comment) {
		X_ZZ_WF_Next_Node nextNode = findNextNode(step.get_ID(), selectedValue);
		if (nextNode == null || nextNode.getZZ_WF_Next_Lines_ID() <= 0)
			return false;

		// Derive status and action from the linked ZZ_WF_Lines record
		MZZWFLines nextLines = new MZZWFLines(ctx, nextNode.getZZ_WF_Next_Lines_ID(), trxName);
		String nextStatus = nextLines.getAllowedFromStatus();
		String nextAction = nextLines.getSetDocAction();

		// Persist new state
		po.set_ValueOfColumn("ZZ_DocStatus", nextStatus);
		po.set_ValueOfColumn("ZZ_DocAction", nextAction);
		
		// If rejecting, save ZZ_Reason if the column exists on this table
		if (!approve && po.get_ColumnIndex(I_ZZLearner.COLUMNNAME_ZZ_Reason) >= 0) {
			po.set_ValueOfColumn(I_ZZLearner.COLUMNNAME_ZZ_Reason, pZZ_Reason);
		}
		
		po.saveEx();

		// Notify responsible role on the next WF line using the node's mail template
		if (nextNode.getMMailText_ID() > 0) {
			org.compiere.model.MMailText nextNodeMail = MailNoticeUtil.setPOForMail(nextNode.getMMailText(), po);
			List<za.ntier.models.X_ZZ_WF_Line_Role> respRoles = new org.compiere.model.Query(ctx,
					za.ntier.models.X_ZZ_WF_Line_Role.Table_Name,
					"ZZ_WF_Lines_ID=? AND ZZ_Is_Responsible='Y'", trxName)
					.setParameters(nextLines.get_ID())
					.setOnlyActiveRecords(true)
					.list();
			for (za.ntier.models.X_ZZ_WF_Line_Role role : respRoles) {
				MailNoticeUtil.queueNotifyForRole(queueNotifis, role.getAD_Role_ID(),
						getTable_ID(), getRecord_ID(), nextNodeMail);
			}
		}

		// Audit the transition
		int currUserID = Env.getAD_User_ID(Env.getCtx());
		AuditUtil.createAudit(ctx, trxName, po.get_Table_ID(), po.get_ID(), step.get_ID(),
				approve ? "APPROVE" : "REJECT",
				curStatus, nextStatus, curAction, nextAction, comment, currUserID);
		return true;
	}

	private X_ZZ_WF_Next_Node findNextNode(int wfLinesId, String optionValue) {
		if (optionValue == null || optionValue.isBlank()) return null;
		int id = new org.compiere.model.Query(ctx, I_ZZ_WF_Next_Node.Table_Name,
				"ZZ_WF_Lines_ID=? AND ZZ_Option_Value=?", trxName)
				.setParameters(wfLinesId, optionValue)
				.setOnlyActiveRecords(true)
				.firstId();
		if (id <= 0) return null;
		return new X_ZZ_WF_Next_Node(ctx, id, trxName);
	}

}
