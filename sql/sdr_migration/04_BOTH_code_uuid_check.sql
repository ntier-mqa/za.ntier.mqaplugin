-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 4 (run on BOTH UAT and Prod)   |   PostgreSQL
--
-- The plugin code finds records by hard-coded UUIDs. This lists every UUID in the SDR/WSP-ATR
-- code (plus MasterUtil lookups and RoleUUIDs) and says which dictionary table holds it.
--
--   On UAT:  every row should be found (NOT FOUND on UAT = dead/unused constant, ignore it).
--   On Prod: NOT FOUND = the screen/email that uses it will fail -> must arrive with the
--            pack-outs / mail template copy / sysconfig script. Run again after the migration:
--            the result should match UAT.
--
-- Read-only apart from one session TEMP table. Run with "Execute script" (Alt+X).
-- The list was generated from the source on 2026-11-29; re-generate it if the code changes.
-- =====================================================================================

DROP TABLE IF EXISTS sdr_code_uu;
CREATE TEMP TABLE sdr_code_uu AS
SELECT * FROM (VALUES
  ('3b0c2d85-8f2e-44e9-b030-4b134159a052', 'DgaVM.MasterUtil.openFormByMenu("3b0c2d85-8f2e-44e9-b030')
, ('114344c0-6344-4d49-8dc9-3ba80e98e0b1', 'MasterUtil.SDRLinkedOrganisationsUU')
, ('1b8f1243-dbbf-458a-89f6-cd89a95a9d4c', 'MasterUtil.SDRRegistryOrgLinkUU')
, ('d1c16a4b-9a05-41fc-a2f8-050f1f383431', 'MasterUtil.SDRMaintainOrganisationUU')
, ('d28327d7-01ca-485a-89a2-baa868c8f446', 'MasterUtil.LkpGenderListIdentify')
, ('e4b70818-faaa-4af1-ae55-81563efc4633', 'MasterUtil.LkpFunctionListIdentify')
, ('1870ee55-4f9a-430e-ad6a-b5dc587216c7', 'MasterUtil.LkpTitleListIdentify')
, ('6e1d8f96-0c9f-4ed5-940a-cb73aecb5d46', 'MasterUtil.LkpAppointmentListIdentify')
, ('a2a8d729-1acb-40d7-bf8d-116e8ac4e7b4', 'MasterUtil.LkpEquityListIdentify')
, ('04b31964-4f89-4d78-bc3c-64333fc14de3', 'MasterUtil.LkpAlternateIDIdentify')
, ('d2808f16-73a8-4ed5-b5e8-27efd62186a3', 'MasterUtil.LkpAccountTypeIdentify')
, ('d406001b-56dd-4ce9-a92b-1f70bb2a7cf3', 'MasterUtil.LkpOrganisationRegistrationNumberType')
, ('2d43c7e3-b8ac-4269-8501-5585db71d754', 'MasterUtil.LkpOrganisationType')
, ('778e320f-85ec-4577-9c60-c7db46a9e3d7', 'MasterUtil.LkpLevyNumberType')
, ('cddc9d77-2c4f-4650-a8a5-58c87f72dbb4', 'MasterUtil.LkpSicCode')
, ('bc9bef41-360e-4fbc-b4f1-93ec2892cef9', 'MasterUtil.LkpSubSector')
, ('15a4a826-3bcb-402b-9ff4-602beeec8c3f', 'MasterUtil.LkpChamberCode')
, ('2b47e027-cb5a-45d6-8fc6-2c9bc9c6c3ad', 'MasterUtil.LkpNQFLevel')
, ('afc9f22a-a893-4b7e-8bb7-daf6c9a851c5', 'MasterUtil.LkpPopiActStatus')
, ('49d9d43a-3d51-40e7-afea-31c821e38330', 'MasterUtil.LkpDesignation')
, ('0d9ec22a-2d55-4f20-97b8-5e6ba9406e1d', 'MasterUtil.LkpInterventionList')
, ('d6c8f557-1787-43a4-b34d-47a826efc716', 'MasterUtil.HealthFunctions')
, ('98479fb5-df5d-440d-86aa-92d77a320857', 'MasterUtil.ZZDocStatus')
, ('de34e9e2-ce0d-4877-b912-d1e7a5615a02', 'MasterUtil.ExecutiveStatus')
, ('31d55f13-e493-435f-b07d-d362477356b0', 'MasterUtil.SDFOrgLinkOptions')
, ('de0c3f82-e8fa-4118-939a-9876ec70f1a8', 'MasterUtil.YesNoIdentify')
, ('b484436e-4fef-4c93-99f7-1c392e33969e', 'MasterUtil.SdfRoleType')
, ('8a5748ec-7ca3-4bac-bb20-06ac69422877', 'MasterUtil.LkpSETA')
, ('f22f4f59-17d7-442b-841d-496a74c2aae7', 'MasterUtil.LkpSetaAlt')
, ('bb8d6f79-4bea-448d-a55e-43f52116a03c', 'DiscretionaryGrantsApplicationProgramVM.MMailText submitedEmail = new MMailText(Env.getCtx')
, ('ef831f37-8cd4-497d-b989-cd4de35df525', 'WspAtrExtensionFormVM.MAIL_TEMPLATE_EXTENSION_REQUEST_UU')
, ('84fc2f79-d8a6-4a7e-a167-8c1190d05bf3', 'WspAtrExtensionFormVM.SYSCONFIG_DEFAULT_CC_UU')
, ('dbdc4e66-6cef-403b-9fc6-8669b2458bf1', 'AssessorRegistrationVM.moderatorFormUU')
, ('53779b2b-eb44-4f13-8c03-a8407c3fceae', 'AssessorRegistrationVM.assessorFormUU')
, ('ebf7630f-6c99-44a0-a047-b5bbfba05b57', 'AssessorRegistrationVM.moderatorScopeFormUU')
, ('b9a07c16-b8dc-4afd-a1b4-1bc7cfd5a950', 'AssessorRegistrationVM.assessorScopeFormUU')
, ('c157e9e9-e05f-4286-b2b9-d9a95361d4cd', 'AssessorRegistrationVM.EmailTemplateAssessorRegistrationConfirmation_UU')
, ('96dc984d-af82-4dd3-9b10-a59386a5a03b', 'SdrOrgLinkVM.MasterUtil.sentEmailSdf("96dc984d-af82-4dd3-9b10-a')
, ('419a40ec-6999-4c46-899d-422c3048c97d', 'ZZ_WF_RunProcess.if (!"419a40ec-6999-4c46-899d-422c3048c97d".equals')
, ('09da67a2-963d-4663-8484-f0b1d4fc6820', 'WspAtrSubmittedADForm.PROCESS_VALIDATE_IMPORT_UU')
, ('2760c2cf-56ad-405e-92fe-86b873b81025', 'WspAtrUploadsADForm.PROCESS_GENERATE_REPORT_UU')
, ('0875c375-6e37-49fb-a5c0-798529189260', 'WspAtrUploadsADFormOLD.PROCESS_PRINT_REPORT_UU')
, ('47ecb061-680b-4198-86e6-48c6d66fbb12', 'CreateEmployeesInBulkFast.EMPLOYEE_REF_TABLE_UU')
, ('406eaf0a-7d74-4942-9429-07f09ffeed85', 'WspAtrExportPlanBuilder.SUBMITTED_WINDOW_UU')
, ('b3369b7f-fd0c-4e13-bdcc-b1b042bc2c65', 'WspAtrExportPlanBuilder.SUBMITTED_TAB_UU')
, ('0a9d567f-49ac-4662-b4c3-315018a4475e', 'MZZOrgTransfer.INTER_SETA_TRANSFER_FROM_MAILTEXT_UU')
, ('cc606c26-3bb9-4a62-89f9-b9c03d0aae9c', 'MZZOrgTransfer.mailTextUUID')
, ('6be8b4db-3ce0-44b4-850b-4138deabfcfe', 'MZZSdfOrganisation.SDF_APPROVAL_LETTER_TEMPLATE_UUID')
, ('1eade0de-1c9e-41ca-8e9c-ab3edc5b2a48', 'MZZSdfOrganisation.SDF_NOT_APPROVAL_LETTER_TEMPLATE_UUID')
, ('0fda3062-a8b0-43f6-aeef-006fe68989df', 'MZZSdfOrganisation.SDF_NOT_APPROVAL_EMAIL_BODY_UUID')
, ('bfdc53c3-bb63-4047-874f-ff8802d629c2', 'MZZSdfOrganisation.IMAGE_UUID')
, ('05011c3b-c1db-4241-8f11-a595598bb742', 'MZZSDRTempBranch.TEMP_BRANCH_MAILTEXT_UU')
, ('4ace9d73-8349-44a6-8d2d-5a0838c79362', 'MZZSDR_Temp_Org.TEMP_ORG_MAILTEXT_UU')
, ('e936277c-81d9-49cf-8fcf-29096e734719', 'MZZWSPATRExtensionBatch.EXTENSION_BATCH_FINAL_APPROVAL_TEMPLATE_UUID')
, ('1051b149-f2fa-4758-87f0-b3ac516ef17b', 'MZZWSPATRExtensionBatch.APPROVAL_OF_EXTENSION_TO_SUBMIT_WSP_ATR_LETTER_TEMPLATE_UUID')
, ('c981b4f2-a103-4e62-a79f-f7401620bebe', 'MZZWSPATRSubmitted.WSP_ATRQuery_TEMPLATE_UUID')
, ('8763dcdc-4b83-44e5-b84a-c54e6a5beafe', 'MZZWSPATRSubmitted.WSP_ATR_Successful_Submission_TEMPLATE_UUID')
, ('1d732262-1ade-41b1-bf4f-20d4b5609c35', 'MZZWSPATRSubmitted.WSP_ATR_Successful_Submission_Letter_TEMPLATE_UUID')
, ('6a3d10f8-8f15-4106-a491-e365dff4a7b2', 'MZZWSPATRSubmitted.WSP_ATR_FINAL_APPROVAL_TEMPLATE_UUID')
, ('fa008fdb-5ba8-4f28-87d5-8b15bfdb6e1f', 'NtierModelValidator.ASSESSOR_APPROVAL_MAIL_TEMPLATE_UU')
, ('9f932747-a3e7-48ad-9c9f-5527b43c164d', 'NtierModelValidator.ASSESSOR_APPROVED_MAIL_TEMPLATE_UU')
, ('2355edbe-87d9-4a6f-b4d3-1ac733521a27', 'NtierModelValidator.MODERATOR_APPROVAL_MAIL_TEMPLATE_UU')
, ('f8af2182-e4be-405a-9648-12fb4e1464f0', 'NtierModelValidator.MODERATOR_APPROVED_MAIL_TEMPLATE_UU')
, ('e9750b7e-5ccd-4e56-8c0f-e0f9d74bbdd2', 'NtierModelValidator.ASSESSOR_NOT_RECOMMENDED_MAIL_TEMPLATE_UU')
, ('9b1d46cd-80bd-4014-8c7e-eaf8ba948057', 'NtierModelValidator.MODERATOR_NOT_RECOMMENDED_MAIL_TEMPLATE_UU')
, ('ac15f34e-2327-4bf0-b8b6-c8ee9f03de77', 'NtierModelValidator.ASSESSOR_SCOPE_EXT_APPROVAL_MAIL_TEMPLATE_UU')
, ('2da3098e-4e74-4881-88bb-cc91c6dc37d9', 'NtierModelValidator.ASSESSOR_SCOPE_EXT_APPROVED_MAIL_TEMPLATE_UU')
, ('384532c5-b0f5-43bd-a712-fa87fdaf0499', 'NtierModelValidator.MODERATOR_SCOPE_EXT_APPROVAL_MAIL_TEMPLATE_UU')
, ('e27ca630-dd33-4946-af9f-cc16a4bf2d7b', 'NtierModelValidator.MODERATOR_SCOPE_EXT_APPROVED_MAIL_TEMPLATE_UU')
, ('5d83ad12-003b-4401-afa2-f244979b3553', 'NtierModelValidator.ASSESSOR_SCOPE_EXT_NOT_RECOMMENDED_MAIL_TEMPLATE_UU')
, ('ee081c70-ea83-44b4-950a-7293e8f28c29', 'NtierModelValidator.MODERATOR_SCOPE_EXT_NOT_RECOMMENDED_MAIL_TEMPLATE_UU')
, ('635702d2-8ffb-4a31-a585-d2960d86383c', 'NtierModelValidator.ROLE_MGR_QA_AI')
, ('96989870-cf2d-4bc2-b339-b88baec4faf4', 'ImportMonthlyLevyFromHdrAttachments.LEVY_IMPORT_MAIL_TEMPLATE_UU')
, ('1faebf00-a13a-4c37-8bc0-59cd7f90cbf8', 'RoleUUIDs.ROLE_MQA_ADMIN_UU')
, ('b1ce69f4-8966-44bf-be45-71c0a5743bcc', 'RoleUUIDs.ROLE_MQA_USER_UU')
, ('21acd4f3-2dbd-4d79-894e-112a079f6a53', 'RoleUUIDs.ROLE_ADMIN_FINANCE_UU')
, ('e0d21d5a-5f53-415c-bc36-217b748fcf47', 'RoleUUIDs.ROLE_SNR_ADMIN_FINANCE_UU')
, ('63f72d0b-eaf5-458a-b865-caae248bd949', 'RoleUUIDs.ROLE_MGR_ADMIN_FINANCE_UU')
, ('63a71ba5-f054-4aa6-95c0-74271b584175', 'RoleUUIDs.ROLE_MGR_SDL_FINANCE_UU')
, ('37ee25f2-04f8-4fca-9726-49f2d330cb5e', 'RoleUUIDs.ROLE_LINE_MANAGER_UU')
, ('d6fee49e-6681-4b9f-b6be-ab547514b68d', 'RoleUUIDs.ROLE_SDL_OFFICER_UU')
, ('5969b869-6893-4d44-a63f-76b0869dd40d', 'RoleUUIDs.ROLE_FINANCE_CONTROLLER_UU')
, ('816f52d3-d32d-406e-a708-6624a4ac455c', 'RoleUUIDs.ROLE_PROJECT_ACCOUNTANT_UU')
, ('6859acd7-cbf8-465a-8e11-6c0bbb6030c0', 'RoleUUIDs.ROLE_MGR_CONSUMABLES_FINANCE_UU')
, ('d9363c9a-7cbb-4ac5-a9b2-c2d6cfd6695d', 'RoleUUIDs.ROLE_ASSET_ADMIN_UU')
, ('ae523fa0-467e-433c-b21f-a96b83825227', 'RoleUUIDs.ROLE_ADMIN_FINANCE_CONSUMABLES_UU')
, ('755de15a-ec52-47d3-b128-dc9043db158c', 'RoleUUIDs.ROLE_ADMIN_FINANCE_ASSETS_UU')
, ('c5dacbc6-d380-4b98-b458-d400fda027bc', 'RoleUUIDs.ROLE_ADMIN_FINANCE_PETTY_CASH_UU')
, ('ec3cff52-ea22-4e71-899c-c6c20902cfed', 'RoleUUIDs.ROLE_MGR_IT_UU')
, ('dcf6e303-c291-4afa-8bf2-75efc570ef69', 'RoleUUIDs.ROLE_IT_ADMIN_UU')
, ('c53f0345-59ae-4f5c-b4b1-90e1399543b9', 'RoleUUIDs.ROLE_MQA_STAFF_UU')
, ('fd41ac9a-fef3-438f-a4f9-3f2edd252704', 'RoleUUIDs.ROLE_SNR_MGR_LP_OPS_UU')
, ('a92e7cae-c646-4172-831d-e5543a652ff3', 'RoleUUIDs.ROLE_SNR_MGR_SPU_UU')
, ('5ca95a15-f9d3-4949-bec2-85c2014ecac4', 'RoleUUIDs.ROLE_MGR_LP_OPS_UU')
, ('6f73cc43-f497-4a1e-be09-dfe9c8cfaad5', 'RoleUUIDs.ROLE_AGENT_DG_APPLICATION_UU')
, ('a0e40cd2-0a5a-4e96-abdf-a35debbd40b9', 'RoleUUIDs.ROLE_APPLICATIONS_UU')
, ('28746fc4-8ba8-4257-a200-e204df93865f', 'RoleUUIDs.ROLE_COO_UU')
, ('9dc6f372-c5f9-4aac-b6a0-de2af0a81a2d', 'RoleUUIDs.ROLE_EMCS_UU')
, ('50f4859a-3cc1-4fa2-be62-ed492c9b2ec5', 'RoleUUIDs.ROLE_MGR_SPU_UU')
, ('94554108-e173-490d-a456-497daa990d5c', 'RoleUUIDs.ROLE_SNR_MGR_LP_PROJECTS_UU')
, ('eedb4c80-b930-414d-993d-c66cfa046d3b', 'RoleUUIDs.ROLE_SNR_MGR_QA_UU')
, ('74f8d517-3638-43e6-9c93-4f30e0222a2d', 'RoleUUIDs.ROLE_MGR_LP_PROJECTS_UU')
, ('0699221f-aaea-4ba5-aa99-42c35b5ac950', 'RoleUUIDs.ROLE_MGR_SRU_OLD_UU')
, ('e6dc6ef0-7af2-4699-bcf8-b52546d3a0f1', 'RoleUUIDs.ROLE_MGR_QA_UU')
, ('5a952075-2836-4925-8f9f-2983f5b07e6f', 'RoleUUIDs.ROLE_SNR_MGR_SRU_UU')
, ('3b657cf4-dcca-4a5e-ab82-76c7db2b8a9e', 'RoleUUIDs.ROLE_MGR_SRU_UU')
, ('092f5ce6-1c9f-4990-a470-a3a07525aa98', 'RoleUUIDs.ROLE_SNR_MGR_SDR_UU')
, ('1f34e1ee-4d7c-49d0-8afa-13c4ec206da5', 'RoleUUIDs.ROLE_CFO_OLD_UU')
, ('3bd014ae-43d3-448d-807f-54d0dbd28e86', 'RoleUUIDs.ROLE_CEO_UU')
, ('44fd5a71-dc40-4027-9be6-7ca92c35313d', 'RoleUUIDs.ROLE_SNR_MGR_FINANCE_UU')
, ('6621e797-e16c-417e-ba25-bec0a273de41', 'RoleUUIDs.ROLE_SDF_UU')
, ('b9eca9a2-567b-45de-92de-cf1b2e896aa8', 'RoleUUIDs.ROLE_SDR_ADMIN_UU')
, ('0dc25b56-cb10-4007-9193-3b83fa04cd76', 'RoleUUIDs.ROLE_CFO_UU')
, ('eda0ec39-bc62-434d-93af-82b1ba483c28', 'RoleUUIDs.ROLE_MGR_ME_UU')
, ('3755a836-80ca-4545-95e7-a527548950ad', 'RoleUUIDs.ROLE_MGR_COMMS_UU')
, ('d4b32f8b-6224-4b74-b6e6-4a80c92319b3', 'RoleUUIDs.ROLE_SNR_MGR_COMMS_UU')
, ('2c60d93f-11c6-4096-8b62-3d63594c9c6e', 'RoleUUIDs.ROLE_SNR_MGR_ME_UU')
) AS v(uu, used_by);

-- Tables a code UUID may live in
DROP TABLE IF EXISTS sdr_uu_tables;
CREATE TEMP TABLE sdr_uu_tables (tbl text);
INSERT INTO sdr_uu_tables VALUES
  ('ad_menu'), ('ad_form'), ('ad_window'), ('ad_tab'), ('ad_process'), ('ad_infowindow'),
  ('ad_reference'), ('ad_ref_table'), ('ad_ref_list'), ('ad_val_rule'), ('ad_table'), ('ad_column'),
  ('ad_message'), ('ad_image'), ('ad_role'), ('ad_printformat'), ('ad_sysconfig'), ('r_mailtext');

WITH hits AS (
  SELECT c.uu, t.tbl,
         (xpath('/table/row/x/text()',
            query_to_xml(format('select coalesce(to_jsonb(t)->>%L, to_jsonb(t)->>%L, %L) as x from %I t where %I = %L',
                                'name', 'value', '?', t.tbl, t.tbl || '_uu', c.uu),
                         true, false, '')))[1]::text AS rec_name
  FROM sdr_code_uu c CROSS JOIN sdr_uu_tables t
)
SELECT CASE WHEN count(h.rec_name) = 0 THEN 'NOT FOUND' ELSE 'found' END AS status,
       c.used_by,
       string_agg(h.tbl || ': ' || h.rec_name, ' | ') FILTER (WHERE h.rec_name IS NOT NULL) AS found_as,
       c.uu
FROM sdr_code_uu c
LEFT JOIN hits h ON h.uu = c.uu
GROUP BY c.uu, c.used_by
ORDER BY status, c.used_by;   -- NOT FOUND first
