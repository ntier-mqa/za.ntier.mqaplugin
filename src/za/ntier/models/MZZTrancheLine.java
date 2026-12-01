package za.ntier.models;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.util.Properties;

import org.compiere.util.DB;
import org.compiere.util.DisplayType;
import org.compiere.util.Env;

import za.co.ntier.api.model.I_ZZ_Tranches;
import za.co.ntier.api.model.X_ZZ_TrancheLine;

/**
 * Custom model for {@code ZZ_TrancheLine} handling line numbering and tranche amount cap
 * validation.
 */
public class MZZTrancheLine extends X_ZZ_TrancheLine
{

	private static final long	serialVersionUID		= 20261201L;

	private static final String	SQL_NEXT_TRANCHE		= "SELECT COALESCE(MAX("	+ COLUMNNAME_ZZ_Tranche + "), 0) + 1 "
															+ "FROM " + Table_Name + " "
															+ "WHERE " + COLUMNNAME_ZZ_Tranches_ID + " = ?";

	private static final String	SQL_SUM_ACTIVE_LINES	= "SELECT COALESCE(SUM("	+ COLUMNNAME_ZZ_TrancheAmount + "), 0) "
															+ "FROM " + Table_Name + " "
															+ "WHERE " + COLUMNNAME_ZZ_Tranches_ID + " = ? "
															+ "AND " + COLUMNNAME_IsActive + " = 'Y' "
															+ "AND " + COLUMNNAME_ZZ_TrancheLine_ID + " <> ?";

	public MZZTrancheLine(Properties ctx, int ZZ_TrancheLine_ID, String trxName)
	{
		super(ctx, ZZ_TrancheLine_ID, trxName);
	}

	public MZZTrancheLine(Properties ctx, int ZZ_TrancheLine_ID, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_TrancheLine_ID, trxName, virtualColumns);
	}

	public MZZTrancheLine(Properties ctx, String ZZ_TrancheLine_UU, String trxName)
	{
		super(ctx, ZZ_TrancheLine_UU, trxName);
	}

	public MZZTrancheLine(Properties ctx, String ZZ_TrancheLine_UU, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_TrancheLine_UU, trxName, virtualColumns);
	}

	public MZZTrancheLine(Properties ctx, ResultSet rs, String trxName)
	{
		super(ctx, rs, trxName);
	}

	@Override
	protected boolean beforeSave(boolean newRecord)
	{
		assignNextTrancheIfMissing();

		if (!validateTrancheAmount())
		{
			return false;
		}

		return super.beforeSave(newRecord);
	}

	private void assignNextTrancheIfMissing()
	{
		if (getZZ_Tranche() > 0 || getZZ_Tranches_ID() <= 0)
		{
			return;
		}
		int nextTranche = DB.getSQLValueEx(get_TrxName(), SQL_NEXT_TRANCHE, getZZ_Tranches_ID());
		setZZ_Tranche(nextTranche);
	}

	private boolean validateTrancheAmount()
	{
		BigDecimal lineAmount = getZZ_TrancheAmount();
		if (lineAmount.signum() < 0)
		{
			log.saveError("Error", "Tranche Amount cannot be negative.");
			return false;
		}

		if (!isActive() || getZZ_Tranches_ID() <= 0)
		{
			return true;
		}

		I_ZZ_Tranches header = getZZ_Tranches();
		if (header == null)
		{
			log.saveError("Error", "Parent Tranches record not found.");
			return false;
		}

		BigDecimal totalTranche = header.getZZ_TotalTranche();
		BigDecimal otherLinesTotal = getActiveLinesTotal(getZZ_Tranches_ID(), getZZ_TrancheLine_ID(), get_TrxName());
		BigDecimal projectedTotal = otherLinesTotal.add(lineAmount);

		if (projectedTotal.compareTo(totalTranche) > 0)
		{
			BigDecimal available = totalTranche.subtract(otherLinesTotal).max(Env.ZERO);
			log.saveError("Error", String.format(
													"Total Tranche Amount (%s) exceeds Header Total Tranche (%s). Remaining available: %s.",
													formatAmount(projectedTotal),
													formatAmount(totalTranche),
													formatAmount(available)));
			return false;
		}

		return true;
	}

	/**
	 * Sums active {@code ZZ_TrancheAmount} values for a {@code ZZ_Tranches} header,
	 * optionally excluding a specific line ID.
	 */
	public static BigDecimal getActiveLinesTotal(int tranchesId, int excludeLineId, String trxName)
	{
		if (tranchesId <= 0)
		{
			return Env.ZERO;
		}
		BigDecimal total = DB.getSQLValueBDEx(trxName, SQL_SUM_ACTIVE_LINES, tranchesId, excludeLineId);
		return total != null ? total : Env.ZERO;
	}

	/**
	 * Formats an amount using iDempiere's active locale number format.
	 */
	public static String formatAmount(BigDecimal amount)
	{
		BigDecimal safeAmount = amount != null ? amount : Env.ZERO;
		return DisplayType.getNumberFormat(DisplayType.Amount).format(safeAmount);
	}
}
