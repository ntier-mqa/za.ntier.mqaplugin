package za.ntier.utils;

import java.io.File;
import java.io.InputStream;
import java.math.BigDecimal;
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
import org.compiere.util.Env;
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
import za.ntier.models.MZZLearnerClaim;
import za.ntier.models.MZZLearnerClaimLine;
import za.ntier.models.MZZLearnerDGProgramme;
import za.ntier.models.MZZTrancheLine;

/**
 * Generates the Learner Claim PDF from {@code LearnerClaim.jrxml}, attaches it to
 * {@code ZZ_LearnerClaim}, and emails organization contacts.
 */
public final class LearnerClaimReportUtil
{
	private static final CLogger log = CLogger.getCLogger(LearnerClaimReportUtil.class);
	private static final String REPORT_PATH = "/za/co/ntier/wsp_atr/report/jrxmls/";
	private static final String JRXML_NAME = "LearnerClaim.jrxml";

	private LearnerClaimReportUtil()
	{
	}

	/**
	 * Generates a PDF file for the given {@link MZZLearnerClaim} and its active lines.
	 */
	public static File generateClaimPdf(MZZLearnerClaim header, List<MZZLearnerClaimLine> lines)
	{
		if (header == null || lines == null || lines.isEmpty())
		{
			throw new AdempiereException("Cannot generate Claim PDF without header and claim lines.");
		}

		try
		{
			SimpleDateFormat sdf = new SimpleDateFormat("dd/MM/yyyy");
			MBPartner org = new MBPartner(header.getCtx(), header.getC_BPartner_ID(), header.get_TrxName());
			BigDecimal totalAmt = header.getTotalAmt() != null ? header.getTotalAmt() : Env.ZERO;

			Map<String, Object> params = new HashMap<>();
			params.put("DocumentNo", header.getDocumentNo());
			params.put("OrganisationName", org.getName() != null ? org.getName() : "");
			params.put("OrganisationSearchKey", org.getValue() != null ? org.getValue() : "");
			params.put("ProgrammeName", MZZLearnerAnnexure.resolveProgrammeDisplayName(
					header.getCtx(), header.getZZ_Program_Master_Data_ID(), header.get_TrxName()));
			params.put("DatePrinted", header.getDateTrx() != null ? sdf.format(header.getDateTrx()) : sdf.format(new Date()));
			params.put("TotalLearners", lines.size());
			params.put("TotalAmount", MZZTrancheLine.formatAmount(totalAmt));
			params.put("RESOURCE_DIR", "za/co/ntier/wsp_atr/report/jrxmls/");
			params.put(JRParameter.REPORT_CLASS_LOADER, LearnerClaimReportUtil.class.getClassLoader());

			URL headerUrl = LearnerClaimReportUtil.class.getResource(REPORT_PATH + "MQA_Address_Logo_Header.png");
			if (headerUrl != null)
			{
				params.put("HeaderImagePath", headerUrl);
			}
			URL footerUrl = LearnerClaimReportUtil.class.getResource(REPORT_PATH + "Footer_Mining_Future_Skills.png");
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
					"claim_" + header.getZZ_LearnerClaim_ID() + "_" + System.currentTimeMillis());
			tempDir.mkdirs();

			String safeDocNo = header.getDocumentNo() != null
					? header.getDocumentNo().replaceAll("[\\\\/:*?\"<>|]", "_")
					: String.valueOf(header.getZZ_LearnerClaim_ID());
			File pdfFile = new File(tempDir, "Learner_Claim_" + safeDocNo + ".pdf");
			JasperExportManager.exportReportToPdfFile(print, pdfFile.getAbsolutePath());
			return pdfFile;
		}
		catch (Exception e)
		{
			log.severe("Failed to generate Learner Claim PDF: " + e.getMessage());
			throw new AdempiereException("Failed to generate Learner Claim PDF: " + e.getMessage(), e);
		}
	}

	/**
	 * Generates the Claim PDF, attaches it to the header record, and emails all active
	 * organization contacts.
	 */
	public static int attachPdfAndEmailOrganization(
			MZZLearnerClaim header, List<MZZLearnerClaimLine> lines)
	{
		File pdfFile = null;
		try
		{
			pdfFile = generateClaimPdf(header, lines);
			attachPdf(header, pdfFile);
			return emailOrganizationContacts(header, lines.size(), pdfFile);
		}
		finally
		{
			cleanupTempReportFile(pdfFile);
		}
	}

	private static void attachPdf(MZZLearnerClaim header, File pdfFile)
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
					header.getZZ_LearnerClaim_UU(), header.get_TrxName());
		}
		attachment.addEntry(pdfFile);
		attachment.saveEx(header.get_TrxName());
	}

	private static int emailOrganizationContacts(
			MZZLearnerClaim header, int learnerCount, File pdfFile)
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
		String totalAmt = MZZTrancheLine.formatAmount(header.getTotalAmt());

		String subject = "MQA Learner Claim - " + docNo;
		String htmlBody = buildClaimHtmlBody(docNo, orgName, progName, learnerCount, totalAmt);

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
					log.warning("Failed to send Claim email to " + contact.getEMail());
				}
			}
			catch (Exception e)
			{
				log.warning("Error sending Claim email to " + contact.getEMail() + ": " + e.getMessage());
			}
		}
		return sent;
	}

	private static String buildClaimHtmlBody(
			String docNo, String orgName, String progName, int learnerCount, String totalAmt)
	{
		return "<html><body style=\"font-family: Arial, sans-serif; font-size: 13px; color: #222222; line-height: 1.5;\">"
				+ "<p>Dear Stakeholder,</p>"
				+ "<p>Please find attached the Learner Claim for your review, signature, and upload:</p>"
				+ "<table style=\"border-collapse: collapse; margin: 10px 0;\">"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Claim No:</td><td style=\"padding: 4px 0;\">" + escapeHtml(docNo) + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Organisation:</td><td style=\"padding: 4px 0;\">" + escapeHtml(orgName) + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Programme:</td><td style=\"padding: 4px 0;\">" + escapeHtml(progName) + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Total Learners:</td><td style=\"padding: 4px 0;\">" + learnerCount + "</td></tr>"
				+ "<tr><td style=\"padding: 4px 12px 4px 0; font-weight: bold;\">Total Amount:</td><td style=\"padding: 4px 0;\">" + escapeHtml(totalAmt) + "</td></tr>"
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
			MZZLearnerClaim header, List<MZZLearnerClaimLine> lines, SimpleDateFormat sdf)
	{
		List<Map<String, ?>> rows = new ArrayList<>();
		for (MZZLearnerClaimLine line : lines)
		{
			MZZLearnerDGProgramme reg = new MZZLearnerDGProgramme(
					header.getCtx(), line.getZZLearnerDGProgramme_ID(), header.get_TrxName());
			X_ZZLearner learner = reg.getZZLearner_ID() > 0
					? new X_ZZLearner(header.getCtx(), reg.getZZLearner_ID(), header.get_TrxName())
					: null;

			Timestamp dueTs = line.getDueDate();

			Map<String, Object> row = new HashMap<>();
			row.put("LineNo", line.getLineNo());
			row.put("LearnerName", ZZLearnerUtil.getLearnerFirstName(reg, learner));
			row.put("LearnerSurname", ZZLearnerUtil.getLearnerSurname(reg, learner));
			row.put("LearnerIDNo", ZZLearnerUtil.getIDOrPassportNo(reg, learner));
			row.put("ReferenceNo", line.getReferenceNo() != null ? line.getReferenceNo() : "");
			row.put("Tranche", line.getZZ_Tranche());
			row.put("DueDate", dueTs != null ? sdf.format(dueTs) : "");
			row.put("Amount", MZZTrancheLine.formatAmount(line.getAmount()));
			rows.add(row);
		}
		return rows;
	}

	private static JasperReport loadReport() throws Exception
	{
		try (InputStream jrxmlStream = LearnerClaimReportUtil.class.getResourceAsStream(REPORT_PATH + JRXML_NAME))
		{
			if (jrxmlStream == null)
			{
				throw new AdempiereException("Could not find " + JRXML_NAME + " on classpath.");
			}
			return JasperCompileManager.compileReport(jrxmlStream);
		}
	}
}
