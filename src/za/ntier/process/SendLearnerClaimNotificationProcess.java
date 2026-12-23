package za.ntier.process;

import java.sql.Timestamp;
import java.util.List;

import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.process.SvrProcess;

import za.co.ntier.api.model.X_ZZ_LearnerClaim;
import za.ntier.models.MZZLearnerClaim;
import za.ntier.models.MZZLearnerClaimLine;
import za.ntier.utils.LearnerClaimReportUtil;

/**
 * BUC 9H Step 3: Generates the Learner Claim PDF, attaches it to the Claim record,
 * emails Organization/Agent contacts, and records {@code ZZ_DateSent}.
 */
@Process(name = "za.ntier.process.SendLearnerClaimNotificationProcess")
public class SendLearnerClaimNotificationProcess extends SvrProcess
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
		if (!X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Created.equals(status)
				&& !X_ZZ_LearnerClaim.ZZ_DOCSTATUS_Draft.equals(status))
		{
			throw new AdempiereException("Notifications can only be sent when Claim is in Created or Draft status.");
		}

		List<MZZLearnerClaimLine> lines = header.getLines();
		if (lines.isEmpty())
		{
			throw new AdempiereException("Cannot send notification for an empty Claim. Please add at least one learner line.");
		}

		int sentCount = LearnerClaimReportUtil.attachPdfAndEmailOrganization(header, lines);
		header.setZZ_DateSent(new Timestamp(System.currentTimeMillis()));
		header.saveEx();

		return String.format(
				"Claim %s PDF attached and notification sent to %d organization contact(s).",
				header.getDocumentNo(), sentCount);
	}
}
