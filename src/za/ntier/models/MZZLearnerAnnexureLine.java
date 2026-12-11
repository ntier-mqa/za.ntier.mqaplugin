package za.ntier.models;

import java.sql.ResultSet;
import java.util.Properties;

import org.compiere.model.Query;
import org.compiere.util.DB;

import za.co.ntier.api.model.I_ZZ_Allocation_Offer;
import za.co.ntier.api.model.I_ZZ_LearnerAnnexure;
import za.co.ntier.api.model.I_ZZ_MELearnerRegister;
import za.co.ntier.api.model.I_ZZ_Program_Master_Data;
import za.co.ntier.api.model.X_ZZLearnerDGProgramme;
import za.co.ntier.api.model.X_ZZ_LearnerAnnexure;
import za.co.ntier.api.model.X_ZZ_LearnerAnnexureLine;

/**
 * Custom model for {@code ZZ_LearnerAnnexureLine} enforcing Draft-only editing,
 * learner eligibility (Registered, M&amp;E verification for tranche programmes),
 * uniqueness across active Annexures, and per-Annexure Max Allocation.
 */
public class MZZLearnerAnnexureLine extends X_ZZ_LearnerAnnexureLine
{
	private static final long serialVersionUID = 20261208L;

	public MZZLearnerAnnexureLine(Properties ctx, int ZZ_LearnerAnnexureLine_ID, String trxName)
	{
		super(ctx, ZZ_LearnerAnnexureLine_ID, trxName);
	}

	public MZZLearnerAnnexureLine(Properties ctx, int ZZ_LearnerAnnexureLine_ID, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerAnnexureLine_ID, trxName, virtualColumns);
	}

	public MZZLearnerAnnexureLine(Properties ctx, String ZZ_LearnerAnnexureLine_UU, String trxName)
	{
		super(ctx, ZZ_LearnerAnnexureLine_UU, trxName);
	}

	public MZZLearnerAnnexureLine(Properties ctx, String ZZ_LearnerAnnexureLine_UU, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerAnnexureLine_UU, trxName, virtualColumns);
	}

	public MZZLearnerAnnexureLine(Properties ctx, ResultSet rs, String trxName)
	{
		super(ctx, rs, trxName);
	}

	@Override
	protected boolean beforeSave(boolean newRecord)
	{
		MZZLearnerAnnexure parent = getParentAnnexure();
		if (parent == null || parent.get_ID() <= 0)
		{
			log.saveError("Error", "Learner Annexure header is required.");
			return false;
		}
		if (!X_ZZ_LearnerAnnexure.ZZ_DOCSTATUS_Draft.equals(parent.getZZ_DocStatus()))
		{
			log.saveError("Error", "Annexure lines can only be modified when the Annexure is in Draft status.");
			return false;
		}

		if (getLineNo() <= 0)
		{
			String sql = "SELECT COALESCE(MAX(" + COLUMNNAME_LineNo + "), 0) + 10 FROM " + Table_Name
					+ " WHERE " + COLUMNNAME_ZZ_LearnerAnnexure_ID + "=?";
			int nextLineNo = DB.getSQLValue(get_TrxName(), sql, getZZ_LearnerAnnexure_ID());
			setLineNo(nextLineNo > 0 ? nextLineNo : 10);
		}

		if (getZZLearnerDGProgramme_ID() <= 0)
		{
			log.saveError("Error", "Learner Registration is required.");
			return false;
		}

		MZZLearnerDGProgramme reg = new MZZLearnerDGProgramme(
				getCtx(), getZZLearnerDGProgramme_ID(), get_TrxName());
		if (reg.get_ID() <= 0 || !reg.isActive())
		{
			log.saveError("Error", "Selected learner registration was not found or is inactive.");
			return false;
		}

		setZZLearner_ID(reg.getZZLearner_ID());
		setReferenceNo(reg.getReferenceNo());

		if (isActive() && !validateEligibilityAndCapacity(parent, reg))
		{
			return false;
		}

		return super.beforeSave(newRecord);
	}

	@Override
	protected boolean beforeDelete()
	{
		MZZLearnerAnnexure parent = getParentAnnexure();
		if (parent != null && !X_ZZ_LearnerAnnexure.ZZ_DOCSTATUS_Draft.equals(parent.getZZ_DocStatus()))
		{
			log.saveError("Error", "Annexure lines can only be deleted when the Annexure is in Draft status.");
			return false;
		}
		return super.beforeDelete();
	}

	@Override
	protected boolean afterSave(boolean newRecord, boolean success)
	{
		if (success)
		{
			refreshParentLineCount();
		}
		return super.afterSave(newRecord, success);
	}

	@Override
	protected boolean afterDelete(boolean success)
	{
		if (success)
		{
			refreshParentLineCount();
		}
		return super.afterDelete(success);
	}

	private MZZLearnerAnnexure getParentAnnexure()
	{
		if (getZZ_LearnerAnnexure_ID() <= 0)
		{
			return null;
		}
		return new MZZLearnerAnnexure(getCtx(), getZZ_LearnerAnnexure_ID(), get_TrxName());
	}

	private void refreshParentLineCount()
	{
		MZZLearnerAnnexure parent = getParentAnnexure();
		if (parent != null && parent.get_ID() > 0)
		{
			parent.refreshLineCount();
		}
	}

	private boolean validateEligibilityAndCapacity(MZZLearnerAnnexure parent, MZZLearnerDGProgramme reg)
	{
		if (!X_ZZLearnerDGProgramme.ZZ_DOCSTATUS_Registered.equals(reg.getZZ_DocStatus()))
		{
			log.saveError("Error", "Only learners with Registered status can be added to an Annexure.");
			return false;
		}

		int regProgramId = MZZLearnerAnnexure.resolveProgrammeId(reg);
		if (regProgramId != parent.getZZ_Program_Master_Data_ID())
		{
			log.saveError("Error", "Selected learner does not belong to the Annexure's Programme.");
			return false;
		}

		int regOrgId = MZZLearnerAnnexure.resolveOrganizationId(reg);
		if (regOrgId != parent.getC_BPartner_ID())
		{
			log.saveError("Error", "Selected learner does not belong to the Annexure's Organization.");
			return false;
		}

		I_ZZ_Program_Master_Data programme = MZZLearnerAnnexure.loadProgramme(
				getCtx(), parent.getZZ_Program_Master_Data_ID(), get_TrxName());
		if (programme == null || !programme.isActive() || !programme.isZZ_IsRequireAnnexure())
		{
			log.saveError("Error", "Selected programme does not require an Annexure.");
			return false;
		}

		if (!programme.isZZ_IsPaidOnCompletion() && !isMEVerified(reg.getZZLearnerDGProgramme_ID()))
		{
			log.saveError("Error", "Learner must be M&E verified for this programme before being added to an Annexure.");
			return false;
		}

		String duplicateDocNo = findExistingActiveAnnexureDocNo(reg.getZZLearnerDGProgramme_ID());
		if (duplicateDocNo != null)
		{
			log.saveError("Error", "Learner is already active on Annexure " + duplicateDocNo + ".");
			return false;
		}

		int maxAllocation = parent.getZZAllocatedLearners();
		if (maxAllocation <= 0)
		{
			I_ZZ_Allocation_Offer offer = MZZLearnerAnnexure.resolveApprovedAcceptedOffer(
					getCtx(), parent.getC_BPartner_ID(), parent.getZZ_Program_Master_Data_ID(), get_TrxName());
			maxAllocation = MZZLearnerAnnexure.resolveMaxAllocation(offer);
		}
		if (maxAllocation <= 0)
		{
			log.saveError("Error", MZZLearnerAnnexure.MSG_NO_APPROVED_ACCEPTED_OFFER);
			return false;
		}

		if (!MZZLearnerAnnexure.isLearnerTerminated(
				getCtx(), reg.getZZLearner_ID(), parent.getZZ_Program_Master_Data_ID(), get_TrxName()))
		{
			int activeNonTerminated = parent.getNonTerminatedLineCount(getZZ_LearnerAnnexureLine_ID());
			if (activeNonTerminated + 1 > maxAllocation)
			{
				log.saveError("Error", String.format(
						"Cannot exceed Max Allocation (%d) for this Annexure.", maxAllocation));
				return false;
			}
		}

		return true;
	}

	private boolean isMEVerified(int learnerDgProgrammeId)
	{
		String where = I_ZZ_MELearnerRegister.COLUMNNAME_ZZLearnerDGProgramme_ID + "=? AND "
				+ I_ZZ_MELearnerRegister.COLUMNNAME_ZZ_VerifiedRegistration + "='Y'";
		return new Query(getCtx(), I_ZZ_MELearnerRegister.Table_Name, where, get_TrxName())
				.setParameters(learnerDgProgrammeId)
				.setOnlyActiveRecords(true)
				.match();
	}

	private String findExistingActiveAnnexureDocNo(int learnerDgProgrammeId)
	{
		String sql = "SELECT ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_DocumentNo
				+ " FROM " + Table_Name + " al"
				+ " JOIN " + I_ZZ_LearnerAnnexure.Table_Name + " ax ON ax."
				+ I_ZZ_LearnerAnnexure.COLUMNNAME_ZZ_LearnerAnnexure_ID + " = al." + COLUMNNAME_ZZ_LearnerAnnexure_ID
				+ " WHERE al." + COLUMNNAME_ZZLearnerDGProgramme_ID + "=?"
				+ " AND al." + COLUMNNAME_IsActive + "='Y'"
				+ " AND ax." + I_ZZ_LearnerAnnexure.COLUMNNAME_IsActive + "='Y'"
				+ " AND al." + COLUMNNAME_ZZ_LearnerAnnexureLine_ID + "<>?";

		return DB.getSQLValueString(get_TrxName(), sql, learnerDgProgrammeId, getZZ_LearnerAnnexureLine_ID());
	}
}
