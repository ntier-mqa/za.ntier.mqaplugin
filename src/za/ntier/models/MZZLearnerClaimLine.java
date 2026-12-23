package za.ntier.models;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.util.Properties;

import org.compiere.util.DB;
import org.compiere.util.Env;

import za.co.ntier.api.model.I_ZZ_LearnerClaim;
import za.co.ntier.api.model.I_ZZ_TrancheLine;
import za.co.ntier.api.model.X_ZZ_LearnerClaim;
import za.co.ntier.api.model.X_ZZ_LearnerClaimLine;

/**
 * Custom model for {@code ZZ_LearnerClaimLine} enforcing editable-status guards,
 * tranche metadata population, duplicate-claim prevention, and header total sync.
 */
public class MZZLearnerClaimLine extends X_ZZ_LearnerClaimLine
{
	private static final long serialVersionUID = 20261222L;

	public MZZLearnerClaimLine(Properties ctx, int ZZ_LearnerClaimLine_ID, String trxName)
	{
		super(ctx, ZZ_LearnerClaimLine_ID, trxName);
	}

	public MZZLearnerClaimLine(Properties ctx, int ZZ_LearnerClaimLine_ID, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerClaimLine_ID, trxName, virtualColumns);
	}

	public MZZLearnerClaimLine(Properties ctx, String ZZ_LearnerClaimLine_UU, String trxName)
	{
		super(ctx, ZZ_LearnerClaimLine_UU, trxName);
	}

	public MZZLearnerClaimLine(Properties ctx, String ZZ_LearnerClaimLine_UU, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerClaimLine_UU, trxName, virtualColumns);
	}

	public MZZLearnerClaimLine(Properties ctx, ResultSet rs, String trxName)
	{
		super(ctx, rs, trxName);
	}

	@Override
	protected boolean beforeSave(boolean newRecord)
	{
		MZZLearnerClaim parent = getParentClaim();
		if (parent == null || parent.get_ID() <= 0)
		{
			log.saveError("Error", "Learner Claim header is required.");
			return false;
		}
		if (!isEditableStatus(parent.getZZ_DocStatus()))
		{
			log.saveError("Error", "Claim lines can only be modified when the Claim is in Created or Draft status.");
			return false;
		}

		if (getLineNo() <= 0)
		{
			String sql = "SELECT COALESCE(MAX(" + COLUMNNAME_LineNo + "), 0) + 10 FROM " + Table_Name
					+ " WHERE " + COLUMNNAME_ZZ_LearnerClaim_ID + "=?";
			int nextLineNo = DB.getSQLValue(get_TrxName(), sql, getZZ_LearnerClaim_ID());
			setLineNo(nextLineNo > 0 ? nextLineNo : 10);
		}

		if (getZZ_LearnerAnnexureLine_ID() > 0)
		{
			MZZLearnerAnnexureLine annexLine = new MZZLearnerAnnexureLine(
					getCtx(), getZZ_LearnerAnnexureLine_ID(), get_TrxName());
			if (annexLine.get_ID() > 0)
			{
				if (getZZLearnerDGProgramme_ID() <= 0)
				{
					setZZLearnerDGProgramme_ID(annexLine.getZZLearnerDGProgramme_ID());
				}
				if (getZZLearner_ID() <= 0)
				{
					setZZLearner_ID(annexLine.getZZLearner_ID());
				}
				if (getReferenceNo() == null)
				{
					setReferenceNo(annexLine.getReferenceNo());
				}
			}
		}

		if (getZZ_TrancheLine_ID() > 0)
		{
			I_ZZ_TrancheLine trancheLine = new MZZTrancheLine(getCtx(), getZZ_TrancheLine_ID(), get_TrxName());
			if (trancheLine.getZZ_TrancheLine_ID() > 0)
			{
				if (getZZ_Tranche() <= 0)
				{
					setZZ_Tranche(trancheLine.getZZ_Tranche());
				}
				if (getAmount() == null || getAmount().compareTo(Env.ZERO) == 0)
				{
					BigDecimal amt = trancheLine.getZZ_TrancheAmount();
					setAmount(amt != null ? amt : Env.ZERO);
				}
			}
		}

		if (isActive() && getZZLearnerDGProgramme_ID() > 0 && getZZ_Tranche() > 0)
		{
			String duplicateDocNo = findExistingClaimDocNo(
					getZZLearnerDGProgramme_ID(), getZZ_Tranche());
			if (duplicateDocNo != null)
			{
				log.saveError("Error", String.format(
						"Learner tranche %d is already included on Claim %s.",
						getZZ_Tranche(), duplicateDocNo));
				return false;
			}
		}

		return super.beforeSave(newRecord);
	}

	@Override
	protected boolean beforeDelete()
	{
		MZZLearnerClaim parent = getParentClaim();
		if (parent != null && !isEditableStatus(parent.getZZ_DocStatus()))
		{
			log.saveError("Error", "Claim lines can only be deleted when the Claim is in Created or Draft status.");
			return false;
		}
		return super.beforeDelete();
	}

	@Override
	protected boolean afterSave(boolean newRecord, boolean success)
	{
		if (success)
		{
			refreshParentTotals();
		}
		return super.afterSave(newRecord, success);
	}

	@Override
	protected boolean afterDelete(boolean success)
	{
		if (success)
		{
			refreshParentTotals();
		}
		return super.afterDelete(success);
	}

	private boolean isEditableStatus(String docStatus)
	{
		return X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Created.equals(docStatus)
				|| X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft.equals(docStatus);
	}

	private MZZLearnerClaim getParentClaim()
	{
		if (getZZ_LearnerClaim_ID() <= 0)
		{
			return null;
		}
		return new MZZLearnerClaim(getCtx(), getZZ_LearnerClaim_ID(), get_TrxName());
	}

	private void refreshParentTotals()
	{
		MZZLearnerClaim parent = getParentClaim();
		if (parent != null && parent.get_ID() > 0)
		{
			parent.refreshTotals();
		}
	}

	private String findExistingClaimDocNo(int learnerDgProgrammeId, int trancheNo)
	{
		String sql = "SELECT ch." + I_ZZ_LearnerClaim.COLUMNNAME_DocumentNo
				+ " FROM " + Table_Name + " cl"
				+ " JOIN " + I_ZZ_LearnerClaim.Table_Name + " ch ON ch."
				+ I_ZZ_LearnerClaim.COLUMNNAME_ZZ_LearnerClaim_ID + " = cl." + COLUMNNAME_ZZ_LearnerClaim_ID
				+ " WHERE cl." + COLUMNNAME_ZZLearnerDGProgramme_ID + "=?"
				+ " AND cl." + COLUMNNAME_ZZ_Tranche + "=?"
				+ " AND cl." + COLUMNNAME_IsActive + "='Y'"
				+ " AND ch." + I_ZZ_LearnerClaim.COLUMNNAME_IsActive + "='Y'"
				+ " AND ch." + I_ZZ_LearnerClaim.COLUMNNAME_ZZ_DocStatus + " IN (?,?,?,?,?,?)"
				+ " AND cl." + COLUMNNAME_ZZ_LearnerClaimLine_ID + "<>?";
		return DB.getSQLValueString(
				get_TrxName(),
				sql,
				learnerDgProgrammeId,
				trancheNo,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Approved,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Created,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_InProgress,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Submitted,
				X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Uploaded,
				getZZ_LearnerClaimLine_ID());
	}
}
