package za.ntier.process;

import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.List;
import java.util.logging.Level;

import org.adempiere.base.annotation.Parameter;
import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.adempiere.util.ProcessUtil;
import org.apache.commons.lang3.StringUtils;
import org.compiere.model.MPInstance;
import org.compiere.model.MProcess;
import org.compiere.model.MTable;
import org.compiere.process.ProcessInfo;
import org.compiere.process.ProcessInfoParameter;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.compiere.util.Trx;

import za.co.ntier.api.model.I_ZZLearner;
import za.co.ntier.wf.model.MZZWFHeader;
import za.co.ntier.wf.model.MZZWFLines;
import za.co.ntier.wf.process.AuthUtil;
import za.ntier.models.I_ZZ_WF_Audit;
import za.ntier.models.MZZLearnerDGProgramme;
import za.ntier.utils.MQAConstants;

/**
 * Info-window bulk process for Learner Registrations (ZZ_LearnerInfo_V).
 * Executes the configured ZZ_WF_RunProcess workflow step for each selected
 * registration (Approve=Y to register, Approve=N with ZZ_Reason to query).
 */
@Process(name = "za.ntier.process.LearnerRegistrationBulkApproveProcess")
public class LearnerRegistrationBulkApproveProcess extends SvrProcess
{
	private static final String	PARAM_REGISTER	= "Register";
	private static final String	PARAM_APPROVE	= "Approve";

	@Parameter(name = PARAM_REGISTER)
	private String				pRegister;

	@Parameter(name = PARAM_APPROVE)
	private String				pApprove;

	@Parameter(name = I_ZZLearner.COLUMNNAME_ZZ_Reason)
	private String				pReason			= "";

	@Override
	protected void prepare()
	{
	}

	@Override
	protected String doIt() throws Exception
	{
		boolean approve = isApproveAction();
		if (!approve && StringUtils.isBlank(pReason))
		{
			throw new AdempiereException("Please provide a Reason when placing registrations on Query.");
		}

		List<Integer> selectedIds = getSelectedIds();
		if (selectedIds.isEmpty())
		{
			return "@Error@ Please select at least one learner registration to process.";
		}

		int wfProcessId = MQAConstants.getWFRunProcessIdByValue(get_TrxName());
		int viewTableId = MTable.getTable_ID(MQAConstants.VIEW_LEARNER_INFO);

		int processed = 0;
		int skippedOrFailed = 0;

		for (int selectionId : selectedIds)
		{
			MZZLearnerDGProgramme reg = resolveRegistration(selectionId);
			if (reg == null || reg.get_ID() <= 0 || !reg.isActive())
			{
				addLog(	selectionId, null, null,
						"Registration ID " + selectionId + " not found or inactive. Skipped.");
				skippedOrFailed++;
				continue;
			}

			int targetTableId = viewTableId > 0 ? viewTableId : reg.get_Table_ID();
			int targetRecordId = viewTableId > 0 ? selectionId : reg.get_ID();

			String label = buildLearnerLabel(reg);
			String skipReason = validateWorkflowEligibility(reg);
			if (skipReason != null)
			{
				addLog(	reg.get_ID(), null, null, label + ": " + skipReason + " Skipped.",
						targetTableId, targetRecordId);
				skippedOrFailed++;
				continue;
			}

			String error = runWorkflowProcess(wfProcessId, reg, targetTableId, targetRecordId, approve);
			if (error == null)
			{
				String verb = approve ? "Registered " : "Placed on Query ";
				addLog(reg.get_ID(), null, null, verb + label, targetTableId, targetRecordId);
				processed++;
			}
			else
			{
				addLog(	reg.get_ID(), null, null, "Failed for " + label + ": " + error,
						targetTableId, targetRecordId);
				skippedOrFailed++;
			}
		}

		String actionLabel = approve ? "Bulk Registration Complete. Registered: " : "Bulk Query Complete. Queried: ";
		return actionLabel + processed + ", Skipped/Failed: " + skippedOrFailed;
	}

	private boolean isApproveAction()
	{
		String val = StringUtils.isNotBlank(pRegister) ? pRegister : pApprove;
		if (StringUtils.isBlank(val))
		{
			return true;
		}
		return !"N".equalsIgnoreCase(val.trim()) && !"false".equalsIgnoreCase(val.trim());
	}

	private String validateWorkflowEligibility(MZZLearnerDGProgramme reg)
	{
		MZZWFHeader hdr = MZZWFHeader.forTable(getCtx(), reg, get_TrxName());
		if (hdr == null || !hdr.isActive())
		{
			return "No active workflow configured for programme unit";
		}

		String curStatus = reg.getZZ_DocStatus();
		String curAction = reg.getZZ_DocAction();
		if (StringUtils.isBlank(curAction))
		{
			return "Status '" + curStatus + "' has no pending workflow action";
		}

		// Require an exact (Status, Action) step so ZZ_WF_RunProcess never falls back to
		// doRequest()
		MZZWFLines step = MZZWFLines.findByStatusAndAction(getCtx(), hdr.get_ID(), curStatus, curAction, get_TrxName());
		if (step == null)
		{
			return "Status '" + curStatus + "' / Action '" + curAction + "' does not match an active workflow step";
		}

		if (!AuthUtil.isActorAuthorized(getCtx(), get_TrxName(), step, reg, getAD_User_ID()))
		{
			return "Role is not authorized for workflow step '" + step.getName() + "'";
		}

		return null;
	}

	private String runWorkflowProcess(	int wfProcessId, MZZLearnerDGProgramme reg,
										int targetTableId, int targetRecordId, boolean approve)
	{
		MProcess proc = MProcess.get(getCtx(), wfProcessId);
		ProcessInfo pi = new ProcessInfo(proc.getName(), wfProcessId, targetTableId, targetRecordId);
		pi.setClassName(proc.getClassname());

		MPInstance instance = new MPInstance(	getCtx(), wfProcessId, targetTableId,
												targetRecordId, reg.getZZLearnerDGProgramme_UU());
		instance.saveEx();
		pi.setAD_PInstance_ID(instance.getAD_PInstance_ID());

		List<ProcessInfoParameter> params = new ArrayList<>();
		params.add(new ProcessInfoParameter(PARAM_APPROVE, approve ? "Y" : "N", "", "", ""));
		if (!approve)
		{
			params.add(new ProcessInfoParameter(I_ZZLearner.COLUMNNAME_ZZ_Reason, pReason.trim(), "", "", ""));
		}
		pi.setParameter(params.toArray(new ProcessInfoParameter[0]));
		pi.setAD_User_ID(Env.getAD_User_ID(getCtx()));
		pi.setAD_Client_ID(Env.getAD_Client_ID(getCtx()));

		Trx processTrx = null;
		try
		{
			processTrx = Trx.get(Trx.createTrxName("BulkLearnerReg"), true);
			boolean ok = ProcessUtil.startJavaProcess(	getCtx(), pi, processTrx, false,
														getProcessInfo().getProcessUI());
			if (ok && !pi.isError())
			{
				processTrx.commit();
				return null;
			}
			processTrx.rollback();
			return StringUtils.defaultIfBlank(pi.getSummary(), "Workflow execution failed");
		}
		catch (Exception e)
		{
			log.log(Level.SEVERE, "Error running workflow for ZZLearnerDGProgramme_ID=" + reg.get_ID(), e);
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

	private List<Integer> getSelectedIds() throws Exception
	{
		List<Integer> ids = new ArrayList<>();
		int pInstanceId = getAD_PInstance_ID();
		if (pInstanceId > 0)
		{
			String sql = "SELECT DISTINCT T_Selection_ID FROM ("
							+ "  SELECT T_Selection_ID FROM T_Selection_InfoWindow WHERE AD_PInstance_ID = ?"
							+ "  UNION"
							+ "  SELECT T_Selection_ID FROM T_Selection WHERE AD_PInstance_ID = ?"
							+ ") x ORDER BY T_Selection_ID";
			try (PreparedStatement pstmt = DB.prepareStatement(sql, get_TrxName()))
			{
				pstmt.setInt(1, pInstanceId);
				pstmt.setInt(2, pInstanceId);
				try (ResultSet rs = pstmt.executeQuery())
				{
					while (rs.next())
					{
						int id = rs.getInt(1);
						if (id > 0)
						{
							ids.add(id);
						}
					}
				}
			}
		}

		if (ids.isEmpty() && getRecord_ID() > 0)
		{
			ids.add(getRecord_ID());
		}
		return ids;
	}

	private MZZLearnerDGProgramme resolveRegistration(int selectionId)
	{
		if (selectionId <= 0)
		{
			return null;
		}
		MZZLearnerDGProgramme reg = new MZZLearnerDGProgramme(getCtx(), selectionId, get_TrxName());
		if (reg.get_ID() > 0)
		{
			return reg;
		}
		String sql = "SELECT "	+ I_ZZ_WF_Audit.COLUMNNAME_Record_ID
						+ " FROM " + MQAConstants.VIEW_LEARNER_INFO
						+ " WHERE " + MQAConstants.COL_LEARNER_INFO_V_ID + " = ?";
		int dgId = DB.getSQLValue(get_TrxName(), sql, selectionId);
		if (dgId > 0)
		{
			reg = new MZZLearnerDGProgramme(getCtx(), dgId, get_TrxName());
			return reg.get_ID() > 0 ? reg : null;
		}
		return null;
	}

	private String buildLearnerLabel(MZZLearnerDGProgramme reg)
	{
		String first = StringUtils.trimToEmpty(reg.getZZFirstName());
		String last = StringUtils.trimToEmpty(reg.getSurname());
		String fullName = (first + " " + last).trim();
		String ref = StringUtils.trimToEmpty(reg.getReferenceNo());
		String idNo = StringUtils.trimToEmpty(reg.getIDOrPassportNo());

		StringBuilder sb = new StringBuilder();
		sb.append(!fullName.isEmpty() ? fullName : "Registration #" + reg.get_ID());
		if (!idNo.isEmpty())
		{
			sb.append(" [").append(idNo).append("]");
		}
		if (!ref.isEmpty())
		{
			sb.append(" (").append(ref).append(")");
		}
		return sb.toString();
	}
}
