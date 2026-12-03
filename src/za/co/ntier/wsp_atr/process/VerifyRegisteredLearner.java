package za.co.ntier.wsp_atr.process;

import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;
import java.util.logging.Level;

import org.adempiere.base.annotation.Process;
import org.compiere.model.Query;
import org.compiere.process.ProcessInfoParameter;
import org.compiere.process.SvrProcess;
import org.compiere.util.DB;

import za.co.ntier.api.model.X_ZZ_MELearnerRegister;
import za.ntier.models.MZZLearnerDGProgramme;

/**
 * Info-window / record process to update M&amp;E registration verification fields
 * for selected registered learners using the process parameters.
 */
@Process(name = "za.co.ntier.wsp_atr.process.VerifyRegisteredLearner")
public class VerifyRegisteredLearner extends SvrProcess
{

	private boolean		p_VerifiedRegistration	= false;
	private int			p_VerifiedBy_ID			= 0;
	private Timestamp	p_VerifiedDate			= null;

	@Override
	protected void prepare()
	{
		ProcessInfoParameter[] params = getParameter();
		if (params == null)
		{
			return;
		}
		for (ProcessInfoParameter para : params)
		{
			String name = para.getParameterName();
			if (para.getParameter() == null)
			{
				continue;
			}
			if (X_ZZ_MELearnerRegister.COLUMNNAME_ZZ_VerifiedRegistration.equals(name))
			{
				p_VerifiedRegistration = para.getParameterAsBoolean();
			}
			else if (X_ZZ_MELearnerRegister.COLUMNNAME_ZZ_VerifiedBy_ID.equals(name))
			{
				p_VerifiedBy_ID = para.getParameterAsInt();
			}
			else if (X_ZZ_MELearnerRegister.COLUMNNAME_ZZVerifiedDate.equals(name))
			{
				p_VerifiedDate = para.getParameterAsTimestamp();
			}
			else
			{
				log.log(Level.WARNING, "Unknown Parameter: " + name);
			}
		}
	}

	@Override
	protected String doIt() throws Exception
	{
		List<Integer> selectedIds = getSelectedIds();
		if (selectedIds.isEmpty())
		{
			return "@Error@ Please select at least one learner to process.";
		}

		int verifiedById = p_VerifiedBy_ID > 0 ? p_VerifiedBy_ID : getAD_User_ID();
		Timestamp verifiedDate = p_VerifiedDate != null ? p_VerifiedDate : new Timestamp(System.currentTimeMillis());
		int processedCount = 0;

		for (int selectionId : selectedIds)
		{
			MZZLearnerDGProgramme dgProgramme = resolveDGProgramme(selectionId);
			if (dgProgramme == null)
			{
				continue;
			}
			upsertVerification(dgProgramme, p_VerifiedRegistration, verifiedById, verifiedDate);
			processedCount++;
		}

		return (p_VerifiedRegistration ? "Verified " : "Updated (unverified) ")
				+ processedCount + " learner registration(s).";
	}

	private List<Integer> getSelectedIds() throws Exception
	{
		List<Integer> ids = new ArrayList<>();
		int pInstanceId = getAD_PInstance_ID();
		if (pInstanceId > 0)
		{
			String sql = """
							SELECT DISTINCT T_Selection_ID FROM (
							  	SELECT T_Selection_ID FROM T_Selection_InfoWindow WHERE AD_PInstance_ID = ?
							UNION 
								SELECT T_Selection_ID FROM T_Selection WHERE AD_PInstance_ID = ?
							) x ORDER BY T_Selection_ID""";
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

	private MZZLearnerDGProgramme resolveDGProgramme(int selectionId)
	{
		if (selectionId <= 0)
		{
			return null;
		}
		MZZLearnerDGProgramme dg = new MZZLearnerDGProgramme(getCtx(), selectionId, get_TrxName());
		if (dg.get_ID() > 0)
		{
			return dg;
		}
		// Fallback in case selectionId came from zz_learnerinfo_v with a distinct view key
		int dgId = DB.getSQLValue(	get_TrxName(), "SELECT ZZLearnerDGProgramme_ID FROM zz_learnerinfo_v WHERE ZZ_LearnerInfo_V_ID = ?",
									selectionId);
		if (dgId > 0)
		{
			dg = new MZZLearnerDGProgramme(getCtx(), dgId, get_TrxName());
			return dg.get_ID() > 0 ? dg : null;
		}
		return null;
	}

	private void upsertVerification(MZZLearnerDGProgramme dgProgramme, boolean verified,
									int verifiedById, Timestamp verifiedDate)
	{
		X_ZZ_MELearnerRegister meReg = new Query(	getCtx(), X_ZZ_MELearnerRegister.Table_Name,
													X_ZZ_MELearnerRegister.COLUMNNAME_ZZLearnerDGProgramme_ID + " = ?",
													get_TrxName())
																	.setParameters(dgProgramme.getZZLearnerDGProgramme_ID())
																	.setOnlyActiveRecords(true)
																	.first();

		if (meReg == null && dgProgramme.getZZLearner_ID() > 0)
		{
			meReg = new Query(	getCtx(), X_ZZ_MELearnerRegister.Table_Name,
								X_ZZ_MELearnerRegister.COLUMNNAME_ZZLearner_ID + " = ? AND ("
										+ X_ZZ_MELearnerRegister.COLUMNNAME_ZZLearnerDGProgramme_ID + " IS NULL OR "
										+ X_ZZ_MELearnerRegister.COLUMNNAME_ZZLearnerDGProgramme_ID + " = 0)",
								get_TrxName())
												.setParameters(dgProgramme.getZZLearner_ID())
												.setOnlyActiveRecords(true)
												.first();
			if (meReg != null)
			{
				meReg.setZZLearnerDGProgramme_ID(dgProgramme.getZZLearnerDGProgramme_ID());
			}
		}

		if (meReg == null)
		{
			meReg = new X_ZZ_MELearnerRegister(getCtx(), 0, get_TrxName());
			meReg.setAD_Org_ID(dgProgramme.getAD_Org_ID());
			meReg.setZZLearner_ID(dgProgramme.getZZLearner_ID());
			meReg.setZZLearnerDGProgramme_ID(dgProgramme.getZZLearnerDGProgramme_ID());
		}

		meReg.setZZ_VerifiedRegistration(verified);
		meReg.setZZ_VerifiedBy_ID(verifiedById);
		meReg.setZZVerifiedDate(verifiedDate);
		meReg.saveEx();
	}

}
