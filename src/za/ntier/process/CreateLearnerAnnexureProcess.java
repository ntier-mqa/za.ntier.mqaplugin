package za.ntier.process;

import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import org.adempiere.base.annotation.Parameter;
import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.adempiere.webui.apps.AEnv;
import org.compiere.model.PO;
import org.compiere.model.Query;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.zkoss.zk.ui.Executions;

import za.co.ntier.api.model.I_ZZLearnerTermination;
import za.co.ntier.api.model.I_ZZ_Allocation_Offer;
import za.co.ntier.api.model.I_ZZ_LearnerAnnexure;
import za.co.ntier.api.model.I_ZZ_Program_Master_Data;
import za.co.ntier.api.model.X_ZZLearnerTermination;
import za.ntier.models.MZZLearnerAnnexure;
import za.ntier.models.MZZLearnerAnnexureLine;
import za.ntier.models.MZZLearnerDGProgramme;

/**
 * Info-window process to create a new Draft Learner Annexure or append selected
 * eligible learners to an existing Draft Learner Annexure.
 */
@Process(name = "za.ntier.process.CreateLearnerAnnexureProcess")
public class CreateLearnerAnnexureProcess extends SvrProcess
{
	@Parameter(name = I_ZZ_LearnerAnnexure.COLUMNNAME_ZZ_LearnerAnnexure_ID)
	private int p_LearnerAnnexure_ID = 0;

	private int createdOrUpdatedAnnexureId = 0;

	@Override
	protected void prepare()
	{
		// Parameters bound via @Parameter annotation.
	}

	@Override
	protected String doIt() throws Exception
	{
		List<Integer> selectedIds = getSelectedRegistrationIds();
		if (selectedIds.isEmpty())
		{
			return "@Error@ Please select at least one learner to include on the Annexure.";
		}

		List<MZZLearnerDGProgramme> registrations = loadRegistrations(selectedIds);
		if (registrations.isEmpty())
		{
			return "@Error@ No valid learner registrations were found for the selection.";
		}

		int programId = resolveSingleProgrammeId(registrations);
		int orgBPartnerId = resolveSingleOrganizationId(registrations);

		I_ZZ_Program_Master_Data programme = MZZLearnerAnnexure.loadProgramme(getCtx(), programId, get_TrxName());
		if (programme == null || !programme.isActive() || !programme.isZZ_IsRequireAnnexure())
		{
			throw new AdempiereException("Selected programme does not require an Annexure.");
		}

		I_ZZ_Allocation_Offer offer = MZZLearnerAnnexure.resolveApprovedAcceptedOffer(
				getCtx(), orgBPartnerId, programId, get_TrxName());
		int maxAllocation = MZZLearnerAnnexure.resolveMaxAllocation(offer);
		if (offer == null || maxAllocation <= 0)
		{
			throw new AdempiereException(MZZLearnerAnnexure.MSG_NO_APPROVED_ACCEPTED_OFFER);
		}

		MZZLearnerAnnexure annexure = resolveOrCreateHeader(programId, orgBPartnerId, offer, maxAllocation);

		int existingNonTerminated = annexure.getNonTerminatedLineCount(0);
		int addingNonTerminated = countNonTerminatedRegistrations(registrations, programId);
		if (existingNonTerminated + addingNonTerminated > maxAllocation)
		{
			throw new AdempiereException(String.format(
					"Cannot add %d active learner(s): %d already on Annexure %s plus %d selected exceeds Max Allocation (%d).",
					addingNonTerminated, existingNonTerminated, annexure.getDocumentNo(), addingNonTerminated, maxAllocation));
		}

		for (MZZLearnerDGProgramme reg : registrations)
		{
			MZZLearnerAnnexureLine line = new MZZLearnerAnnexureLine(getCtx(), 0, get_TrxName());
			line.setAD_Org_ID(annexure.getAD_Org_ID());
			line.setZZ_LearnerAnnexure_ID(annexure.getZZ_LearnerAnnexure_ID());
			line.setZZLearnerDGProgramme_ID(reg.getZZLearnerDGProgramme_ID());
			line.saveEx();
		}

		annexure.refreshLineCount();
		createdOrUpdatedAnnexureId = annexure.getZZ_LearnerAnnexure_ID();

		String actionVerb = p_LearnerAnnexure_ID > 0 ? "Added" : "Created Annexure " + annexure.getDocumentNo() + " with";
		String summary = String.format("%s %d learner(s).", actionVerb, registrations.size());
		addLog(createdOrUpdatedAnnexureId, null, null, summary, I_ZZ_LearnerAnnexure.Table_ID, createdOrUpdatedAnnexureId);

		return String.format("%s (%s)", summary, annexure.getDocumentNo());
	}

	@Override
	protected void postProcess(boolean success)
	{
		super.postProcess(success);
		if (!success || createdOrUpdatedAnnexureId <= 0 || Executions.getCurrent() == null)
		{
			return;
		}
		final int annexureId = createdOrUpdatedAnnexureId;
		AEnv.executeAsyncDesktopTask(() -> AEnv.zoom(I_ZZ_LearnerAnnexure.Table_ID, annexureId));
	}

	private List<Integer> getSelectedRegistrationIds() throws Exception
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

	private List<MZZLearnerDGProgramme> loadRegistrations(List<Integer> selectedIds)
	{
		List<MZZLearnerDGProgramme> list = new ArrayList<>();
		for (int regId : selectedIds)
		{
			MZZLearnerDGProgramme reg = new MZZLearnerDGProgramme(getCtx(), regId, get_TrxName());
			if (reg.get_ID() <= 0 || !reg.isActive())
			{
				throw new AdempiereException("Selected learner registration (ID=" + regId + ") could not be found or is inactive.");
			}
			list.add(reg);
		}
		return list;
	}

	private int resolveSingleProgrammeId(List<MZZLearnerDGProgramme> registrations)
	{
		int programId = 0;
		for (MZZLearnerDGProgramme reg : registrations)
		{
			int currentProgramId = MZZLearnerAnnexure.resolveProgrammeId(reg);
			if (currentProgramId <= 0)
			{
				throw new AdempiereException("Selected learner registration " + reg.get_ID() + " has no Programme.");
			}
			if (programId == 0)
			{
				programId = currentProgramId;
			}
			else if (programId != currentProgramId)
			{
				throw new AdempiereException("Please select learners belonging to a single Programme per Annexure.");
			}
		}
		return programId;
	}

	private int resolveSingleOrganizationId(List<MZZLearnerDGProgramme> registrations)
	{
		int orgId = 0;
		for (MZZLearnerDGProgramme reg : registrations)
		{
			int currentOrgId = MZZLearnerAnnexure.resolveOrganizationId(reg);
			if (currentOrgId <= 0)
			{
				throw new AdempiereException("Selected learner registration " + reg.get_ID() + " has no Lead SDP, Agent, or Employer.");
			}
			if (orgId == 0)
			{
				orgId = currentOrgId;
			}
			else if (orgId != currentOrgId)
			{
				throw new AdempiereException("Please select learners belonging to a single Organization per Annexure.");
			}
		}
		return orgId;
	}

	private MZZLearnerAnnexure resolveOrCreateHeader(
			int programId, int orgBPartnerId, I_ZZ_Allocation_Offer offer, int maxAllocation)
	{
		if (p_LearnerAnnexure_ID > 0)
		{
			MZZLearnerAnnexure existing = new MZZLearnerAnnexure(getCtx(), p_LearnerAnnexure_ID, get_TrxName());
			if (existing.get_ID() <= 0 || !existing.isActive())
			{
				throw new AdempiereException("Selected Draft Annexure could not be found or is inactive.");
			}
			if (!MZZLearnerAnnexure.ZZ_DOCSTATUS_Draft.equals(existing.getZZ_DocStatus()))
			{
				throw new AdempiereException("Learners can only be added to an Annexure in Draft status.");
			}
			if (existing.getZZ_Program_Master_Data_ID() != programId || existing.getC_BPartner_ID() != orgBPartnerId)
			{
				throw new AdempiereException(
						"Selected Draft Annexure belongs to a different Programme or Organization than the selected learners.");
			}
			if (existing.getZZ_Allocation_Offer_ID() != offer.getZZ_Allocation_Offer_ID()
					|| existing.getZZAllocatedLearners() != maxAllocation)
			{
				existing.setZZ_Allocation_Offer_ID(offer.getZZ_Allocation_Offer_ID());
				existing.setZZAllocatedLearners(maxAllocation);
				existing.saveEx();
			}
			return existing;
		}

		MZZLearnerAnnexure header = new MZZLearnerAnnexure(getCtx(), 0, get_TrxName());
		int adOrgId = Env.getAD_Org_ID(getCtx());
		if (adOrgId <= 0 && offer.getAD_Org_ID() > 0)
		{
			adOrgId = offer.getAD_Org_ID();
		}
		header.setAD_Org_ID(adOrgId);
		header.setZZ_Program_Master_Data_ID(programId);
		header.setC_BPartner_ID(orgBPartnerId);
		header.setZZ_Allocation_Offer_ID(offer.getZZ_Allocation_Offer_ID());
		header.setZZAllocatedLearners(maxAllocation);
		header.setZZNoLearners(0);
		header.setZZ_DocStatus(MZZLearnerAnnexure.ZZ_DOCSTATUS_Draft);
		header.setZZ_DocAction(MZZLearnerAnnexure.ZZ_DOCACTION_Submit);
		header.saveEx();
		return header;
	}

	private int countNonTerminatedRegistrations(List<MZZLearnerDGProgramme> registrations, int programId)
	{
		String where = I_ZZLearnerTermination.COLUMNNAME_ZZ_Program_Master_Data_ID + "=? AND "
				+ I_ZZLearnerTermination.COLUMNNAME_ZZ_DocStatus + " IN (?,?)";
		List<PO> terminations = new Query(getCtx(), I_ZZLearnerTermination.Table_Name, where, get_TrxName())
				.setParameters(
						programId,
						X_ZZLearnerTermination.ZZ_DOCSTATUS_Approved,
						X_ZZLearnerTermination.ZZ_DOCSTATUS_Completed)
				.setClient_ID()
				.setOnlyActiveRecords(true)
				.list();

		Set<Integer> terminatedLearnerIds = new HashSet<>();
		for (PO term : terminations)
		{
			terminatedLearnerIds.add(term.get_ValueAsInt(I_ZZLearnerTermination.COLUMNNAME_ZZLearner_ID));
		}

		int count = 0;
		for (MZZLearnerDGProgramme reg : registrations)
		{
			if (!terminatedLearnerIds.contains(reg.getZZLearner_ID()))
			{
				count++;
			}
		}
		return count;
	}
}
