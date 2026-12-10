package za.ntier.modelvalidator;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.compiere.model.MBPartner;
import org.compiere.model.MBPartnerLocation;
import org.compiere.model.MClient;
import org.compiere.model.MLocation;
import org.compiere.model.MMailText;
import org.compiere.model.MNote;
import org.compiere.model.MPaySelectionCheck;
import org.compiere.model.MSequence;
import org.compiere.model.MSysConfig;
import org.compiere.model.MTable;
import org.compiere.model.MAttachment;
import org.compiere.model.MUser;
import org.compiere.model.ModelValidationEngine;
import org.compiere.model.ModelValidator;
import org.compiere.model.PO;
import org.compiere.model.Query;
import org.compiere.model.X_C_BPartner_Location;
import org.compiere.util.CLogger;
import org.compiere.util.DB;
import org.compiere.util.Env;
import org.compiere.util.Util;

import net.sf.jasperreports.engine.JREmptyDataSource;
import net.sf.jasperreports.engine.JasperExportManager;
import net.sf.jasperreports.engine.JasperFillManager;
import net.sf.jasperreports.engine.JasperPrint;
import net.sf.jasperreports.engine.data.JRMapCollectionDataSource;
import za.co.ntier.api.model.I_ZZAssessorPerson;
import za.co.ntier.api.model.I_ZZLinkAssessorQualification;
import za.co.ntier.api.model.I_ZZLinkAssessorSkillsProgramme;
import za.co.ntier.api.model.I_ZZQctoQualification;
import za.co.ntier.api.model.I_ZZQctoSkillsProgramme;
import za.co.ntier.api.model.I_ZZQualification;
import za.co.ntier.api.model.I_ZZSkillsProgramme;
import za.co.ntier.api.model.I_ZZ_Allocations;
import za.co.ntier.api.model.I_ZZ_NAMB_Alloc_TTC;
import za.co.ntier.api.model.I_ZZ_NAMB_Alloc_Trades;
import za.co.ntier.api.model.I_ZZ_QCTO_Alloc_AC;
import za.co.ntier.api.model.I_ZZ_QCTO_Alloc_OC;
import za.co.ntier.api.model.I_ZZ_QCTO_Alloc_Skills;
import za.co.ntier.api.model.I_ZZ_WPA_Application;
import za.co.ntier.api.model.MUser_New;
import za.co.ntier.api.model.X_ZZAssessorPerson;
import za.co.ntier.api.model.X_ZZAssessorPerson_v;
import za.co.ntier.api.model.X_ZZLinkAssessorQualification;
import za.co.ntier.api.model.X_ZZ_Allocations;
import za.co.ntier.api.model.X_ZZ_QAAuditAllocations;
import za.co.ntier.api.model.X_ZZOrganisationLinkage;
import za.co.ntier.api.model.I_ZZOrganisationLinkage;
import za.co.ntier.wsp_atr.form.WspAtrSubmittedADForm;
import za.co.ntier.wsp_atr.models.X_ZZ_WSP_ATR_Submitted;
import za.co.ntier.api.model.X_ZZ_WPA_Application;

public class NtierModelValidator implements ModelValidator
{
	private static CLogger	log				= CLogger.getCLogger(NtierModelValidator.class);
	private static final String ASSESSOR_APPROVAL_MAIL_TEMPLATE_UU = "fa008fdb-5ba8-4f28-87d5-8b15bfdb6e1f";
	private static final String ASSESSOR_APPROVED_MAIL_TEMPLATE_UU = "9f932747-a3e7-48ad-9c9f-5527b43c164d";
	private static final String MODERATOR_APPROVAL_MAIL_TEMPLATE_UU = "2355edbe-87d9-4a6f-b4d3-1ac733521a27";
	private static final String MODERATOR_APPROVED_MAIL_TEMPLATE_UU = "f8af2182-e4be-405a-9648-12fb4e1464f0";
	private static final String ASSESSOR_NOT_RECOMMENDED_MAIL_TEMPLATE_UU = "e9750b7e-5ccd-4e56-8c0f-e0f9d74bbdd2";
	private static final String MODERATOR_NOT_RECOMMENDED_MAIL_TEMPLATE_UU = "9b1d46cd-80bd-4014-8c7e-eaf8ba948057";
	private static final String ASSESSOR_SCOPE_EXT_APPROVAL_MAIL_TEMPLATE_UU = "ac15f34e-2327-4bf0-b8b6-c8ee9f03de77";
	private static final String ASSESSOR_SCOPE_EXT_APPROVED_MAIL_TEMPLATE_UU = "2da3098e-4e74-4881-88bb-cc91c6dc37d9";
	private static final String MODERATOR_SCOPE_EXT_APPROVAL_MAIL_TEMPLATE_UU = "384532c5-b0f5-43bd-a712-fa87fdaf0499";
	private static final String MODERATOR_SCOPE_EXT_APPROVED_MAIL_TEMPLATE_UU = "e27ca630-dd33-4946-af9f-cc16a4bf2d7b";
	private static final String ASSESSOR_SCOPE_EXT_NOT_RECOMMENDED_MAIL_TEMPLATE_UU = "5d83ad12-003b-4401-afa2-f244979b3553";
	private static final String MODERATOR_SCOPE_EXT_NOT_RECOMMENDED_MAIL_TEMPLATE_UU = "ee081c70-ea83-44b4-950a-7293e8f28c29";
	private int				m_AD_Client_ID	= -1;
	private static final String ROLE_MGR_QA_AI = "635702d2-8ffb-4a31-a585-d2960d86383c";
	private static final String ROLE_ASSESSOR = "Assessor";
	private static final String ROLE_MODERATOR = "Moderator";
	private static final String LOC_BUSINESS_ADDRESS = "Business Address";
	private static final String MQA_REPORT_JRXML_PATH = "MQA_REPORT_JRXML_PATH";

	@Override
	public void initialize(ModelValidationEngine engine, MClient client)
	{
		if (client != null)
		{
			m_AD_Client_ID = client.getAD_Client_ID();
		}
		engine.addModelChange(X_ZZ_WPA_Application.Table_Name, this);
		engine.addModelChange(X_ZZAssessorPerson.Table_Name, this);
		
		engine.addModelChange(X_ZZ_Allocations.Table_Name, this);
		engine.addModelChange(X_ZZ_QAAuditAllocations.Table_Name, this);

		// ZZ_Parent_Uploads decides which children a parent uploads/submits for. The resulting
		// sub levy org links are only built when a Submitted record is created, so without this
		// hook a later change to the flag (or to the linkage itself) would never reach
		// ZZ_WSP_ATR_Sub_Levy_Orgs and the parent's consolidation would silently go stale.
		engine.addModelChange(X_ZZOrganisationLinkage.Table_Name, this);

		// The Prepared Payment tab is editable while Processed=N so the Reverse Selected Payment(s)
		// toolbar button can be used (202609091200_PrepPaymentTabReadOnlyLogic). That also enables the
		// tab's Delete button, which would remove the check but leave its C_PaySelectionLine rows
		// pointing at a deleted record and still Processed=Y. Block that path.
		engine.addModelChange(MPaySelectionCheck.Table_Name, this);
	}

	@Override
	public int getAD_Client_ID()
	{
		return m_AD_Client_ID;
	}

	@Override
	public String login(int AD_Org_ID, int AD_Role_ID, int AD_User_ID)
	{
		return null;
	}

	@Override
	public String modelChange(PO po, int type) throws Exception
	{
		if (type == ModelValidator.TYPE_BEFORE_DELETE && MPaySelectionCheck.Table_Name.equals(po.get_TableName()))
		{
			String error = checkPaySelectionCheckDelete(po);
			if (error != null)
				return error;
		}

		if (type == ModelValidator.TYPE_BEFORE_CHANGE && X_ZZ_WPA_Application.Table_Name.equals(po.get_TableName()))
		{
			var ColStatus = I_ZZ_WPA_Application.COLUMNNAME_ZZ_DocStatus;
			var ColWpaNumber = I_ZZ_WPA_Application.COLUMNNAME_ZZ_WPA_Number;

			if (po.is_ValueChanged(ColStatus))
			{
				var newStatus = po.get_ValueAsString(ColStatus);
				if (X_ZZ_WPA_Application.ZZ_DOCSTATUS_Approved.equals(newStatus))
				{
					var currentValue = po.get_ValueAsString(ColWpaNumber);
					if (Util.isEmpty(currentValue))
					{
						var nextSeqNo = MSequence.getDocumentNo(
																	po.getAD_Client_ID(),
																	X_ZZ_WPA_Application.Table_Name,
																	po.get_TrxName(),
																	po);
						if (!Util.isEmpty(nextSeqNo))
						{
							var dateStr = LocalDateTime.now().format(DateTimeFormatter.ofPattern("ddMMyy"));
							var wpaNumber = "16/MQA/WPA/" + nextSeqNo + "/" + dateStr;
							po.set_ValueNoCheck(ColWpaNumber, wpaNumber);
						}
						else
						{
							log.severe("Failed to fetch sequence for ZZ_WPA_Application. Ensure AD_Sequence is configured.");
						}
					}
				}
			}
		}

		if (type == ModelValidator.TYPE_AFTER_CHANGE && X_ZZ_WPA_Application.Table_Name.equals(po.get_TableName()))
		{
			var ColStatus = I_ZZ_WPA_Application.COLUMNNAME_ZZ_DocStatus;

			if (po.is_ValueChanged(ColStatus))
			{
				var newStatus = po.get_ValueAsString(ColStatus);
				if (X_ZZ_WPA_Application.ZZ_DOCSTATUS_Approved.equals(newStatus))
				{
					// Generate WPA Approval Letter
					generateAndSendWPAApprovalLetter((X_ZZ_WPA_Application) po);
				}
			}
		}
		
		if (type == ModelValidator.TYPE_AFTER_CHANGE && X_ZZAssessorPerson.Table_Name.equals(po.get_TableName()))
		{
			var ColStatus = I_ZZAssessorPerson.COLUMNNAME_ZZ_DocStatus;

			if (po.is_ValueChanged(ColStatus))
			{
				var newStatus = po.get_ValueAsString(ColStatus);
				var assessorPerson = new X_ZZAssessorPerson(po.getCtx(), po.get_ID(), po.get_TrxName());
				
				String regTypeStr = assessorPerson.getZZRegistrationType() != null ? assessorPerson.getZZRegistrationType() : X_ZZAssessorPerson.ZZREGISTRATIONTYPE_Registration;
				String regTypeLowerStr = regTypeStr.toLowerCase();
				
				if (X_ZZAssessorPerson.ZZ_DOCSTATUS_Approved.equals(newStatus))
				{
					var now = LocalDateTime.now();
					assessorPerson.setStartDate(Timestamp.valueOf(now));
					assessorPerson.setEndDate(Timestamp.valueOf(now.plusYears(3))); // Set end date
																					// to 3 year
																					// from now

					boolean generateRegistrationNo = false;
					if (ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole()) && Util.isEmpty(assessorPerson.getZZ_Assessor()))
						generateRegistrationNo = true;
					else if (ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()) && Util.isEmpty(assessorPerson.getZZ_Moderator()))
						generateRegistrationNo = true;

					if (generateRegistrationNo)
					{
						int parentId = assessorPerson.getParent_ID();
						if (parentId > 0)
						{
							// It's a scope extension, copy from parent
							X_ZZAssessorPerson parentPerson = new X_ZZAssessorPerson(po.getCtx(), parentId, po.get_TrxName());
							if (parentPerson != null)
							{
								assessorPerson.setZZ_Assessor(parentPerson.getZZ_Assessor());
								assessorPerson.setZZ_Moderator(parentPerson.getZZ_Moderator());
							}
						}
						else
						{
							// New registration or Re-registration
							var dateStr = now.format(DateTimeFormatter.ofPattern("ddMMyy"));
							boolean numberGenerated = false;

							if (X_ZZAssessorPerson.ZZREGISTRATIONTYPE_Re_Registration.equals(assessorPerson.getZZRegistrationType()))
							{
								String oldRegNo = null;
								Query oldAssessorQuery = new Query(	po.getCtx(), X_ZZAssessorPerson.Table_Name,
																	"AD_User_ID=? AND ZZAssessorRole=? AND ZZ_DocStatus='AP' AND ZZAssessorPerson_ID != ?", po
																																								.get_TrxName());
								oldAssessorQuery.setParameters(assessorPerson.getAD_User_ID(), assessorPerson.getZZAssessorRole(), assessorPerson.get_ID());
								oldAssessorQuery.setOrderBy("Created DESC");
								X_ZZAssessorPerson oldAssessor = oldAssessorQuery.first();
								if (oldAssessor != null)
								{
									oldRegNo = ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole()) ? oldAssessor.getZZ_Assessor()
																										: oldAssessor.getZZ_Moderator();
								}

								if (!Util.isEmpty(oldRegNo))
								{
									int lastSlash = oldRegNo.lastIndexOf("/");
									if (lastSlash > 0)
									{
										String newRegNo = oldRegNo.substring(0, lastSlash + 1) + dateStr;
										if (ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole()))
										{
											assessorPerson.setZZ_Assessor(newRegNo);
											numberGenerated = true;
										}
										else if (ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()))
										{
											assessorPerson.setZZ_Moderator(newRegNo);
											numberGenerated = true;
										}
									}
								}
							}

							if (!numberGenerated)
							{
								var assDocNo = assessorPerson.getDocumentNo();
								if (!Util.isEmpty(assDocNo))
								{
									if (ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole()))
									{
										var assessorNo = "16/ASS/" + assDocNo + "/" + dateStr;
										assessorPerson.setZZ_Assessor(assessorNo);
									}
									else if (ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()))
									{
										var moderatorNo = "16/MOD/" + assDocNo + "/" + dateStr;
										assessorPerson.setZZ_Moderator(moderatorNo);
									}
								}
							}
						}
					}

					assessorPerson.saveEx();

					// Send email after approval
					int assessorUserId = assessorPerson.getAD_User_ID();
					if (assessorUserId > 0)
					{
						MUser_New assessorUser = new MUser_New(po.getCtx(), assessorUserId, po.get_TrxName());
						String assessorEmail = assessorUser.getEMail();

						// Fetch the SDP user (creator of the document) for notification purposes
						int createdByUserId = assessorPerson.getCreatedBy();
						MUser_New createdByUser = new MUser_New(po.getCtx(), createdByUserId, po.get_TrxName());
						String sdpEmail = createdByUser.getEMail();

						if (!Util.isEmpty(assessorEmail) || !Util.isEmpty(sdpEmail))
						{
							String fName = assessorUser.getZZFirstName() != null ? assessorUser.getZZFirstName().trim() : "";
							String sName = assessorUser.getZZSurname() != null ? assessorUser.getZZSurname().trim() : "";
							String assessorNameStr = (fName + " " + sName).replaceAll("\\s+", " ").trim();
							if (Util.isEmpty(assessorNameStr))
								assessorNameStr = "";

							String zzAssessor = assessorPerson.getZZ_Assessor();
							if (zzAssessor == null)
								zzAssessor = "";

							String zzModerator = assessorPerson.getZZ_Moderator();
							if (zzModerator == null)
								zzModerator = "";

							boolean isScopeExt = assessorPerson.getParent_ID() > 0;
							String templateUU = ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole())
									? (isScopeExt ? ASSESSOR_SCOPE_EXT_APPROVED_MAIL_TEMPLATE_UU : ASSESSOR_APPROVED_MAIL_TEMPLATE_UU)
									: (isScopeExt ? MODERATOR_SCOPE_EXT_APPROVED_MAIL_TEMPLATE_UU : MODERATOR_APPROVED_MAIL_TEMPLATE_UU);

							var approvedMailTemplate = (MMailText) new Query(po.getCtx(), MMailText.Table_Name, "R_MailText_UU=?", po.get_TrxName())
																																					.setParameters(templateUU)
																																					.first();

							if (approvedMailTemplate != null)
							{
								// For scope extensions, dates come from the original (parent) registration record
								X_ZZAssessorPerson dateSourcePerson = assessorPerson;
								if (isScopeExt)
								{
									X_ZZAssessorPerson parentForDate = new X_ZZAssessorPerson(po.getCtx(), assessorPerson.getParent_ID(), po.get_TrxName());
									if (parentForDate != null && parentForDate.get_ID() > 0)
										dateSourcePerson = parentForDate;
								}

								String startDateStr = "";
								if (dateSourcePerson.getStartDate() != null)
									startDateStr = new SimpleDateFormat("dd MMMM yyyy").format(dateSourcePerson.getStartDate());

								String endDateStr = "";
								if (dateSourcePerson.getEndDate() != null)
									endDateStr = new SimpleDateFormat("dd MMMM yyyy").format(dateSourcePerson.getEndDate());

								// Derive SDP Admin short name (first name of the createdBy user) for scope ext salutation
								String sdpAdminShortName = createdByUser.getZZFirstName() != null ? createdByUser.getZZFirstName().trim() : createdByUser.getName().trim();

								String qualifications = fetchRecommendedItems(assessorPerson, I_ZZLinkAssessorQualification.Table_Name,
																			I_ZZQualification.Table_Name, I_ZZQualification.COLUMNNAME_ZZQualification_ID,
																			I_ZZLinkAssessorQualification.COLUMNNAME_ZZ_isRecommended, I_ZZQualification.COLUMNNAME_ZZSaqaQualificationCode, I_ZZQualification.COLUMNNAME_ZZSaqaQualificationTitle, po.get_TrxName());
								
								String qctoQuals = fetchRecommendedItems(assessorPerson, I_ZZLinkAssessorQualification.Table_Name,
																			I_ZZQctoQualification.Table_Name, I_ZZQctoQualification.COLUMNNAME_ZZQctoQualification_ID,
																			I_ZZLinkAssessorQualification.COLUMNNAME_ZZ_isRecommended, I_ZZQctoQualification.COLUMNNAME_ZZSaqaQualificationCode, I_ZZQctoQualification.COLUMNNAME_ZZSaqaQualificationTitle, po.get_TrxName());
								
								if (!Util.isEmpty(qctoQuals)) {
									qualifications = Util.isEmpty(qualifications) ? qctoQuals : qualifications + "<br>" + qctoQuals;
								}

								String skillsProgrammes = fetchRecommendedItems(assessorPerson, I_ZZLinkAssessorSkillsProgramme.Table_Name,
																			I_ZZSkillsProgramme.Table_Name, I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgramme_ID,
																			I_ZZLinkAssessorSkillsProgramme.COLUMNNAME_ZZ_isRecommended, I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeCode, I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeTitle, po.get_TrxName());

								String qctoSkills = fetchRecommendedItems(assessorPerson, I_ZZLinkAssessorSkillsProgramme.Table_Name,
																			I_ZZQctoSkillsProgramme.Table_Name, I_ZZQctoSkillsProgramme.COLUMNNAME_ZZQctoSkillsProgramme_ID,
																			I_ZZLinkAssessorSkillsProgramme.COLUMNNAME_ZZ_isRecommended, I_ZZQctoSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeCode, I_ZZQctoSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeTitle, po.get_TrxName());

								if (!Util.isEmpty(qctoSkills)) {
									skillsProgrammes = Util.isEmpty(skillsProgrammes) ? qctoSkills : skillsProgrammes + "<br>" + qctoSkills;
								}

								String subject = approvedMailTemplate.getMailHeader();
								String msgBody = approvedMailTemplate.getMailText(true);

								if (subject != null)
								{
									subject = subject.replace("@RegistrationType@", regTypeStr);
									subject = subject.replace("@registrationType@", regTypeLowerStr);
								}

								if (msgBody != null)
								{
									msgBody = msgBody.replace("@AssessorName@", assessorNameStr);
									msgBody = msgBody.replace("@ModeratorName@", assessorNameStr);
									msgBody = msgBody.replace("@ZZ_Assessor@", zzAssessor);
									msgBody = msgBody.replace("@ZZ_Moderator@", zzModerator);
									msgBody = msgBody.replace("@StartDate@", startDateStr);
									msgBody = msgBody.replace("@EndDate@", endDateStr);
									msgBody = msgBody.replace("@Qualifications@", qualifications);
									msgBody = msgBody.replace("@SkillsProgrammes@", skillsProgrammes);
									msgBody = msgBody.replace("@RegistrationType@", regTypeStr);
									msgBody = msgBody.replace("@registrationType@", regTypeLowerStr);
								}

								MClient client = MClient.get(po.getCtx(), po.getAD_Client_ID());
								
								if (!Util.isEmpty(sdpEmail))
								{
									File pdfAttachment = null;
									try
									{
										HashMap<String, Object> jasperParams = new HashMap<>();
										String reportPath = MSysConfig.getValue(MQA_REPORT_JRXML_PATH, "/za/co/ntier/wsp_atr/report/jrxmls/", po.getAD_Client_ID());
										if (!reportPath.endsWith("/")) reportPath += "/";
										jasperParams.put("RegistrationType", regTypeStr);
										jasperParams.put("HeaderImagePath", NtierModelValidator.class.getResource(reportPath + "MQA_Address_Logo_Header.png"));
										jasperParams.put("FooterImagePath", NtierModelValidator.class.getResource(reportPath + "MQA-Footer-Asse-Mod-Approval.png"));
										jasperParams.put("AssessorFullName", (assessorNameStr).trim());
										jasperParams.put("IDNumber", assessorUser.getZZ_ID_Passport_No() != null	? assessorUser.getZZ_ID_Passport_No()
																													: assessorUser.getZZOtherIDNo());
										
										MBPartner bp = (MBPartner) createdByUser.getC_BPartner();
										String bpName = bp != null ? bp.getName() : "";

										jasperParams.put("SDPName", bpName);

										X_C_BPartner_Location bpLoc = (X_C_BPartner_Location) MTable.get(Env.getCtx(), X_C_BPartner_Location.Table_ID).getPO(
																																								"C_BPartner_ID = "
																																								+ bp.getC_BPartner_ID(),
																																								null);

										String locationStr = "";
										if (bpLoc != null)
										{
											MLocation loc = MLocation.get(po.getCtx(), bpLoc.getC_Location_ID(), po.get_TrxName());
											if (loc != null)
												locationStr = loc.toString();
										}
										jasperParams.put("SDPLinkedBPLocation", locationStr);
										jasperParams.put("AssessorShortName", (fName).trim());
										jasperParams.put("SDPAdminShortName", sdpAdminShortName);
										jasperParams.put("RegistrationNumber", Util.isEmpty(zzAssessor) ? zzModerator : zzAssessor);
										jasperParams.put("DateOfRegistration", startDateStr);
										jasperParams.put("EndDate", endDateStr);
										jasperParams.put("Qualifications", qualifications);
										jasperParams.put("SkillsProgrammes", skillsProgrammes);
										jasperParams.put("AnnexureDataSource", buildAnnexureDataSource(assessorPerson, po.get_TrxName()));

										String letterPrefix;
										String jasperName;
										String fileRegType = X_ZZAssessorPerson.ZZREGISTRATIONTYPE_Re_Registration.equals(regTypeStr) ? "Re_Registration_" : "";
										if (isScopeExt)
										{
											letterPrefix = ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()) ? "Moderator_ScopeExt_Approval_Letter"
																																	: "Assessor_ScopeExt_Approval_Letter";
											jasperName = ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()) ? "ModeratorScopeExtApprovalLetter"
																																	: "AssessorScopeExtApprovalLetter";
										}
										else
										{
											letterPrefix = ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()) ? "Moderator_" + fileRegType + "Approval_Letter"
																																	: "Assessor_" + fileRegType + "Approval_Letter";
											jasperName = ROLE_MODERATOR.equals(assessorPerson.getZZAssessorRole()) ? "ModeratorApprovalLetter"
																																	: "AssessorApprovalLetter";
										}

										try (InputStream jasperStream = NtierModelValidator.class
																									.getResourceAsStream(reportPath + jasperName + ".jasper"))
										{
											if (jasperStream == null)
												throw new IOException(jasperName + ".jasper not found on classpath");

											JasperPrint jasperPrint = JasperFillManager.fillReport(
																									jasperStream, jasperParams, new JREmptyDataSource(1));

											File tempDir = new File(System.getProperty("java.io.tmpdir"), "approval_" + System.currentTimeMillis());
											tempDir.mkdirs();
											pdfAttachment = new File(tempDir, letterPrefix + ".pdf");
											JasperExportManager.exportReportToPdfFile(
																						jasperPrint, pdfAttachment.getAbsolutePath());
										}

										client.sendEMail(sdpEmail, subject, msgBody, pdfAttachment, approvedMailTemplate.isHtml());
									}
									catch (Exception pdfEx)
									{
										log.severe("Failed to generate approval letter PDF: " + pdfEx.getMessage());
										client.sendEMail(sdpEmail, subject, msgBody, null, approvedMailTemplate.isHtml());
									}
									finally
									{
										if (pdfAttachment != null && pdfAttachment.exists())
										{
											File parentDir = pdfAttachment.getParentFile();
											pdfAttachment.delete();
											if (parentDir != null && parentDir.exists() && parentDir.getName().startsWith("approval_"))
												parentDir.delete();
										}
									}
								}


							}
							else
							{
								log.severe("Mail template could not be found for approved assessor/moderator email.");
							}
						}
					}
				}

				if (X_ZZAssessorPerson.ZZ_DOCSTATUS_Approved.equals(newStatus) || X_ZZAssessorPerson.ZZ_DOCSTATUS_NotApproved.equals(newStatus))
				{
					String notRecQuals = fetchNotRecommendedItems(assessorPerson, I_ZZLinkAssessorQualification.Table_Name,
																	I_ZZQualification.Table_Name, I_ZZQualification.COLUMNNAME_ZZQualification_ID,
																	I_ZZLinkAssessorQualification.COLUMNNAME_ZZ_isRecommended,
																	I_ZZQualification.COLUMNNAME_ZZSaqaQualificationCode, I_ZZQualification.COLUMNNAME_ZZSaqaQualificationTitle, po.get_TrxName());

					String notRecQctoQuals = fetchNotRecommendedItems(assessorPerson, I_ZZLinkAssessorQualification.Table_Name,
																		I_ZZQctoQualification.Table_Name,
																		I_ZZQctoQualification.COLUMNNAME_ZZQctoQualification_ID,
																		I_ZZLinkAssessorQualification.COLUMNNAME_ZZ_isRecommended,
																		I_ZZQctoQualification.COLUMNNAME_ZZSaqaQualificationCode, I_ZZQctoQualification.COLUMNNAME_ZZSaqaQualificationTitle, po.get_TrxName());

					if (!Util.isEmpty(notRecQctoQuals))
					{
						notRecQuals = Util.isEmpty(notRecQuals) ? notRecQctoQuals : notRecQuals + "<br>" + notRecQctoQuals;
					}

					String notRecSkills = fetchNotRecommendedItems(assessorPerson, I_ZZLinkAssessorSkillsProgramme.Table_Name,
																	I_ZZSkillsProgramme.Table_Name, I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgramme_ID,
																	I_ZZLinkAssessorSkillsProgramme.COLUMNNAME_ZZ_isRecommended,
																	I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeCode, I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeTitle, po.get_TrxName());

					String notRecQctoSkills = fetchNotRecommendedItems(assessorPerson, I_ZZLinkAssessorSkillsProgramme.Table_Name,
																		I_ZZQctoSkillsProgramme.Table_Name,
																		I_ZZQctoSkillsProgramme.COLUMNNAME_ZZQctoSkillsProgramme_ID,
																		I_ZZLinkAssessorSkillsProgramme.COLUMNNAME_ZZ_isRecommended,
																		I_ZZQctoSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeCode, I_ZZQctoSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeTitle, po.get_TrxName());

					if (!Util.isEmpty(notRecQctoSkills))
					{
						notRecSkills = Util.isEmpty(notRecSkills) ? notRecQctoSkills : notRecSkills + "<br>" + notRecQctoSkills;
					}

					if (!Util.isEmpty(notRecQuals) || !Util.isEmpty(notRecSkills))
					{
						int assessorUserIdNotRec = assessorPerson.getAD_User_ID();
						if (assessorUserIdNotRec > 0)
						{
							MUser_New assessorUser = new MUser_New(po.getCtx(), assessorUserIdNotRec, po.get_TrxName());

							int createdByUserId = assessorPerson.getCreatedBy();
							MUser_New createdByUser = new MUser_New(po.getCtx(), createdByUserId, po.get_TrxName());
							String recipientEmail = createdByUser.getEMail();

							if (!Util.isEmpty(recipientEmail))
							{
								boolean isScopeExt = assessorPerson.getParent_ID() > 0;
								String notRecTemplateUU = ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole())
										? (isScopeExt ? ASSESSOR_SCOPE_EXT_NOT_RECOMMENDED_MAIL_TEMPLATE_UU : ASSESSOR_NOT_RECOMMENDED_MAIL_TEMPLATE_UU)
										: (isScopeExt ? MODERATOR_SCOPE_EXT_NOT_RECOMMENDED_MAIL_TEMPLATE_UU : MODERATOR_NOT_RECOMMENDED_MAIL_TEMPLATE_UU);

								var notRecMailTemplate = (MMailText) new Query(po.getCtx(), MMailText.Table_Name, "R_MailText_UU=?", po.get_TrxName())
																																						.setParameters(notRecTemplateUU)
																																						.first();

								if (notRecMailTemplate != null)
								{
									String fName = assessorUser.getZZFirstName() != null ? assessorUser.getZZFirstName().trim() : "";
									String sName = assessorUser.getZZSurname() != null ? assessorUser.getZZSurname().trim() : "";
									String assessorNameStr = (fName + " " + sName).replaceAll("\\s+", " ").trim();
									if (Util.isEmpty(assessorNameStr))
										assessorNameStr = "";

									String zzAssessor = assessorPerson.getZZ_Assessor();
									if (zzAssessor == null)
										zzAssessor = "";

									String zzModerator = assessorPerson.getZZ_Moderator();
									if (zzModerator == null)
										zzModerator = "";

									String subject = notRecMailTemplate.getMailHeader();
									String msgBody = notRecMailTemplate.getMailText(true);

									if (subject != null)
									{
										subject = subject.replace("@RegistrationType@", regTypeStr);
										subject = subject.replace("@registrationType@", regTypeLowerStr);
									}

									if (msgBody != null)
									{
										msgBody = msgBody.replace("@AssessorName@", assessorNameStr);
										msgBody = msgBody.replace("@ModeratorName@", assessorNameStr);
										msgBody = msgBody.replace("@ZZ_Assessor@", zzAssessor);
										msgBody = msgBody.replace("@ZZ_Moderator@", zzModerator);
										msgBody = msgBody.replace("@NotRecommendedQualifications@", notRecQuals);
										msgBody = msgBody.replace("@NotRecommendedSkillsProgrammes@", notRecSkills);
										msgBody = msgBody.replace("@RegistrationType@", regTypeStr);
										msgBody = msgBody.replace("@registrationType@", regTypeLowerStr);
									}

									MClient client = MClient.get(po.getCtx(), po.getAD_Client_ID());
									client.sendEMail(recipientEmail, subject, msgBody, null, notRecMailTemplate.isHtml());
								}
								else
								{
									log.warning("Mail template for 'Not Recommended' items not found (UU: " + notRecTemplateUU + ")");
								}
							}
						}
					}
				}

				if (X_ZZAssessorPerson.ZZ_DOCSTATUS_Recommended.equals(newStatus))
				{
					String sql = "SELECT u.AD_User_ID FROM AD_User u "
									+ "INNER JOIN AD_User_Roles ur ON (u.AD_User_ID = ur.AD_User_ID) "
									+ "INNER JOIN AD_Role r ON (ur.AD_Role_ID = r.AD_Role_ID) "
									+ "WHERE r.AD_Role_UU = '" + ROLE_MGR_QA_AI + "'"
									+ "AND u.NotificationType IN ('B', 'E') "
									+ "AND u.IsActive = 'Y' AND ur.IsActive = 'Y' AND r.IsActive = 'Y'";

					boolean isScopeExt = assessorPerson.getParent_ID() > 0;
					String templateUU = ROLE_ASSESSOR.equals(assessorPerson.getZZAssessorRole())
							? (isScopeExt ? ASSESSOR_SCOPE_EXT_APPROVAL_MAIL_TEMPLATE_UU : ASSESSOR_APPROVAL_MAIL_TEMPLATE_UU)
							: (isScopeExt ? MODERATOR_SCOPE_EXT_APPROVAL_MAIL_TEMPLATE_UU : MODERATOR_APPROVAL_MAIL_TEMPLATE_UU);

					var mailTemplate = (MMailText) new Query(po.getCtx(), MMailText.Table_Name, "R_MailText_UU=?", po.get_TrxName())
																																	.setParameters(templateUU)
																																	.first();

					if (mailTemplate != null)
					{
						try (PreparedStatement pstmt = DB.prepareStatement(sql, po.get_TrxName()))
						{
							try (ResultSet rs = pstmt.executeQuery())
							{
								MClient client = MClient.get(po.getCtx(), po.getAD_Client_ID());

								String assessorNameStr = "";
								int assessorUserId = assessorPerson.getAD_User_ID();
								if (assessorUserId > 0)
								{
									MUser_New assessorUser = new MUser_New(po.getCtx(), assessorUserId, po.get_TrxName());
									String fName = assessorUser.getZZFirstName() != null ? assessorUser.getZZFirstName().trim() : "";
									String mName = assessorUser.getZZMiddleName() != null ? assessorUser.getZZMiddleName().trim() : "";
									String sName = assessorUser.getZZSurname() != null ? assessorUser.getZZSurname().trim() : "";
									assessorNameStr = (fName + " " + mName + " " + sName).replaceAll("\\s+", " ").trim();
								}

								if (Util.isEmpty(assessorNameStr))
									assessorNameStr = "";

								while (rs.next())
								{
									int adUserId = rs.getInt(1);
									MUser user = new MUser(po.getCtx(), adUserId, po.get_TrxName());
									if (user.getEMail() != null && !user.getEMail().isBlank())
									{
										String subject = mailTemplate.getMailHeader();
										String msgBody = mailTemplate.getMailText(true);
										
										if (subject != null)
										{
											subject = subject.replace("@RegistrationType@", regTypeStr);
											subject = subject.replace("@registrationType@", regTypeLowerStr);
										}

										if (msgBody != null)
										{
											msgBody = msgBody.replace("@Name@", user.getName() != null ? user.getName() : "");
											msgBody = msgBody.replace("@AssessorName@", assessorNameStr);
											msgBody = msgBody.replace("@ModeratorName@", assessorNameStr);
											msgBody = msgBody.replace("@RegistrationType@", regTypeStr);
											msgBody = msgBody.replace("@registrationType@", regTypeLowerStr);
										}

										client.sendEMail(user.getEMail(), subject, msgBody, null, mailTemplate.isHtml());

										var noteMsgBody = msgBody;
										if (noteMsgBody != null && noteMsgBody.contains("Regards,"))
										{
											noteMsgBody = noteMsgBody	.substring(0, noteMsgBody.lastIndexOf("Regards,"))
																		.replaceAll("(?i)<br\\s*/?>\\s*$", "")
																		.stripTrailing();
										}

										MNote note = new MNote(	po.getCtx(), 0, user.getAD_User_ID(),
																X_ZZAssessorPerson_v.Table_ID, po.get_ID(),
																subject, noteMsgBody, po.get_TrxName());
										note.setAD_Org_ID(po.getAD_Org_ID());
										note.saveEx();
									}
								}
							}
						}
						catch (Exception e)
						{
							log.severe("Error sending assessor registration approval email: " + e.getMessage());
						}
					}
					else
					{
						log.severe("Mail template (UU: " + ASSESSOR_APPROVAL_MAIL_TEMPLATE_UU + ") could not be found.");
					}
				}
			}
		}
		
		if (type == ModelValidator.TYPE_AFTER_CHANGE	&&
			(X_ZZ_Allocations.Table_Name.equals(po.get_TableName()) ||
				X_ZZ_QAAuditAllocations.Table_Name.equals(po.get_TableName())))
		{
			updateRelatedAllocationStatus(po);
		}

		if (X_ZZOrganisationLinkage.Table_Name.equals(po.get_TableName())
			&& (type == ModelValidator.TYPE_AFTER_NEW
				|| type == ModelValidator.TYPE_AFTER_CHANGE
				|| type == ModelValidator.TYPE_AFTER_DELETE))
		{
			rebuildSubLevyOrgsForLinkage(po, type);
		}
		return null;
	}

	/**
	 * Keeps ZZ_WSP_ATR_Sub_Levy_Orgs in step with the ZZ_Parent_Uploads flag.
	 *
	 * Only submissions that have not yet been submitted are rebuilt - once a parent has gone
	 * past Draft/Imported its consolidation is part of a lodged submission and must not be
	 * silently re-scoped underneath it.
	 *
	 * On change we only act when something that actually affects membership moved
	 * (ZZ_Parent_Uploads, the parent, the child, or IsActive); other edits to the linkage
	 * would otherwise trigger a pointless delete/insert of the whole child set.
	 */
	private void rebuildSubLevyOrgsForLinkage(PO po, int type)
	{
		if (type == ModelValidator.TYPE_AFTER_CHANGE
			&& !po.is_ValueChanged(I_ZZOrganisationLinkage.COLUMNNAME_ZZ_Parent_Uploads)
			&& !po.is_ValueChanged(I_ZZOrganisationLinkage.COLUMNNAME_BPartner_Parent_ID)
			&& !po.is_ValueChanged(I_ZZOrganisationLinkage.COLUMNNAME_C_BPartner_ID)
			&& !po.is_ValueChanged(I_ZZOrganisationLinkage.COLUMNNAME_IsActive))
		{
			return;
		}

		// On a parent reassignment both the old and the new parent's consolidation change.
		List<Integer> parentBpIds = new ArrayList<>();
		int parentBpId = po.get_ValueAsInt(I_ZZOrganisationLinkage.COLUMNNAME_BPartner_Parent_ID);
		if (parentBpId > 0)
			parentBpIds.add(Integer.valueOf(parentBpId));

		Object oldParent = po.get_ValueOld(I_ZZOrganisationLinkage.COLUMNNAME_BPartner_Parent_ID);
		if (oldParent instanceof Number)
		{
			int oldParentBpId = ((Number)oldParent).intValue();
			if (oldParentBpId > 0 && !parentBpIds.contains(Integer.valueOf(oldParentBpId)))
				parentBpIds.add(Integer.valueOf(oldParentBpId));
		}

		for (Integer bpId : parentBpIds)
		{
			List<List<Object>> rows = DB.getSQLArrayObjectsEx(po.get_TrxName(),
				"SELECT s.zz_wsp_atr_submitted_id "
				+ "FROM adempiere.zz_wsp_atr_submitted s "
				+ "JOIN adempiere.zzsdforganisation so "
				+ "  ON so.zzsdforganisation_id = s.zzsdforganisation_id "
				+ "WHERE so.c_bpartner_id = ? "
				+ "  AND s.isactive = 'Y' "
				+ "  AND s.zz_docstatus IN (?, ?)",
				bpId,
				X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Draft,
				X_ZZ_WSP_ATR_Submitted.ZZ_DOCSTATUS_Imported);

			if (rows == null)
				continue;

			for (List<Object> row : rows)
			{
				int submittedId = ((Number)row.get(0)).intValue();
				try
				{
					WspAtrSubmittedADForm.rebuildSubLevyOrgLinks(submittedId, po.get_TrxName());
				}
				catch (Exception e)
				{
					// Never block the linkage save itself: a stale consolidation is recoverable
					// (re-save the linkage, or run the rebuild script), a failed save is not.
					log.severe("Failed to rebuild sub levy orgs for submitted " + submittedId
						+ " after linkage change: " + e.getMessage());
				}
			}
		}
	}

	private void updateRelatedAllocationStatus(PO po)
	{
		String colStatus = I_ZZ_Allocations.COLUMNNAME_ZZ_DocStatus;
		if (!po.is_ValueChanged(colStatus))
			return;

		String newStatus = po.get_ValueAsString(colStatus);
		if (Util.isEmpty(newStatus))
			return;

		updateIfPresent(po, I_ZZ_Allocations.COLUMNNAME_ZZ_QCTO_Alloc_OC_ID, I_ZZ_QCTO_Alloc_OC.Table_Name, colStatus, newStatus);
		updateIfPresent(po, I_ZZ_Allocations.COLUMNNAME_ZZ_QCTO_Alloc_Skills_ID, I_ZZ_QCTO_Alloc_Skills.Table_Name, colStatus, newStatus);
		updateIfPresent(po, I_ZZ_Allocations.COLUMNNAME_ZZ_QCTO_Alloc_AC_ID, I_ZZ_QCTO_Alloc_AC.Table_Name, colStatus, newStatus);
		updateIfPresent(po, I_ZZ_Allocations.COLUMNNAME_ZZ_NAMB_Alloc_Trades_ID, I_ZZ_NAMB_Alloc_Trades.Table_Name, colStatus, newStatus);
		updateIfPresent(po, I_ZZ_Allocations.COLUMNNAME_ZZ_NAMB_Alloc_TTC_ID, I_ZZ_NAMB_Alloc_TTC.Table_Name, colStatus, newStatus);
	}

	private void updateIfPresent(PO po, String idColumn, String tableName, String statusColumn, String newStatus)
	{
		int recordId = po.get_ValueAsInt(idColumn);
		if (recordId <= 0)
			return;

		MTable table = MTable.get(po.getCtx(), tableName);
		if (table == null)
			return;

		PO relatedPO = table.getPO(recordId, po.get_TrxName());
		if (relatedPO != null)
		{
			relatedPO.set_ValueNoCheck(statusColumn, newStatus);
			relatedPO.saveEx();
		}
	}

	private String fetchRecommendedItems(X_ZZAssessorPerson assessorPerson, String linkTableName, String masterTableName, String masterKeyCol, String isRecommendedCol,
											String codeCol, String titleCol, String trxName)
	{
		return fetchItemsInternal(assessorPerson, linkTableName, masterTableName, masterKeyCol, isRecommendedCol, codeCol, titleCol, true, trxName);
	}

	private String fetchNotRecommendedItems(X_ZZAssessorPerson assessorPerson, String linkTableName, String masterTableName, String masterKeyCol, String isRecommendedCol,
											String codeCol, String titleCol, String trxName)
	{
		return fetchItemsInternal(assessorPerson, linkTableName, masterTableName, masterKeyCol, isRecommendedCol, codeCol, titleCol, false, trxName);
	}

	private List<Map<String, String>> fetchItemsAsList(X_ZZAssessorPerson assessorPerson, String linkTableName, String masterTableName, String masterKeyCol,
														String isRecommendedCol,
														String codeCol, String titleCol, boolean fetchRecommended, String trxName)
	{
		List<Map<String, String>> list = new ArrayList<>();
		String selectClause = "SELECT DISTINCT m." + codeCol + ", m." + titleCol + (fetchRecommended ? "" : ", l.Comments");
		String recommendedCondition = fetchRecommended
														? "AND (l." + isRecommendedCol + " = '" + X_ZZLinkAssessorQualification.ZZ_ISRECOMMENDED_Yes + "' OR l."
															+ isRecommendedCol + " IS NULL) "
														: "AND l." + isRecommendedCol + " = '" + X_ZZLinkAssessorQualification.ZZ_ISRECOMMENDED_No + "' ";

		String sql;
		if (fetchRecommended)
		{
			sql = selectClause	+ " FROM " + linkTableName + " l "
							+ "INNER JOIN " + masterTableName + " m ON (l." + masterKeyCol + " = m." + masterKeyCol + ") "
							+ "WHERE l." + I_ZZAssessorPerson.COLUMNNAME_ZZAssessorPerson_ID + " IN "
							+ "(SELECT ZZAssessorPerson_ID FROM " + I_ZZAssessorPerson.Table_Name + " WHERE (ZZAssessorPerson_ID = ? OR Parent_ID = ?) "
							+ "AND (ZZ_DocStatus = '" + X_ZZAssessorPerson.ZZ_DOCSTATUS_Approved + "' OR ZZAssessorPerson_ID = ?)) "
							+ "AND l.IsActive = 'Y' AND m.IsActive = 'Y' "
							+ recommendedCondition;
		}
		else
		{
			sql = selectClause	+ " FROM " + linkTableName + " l "
							+ "INNER JOIN " + masterTableName + " m ON (l." + masterKeyCol + " = m." + masterKeyCol + ") "
							+ "WHERE l." + I_ZZAssessorPerson.COLUMNNAME_ZZAssessorPerson_ID + " = ? AND l.IsActive = 'Y' AND m.IsActive = 'Y' "
							+ recommendedCondition;
		}

		try (PreparedStatement pstmt = DB.prepareStatement(sql, trxName))
		{
			if (fetchRecommended)
			{
				int ultimateParentId = assessorPerson.getParent_ID() > 0 ? assessorPerson.getParent_ID() : assessorPerson.get_ID();
				pstmt.setInt(1, ultimateParentId);
				pstmt.setInt(2, ultimateParentId);
				pstmt.setInt(3, assessorPerson.get_ID());
			}
			else
			{
				pstmt.setInt(1, assessorPerson.get_ID());
			}
			try (ResultSet rs = pstmt.executeQuery())
			{
				while (rs.next())
				{
					String val = rs.getString(1);
					String name = rs.getString(2);
					String comments = fetchRecommended ? null : rs.getString(3);

					Map<String, String> row = new HashMap<>();
					row.put("Code", val != null ? val.trim() : "");
					row.put("Title", name != null ? name.trim() : "");
					row.put("Comments", comments != null ? comments.trim() : "");
					list.add(row);
				}
			}
		}
		catch (Exception e)
		{
			log.severe("Error fetching items from " + linkTableName + ": " + e.getMessage());
		}
		return list;
	}

	private String fetchItemsInternal(X_ZZAssessorPerson assessorPerson, String linkTableName, String masterTableName, String masterKeyCol, String isRecommendedCol,
										String codeCol, String titleCol, boolean fetchRecommended, String trxName)
	{
		List<Map<String, String>> items = fetchItemsAsList(assessorPerson, linkTableName, masterTableName, masterKeyCol, isRecommendedCol, codeCol, titleCol,
															fetchRecommended, trxName);
		StringBuilder sb = new StringBuilder();

		for (Map<String, String> row : items)
		{
			String val = row.get("Code");
			String name = row.get("Title");
			String comments = row.get("Comments");

			String formatted = "";
			if (!val.isBlank())
				formatted += val;
			if (!name.isBlank())
			{
				if (!formatted.isEmpty())
					formatted += fetchRecommended ? " " : " - ";
				formatted += name;
			}

			if (!fetchRecommended && !comments.isBlank())
			{
				formatted += " (<b>Reason:</b> " + comments + ")";
			}

			if (!formatted.isBlank())
			{
				if (sb.length() > 0)
					sb.append("<br>");
				sb.append(formatted);
			}
		}
		return sb.toString();
	}

	@Override
	public String docValidate(PO po, int timing)
	{
		return null;
	}

	private JRMapCollectionDataSource buildAnnexureDataSource(X_ZZAssessorPerson assessorPerson, String trxName)
	{
		List<Map<String, ?>> list = new ArrayList<>();

		list.addAll(fetchItemsAsList(assessorPerson,
				I_ZZLinkAssessorQualification.Table_Name, I_ZZQualification.Table_Name,
				I_ZZQualification.COLUMNNAME_ZZQualification_ID,
				I_ZZLinkAssessorQualification.COLUMNNAME_ZZ_isRecommended,
				I_ZZQualification.COLUMNNAME_ZZSaqaQualificationCode,
				I_ZZQualification.COLUMNNAME_ZZSaqaQualificationTitle, true, trxName));

		list.addAll(fetchItemsAsList(assessorPerson,
				I_ZZLinkAssessorQualification.Table_Name, I_ZZQctoQualification.Table_Name,
				I_ZZQctoQualification.COLUMNNAME_ZZQctoQualification_ID,
				I_ZZLinkAssessorQualification.COLUMNNAME_ZZ_isRecommended,
				I_ZZQctoQualification.COLUMNNAME_ZZSaqaQualificationCode,
				I_ZZQctoQualification.COLUMNNAME_ZZSaqaQualificationTitle, true, trxName));

		list.addAll(fetchItemsAsList(assessorPerson,
				I_ZZLinkAssessorSkillsProgramme.Table_Name, I_ZZSkillsProgramme.Table_Name,
				I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgramme_ID,
				I_ZZLinkAssessorSkillsProgramme.COLUMNNAME_ZZ_isRecommended,
				I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeCode,
				I_ZZSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeTitle, true, trxName));

		list.addAll(fetchItemsAsList(assessorPerson,
				I_ZZLinkAssessorSkillsProgramme.Table_Name, I_ZZQctoSkillsProgramme.Table_Name,
				I_ZZQctoSkillsProgramme.COLUMNNAME_ZZQctoSkillsProgramme_ID,
				I_ZZLinkAssessorSkillsProgramme.COLUMNNAME_ZZ_isRecommended,
				I_ZZQctoSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeCode,
				I_ZZQctoSkillsProgramme.COLUMNNAME_ZZSkillsProgrammeTitle, true, trxName));

		return new JRMapCollectionDataSource(list);
	}

	private void generateAndSendWPAApprovalLetter(X_ZZ_WPA_Application po)
	{
		try
		{
			HashMap<String, Object> jasperParams = new HashMap<>();
			String reportPath = MSysConfig.getValue(MQA_REPORT_JRXML_PATH, "/za/co/ntier/wsp_atr/report/jrxmls/", po.getAD_Client_ID());
			if (!reportPath.endsWith("/")) reportPath += "/";
			jasperParams.put("HeaderImagePath", NtierModelValidator.class.getResource(reportPath + "MQA_Address_Logo_Header.png"));
			jasperParams.put("FooterImagePath", NtierModelValidator.class.getResource(reportPath + "MQA-Footer.png"));

			int bpId = po.get_ValueAsInt(X_ZZ_WPA_Application.COLUMNNAME_C_BPartner_ID);
			MBPartner bp = null;
			if (bpId > 0)
			{
				bp = new MBPartner(po.getCtx(), bpId, po.get_TrxName());
			}
			String bpName = bp != null ? bp.getName() : "";

			MBPartnerLocation[] locs = bp != null ? bp.getLocations(false) : null;
			String bpAddress = "";
			if (locs != null && locs.length > 0)
			{
				MBPartnerLocation selectedLoc = locs[0];
				for (MBPartnerLocation bpLoc : locs)
				{
					if (LOC_BUSINESS_ADDRESS.equalsIgnoreCase(bpLoc.getName()))
					{
						selectedLoc = bpLoc;
						break;
					}
				}
				MLocation loc = selectedLoc.getLocation(false);
				if (loc != null)
				{
					StringBuilder addrBuilder = new StringBuilder();
					if (!Util.isEmpty(loc.getAddress1()))
						addrBuilder.append(loc.getAddress1()).append("\n");
					if (!Util.isEmpty(loc.getAddress2()))
						addrBuilder.append(loc.getAddress2()).append("\n");
					if (!Util.isEmpty(loc.getAddress3()))
						addrBuilder.append(loc.getAddress3()).append("\n");
					if (!Util.isEmpty(loc.getAddress4()))
						addrBuilder.append(loc.getAddress4()).append("\n");
					if (!Util.isEmpty(loc.getCity()))
						addrBuilder.append(loc.getCity()).append("\n");
					if (!Util.isEmpty(loc.getPostal()))
						addrBuilder.append(loc.getPostal()).append("\n");
					bpAddress = addrBuilder.toString().trim();
				}
			}

			String sdlNumber = po.get_ValueAsString(X_ZZ_WPA_Application.COLUMNNAME_Value);
			if (Util.isEmpty(sdlNumber) && bp != null)
			{
				sdlNumber = bp.getValue();
			}

			String wpaNumber = po.get_ValueAsString(X_ZZ_WPA_Application.COLUMNNAME_ZZ_WPA_Number);
			String titleCreation = bpName + " - " + (sdlNumber != null ? sdlNumber : "") + " - " + (wpaNumber != null ? wpaNumber : "");

			jasperParams.put("BPName", bpName);
			jasperParams.put("BPAddress", bpAddress);
			jasperParams.put("TitleCreation", titleCreation);

			String applicantName = po.getZZ_ApplicantName() != null ? po.getZZ_ApplicantName().trim() : "";
			String applicantSurname = po.getZZSurname() != null ? po.getZZSurname().trim() : "";
			String fullApplicantName = (applicantName + " " + applicantSurname).trim();
			jasperParams.put("ApplicantName", fullApplicantName);

			jasperParams.put("QualificationsDataSource", buildWpaQualificationsDataSource(po.get_ID(), po.get_TrxName()));

			try (InputStream jasperStream = NtierModelValidator.class.getResourceAsStream(reportPath + "WPAApprovalLetter.jasper"))
			{
				if (jasperStream == null)
				{
					log.severe("WPAApprovalLetter.jasper not found on classpath");
					return;
				}

				JasperPrint jasperPrint = JasperFillManager.fillReport(jasperStream, jasperParams, new JREmptyDataSource(1));

				File tempDir = new File(System.getProperty("java.io.tmpdir"), "wpa_approval_" + System.currentTimeMillis());
				tempDir.mkdirs();
				File pdfAttachment = new File(tempDir, "WPA_Approval_Letter.pdf");
				JasperExportManager.exportReportToPdfFile(jasperPrint, pdfAttachment.getAbsolutePath());

				// Attach to the record
				MAttachment attachment = MAttachment.get(po.getCtx(), po.get_Table_ID(), po.get_ID(), po.get_TrxName());
				if (attachment == null)
				{
					attachment = new MAttachment(po.getCtx(), po.get_Table_ID(), po.get_ID(), po.getZZ_WPA_Application_UU(), po.get_TrxName());
				}
				attachment.addEntry(pdfAttachment);
				attachment.saveEx();

				// Send email to applicant
				String applicantEmail = po.getEMail();
				if (!Util.isEmpty(applicantEmail))
				{
					MClient client = MClient.get(po.getCtx(), po.getAD_Client_ID());
					String subject = "WPA Approval Letter - " + (wpaNumber != null ? wpaNumber : "");
					String message = "Dear " + fullApplicantName + ",<br><br>"
							+ "Please find attached your WPA Approval Letter.<br><br>"
							+ "Regards<br>";
					client.sendEMail(applicantEmail, subject, message, pdfAttachment, true);
				}

				// Cleanup
				pdfAttachment.delete();
				tempDir.delete();
			}
		}
		catch (Exception e)
		{
			log.severe("Failed to generate WPA approval letter: " + e.getMessage());
		}
	}

	private JRMapCollectionDataSource buildWpaQualificationsDataSource(int wpaAppId, String trxName)
	{
		List<Map<String, ?>> list = new ArrayList<>();

		list.addAll(fetchWpaAppTable(wpaAppId, "ZZ_WPA_App_Qualifications", trxName));
		list.addAll(fetchWpaAppTable(wpaAppId, "ZZ_WPA_App_QCTOQualifications", trxName));
		list.addAll(fetchWpaAppTable(wpaAppId, "ZZ_WPA_App_SkillsProgramme", trxName));
		list.addAll(fetchWpaAppTable(wpaAppId, "ZZ_WPA_App_QCTOSkillsProg", trxName));

		return new JRMapCollectionDataSource(list);
	}

	private List<Map<String, String>> fetchWpaAppTable(int wpaAppId, String tableName, String trxName)
	{
		List<Map<String, String>> list = new ArrayList<>();
		String sql = "SELECT ZZProgrammeName, ZZNqfLevel, ZZ_OCO_Code, ZZCredits FROM " + tableName + " WHERE ZZ_WPA_Application_ID = ? AND IsActive = 'Y'";
		try (PreparedStatement pstmt = DB.prepareStatement(sql, trxName))
		{
			pstmt.setInt(1, wpaAppId);
			try (ResultSet rs = pstmt.executeQuery())
			{
				while (rs.next())
				{
					Map<String, String> row = new HashMap<>();
					row.put("ProgrammeTitle", rs.getString("ZZProgrammeName"));

					String rawLevel = rs.getString("ZZNqfLevel");
					if (rawLevel != null)
					{
						rawLevel = rawLevel.replaceAll("(?i)^level\\s*", "").trim(); // Remove
																						// "Level "
						rawLevel = rawLevel.replaceAll("^0+(?!$)", ""); // Remove leading zeros
					}
					row.put("NQFLevel", rawLevel);

					row.put("OfoCode", rs.getString("ZZ_OCO_Code"));
					row.put("Credits", rs.getString("ZZCredits"));
					list.add(row);
				}
			}
		}
		catch (Exception e)
		{
			log.severe("Error fetching items from " + tableName + ": " + e.getMessage());
		}
		return list;
	}


	/**
	 * A Prepared Payment may only be deleted once its Payment Selection Lines have been released.
	 * Both reversal processes (core PaySelectionCheckReverse and
	 * za.ntier.process.PaySelectionCheckReverseSelection) clear C_PaySelectionLine.C_PaySelectionCheck_ID
	 * before deleting the check, so they pass; a direct delete from the window does not.
	 */
	private String checkPaySelectionCheckDelete(PO po)
	{
		int linked = DB.getSQLValueEx(po.get_TrxName(),
				"SELECT COUNT(*) FROM C_PaySelectionLine WHERE C_PaySelectionCheck_ID=?",
				po.get_ID());
		if (linked > 0)
			return "Prepared Payments cannot be deleted directly. Use 'Reverse Selected Payment(s)' to reverse the selected row(s).";
		return null;
	}
}
