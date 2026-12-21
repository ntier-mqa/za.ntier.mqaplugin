package za.ntier.models;

import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;

import org.compiere.model.Query;
import org.compiere.util.DB;
import org.compiere.util.Util;

import za.co.ntier.api.model.I_ZZLearnerDGProgramme;
import za.co.ntier.api.model.I_ZZLearnerTermination;
import za.co.ntier.api.model.I_ZZ_Allocation_Offer;
import za.co.ntier.api.model.I_ZZ_LearnerAnnexureLine;
import za.co.ntier.api.model.I_ZZ_Program_Master_Data;
import za.co.ntier.api.model.X_ZZLearnerTermination;
import za.co.ntier.api.model.X_ZZ_Allocation_Offer;
import za.co.ntier.api.model.X_ZZ_LearnerAnnexure;
import za.co.ntier.api.model.X_ZZ_Program_Master_Data;
import za.ntier.utils.LearnerAnnexureReportUtil;

/**
 * Custom model for {@code ZZ_LearnerAnnexure} enforcing programme eligibility,
 * approved accepted allocation offer checks, and per-Annexure learner capacity.
 */
public class MZZLearnerAnnexure extends X_ZZ_LearnerAnnexure
{
	private static final long serialVersionUID = 20261208L;

	public static final String MSG_NO_APPROVED_ACCEPTED_OFFER =
			"No approved accepted allocation offer exist for this Organisation";

	public MZZLearnerAnnexure(Properties ctx, int ZZ_LearnerAnnexure_ID, String trxName)
	{
		super(ctx, ZZ_LearnerAnnexure_ID, trxName);
	}

	public MZZLearnerAnnexure(Properties ctx, int ZZ_LearnerAnnexure_ID, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerAnnexure_ID, trxName, virtualColumns);
	}

	public MZZLearnerAnnexure(Properties ctx, String ZZ_LearnerAnnexure_UU, String trxName)
	{
		super(ctx, ZZ_LearnerAnnexure_UU, trxName);
	}

	public MZZLearnerAnnexure(Properties ctx, String ZZ_LearnerAnnexure_UU, String trxName, String... virtualColumns)
	{
		super(ctx, ZZ_LearnerAnnexure_UU, trxName, virtualColumns);
	}

	public MZZLearnerAnnexure(Properties ctx, ResultSet rs, String trxName)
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
			setZZ_DocAction(ZZ_DOCACTION_Submit);
		}

		if (getZZ_Program_Master_Data_ID() <= 0)
		{
			log.saveError("Error", "Programme is required.");
			return false;
		}
		I_ZZ_Program_Master_Data programme = loadProgramme(getCtx(), getZZ_Program_Master_Data_ID(), get_TrxName());
		if (programme == null || !programme.isActive())
		{
			log.saveError("Error", "Selected programme could not be found or is inactive.");
			return false;
		}
		if (!programme.isZZ_IsRequireAnnexure())
		{
			log.saveError("Error", "Selected programme does not require an Annexure.");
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
				log.saveError("Error", "Cannot change Programme or Organization while Annexure lines exist.");
				return false;
			}
		}

		if (newRecord
				|| is_ValueChanged(COLUMNNAME_C_BPartner_ID)
				|| is_ValueChanged(COLUMNNAME_ZZ_Program_Master_Data_ID)
				|| getZZ_Allocation_Offer_ID() <= 0)
		{
			I_ZZ_Allocation_Offer offer = resolveApprovedAcceptedOffer(
					getCtx(), getC_BPartner_ID(), getZZ_Program_Master_Data_ID(), get_TrxName());
			int maxAllocation = resolveMaxAllocation(offer);
			if (offer == null || maxAllocation <= 0)
			{
				log.saveError("Error", MSG_NO_APPROVED_ACCEPTED_OFFER);
				return false;
			}
			setZZ_Allocation_Offer_ID(offer.getZZ_Allocation_Offer_ID());
			setZZAllocatedLearners(maxAllocation);
		}

		if (!newRecord
				&& is_ValueChanged(COLUMNNAME_ZZ_DocStatus)
				&& ZZ_DOCSTATUS_Draft.equals(get_ValueOld(COLUMNNAME_ZZ_DocStatus))
				&& ZZ_DOCSTATUS_AnnexureSent.equals(getZZ_DocStatus()))
		{
			List<MZZLearnerAnnexureLine> lines = getLines();
			if (lines.isEmpty())
			{
				log.saveError("Error", "Cannot confirm an empty Annexure. Please add at least one learner.");
				return false;
			}
			I_ZZ_Allocation_Offer offer = resolveApprovedAcceptedOffer(
					getCtx(), getC_BPartner_ID(), getZZ_Program_Master_Data_ID(), get_TrxName());
			int maxAllocation = resolveMaxAllocation(offer);
			if (offer == null || maxAllocation <= 0)
			{
				log.saveError("Error", MSG_NO_APPROVED_ACCEPTED_OFFER);
				return false;
			}
			int activeNonTerminated = getNonTerminatedLineCount(0);
			if (activeNonTerminated > maxAllocation)
			{
				log.saveError("Error", String.format(
						"Active learners (%d) exceed Max Allocation (%d) for this Annexure.",
						activeNonTerminated, maxAllocation));
				return false;
			}
			setZZ_Allocation_Offer_ID(offer.getZZ_Allocation_Offer_ID());
			setZZAllocatedLearners(maxAllocation);
			setZZNoLearners(lines.size());
			if (getZZ_DateSent() == null)
			{
				setZZ_DateSent(new Timestamp(System.currentTimeMillis()));
			}
		}

		return super.beforeSave(newRecord);
	}

	@Override
	protected boolean afterSave(boolean newRecord, boolean success)
	{
		if (success
				&& !newRecord
				&& is_ValueChanged(COLUMNNAME_ZZ_DocStatus)
				&& ZZ_DOCSTATUS_Draft.equals(get_ValueOld(COLUMNNAME_ZZ_DocStatus))
				&& ZZ_DOCSTATUS_AnnexureSent.equals(getZZ_DocStatus()))
		{
			List<MZZLearnerAnnexureLine> lines = getLines();
			if (!lines.isEmpty())
			{
				LearnerAnnexureReportUtil.attachPdfAndEmailOrganization(this, lines);
			}
		}
		return super.afterSave(newRecord, success);
	}

	/**
	 * Loads an existing Programme Master Data record or returns {@code null} if invalid.
	 */
	public static I_ZZ_Program_Master_Data loadProgramme(
			Properties ctx, int programMasterDataId, String trxName)
	{
		if (programMasterDataId <= 0)
		{
			return null;
		}
		X_ZZ_Program_Master_Data programme = new X_ZZ_Program_Master_Data(ctx, programMasterDataId, trxName);
		return programme.get_ID() > 0 ? programme : null;
	}

	/**
	 * Returns the display title (with Name fallback) for a Programme Master Data record.
	 */
	public static String resolveProgrammeDisplayName(
			Properties ctx, int programMasterDataId, String trxName)
	{
		I_ZZ_Program_Master_Data programme = loadProgramme(ctx, programMasterDataId, trxName);
		if (programme == null)
		{
			return "";
		}
		String title = programme.getTitle();
		if (!Util.isEmpty(title, true))
		{
			return title;
		}
		return programme.getName() != null ? programme.getName() : "";
	}

	/**
	 * Finds the latest active approved and accepted allocation offer for an Organization and Programme.
	 */
	public static I_ZZ_Allocation_Offer resolveApprovedAcceptedOffer(
			Properties ctx, int bpartnerId, int programMasterDataId, String trxName)
	{
		if (bpartnerId <= 0 || programMasterDataId <= 0)
		{
			return null;
		}

		String where = I_ZZ_Allocation_Offer.COLUMNNAME_C_BPartner_ID + "=? AND "
				+ I_ZZ_Allocation_Offer.COLUMNNAME_ZZ_Program_Master_Data_ID + "=? AND "
				+ I_ZZ_Allocation_Offer.COLUMNNAME_ZZOfferDecision + "=? AND "
				+ I_ZZ_Allocation_Offer.COLUMNNAME_ZZ_DocStatus + "=?";

		return new Query(ctx, I_ZZ_Allocation_Offer.Table_Name, where, trxName)
				.setParameters(
						bpartnerId,
						programMasterDataId,
						X_ZZ_Allocation_Offer.ZZOFFERDECISION_Accept,
						X_ZZ_Allocation_Offer.ZZ_DOCSTATUS_Approved)
				.setClient_ID()
				.setOnlyActiveRecords(true)
				.setOrderBy(I_ZZ_Allocation_Offer.COLUMNNAME_ZZ_Allocation_Offer_ID + " DESC")
				.first();
	}

	/**
	 * Resolves Max Allocation from an Allocation Offer using Accepted Learners with fallback to Allocated Learners.
	 */
	public static int resolveMaxAllocation(I_ZZ_Allocation_Offer offer)
	{
		if (offer == null)
		{
			return 0;
		}
		return offer.getZZAcceptedLearners() > 0
				? offer.getZZAcceptedLearners()
				: offer.getZZAllocatedLearners();
	}

	/**
	 * Resolves the Organization Business Partner for a learner registration:
	 * Lead SDP, else Agent, else Employer.
	 */
	public static int resolveOrganizationId(I_ZZLearnerDGProgramme reg)
	{
		if (reg == null)
		{
			return 0;
		}
		if (reg.getZZ_SDP_ID() > 0)
		{
			return reg.getZZ_SDP_ID();
		}
		if (reg.getZZ_Agent_ID() > 0)
		{
			return reg.getZZ_Agent_ID();
		}
		return reg.getZZ_Employer_ID();
	}

	/**
	 * Resolves the effective Programme Master Data ID on a learner registration.
	 */
	public static int resolveProgrammeId(I_ZZLearnerDGProgramme reg)
	{
		if (reg == null)
		{
			return 0;
		}
		return reg.getZZ_DGProgram_ID() > 0
				? reg.getZZ_DGProgram_ID()
				: reg.getZZ_Program_Master_Data_ID();
	}

	/**
	 * Returns true if the learner has an approved or completed termination record for the programme.
	 * Terminated learners stay on the Annexure and do not count toward Max Allocation.
	 */
	public static boolean isLearnerTerminated(
			Properties ctx, int learnerId, int programMasterDataId, String trxName)
	{
		if (learnerId <= 0 || programMasterDataId <= 0)
		{
			return false;
		}

		String where = I_ZZLearnerTermination.COLUMNNAME_ZZLearner_ID + "=? AND "
				+ I_ZZLearnerTermination.COLUMNNAME_ZZ_Program_Master_Data_ID + "=? AND "
				+ I_ZZLearnerTermination.COLUMNNAME_ZZ_DocStatus + " IN (?,?)";

		return new Query(ctx, I_ZZLearnerTermination.Table_Name, where, trxName)
				.setParameters(
						learnerId,
						programMasterDataId,
						X_ZZLearnerTermination.ZZ_DOCSTATUS_Approved,
						X_ZZLearnerTermination.ZZ_DOCSTATUS_Completed)
				.setClient_ID()
				.setOnlyActiveRecords(true)
				.match();
	}

	/**
	 * Returns all active lines ordered by LineNo.
	 */
	public List<MZZLearnerAnnexureLine> getLines()
	{
		return new Query(
				getCtx(),
				I_ZZ_LearnerAnnexureLine.Table_Name,
				I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexure_ID + "=?",
				get_TrxName())
				.setParameters(getZZ_LearnerAnnexure_ID())
				.setOnlyActiveRecords(true)
				.setOrderBy(I_ZZ_LearnerAnnexureLine.COLUMNNAME_LineNo + "," + I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexureLine_ID)
				.list();
	}

	/**
	 * Counts all active lines on this Annexure.
	 */
	public int getActiveLineCount()
	{
		String sql = "SELECT COUNT(*) FROM " + I_ZZ_LearnerAnnexureLine.Table_Name
				+ " WHERE " + I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexure_ID + "=?"
				+ " AND " + I_ZZ_LearnerAnnexureLine.COLUMNNAME_IsActive + "='Y'";
		int count = DB.getSQLValue(get_TrxName(), sql, getZZ_LearnerAnnexure_ID());
		return Math.max(count, 0);
	}

	/**
	 * Counts active non-terminated learners on this Annexure in a single query.
	 */
	public int getNonTerminatedLineCount(int excludeLineId)
	{
		String sql = "SELECT COUNT(*) FROM " + I_ZZ_LearnerAnnexureLine.Table_Name + " al"
				+ " WHERE al." + I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexure_ID + "=?"
				+ " AND al." + I_ZZ_LearnerAnnexureLine.COLUMNNAME_IsActive + "='Y'"
				+ " AND al." + I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZ_LearnerAnnexureLine_ID + "<>?"
				+ " AND NOT EXISTS ("
				+ "   SELECT 1 FROM " + I_ZZLearnerTermination.Table_Name + " lt"
				+ "   WHERE lt." + I_ZZLearnerTermination.COLUMNNAME_ZZLearner_ID + " = al." + I_ZZ_LearnerAnnexureLine.COLUMNNAME_ZZLearner_ID
				+ "   AND lt." + I_ZZLearnerTermination.COLUMNNAME_ZZ_Program_Master_Data_ID + "=?"
				+ "   AND lt." + I_ZZLearnerTermination.COLUMNNAME_IsActive + "='Y'"
				+ "   AND lt." + I_ZZLearnerTermination.COLUMNNAME_AD_Client_ID + "=?"
				+ "   AND lt." + I_ZZLearnerTermination.COLUMNNAME_ZZ_DocStatus + " IN (?,?)"
				+ " )";
		int count = DB.getSQLValue(
				get_TrxName(),
				sql,
				getZZ_LearnerAnnexure_ID(),
				excludeLineId,
				getZZ_Program_Master_Data_ID(),
				getAD_Client_ID(),
				X_ZZLearnerTermination.ZZ_DOCSTATUS_Approved,
				X_ZZLearnerTermination.ZZ_DOCSTATUS_Completed);
		return Math.max(count, 0);
	}

	/**
	 * Reads distinct selected IDs from {@code T_Selection_InfoWindow} or {@code T_Selection},
	 * falling back to {@code recordId} when invoked on a single record.
	 */
	public static List<Integer> resolveSelectedIds(int pInstanceId, int recordId, String trxName)
			throws SQLException
	{
		List<Integer> ids = new ArrayList<>();
		if (pInstanceId > 0)
		{
			String sql = "SELECT DISTINCT T_Selection_ID FROM ("
					+ "  SELECT T_Selection_ID FROM T_Selection_InfoWindow WHERE AD_PInstance_ID = ?"
					+ "  UNION"
					+ "  SELECT T_Selection_ID FROM T_Selection WHERE AD_PInstance_ID = ?"
					+ ") x ORDER BY T_Selection_ID";
			try (PreparedStatement pstmt = DB.prepareStatement(sql, trxName))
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
		if (ids.isEmpty() && recordId > 0)
		{
			ids.add(recordId);
		}
		return ids;
	}

	/**
	 * Synchronizes {@code ZZNoLearners} on the header with the current active line count.
	 */
	public void refreshLineCount()
	{
		int count = getActiveLineCount();
		String sql = "UPDATE " + Table_Name
				+ " SET " + COLUMNNAME_ZZNoLearners + "=?"
				+ " WHERE " + COLUMNNAME_ZZ_LearnerAnnexure_ID + "=?";
		DB.executeUpdateEx(sql, new Object[] { count, getZZ_LearnerAnnexure_ID() }, get_TrxName());
		setZZNoLearners(count);
	}
}
