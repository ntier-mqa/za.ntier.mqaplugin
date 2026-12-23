package za.ntier.models;

import java.math.BigDecimal;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.List;
import java.util.Properties;

import org.compiere.model.Query;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.compiere.util.Util;

import za.co.ntier.api.model.I_ZZ_LearnerClaimLine;
import za.co.ntier.api.model.I_ZZ_Program_Master_Data;
import za.co.ntier.api.model.X_ZZ_LearnerClaim;

/**
 * Custom model for {@code ZZ_LearnerClaim} enforcing header validations,
 * organization/programme consistency, and line count / total amount synchronization.
 */
public class MZZLearnerClaim extends X_ZZ_LearnerClaim
{
	private static final long serialVersionUID = 20261222L;

	public MZZLearnerClaim(Properties ctx, int ZZ_LearnerClaim_ID, String trxName)
	{
		super(ctx, ZZ_LearnerClaim_ID, trxName);
	}

	public MZZLearnerClaim(Properties ctx, int ZZ_LearnerClaim_ID, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerClaim_ID, trxName, virtualColumns);
	}

	public MZZLearnerClaim(Properties ctx, String ZZ_LearnerClaim_UU, String trxName)
	{
		super(ctx, ZZ_LearnerClaim_UU, trxName);
	}

	public MZZLearnerClaim(Properties ctx, String ZZ_LearnerClaim_UU, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerClaim_UU, trxName, virtualColumns);
	}

	public MZZLearnerClaim(Properties ctx, ResultSet rs, String trxName)
	{
		super(ctx, rs, trxName);
	}

	@Override
	protected boolean beforeSave(boolean newRecord)
	{
		if (newRecord && Util.isEmpty(getZZ_DocStatus()))
		{
			setZZ_DocStatus(ZZ_DOCSTATUS_Draft);
		}
		if (newRecord && Util.isEmpty(getZZ_DocAction()))
		{
			setZZ_DocAction(ZZ_DOCACTION_ApproveDoNotApprove);
		}
		if (getDateTrx() == null)
		{
			setDateTrx(new Timestamp(System.currentTimeMillis()));
		}

		if (getZZ_Program_Master_Data_ID() <= 0)
		{
			log.saveError("Error", "Programme is required.");
			return false;
		}
		I_ZZ_Program_Master_Data programme = MZZLearnerAnnexure.loadProgramme(
				getCtx(), getZZ_Program_Master_Data_ID(), get_TrxName());
		if (programme == null || !programme.isActive())
		{
			log.saveError("Error", "Selected programme could not be found or is inactive.");
			return false;
		}
		if ((newRecord || is_ValueChanged(COLUMNNAME_ZZ_Program_Master_Data_ID))
				&& programme.getAD_Org_ID() > 0)
		{
			setAD_Org_ID(programme.getAD_Org_ID());
		}

		if (getC_BPartner_ID() <= 0)
		{
			log.saveError("Error", "Organization is required.");
			return false;
		}

		if (!newRecord && (is_ValueChanged(COLUMNNAME_C_BPartner_ID)
				|| is_ValueChanged(COLUMNNAME_ZZ_Program_Master_Data_ID)))
		{
			if (getActiveLineCount() > 0)
			{
				log.saveError("Error", "Cannot change Programme or Organization while Claim lines exist.");
				return false;
			}
		}

		return super.beforeSave(newRecord);
	}

	/**
	 * Returns all active lines ordered by LineNo.
	 */
	public List<MZZLearnerClaimLine> getLines()
	{
		return new Query(
				getCtx(),
				I_ZZ_LearnerClaimLine.Table_Name,
				I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_LearnerClaim_ID + "=?",
				get_TrxName())
				.setParameters(getZZ_LearnerClaim_ID())
				.setOnlyActiveRecords(true)
				.setOrderBy(I_ZZ_LearnerClaimLine.COLUMNNAME_LineNo + "," + I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_LearnerClaimLine_ID)
				.list();
	}

	/**
	 * Counts all active lines on this Claim.
	 */
	public int getActiveLineCount()
	{
		String sql = "SELECT COUNT(*) FROM " + I_ZZ_LearnerClaimLine.Table_Name
				+ " WHERE " + I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_LearnerClaim_ID + "=?"
				+ " AND " + I_ZZ_LearnerClaimLine.COLUMNNAME_IsActive + "='Y'";
		int count = DB.getSQLValue(get_TrxName(), sql, getZZ_LearnerClaim_ID());
		return Math.max(count, 0);
	}

	/**
	 * Synchronizes {@code ZZNoLearners} and {@code TotalAmt} on the header from active lines.
	 */
	public void refreshTotals()
	{
		int count = 0;
		BigDecimal total = Env.ZERO;

		String sql = "SELECT COUNT(*), COALESCE(SUM(" + I_ZZ_LearnerClaimLine.COLUMNNAME_Amount + "), 0)"
				+ " FROM " + I_ZZ_LearnerClaimLine.Table_Name
				+ " WHERE " + I_ZZ_LearnerClaimLine.COLUMNNAME_ZZ_LearnerClaim_ID + "=?"
				+ " AND " + I_ZZ_LearnerClaimLine.COLUMNNAME_IsActive + "='Y'";
		try (PreparedStatement pstmt = DB.prepareStatement(sql, get_TrxName()))
		{
			pstmt.setInt(1, getZZ_LearnerClaim_ID());
			try (ResultSet rs = pstmt.executeQuery())
			{
				if (rs.next())
				{
					count = Math.max(rs.getInt(1), 0);
					BigDecimal sum = rs.getBigDecimal(2);
					total = sum != null ? sum : Env.ZERO;
				}
			}
		}
		catch (SQLException e)
		{
			log.severe("Failed to refresh totals for Claim " + getZZ_LearnerClaim_ID() + ": " + e.getMessage());
			return;
		}

		String updateSql = "UPDATE " + Table_Name
				+ " SET " + COLUMNNAME_ZZNoLearners + "=?, " + COLUMNNAME_TotalAmt + "=?"
				+ " WHERE " + COLUMNNAME_ZZ_LearnerClaim_ID + "=?";
		DB.executeUpdateEx(updateSql, new Object[] { count, total, getZZ_LearnerClaim_ID() }, get_TrxName());
		setZZNoLearners(count);
		setTotalAmt(total);
	}
}
