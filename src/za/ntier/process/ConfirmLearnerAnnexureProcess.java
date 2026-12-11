package za.ntier.process;

import java.io.File;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.model.I_AD_User;
import org.compiere.model.MAttachment;
import org.compiere.model.MBPartner;
import org.compiere.model.MClient;
import org.compiere.model.MSysConfig;
import org.compiere.model.MUser;
import org.compiere.model.Query;
import org.compiere.process.SvrProcess;

import za.co.ntier.api.model.I_ZZ_Allocation_Offer;
import za.ntier.models.MZZLearnerAnnexure;
import za.ntier.models.MZZLearnerAnnexureLine;
import za.ntier.utils.LearnerAnnexureReportUtil;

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
		List<MZZLearnerAnnexureLine> lines = header.getLines();
		if (lines.isEmpty())
		{
			throw new AdempiereException("Cannot confirm an empty Annexure. Please add at least one learner.");
		}

		I_ZZ_Allocation_Offer offer = MZZLearnerAnnexure.resolveApprovedAcceptedOffer(
				getCtx(), header.getC_BPartner_ID(), header.getZZ_Program_Master_Data_ID(), get_TrxName());
		int maxAllocation = MZZLearnerAnnexure.resolveMaxAllocation(offer);
		if (offer == null || maxAllocation <= 0)
		{
			throw new AdempiereException(MZZLearnerAnnexure.MSG_NO_APPROVED_ACCEPTED_OFFER);
		}

		int activeNonTerminated = header.getNonTerminatedLineCount(0);
		if (activeNonTerminated > maxAllocation)
		{
			throw new AdempiereException(String.format(
					"Active learners (%d) exceed Max Allocation (%d) for this Annexure.",
					activeNonTerminated, maxAllocation));
		}

		header.setZZ_Allocation_Offer_ID(offer.getZZ_Allocation_Offer_ID());
		header.setZZAllocatedLearners(maxAllocation);
		header.setZZNoLearners(lines.size());

		File pdfFile = null;
		int sentCount;
		try
		{
			pdfFile = LearnerAnnexureReportUtil.generateAnnexurePdf(header, lines);
			attachPdf(header, pdfFile);
			sentCount = emailOrganizationContacts(header, lines.size(), pdfFile);
		}
		finally
		{
			cleanupTempReportFile(pdfFile);
		}

		header.setZZ_DocStatus(MZZLearnerAnnexure.ZZ_DOCSTATUS_AnnexureSent);
		header.setZZ_DocAction(MZZLearnerAnnexure.ZZ_DOCACTION_Re_Submit);
		header.setZZ_DateSent(new Timestamp(System.currentTimeMillis()));
		header.saveEx();

		if (sentCount == 0)
		{
			return "Annexure " + header.getDocumentNo()
					+ " confirmed (Annexure Sent), but no active organization contact emails were found.";
		}
		return String.format(
				"Annexure %s confirmed and emailed to %d organization contact(s).",
				header.getDocumentNo(), sentCount);
	}

	private void attachPdf(MZZLearnerAnnexure header, File pdfFile)
	{
		if (pdfFile == null || !pdfFile.exists())
		{
			return;
		}
		MAttachment attachment = MAttachment.get(
				getCtx(), header.get_Table_ID(), header.get_ID(), get_TrxName());
		if (attachment == null)
		{
			attachment = new MAttachment(
					getCtx(), header.get_Table_ID(), header.get_ID(),
					header.getZZ_LearnerAnnexure_UU(), get_TrxName());
		}
		attachment.addEntry(pdfFile);
		attachment.saveEx(get_TrxName());
	}

	private int emailOrganizationContacts(MZZLearnerAnnexure header, int learnerCount, File pdfFile)
	{
		List<MUser> contacts = new Query(
				getCtx(), I_AD_User.Table_Name, I_AD_User.COLUMNNAME_C_BPartner_ID + "=?", get_TrxName())
				.setParameters(header.getC_BPartner_ID())
				.setClient_ID()
				.setOnlyActiveRecords(true)
				.list();

		Map<String, MUser> uniqueContacts = new LinkedHashMap<>();
		for (MUser contact : contacts)
		{
			String email = contact.getEMail();
			if (email != null && !email.isBlank())
			{
				uniqueContacts.putIfAbsent(email.trim().toLowerCase(), contact);
			}
		}
		if (uniqueContacts.isEmpty())
		{
			return 0;
		}

		MClient client = MClient.get(getCtx());
		int fromUserId = MSysConfig.getIntValue("FROM_EMAIL_USER_ID", 1000011, getAD_Client_ID());
		MUser fromUser = MUser.get(getCtx(), fromUserId);
		MBPartner org = new MBPartner(getCtx(), header.getC_BPartner_ID(), get_TrxName());
		String progName = MZZLearnerAnnexure.resolveProgrammeDisplayName(
				getCtx(), header.getZZ_Program_Master_Data_ID(), get_TrxName());

		String subject = "MQA Learner Annexure - " + header.getDocumentNo();
		String body = String.format(
				"Dear Stakeholder,%n%nPlease find attached the Learner Annexure (%s) for %s under %s (%d learner(s)).%n%nRegards,%nMQA Learning Programmes",
				header.getDocumentNo(),
				org.getName() != null ? org.getName() : "",
				progName,
				learnerCount);

		List<File> attachments = new ArrayList<>();
		if (pdfFile != null && pdfFile.exists())
		{
			attachments.add(pdfFile);
		}

		int sent = 0;
		for (MUser contact : uniqueContacts.values())
		{
			try
			{
				if (client.sendEMailAttachments(fromUser, contact, subject, body, attachments, false))
				{
					sent++;
				}
				else
				{
					log.warning("Failed to send Annexure email to " + contact.getEMail());
				}
			}
			catch (Exception e)
			{
				log.warning("Error sending Annexure email to " + contact.getEMail() + ": " + e.getMessage());
			}
		}
		return sent;
	}

	private void cleanupTempReportFile(File pdfFile)
	{
		if (pdfFile == null)
		{
			return;
		}
		File parentDir = pdfFile.getParentFile();
		if (pdfFile.exists())
		{
			pdfFile.delete();
		}
		if (parentDir != null && parentDir.exists())
		{
			parentDir.delete();
		}
	}
}
