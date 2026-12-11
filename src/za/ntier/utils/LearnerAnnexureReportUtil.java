package za.ntier.utils;

import java.io.File;
import java.io.InputStream;
import java.net.URL;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.adempiere.exceptions.AdempiereException;
import org.compiere.model.MBPartner;
import org.compiere.util.CLogger;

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
