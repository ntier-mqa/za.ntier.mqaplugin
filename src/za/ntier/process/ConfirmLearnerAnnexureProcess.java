package za.ntier.process;

import java.sql.Timestamp;

import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.process.SvrProcess;

import za.ntier.models.MZZLearnerAnnexure;

/**
 * Handles {@code ZZ_DocAction} on {@code ZZ_LearnerAnnexure}:
 * - From Draft ({@code DR}): validates lines, generates/attaches the baseline Annexure PDF,
 *   emails organization contacts, and sets status to Annexure Sent ({@code AS}).
 * - From Annexure Sent ({@code AS}): re-opens back to Draft ({@code DR}) for amendments.
 *
 * <p>Note: Final email recipients, mail template wording, and JRXML layout are pending
 * client confirmation / sample PDFs.
 */
@Process(name = "za.ntier.process.ConfirmLearnerAnnexureProcess")
public class ConfirmLearnerAnnexureProcess extends SvrProcess
{
	@Override
	protected void prepare()
	{
		// No parameters required.
	}

	@Override
	protected String doIt() throws Exception
	{
		int annexureId = getRecord_ID();
		if (annexureId <= 0)
		{
			return "@Error@ Please run this process from a Learner Annexure record.";
		}

		MZZLearnerAnnexure header = new MZZLearnerAnnexure(getCtx(), annexureId, get_TrxName());
		if (header.get_ID() <= 0 || !header.isActive())
		{
			return "@Error@ Learner Annexure record not found or inactive.";
		}

		String docStatus = header.getZZ_DocStatus();
		if (MZZLearnerAnnexure.ZZ_DOCSTATUS_AnnexureSent.equals(docStatus))
		{
			return reopenToDraft(header);
		}
		if (!MZZLearnerAnnexure.ZZ_DOCSTATUS_Draft.equals(docStatus))
		{
			throw new AdempiereException("Unsupported Annexure status for action: " + docStatus);
		}

		return confirmAndSend(header);
	}

	private String reopenToDraft(MZZLearnerAnnexure header)
	{
		header.setZZ_DocStatus(MZZLearnerAnnexure.ZZ_DOCSTATUS_Draft);
		header.setZZ_DocAction(MZZLearnerAnnexure.ZZ_DOCACTION_Submit);
		header.saveEx();
		return "Annexure " + header.getDocumentNo() + " re-opened to Draft for amendments.";
	}

	private String confirmAndSend(MZZLearnerAnnexure header)
	{
		// MZZLearnerAnnexure.beforeSave/afterSave validates capacity, attaches PDF, and emails contacts on DR -> AS.
		header.setZZ_DocStatus(MZZLearnerAnnexure.ZZ_DOCSTATUS_AnnexureSent);
		header.setZZ_DocAction(MZZLearnerAnnexure.ZZ_DOCACTION_Recommend);
		header.setZZ_DateSent(new Timestamp(System.currentTimeMillis()));
		header.saveEx();

		return "Annexure " + header.getDocumentNo() + " confirmed (Annexure Sent).";
	}
}
