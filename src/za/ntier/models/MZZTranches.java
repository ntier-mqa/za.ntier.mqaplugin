package za.ntier.models;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.util.Properties;

import za.co.ntier.api.model.X_ZZ_Tranches;

/**
 * Custom model for {@code ZZ_Tranches} enforcing header-level before-save validations.
 */
public class MZZTranches extends X_ZZ_Tranches
{

	private static final long serialVersionUID = 20261201L;

	public MZZTranches(Properties ctx, int ZZ_Tranches_ID, String trxName)
	{
		super(ctx, ZZ_Tranches_ID, trxName);
	}

	public MZZTranches(Properties ctx, int ZZ_Tranches_ID, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_Tranches_ID, trxName, virtualColumns);
	}

	public MZZTranches(Properties ctx, String ZZ_Tranches_UU, String trxName)
	{
		super(ctx, ZZ_Tranches_UU, trxName);
	}

	public MZZTranches(Properties ctx, String ZZ_Tranches_UU, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_Tranches_UU, trxName, virtualColumns);
	}

	public MZZTranches(Properties ctx, ResultSet rs, String trxName)
	{
		super(ctx, rs, trxName);
	}

	@Override
	protected boolean beforeSave(boolean newRecord)
	{
		if (!validateTotalTranche(newRecord))
		{
			return false;
		}

		return super.beforeSave(newRecord);
	}

	private boolean validateTotalTranche(boolean newRecord)
	{
		BigDecimal totalTranche = getZZ_TotalTranche();
		if (totalTranche.signum() < 0)
		{
			log.saveError("Error", "Total Tranche cannot be negative.");
			return false;
		}

		if (newRecord || !is_ValueChanged(COLUMNNAME_ZZ_TotalTranche))
		{
			return true;
		}

		BigDecimal linesTotal = MZZTrancheLine.getActiveLinesTotal(getZZ_Tranches_ID(), 0, get_TrxName());
		if (totalTranche.compareTo(linesTotal) < 0)
		{
			log.saveError("Error", String.format(
													"Total Tranche (%s) cannot be less than existing Tranche Lines total (%s).",
													MZZTrancheLine.formatAmount(totalTranche),
													MZZTrancheLine.formatAmount(linesTotal)));
			return false;
		}

		return true;
	}
}
