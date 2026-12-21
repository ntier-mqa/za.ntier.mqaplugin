package za.ntier.utils;

import java.io.File;
import java.io.InputStream;
import java.net.URL;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.adempiere.exceptions.AdempiereException;
import org.compiere.model.I_AD_User;
import org.compiere.model.MAttachment;
import org.compiere.model.MBPartner;
import org.compiere.model.MClient;
import org.compiere.model.MSysConfig;
import org.compiere.model.MUser;
import org.compiere.model.Query;
import org.compiere.util.CLogger;
import org.compiere.util.Util;

import net.sf.jasperreports.engine.JRParameter;
import net.sf.jasperreports.engine.JasperCompileManager;
import net.sf.jasperreports.engine.JasperExportManager;
import net.sf.jasperreports.engine.JasperFillManager;
import net.sf.jasperreports.engine.JasperPrint;
import net.sf.jasperreports.engine.JasperReport;
import net.sf.jasperreports.engine.data.JRMapCollectionDataSource;
import za.co.ntier.api.model.X_ZZLearner;
import za.ntier.models.MZZLearnerAnnexure;
import za.ntier.models.MZZLearnerAnnexureLine;
import za.ntier.models.MZZLearnerDGProgramme;

/**
 * Generates the baseline Learner Annexure PDF from {@code LearnerAnnexure.jrxml}.
 */
public final class LearnerAnnexureReportUtil
{
	private static final CLogger log = CLogger.getCLogger(LearnerAnnexureReportUtil.class);
	private static final String REPORT_PATH = "/za/co/ntier/wsp_atr/report/jrxmls/";
	private static final String JRXML_NAME = "LearnerAnnexure.jrxml";

	private LearnerAnnexureReportUtil()
	{
	}

	/**
	 * Generates a PDF file for the given {@link MZZLearnerAnnexure} and its active lines.
	 */
	public static File generateAnnexurePdf(MZZLearnerAnnexure header, List<MZZLearnerAnnexureLine> lines)
	{
		if (header == null || lines == null || lines.isEmpty())
		{
			throw new AdempiereException("Cannot generate Annexure PDF without header and learner lines.");
		}

		try
		{
			SimpleDateFormat sdf = new SimpleDateFormat("dd/MM/yyyy");
			MBPartner org = new MBPartner(header.getCtx(), header.getC_BPartner_ID(), header.get_TrxName());

			Map<String, Object> params = new HashMap<>();
			params.put("DocumentNo", header.getDocumentNo());
			params.put("OrganisationName", org.getName() != null ? org.getName() : "");
			params.put("OrganisationSearchKey", org.getValue() != null ? org.getValue() : "");
			params.put("ProgrammeName", MZZLearnerAnnexure.resolveProgrammeDisplayName(
					header.getCtx(), header.getZZ_Program_Master_Data_ID(), header.get_TrxName()));
			params.put("DatePrinted", sdf.format(new Date()));
			params.put("MaxAllocation", header.getZZAllocatedLearners());
			params.put("TotalLearners", lines.size());
			params.put("RESOURCE_DIR", "za/co/ntier/wsp_atr/report/jrxmls/");
			params.put(JRParameter.REPORT_CLASS_LOADER, LearnerAnnexureReportUtil.class.getClassLoader());

			URL headerUrl = LearnerAnnexureReportUtil.class.getResource(REPORT_PATH + "MQA_Address_Logo_Header.png");
			if (headerUrl != null)
			{
				params.put("HeaderImagePath", headerUrl);
			}
			URL footerUrl = LearnerAnnexureReportUtil.class.getResource(REPORT_PATH + "Footer_Mining_Future_Skills.png");
			if (footerUrl != null)
			{
				params.put("FooterImagePath", footerUrl);
			}

			List<Map<String, ?>> rows = buildRows(header, lines, sdf);
			JasperReport jasperReport = loadReport();
			JasperPrint print = JasperFillManager.fillReport(
					jasperReport, params, new JRMapCollectionDataSource(rows));

			File tempDir = new File(
					System.getProperty("java.io.tmpdir"),
					"annexure_" + header.getZZ_LearnerAnnexure_ID() + "_" + System.currentTimeMillis());
			tempDir.mkdirs();

			String safeDocNo = header.getDocumentNo() != null
					? header.getDocumentNo().replaceAll("[\\\\/:*?\"<>|]", "_")
					: String.valueOf(header.getZZ_LearnerAnnexure_ID());
			File pdfFile = new File(tempDir, "Learner_Annexure_" + safeDocNo + ".pdf");
			JasperExportManager.exportReportToPdfFile(print, pdfFile.getAbsolutePath());
			return pdfFile;
		}
		catch (Exception e)
		{
			log.severe("Failed to generate Learner Annexure PDF: " + e.getMessage());
			throw new AdempiereException("Failed to generate Learner Annexure PDF: " + e.getMessage(), e);
		}
	}

	/**
	 * Generates the Annexure PDF, attaches it to the header record, and emails all active
	 * organization contacts using formatted HTML.
	 */
	public static int attachPdfAndEmailOrganization(
			MZZLearnerAnnexure header, List<MZZLearnerAnnexureLine> lines)
	{
		File pdfFile = null;
		try
		{
			pdfFile = generateAnnexurePdf(header, lines);
			attachPdf(header, pdfFile);
			return emailOrganizationContacts(header, lines.size(), pdfFile);
		}
		finally
		{
			cleanupTempReportFile(pdfFile);
		}
	}

	private static void attachPdf(MZZLearnerAnnexure header, File pdfFile)
	{
		if (pdfFile == null || !pdfFile.exists())
		{
			return;
		}
		MAttachment attachment = MAttachment.get(
				header.getCtx(), header.get_Table_ID(), header.get_ID(), header.get_TrxName());
		if (attachment == null)
		{
			attachment = new MAttachment(
					header.getCtx(), header.get_Table_ID(), header.get_ID(),
					header.getZZ_LearnerAnnexure_UU(), header.get_TrxName());
		}
		attachment.addEntry(pdfFile);
		attachment.saveEx(header.get_TrxName());
	}

	private static int emailOrganizationContacts(
			MZZLearnerAnnexure header, int learnerCount, File pdfFile)
	{
		List<MUser> contacts = new Query(
				header.getCtx(), I_AD_User.Table_Name, I_AD_User.COLUMNNAME_C_BPartner_ID + "=?", header.get_TrxName())
				.setParameters(header.getC_BPartner_ID())
				.setClient_ID()
				.setOnlyActiveRecords(true)
				.list();

		Map<String, MUser> uniqueContacts = new LinkedHashMap<>();
		for (MUser contact : contacts)
		{
			String email = contact.getEMail();
			if (!Util.isEmpty(email, true))
			{
				uniqueContacts.putIfAbsent(email.trim().toLowerCase(), contact);
			}
		}
		if (uniqueContacts.isEmpty())
		{
			return 0;
		}

		MClient client = MClient.get(header.getCtx());
		int fromUserId = MSysConfig.getIntValue("FROM_EMAIL_USER_ID", 1000011, header.getAD_Client_ID());
		MUser fromUser = MUser.get(header.getCtx(), fromUserId);
		MBPartner org = new MBPartner(header.getCtx(), header.getC_BPartner_ID(), header.get_TrxName());
		String orgName = org.getName() != null ? org.getName() : "";
		String progName = MZZLearnerAnnexure.resolveProgrammeDisplayName(
				header.getCtx(), header.getZZ_Program_Master_Data_ID(), header.get_TrxName());
		String docNo = header.getDocumentNo() != null ? header.getDocumentNo() : "";

		String subject = "MQA Learner Annexure - " + docNo;
		String htmlBody = buildAnnexureHtmlBody(docNo, orgName, progName, learnerCount);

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
				if (client.sendEMailAttachments(fromUser, contact, subject, htmlBody, attachments, true))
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

	private static String buildAnnexureHtmlBody(
			String docNo, String orgName, String progName, int learnerCount)
	{
		return "<html><body style=\"font-family: Arial, sans-serif; font-size: 13px; color: #222222; line-height: 1.5;\">"
				+ "<p>Dear Stakeholder,</p>"
				+ "<p>Please find attached the Learner Annexure for your attention:</p>"
				+ "<table style=\"border-collapse: collapse; margin: 10px 0;\">"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Annexure No:</td><td style=\"padding: 4px 0;\">" + escapeHtml(docNo) + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Organisation:</td><td style=\"padding: 4px 0;\">" + escapeHtml(orgName) + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Programme:</td><td style=\"padding: 4px 0;\">" + escapeHtml(progName) + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Total Learners:</td><td style=\"padding: 4px 0;\">" + learnerCount + "</td></tr>"
				+ "</table>"
				+ "<p>Regards,<br/><strong>MQA Learning Programmes</strong></p>"
				+ "</body></html>";
	}

	private static String escapeHtml(String value)
	{
		if (value == null)
		{
			return "";
		}
		return value
				.replace("&", "&amp;")
				.replace("<", "&lt;")
				.replace(">", "&gt;")
				.replace("\"", "&quot;")
				.replace("'", "&#39;");
	}

	private static void cleanupTempReportFile(File pdfFile)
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

	private static List<Map<String, ?>> buildRows(
			MZZLearnerAnnexure header, List<MZZLearnerAnnexureLine> lines, SimpleDateFormat sdf)
	{
		List<Map<String, ?>> rows = new ArrayList<>();
		for (MZZLearnerAnnexureLine line : lines)
		{
			MZZLearnerDGProgramme reg = new MZZLearnerDGProgramme(
					header.getCtx(), line.getZZLearnerDGProgramme_ID(), header.get_TrxName());
			X_ZZLearner learner = reg.getZZLearner_ID() > 0
					? new X_ZZLearner(header.getCtx(), reg.getZZLearner_ID(), header.get_TrxName())
					: null;

			Timestamp startTs = reg.getZZCommencementDate();
			Timestamp endTs = reg.getZZCompletionDate();
			Timestamp regTs = reg.getZZRegistrationDate() != null
					? reg.getZZRegistrationDate()
					: reg.getZZ_DateRegistered();

			Map<String, Object> row = new HashMap<>();
			row.put("LineNo", line.getLineNo());
			row.put("LearnerName", ZZLearnerUtil.getLearnerFirstName(reg, learner));
			row.put("LearnerSurname", ZZLearnerUtil.getLearnerSurname(reg, learner));
			row.put("LearnerIDNo", ZZLearnerUtil.getIDOrPassportNo(reg, learner));
			row.put("ReferenceNo", line.getReferenceNo() != null ? line.getReferenceNo() : "");
			row.put("StartDate", startTs != null ? sdf.format(startTs) : "");
			row.put("EndDate", endTs != null ? sdf.format(endTs) : "");
			row.put("RegistrationDate", regTs != null ? sdf.format(regTs) : "");
			rows.add(row);
		}
		return rows;
	}

	private static JasperReport loadReport() throws Exception
	{
		try (InputStream jrxmlStream = LearnerAnnexureReportUtil.class.getResourceAsStream(REPORT_PATH + JRXML_NAME))
		{
			if (jrxmlStream == null)
			{
				throw new AdempiereException("Could not find " + JRXML_NAME + " on classpath.");
			}
			return JasperCompileManager.compileReport(jrxmlStream);
		}
	}
}
