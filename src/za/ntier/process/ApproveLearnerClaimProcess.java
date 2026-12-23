package za.ntier.process;

import java.sql.Timestamp;
import java.util.List;

import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.process.SvrProcess;
import org.compiere.util.Env;

import za.co.ntier.api.model.X_ZZ_LearnerClaim;
import za.ntier.models.MZZLearnerClaim;
import za.ntier.models.MZZLearnerClaimLine;

/**
 * Approves a Draft Learner Claim (Draft -> Approved), recording approver and approval date.
 */
@Process(name = "za.ntier.process.ApproveLearnerClaimProcess")
public class ApproveLearnerClaimProcess extends SvrProcess
{
	@Override
	protected void prepare()
	{
		// No parameters required.
	}

	@Override
	protected String doIt() throws Exception
	{
		int claimId = getRecord_ID();
		if (claimId <= 0)
		{
			return "@Error@ Please run this process from a Learner Claim record.";
		}

		MZZLearnerClaim header = new MZZLearnerClaim(getCtx(), claimId, get_TrxName());
		if (header.get_ID() <= 0 || !header.isActive())
		{
			return "@Error@ Learner Claim record not found or inactive.";
		}

		String status = header.getZZ_DocStatus();
		if (X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Approved.equals(status))
		{
			return "Claim " + header.getDocumentNo() + " is already Approved.";
		}
		if (!X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft.equals(status)
				&& !X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Created.equals(status))
		{
			throw new AdempiereException("Only Claims in Draft status can be approved.");
		}

		List<MZZLearnerClaimLine> lines = header.getLines();
		if (lines.isEmpty())
		{
			throw new AdempiereException("Cannot approve an empty Claim. Please add at least one learner line.");
		}

		header.refreshTotals();
		header.setZZ_DocStatus(X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Approved);
		header.setZZ_DocAction(X_ZZ_LearnerClaim.ZZ_DOCACTION_Complete);
		header.setZZ_ApprovedBy_ID(Env.getAD_User_ID(getCtx()));
		header.setZZ_Date_Approved(new Timestamp(System.currentTimeMillis()));
		header.saveEx();

		return "Claim " + header.getDocumentNo() + " has been Approved.";
	}
}
