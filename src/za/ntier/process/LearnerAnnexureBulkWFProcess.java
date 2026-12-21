package za.ntier.process;

import java.util.List;
import java.util.logging.Level;

import org.adempiere.base.annotation.Parameter;
import org.adempiere.base.annotation.Process;
import org.adempiere.util.ProcessUtil;
import org.apache.commons.lang3.StringUtils;
import org.compiere.model.MPInstance;
import org.compiere.model.MProcess;
import org.compiere.process.ProcessInfo;
import org.compiere.process.ProcessInfoParameter;
import org.compiere.process.SvrProcess;
import org.compiere.util.Env;
import org.compiere.util.Trx;

import za.co.ntier.api.model.I_ZZ_LearnerAnnexure;
import za.co.ntier.wf.model.MZZWFHeader;
import za.co.ntier.wf.model.MZZWFLines;
import za.co.ntier.wf.process.AuthUtil;
import za.ntier.models.MZZLearnerAnnexure;
import za.ntier.utils.MQAConstants;

/**
 * Info-window bulk workflow process for {@code ZZ_LearnerAnnexure}.
 * Executes the configured {@code ZZ_WF_RunProcess} step for each selected Annexure
 * (supporting BUC 9G Recommend / Approve / Return to Draft transitions).
 */
@Process(name = "za.ntier.process.LearnerAnnexureBulkWFProcess")
public class LearnerAnnexureBulkWFProcess extends SvrProcess
{
	private static final String PARAM_APPROVE = "Approve";

	@Parameter(name = PARAM_APPROVE)
	private String pApprove;

	@Override
	protected void prepare()
	{
		// Parameters bound via @Parameter annotation.
	}

	@Override
	protected String doIt() throws Exception
	{
		boolean approve = isApproveAction();
		List<Integer> selectedIds = MZZLearnerAnnexure.resolveSelectedIds(
				getAD_PInstance_ID(), getRecord_ID(), get_TrxName());
		if (selectedIds.isEmpty())
		{
			return "@Error@ Please select at least one Learner Annexure to process.";
		}

		int wfProcessId = MQAConstants.getWFRunProcessIdByValue(get_TrxName());
		int processed = 0;
		int skippedOrFailed = 0;

		for (int annexureId : selectedIds)
		{
			MZZLearnerAnnexure annexure = new MZZLearnerAnnexure(getCtx(), annexureId, get_TrxName());
			if (annexure.get_ID() <= 0 || !annexure.isActive())
			{
				addLog(annexureId, null, null, "Annexure ID " + annexureId + " not found or inactive. Skipped.");
				skippedOrFailed++;
				continue;
			}

			String label = annexure.getDocumentNo() != null
					? annexure.getDocumentNo()
					: String.valueOf(annexure.get_ID());

			String eligibilityError = validateWorkflowEligibility(annexure);
			if (eligibilityError != null)
			{
				addLog(annexureId, null, null, label + ": " + eligibilityError + " Skipped.",
						I_ZZ_LearnerAnnexure.Table_ID, annexureId);
				skippedOrFailed++;
				continue;
			}

			String error = runWorkflowStep(wfProcessId, annexure, approve);
			if (error == null)
			{
				String verb = approve ? "Processed " : "Returned/Rejected ";
				addLog(annexureId, null, null, verb + label, I_ZZ_LearnerAnnexure.Table_ID, annexureId);
				processed++;
			}
			else
			{
				addLog(annexureId, null, null, "Failed for " + label + ": " + error,
						I_ZZ_LearnerAnnexure.Table_ID, annexureId);
				skippedOrFailed++;
			}
		}

		return String.format("Bulk Annexure Workflow Complete. Processed: %d, Skipped/Failed: %d",
				processed, skippedOrFailed);
	}

	private boolean isApproveAction()
	{
		if (StringUtils.isBlank(pApprove))
		{
			return true;
		}
		return !"N".equalsIgnoreCase(pApprove.trim()) && !"false".equalsIgnoreCase(pApprove.trim());
	}

	private String validateWorkflowEligibility(MZZLearnerAnnexure annexure)
	{
		MZZWFHeader hdr = MZZWFHeader.forTable(getCtx(), annexure, get_TrxName());
		if (hdr == null || !hdr.isActive())
		{
			return "No active workflow configured for Learner Annexure.";
		}

		String curStatus = annexure.getZZ_DocStatus();
		String curAction = annexure.getZZ_DocAction();
		if (StringUtils.isBlank(curAction))
		{
			return "Status '" + curStatus + "' has no pending workflow action.";
		}

		MZZWFLines step = MZZWFLines.findByStatusAndAction(
				getCtx(), hdr.get_ID(), curStatus, curAction, get_TrxName());
		if (step == null)
		{
			return "Status '" + curStatus + "' / Action '" + curAction + "' does not match an active workflow step.";
		}

		if (!AuthUtil.isActorAuthorized(getCtx(), get_TrxName(), step, annexure, getAD_User_ID()))
		{
			return "Role is not authorized for workflow step '" + step.getName() + "'.";
		}

		return null;
	}

	private String runWorkflowStep(int wfProcessId, MZZLearnerAnnexure annexure, boolean approve)
	{
		MProcess proc = MProcess.get(getCtx(), wfProcessId);
		ProcessInfo pi = new ProcessInfo(
				proc.getName(), wfProcessId, I_ZZ_LearnerAnnexure.Table_ID, annexure.get_ID());
		pi.setClassName(proc.getClassname());

		MPInstance instance = new MPInstance(
				getCtx(), wfProcessId, I_ZZ_LearnerAnnexure.Table_ID,
				annexure.get_ID(), annexure.getZZ_LearnerAnnexure_UU());
		instance.saveEx();
		pi.setAD_PInstance_ID(instance.getAD_PInstance_ID());

		ProcessInfoParameter approveParam = new ProcessInfoParameter(
				PARAM_APPROVE, approve ? "Y" : "N", "", "", "");
		pi.setParameter(new ProcessInfoParameter[] { approveParam });
		pi.setAD_User_ID(Env.getAD_User_ID(getCtx()));
		pi.setAD_Client_ID(Env.getAD_Client_ID(getCtx()));

		Trx processTrx = null;
		try
		{
			processTrx = Trx.get(Trx.createTrxName("BulkAnnexureWF"), true);
			boolean ok = ProcessUtil.startJavaProcess(
					getCtx(), pi, processTrx, false, getProcessInfo().getProcessUI());
			if (ok && !pi.isError())
			{
				processTrx.commit();
				return null;
			}
			processTrx.rollback();
			return StringUtils.defaultIfBlank(pi.getSummary(), "Workflow execution failed.");
		}
		catch (Exception e)
		{
			log.log(Level.SEVERE, "Error running workflow for ZZ_LearnerAnnexure_ID=" + annexure.get_ID(), e);
			if (processTrx != null)
			{
				processTrx.rollback();
			}
			return e.getMessage();
		}
		finally
		{
			if (processTrx != null)
			{
				processTrx.close();
			}
		}
	}
}
