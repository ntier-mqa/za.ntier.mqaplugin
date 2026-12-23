package za.ntier.process;

import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;

import org.adempiere.base.annotation.Parameter;
import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.adempiere.webui.apps.AEnv;
import org.compiere.model.Query;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.zkoss.zk.ui.Executions;

import za.co.ntier.api.model.I_ZZ_LearnerAnnexure;
import za.co.ntier.api.model.I_ZZ_LearnerAnnexureLine;
import za.co.ntier.api.model.I_ZZ_LearnerClaim;
import za.co.ntier.api.model.I_ZZ_LearnerClaimLine;
import za.co.ntier.api.model.I_ZZ_Program_Master_Data;
import za.co.ntier.api.model.I_ZZ_TrancheLine;
import za.co.ntier.api.model.I_ZZ_Tranches;
import za.co.ntier.api.model.X_ZZ_LearnerAnnexure;
import za.co.ntier.api.model.X_ZZ_LearnerClaim;
import za.ntier.models.MZZLearnerAnnexure;
import za.ntier.models.MZZLearnerAnnexureLine;
import za.ntier.models.MZZLearnerClaim;
import za.ntier.models.MZZLearnerClaimLine;
import za.ntier.models.MZZLearnerDGProgramme;
import za.ntier.models.MZZTrancheLine;

/**
 * Info-window process to create a Draft Learner Claim (or append to an existing
 * Draft Claim) for selected eligible learner registrations.
 * Supports both Annexure-required programmes and Paid-on-Completion programmes.
 */
@Process(name = "za.ntier.process.CreateLearnerClaimProcess")
public class CreateLearnerClaimProcess extends SvrProcess
{
	@Parameter(name = I_ZZ_LearnerClaim.COLUMNNAME_ZZ_LearnerClaim_ID)
	private int p_LearnerClaim_ID = 0;

	@Parameter(name = I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_Tranche)
	private int p_Tranche = 0;

	@Parameter(name = I_ZZ_LearnerClaimLine.COLUMNNAME_DueDate)
	private Timestamp p_AsOfDate = null;

	private int createdOrUpdatedClaimId = 0;

	@Override
	protected void prepare()
	{
		// Parameters bound via @Parameter annotation.
	}

	@Override
	protected String doIt() throws Exception
	{
		List<Integer> selectedIds = MZZLearnerAnnexure.resolveSelectedIds(
				getAD_PInstance_ID(), getRecord_ID(), get_TrxName());
		if (selectedIds.isEmpty())
		{
			return "@Error@ Please select at least one learner to include on the Claim.";
		}

		List<MZZLearnerDGProgramme> registrations = loadRegistrations(selectedIds);
		int programId = resolveSingleProgrammeId(registrations);
		int orgBPartnerId = resolveSingleOrganizationId(registrations);

		I_ZZ_Program_Master_Data programme = MZZLearnerAnnexure.loadProgramme(
				getCtx(), programId, get_TrxName());
		if (programme == null || !programme.isActive())
		{
			throw new AdempiereException("Selected programme could not be found or is inactive.");
		}

		I_ZZ_Tranches trancheHeader = loadProgrammeTranches(programId);
		if (trancheHeader == null)
		{
			throw new AdempiereException("No active Tranche schedule is configured for the selected Programme.");
		}

		Timestamp asOfDate = p_AsOfDate != null ? p_AsOfDate : new Timestamp(System.currentTimeMillis());
		MZZLearnerClaim claim = resolveOrCreateHeader(programme, orgBPartnerId, asOfDate);

		int linesCreated = 0;
		for (MZZLearnerDGProgramme reg : registrations)
		{
			MZZLearnerAnnexureLine annexLine = findApprovedAnnexureLine(
					reg.getZZLearnerDGProgramme_ID(), programId, orgBPartnerId);
			if (programme.isZZ_IsRequireAnnexure() && annexLine == null)
			{
				throw new AdempiereException(String.format(
						"Learner %s does not belong to an Approved Annexure.",
						reg.getReferenceNo() != null ? reg.getReferenceNo() : String.valueOf(reg.get_ID())));
			}

			I_ZZ_TrancheLine trancheLine = resolveNextDueTrancheLine(trancheHeader, reg, asOfDate);
			if (trancheLine == null)
			{
				throw new AdempiereException(String.format(
						"No due unpaid tranche found for learner registration %s.",
						reg.getReferenceNo() != null ? reg.getReferenceNo() : String.valueOf(reg.get_ID())));
			}

			Timestamp dueDate = computeDueDate(reg.getZZCommencementDate(), trancheLine.getZZ_MonthOffset());

			MZZLearnerClaimLine line = new MZZLearnerClaimLine(getCtx(), 0, get_TrxName());
			line.setAD_Org_ID(claim.getAD_Org_ID());
			line.setZZ_LearnerClaim_ID(claim.getZZ_LearnerClaim_ID());
			if (annexLine != null)
			{
				line.setZZ_LearnerAnnexureLine_ID(annexLine.getZZ_LearnerAnnexureLine_ID());
			}
			line.setZZLearnerDGProgramme_ID(reg.getZZLearnerDGProgramme_ID());
			line.setZZLearner_ID(reg.getZZLearner_ID());
			line.setReferenceNo(reg.getReferenceNo());
			line.setZZ_TrancheLine_ID(trancheLine.getZZ_TrancheLine_ID());
			line.setZZ_Tranche(trancheLine.getZZ_Tranche());
			line.setDueDate(dueDate);
			line.setAmount(trancheLine.getZZ_TrancheAmount());
			line.saveEx();
			linesCreated++;
		}

		claim.refreshTotals();
		createdOrUpdatedClaimId = claim.getZZ_LearnerClaim_ID();

		String actionVerb = p_LearnerClaim_ID > 0 ? "Added" : "Created Claim " + claim.getDocumentNo() + " with";
		String summary = String.format("%s %d learner tranche line(s).", actionVerb, linesCreated);
		addLog(createdOrUpdatedClaimId, null, null, summary, I_ZZ_LearnerClaim.Table_ID, createdOrUpdatedClaimId);

		return String.format("%s (%s)", summary, claim.getDocumentNo());
	}

	@Override
	protected void postProcess(boolean success)
	{
		super.postProcess(success);
		if (!success || createdOrUpdatedClaimId <= 0 || Executions.getCurrent() == null)
		{
			return;
		}
		final int claimId = createdOrUpdatedClaimId;
		AEnv.executeAsyncDesktopTask(() -> AEnv.zoom(I_ZZ_LearnerClaim.Table_ID, claimId));
	}

	private List<MZZLearnerDGProgramme> loadRegistrations(List<Integer> ids)
	{
		List<MZZLearnerDGProgramme> list = new ArrayList<>();
		for (int id : ids)
		{
			MZZLearnerDGProgramme reg = new MZZLearnerDGProgramme(getCtx(), id, get_TrxName());
			if (reg.get_ID() > 0 && reg.isActive())
			{
				list.add(reg);
				continue;
			}
			// Fallback in case Info Window key column is ZZ_LearnerAnnexureLine_ID.
			MZZLearnerAnnexureLine annexLine = new MZZLearnerAnnexureLine(getCtx(), id, get_TrxName());
			if (annexLine.get_ID() > 0 && annexLine.isActive())
			{
				MZZLearnerDGProgramme linkedReg = new MZZLearnerDGProgramme(
						getCtx(), annexLine.getZZLearnerDGProgramme_ID(), get_TrxName());
				if (linkedReg.get_ID() > 0 && linkedReg.isActive())
				{
					list.add(linkedReg);
					continue;
				}
			}
			throw new AdempiereException("Selected learner registration (ID=" + id + ") could not be found or is inactive.");
		}
		return list;
	}

	private int resolveSingleProgrammeId(List<MZZLearnerDGProgramme> registrations)
	{
		int programId = 0;
		for (MZZLearnerDGProgramme reg : registrations)
		{
			int current = MZZLearnerAnnexure.resolveProgrammeId(reg);
			if (current <= 0)
			{
				throw new AdempiereException("Selected learner registration " + reg.get_ID() + " has no Programme.");
			}
			if (programId == 0)
			{
				programId = current;
			}
			else if (programId != current)
			{
				throw new AdempiereException("Please select learners belonging to a single Programme per Claim.");
			}
		}
		return programId;
	}

	private int resolveSingleOrganizationId(List<MZZLearnerDGProgramme> registrations)
	{
		int orgId = 0;
		for (MZZLearnerDGProgramme reg : registrations)
		{
			int current = MZZLearnerAnnexure.resolveOrganizationId(reg);
			if (current <= 0)
			{
				throw new AdempiereException("Selected learner registration " + reg.get_ID() + " has no Lead SDP, Agent, or Employer.");
			}
			if (orgId == 0)
			{
				orgId = current;
			}
			else if (orgId != current)
			{
				throw new AdempiereException("Please select learners belonging to a single Organization per Claim.");
			}
		}
		return orgId;
	}

	private MZZLearnerAnnexureLine findApprovedAnnexureLine(
			int learnerDgProgrammeId, int programId, int orgBPartnerId)
	{
		String where = I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZLearnerDGProgramme_ID + "=?"
				+ " AND EXISTS (SELECT 1 FROM " + I_ZZ_LearnerAnnexure.Table_Name + " ax"
				+ " WHERE ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_ZZ_LearnerAnnexure_ID
				+ " = " + I_ZZ_LearnerAnnexureLine.Table_Name + "." + I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexure_ID
				+ " AND ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_IsActive + "='Y'"
				+ " AND ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_ZZ_Program_Master_Data_ID + "=?"
				+ " AND ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_C_BPartner_ID + "=?"
				+ " AND ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_ZZ_DocStatus + "=?)";

		return new Query(getCtx(), I_ZZ_LearnerAnnexureLine.Table_Name, where, get_TrxName())
				.setParameters(learnerDgProgrammeId, programId, orgBPartnerId, X_ZZ_LearnerAnnexure.ZZ_DOCSTATUS_Approved)
				.setOnlyActiveRecords(true)
				.setOrderBy(I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexureLine_ID + " DESC")
				.first();
	}

	private I_ZZ_Tranches loadProgrammeTranches(int programId)
	{
		return new Query(
				getCtx(),
				I_ZZ_Tranches.Table_Name,
				I_ZZ_Tranches.COLUMNNAME_ZZ_Program_Master_Data_ID + "=?",
				get_TrxName())
				.setParameters(programId)
				.setClient_ID()
				.setOnlyActiveRecords(true)
				.setOrderBy(I_ZZ_Tranches.COLUMNNAME_ZZ_Tranches_ID + " DESC")
				.first();
	}

	private I_ZZ_TrancheLine resolveNextDueTrancheLine(
			I_ZZ_Tranches trancheHeader,
			MZZLearnerDGProgramme reg,
			Timestamp asOfDate)
	{
		List<MZZTrancheLine> lines = new Query(
				getCtx(),
				I_ZZ_TrancheLine.Table_Name,
				I_ZZ_TrancheLine.COLUMNNAME_ZZ_Tranches_ID + "=?",
				get_TrxName())
				.setParameters(trancheHeader.getZZ_Tranches_ID())
				.setOnlyActiveRecords(true)
				.setOrderBy(I_ZZ_TrancheLine.COLUMNNAME_ZZ_Tranche)
				.list();

		for (MZZTrancheLine tl : lines)
		{
			if (p_Tranche > 0 && tl.getZZ_Tranche() != p_Tranche)
			{
				continue;
			}
			if (isTrancheAlreadyClaimed(reg.getZZLearnerDGProgramme_ID(), tl.getZZ_Tranche()))
			{
				continue;
			}
			Timestamp dueDate = computeDueDate(reg.getZZCommencementDate(), tl.getZZ_MonthOffset());
			if (dueDate != null && !dueDate.after(asOfDate))
			{
				return tl;
			}
		}
		return null;
	}

	private boolean isTrancheAlreadyClaimed(int learnerDgProgrammeId, int trancheNo)
	{
		String sql = "SELECT COUNT(*) FROM " + I_ZZ_LearnerClaimLine.Table_Name + " cl"
				+ " JOIN " + I_ZZ_LearnerClaim.Table_Name + " ch ON ch."
				+ I_ZZ_LearnerClaim.COLUMNNAME_ZZ_LearnerClaim_ID + " = cl." + I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_LearnerClaim_ID
				+ " WHERE cl." + I_ZZ_LearnerClaimLine.COLUMNNAME_ZZLearnerDGProgramme_ID + "=?"
				+ " AND cl." + I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_Tranche + "=?"
				+ " AND cl." + I_ZZ_LearnerClaimLine.COLUMNNAME_IsActive + "='Y'"
				+ " AND ch." + I_ZZ_LearnerClaim.COLUMNNAME_IsActive + "='Y'"
				+ " AND ch." + I_ZZ_LearnerClaim.COLUMNNAME_ZZ_DocStatus + " IN (?,?,?,?,?,?)";
		int count = DB.getSQLValue(
				get_TrxName(),
				sql,
				learnerDgProgrammeId,
				trancheNo,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Created,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_InProgress,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Submitted,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Uploaded,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Approved);
		return count > 0;
	}

	private Timestamp computeDueDate(Timestamp commencementDate, int monthOffset)
	{
		if (commencementDate == null)
		{
			return null;
		}
		Calendar cal = Calendar.getInstance();
		cal.setTimeInMillis(commencementDate.getTime());
		cal.add(Calendar.MONTH, monthOffset);
		return new Timestamp(cal.getTimeInMillis());
	}

	private MZZLearnerClaim resolveOrCreateHeader(
			I_ZZ_Program_Master_Data programme, int orgBPartnerId, Timestamp claimDate)
	{
		int programId = programme.getZZ_Program_Master_Data_ID();
		if (p_LearnerClaim_ID > 0)
		{
			MZZLearnerClaim existing = new MZZLearnerClaim(getCtx(), p_LearnerClaim_ID, get_TrxName());
			if (existing.get_ID() <= 0 || !existing.isActive())
			{
				throw new AdempiereException("Selected Claim could not be found or is inactive.");
			}
			if (!X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft.equals(existing.getZZ_DocStatus())
					&& !X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Created.equals(existing.getZZ_DocStatus()))
			{
				throw new AdempiereException("Learners can only be added to a Claim in Draft status.");
			}
			if (existing.getZZ_Program_Master_Data_ID() != programId || existing.getC_BPartner_ID() != orgBPartnerId)
			{
				throw new AdempiereException(
						"Selected Claim belongs to a different Programme or Organization than the selected learners.");
			}
			return existing;
		}

		MZZLearnerClaim header = new MZZLearnerClaim(getCtx(), 0, get_TrxName());
		int adOrgId = programme.getAD_Org_ID() > 0
				? programme.getAD_Org_ID()
				: Env.getAD_Org_ID(getCtx());
		header.setAD_Org_ID(adOrgId);
		header.setZZ_Program_Master_Data_ID(programId);
		header.setC_BPartner_ID(orgBPartnerId);
		header.setDateTrx(claimDate);
		header.setZZNoLearners(0);
		header.setTotalAmt(Env.ZERO);
		header.setZZ_DocStatus(X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft);
		header.setZZ_DocAction(X_ZZ_LearnerClaim.ZZ_DOCACTION_ApproveDoNotApprove);
		header.saveEx();
		return header;
	}
}
