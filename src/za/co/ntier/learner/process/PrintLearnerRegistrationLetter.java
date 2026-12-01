package za.co.ntier.learner.process;

import java.io.File;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

import org.adempiere.base.annotation.Process;
import org.adempiere.exceptions.AdempiereException;
import org.compiere.process.ProcessInfoParameter;
import org.compiere.process.SvrProcess;
import org.compiere.util.Util;

import za.co.ntier.api.model.I_ZZLearner;
import za.co.ntier.api.model.I_ZZLearnerDGProgramme;
import za.ntier.utils.ZZLearnerUtil;

/**
 * Generates Registration Confirmation Letter PDFs for learners selected on the Learner Dashboard,
 * combining learners with the same Company and Programme into one letter.
 */
@Process(name = "za.co.ntier.learner.process.PrintLearnerRegistrationLetter")
public class PrintLearnerRegistrationLetter extends SvrProcess
{
	public static final String PARAM_LEARNER_IDS = "ZZLearner_IDs";
	public static final String PARAM_REGISTRATION_IDS = "ZZLearnerDGProgramme_IDs";

	private String p_LearnerIds = "";
	private String p_RegistrationIds = "";

	@Override
	protected void prepare()
	{
		for (ProcessInfoParameter para : getParameter())
		{
			if (para.getParameter() == null)
			{
				continue;
			}
			if (PARAM_REGISTRATION_IDS.equals(para.getParameterName()))
			{
				p_RegistrationIds = para.getParameterAsString();
			}
			else if (PARAM_LEARNER_IDS.equals(para.getParameterName()))
			{
				p_LearnerIds = para.getParameterAsString();
			}
		}
	}

	@Override
	protected String doIt() throws Exception
	{
		List<Integer> registrationIds = parseIds(p_RegistrationIds, I_ZZLearnerDGProgramme.COLUMNNAME_ZZLearnerDGProgramme_ID);
		List<File> pdfFiles;
		if (!registrationIds.isEmpty())
		{
			pdfFiles = ZZLearnerUtil.generateRegistrationConfirmationLetterPdfsByRegistrationIds(
					getCtx(), registrationIds, get_TrxName());
		}
		else
		{
			List<Integer> learnerIds = parseIds(p_LearnerIds, I_ZZLearner.COLUMNNAME_ZZLearner_ID);
			if (learnerIds.isEmpty() && getRecord_ID() > 0)
			{
				learnerIds.add(getRecord_ID());
			}
			if (learnerIds.isEmpty())
			{
				throw new AdempiereException("Please select at least one learner to print the Registration Letter.");
			}
			pdfFiles = ZZLearnerUtil.generateRegistrationConfirmationLetterPdfs(getCtx(), learnerIds, get_TrxName());
		}

		if (pdfFiles == null || pdfFiles.isEmpty())
		{
			throw new AdempiereException("No Registration Confirmation Letter PDFs were generated.");
		}
		getProcessInfo().setSerializableObject(new ArrayList<>(pdfFiles));
		getProcessInfo().setExportFile(pdfFiles.get(0));
		getProcessInfo().setExportFileExtension("pdf");
		return "Generated " + pdfFiles.size() + " Registration Confirmation Letter PDF(s).";
	}

	private static List<Integer> parseIds(String rawIds, String columnName)
	{
		if (Util.isEmpty(rawIds, true))
		{
			return new ArrayList<>();
		}

		Set<Integer> ids = new LinkedHashSet<>();
		for (String token : rawIds.split(","))
		{
			String trimmed = token.trim();
			if (trimmed.isEmpty())
			{
				continue;
			}
			try
			{
				int id = Integer.parseInt(trimmed);
				if (id > 0)
				{
					ids.add(id);
				}
			}
			catch (NumberFormatException e)
			{
				throw new AdempiereException("Invalid " + columnName + " value: " + trimmed);
			}
		}
		return new ArrayList<>(ids);
	}
}
