-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 2, Prod side   |   Mail templates
--
-- FILLED 2026-11-30 with M2 from UAT (103 templates, all System client 0). Read-only.
-- status:
--   SAME                          same UUID, same subject and body
--   TEXT DIFFERS                  same UUID, different subject/body (the pack-in will overwrite Prod's text)
--   MISSING                       not in Prod
--   CLASH: same name, other UUID  Prod has a template with this name but another UUID. The code looks
--                                 templates up by UUID, so the pack-in will add a second one. Decide
--                                 whether to deactivate the old Prod one afterwards.
-- The second result lists templates that exist only in Prod (left alone by the copy).
-- =====================================================================================

DROP TABLE IF EXISTS sdr_mail;
CREATE TEMP TABLE sdr_mail AS
SELECT * FROM (VALUES
-- ===== PASTE HERE (result M2 from UAT) =====
  ('70799803-a105-41c6-a11f-a020a3da75e6', 'Accreditation Audit Batch Approval', 'Accreditation Audit Batch Awaiting Approval (@DocumentNo@)', 'aa6fc6788feffc8c5f51daaf0bfe683a', 0)
, ('c12ac65f-5619-4d14-8573-e7e256817de3', 'Accreditation Audit Batch Recommendation', 'Accreditation Audit Batch Awaiting Recommendation  (@DocumentNo@)', '157cf2eb17001721d85a238001440acb', 0)
, ('51aeebae-fc16-4db8-823b-c038e0413d2f', 'Accreditation Site Visit Tentative Dates', 'The MQA QA Team intends to visit your Organisation', '27d04107aa68b55be16e6a3303fb71e2', 0)
, ('1051b149-f2fa-4758-87f0-b3ac516ef17b', 'Approval of Extension To Submit WSP-ATR Letter', 'Approval of Extension To Submit WSP-ATR Letter', '163adbfcc5ea37f06ea6c26279c76d42', 0)
, ('d47f65bc-48ad-4b0c-8042-bd0188a981bd', 'Assessor/Moderator Expiry', 'Expiry Notification: @Role@ - @ZZ_Assessor@', 'ebf564005c073b2fa92a5543ccfb103c', 0)
, ('fa008fdb-5ba8-4f28-87d5-8b15bfdb6e1f', 'Assessor Registration awaiting final Approval', 'Assessor Registration awaiting final Approval', '66dfc4749ccd1f2e22a596383273d221', 0)
, ('c157e9e9-e05f-4286-b2b9-d9a95361d4cd', 'Assessor Registration Confirmation', 'Confirmation of @=subjectName@ : @=assessorFirstName@ @=assessorSurname@', '8363984f04ed02ba398f7fdee7afab85', 0)
, ('9f932747-a3e7-48ad-9c9f-5527b43c164d', 'Assessor Registration final Approval', 'Assessor @RegistrationType@ Approved', 'df67c2a24b8082ffa27772818bb23147', 0)
, ('e9750b7e-5ccd-4e56-8c0f-e0f9d74bbdd2', 'Assessor Registration Non Recommended Quals or SKills', 'Non Recommended Qualifications or SKills', '4e14005e9d292fdaf037dc21f50d153a', 0)
, ('ac15f34e-2327-4bf0-b8b6-c8ee9f03de77', 'Assessor Scope Extension awaiting final Approval', 'Assessor Scope Extension awaiting final Approval', '6bf3fe5bcb1fc0d8a6b3b7451c5483dc', 0)
, ('2da3098e-4e74-4881-88bb-cc91c6dc37d9', 'Assessor Scope Extension final Approval', 'Assessor Scope Extension Approved', 'af50409c74e03818a445595709bcb333', 0)
, ('5d83ad12-003b-4401-afa2-f244979b3553', 'Assessor Scope Extension Non Recommended Quals or SKills', 'Non Recommended Qualifications or SKills', 'd181dfff3c73178e60bb60b5f4d014dd', 0)
, ('61aeebae-fc16-4db8-823b-c038e0413d3f', 'Audit Notification', 'Audit Notification', 'f8b5121cff3eaea2c794bac4f33b972e', 0)
, ('89d12263-ab09-4b24-9868-843642bf61b1', 'Consumable Awaiting Approval', 'Consumable Request Awaiting Approval', 'e7e75cbffa08c5cb95346a60d857d971', 0)
, ('9ae84f76-9f37-4dad-a863-ef71b233abd6', 'Consumables Has Been Approved', 'Consumable Request Has Been Approved (@DocumentNo@)', 'd4e4fdc34777ef0acc3057703834f5af', 0)
, ('07724870-26c9-452c-baf0-cd2be2471429', 'Consumable Snr Admin Approval', 'Consumable Request Awaiting Approval ', '66a68d560fdc577fcce28c944bfaf880', 0)
, ('939ffb0c-7f9f-4939-9517-ac7e3d578bdd', 'Consumable Snr Admin Manager Approval', 'Consumable Request Needs to be Issued (@DocumentNo@)', '4b671892a546d48cb4b11d64d5796a86', 0)
, ('6ade8b5d-f63c-4ead-a587-8ee9a77d9e17', 'Document Has Been Submitted', 'Document Has Been Submitted', '76f4ab4a1cda9c39c47cda8567154d86', 0)
, ('0a9d567f-49ac-4662-b4c3-315018a4475e', 'Inter-SETA Transfer from MQA - Approval Email', 'Inter-SETA Transfer from MQA', '0e83c304ae50af1bb11ea94d73a2ff9c', 0)
, ('20ee1203-1243-456c-873b-de244fdaf952', 'Invoice Batch Approval Has Been Rejected', 'Invoice Batch Approval Has Been Rejected (@DocumentNo@)', 'e10bf3733221b1ee84f7ecd117206a87', 0)
, ('43931cc2-d6c2-4832-ad8c-a1e5592e6fc5', 'Invoice Batch Has Been Approved', 'Invoice Batch Has Been Approved (@DocumentNo@)', 'acf7b76d32c5a5f3bdc1297290b8768d', 0)
, ('decb90a4-be3d-486f-8d4d-272f05e89bc3', 'Invoice Batch Recommendation', 'Invoice Batch  Awaiting Recommendation  (@DocumentNo@)', '64bc27fc565ee4558f1f23416218e105', 0)
, ('1e79281e-857b-4a68-9312-e0206661059d', 'Invoice Batch Recommendation Has Been Rejected', 'Invoice Batch Recommendation Has Been Rejected (@DocumentNo@)', '278f2b040b03fb84697f4ebd7a32e32e', 0)
, ('84f34639-f71f-4a49-ab01-5345d9063ae0', 'Invoice Batch Request Approval', 'Invoice Batch  Awaiting Approval  (@DocumentNo@)', '086791a9fdc059fee07c5cb24694c8b4', 0)
, ('bdc77a6f-f5ae-4dcc-8d23-8144637a17f4', 'IT System Request Account created', 'IT System Request Account Created ', '98fc2bfc88a51f5e55930f12a03ccbdb', 0)
, ('7ee42cbc-7359-44b1-a411-988a7649eec1', ' IT System Request Approval', 'IT System Request Awaiting Approval  (@DocumentNo@)', '7516fb504742b947130e88193fb81cce', 0)
, ('039a6256-be93-43a3-8f62-f78921cfd581', 'IT System Request Approval', 'IT System Request Needs Actions ', '1573ddeb59dfefc70088e6592853d380', 0)
, ('eac216ef-5331-4d12-980d-7d7710b9829c', 'Learner Confirmation', 'Learner Registration Confirmed', '14298a3be73328b4deb2131bbccb31ac', 0)
, ('a11824e3-79b0-423f-b44f-2ba64decc32b', 'Learner Recommended', 'Learner Registration Recommended', '523dfd5297cf50c81ea8f26136129c6c', 0)
, ('ba58e3ff-6b42-4f4c-be01-cfbe1255803e', 'Learner Registration Query', 'Learner is Queried', '8e753a6afddccd617637ad5e13c74b45', 0)
, ('96989870-cf2d-4bc2-b339-b88baec4faf4', 'Levy Files Import Complete', 'Levy Files Import Complete - Year: @FiscalYear@ Month: @ZZ_Month@', 'ae6ad92410f5cf77a14867e49b82c8ab', 0)
, ('e49493ce-1e00-4d65-a537-bc962e419bbc', 'MFA Validation Code', 'MFA Validation Code for iDempiere', 'ac7c977fda6c749924c04005dd214921', 0)
, ('2355edbe-87d9-4a6f-b4d3-1ac733521a27', 'Moderator Registration awaiting final Approval', 'Moderator Registration awaiting final Approval', '8484efb910e2abe7ea129c3e034e0824', 0)
, ('f8af2182-e4be-405a-9648-12fb4e1464f0', 'Moderator Registration final Approval', 'Moderator @RegistrationType@ Approved', 'db08b2a905f2a6aa68146f5c50a9c74a', 0)
, ('9b1d46cd-80bd-4014-8c7e-eaf8ba948057', 'Moderator Registration Non Recommended Quals or SKills', 'Non Recommended Qualifications or SKills', '8093c7a7b91412311419a4f7604f203e', 0)
, ('384532c5-b0f5-43bd-a712-fa87fdaf0499', 'Moderator Scope Extension awaiting final Approval', 'Moderator Scope Extension awaiting final Approval', 'a2145df6f706fb14ddb88bc72d6d9d71', 0)
, ('e27ca630-dd33-4946-af9f-cc16a4bf2d7b', 'Moderator Scope Extension final Approval', 'Moderator Scope Extension Approved', 'c6a14ad5d79b1475574b7df34ad06382', 0)
, ('ee081c70-ea83-44b4-950a-7293e8f28c29', 'Moderator Scope Extension Non Recommended Quals or SKills', 'Non Recommended Qualifications or SKills', '36dbbc15e21e568f39882cbc42561d7c', 0)
, ('0a301e05-7efc-42ec-9178-6d792d459ceb', 'Program Maintenance Awaiting Approval', 'Program Maintenance Awaiting Approval (@DocumentNo@) ', 'ce4e73605d7e321f9b4fbd861609c933', 0)
, ('a67775af-9848-4bc6-b153-391ea435e6f4', 'Program Maintenance Has Been Approved', 'Program Maintenance Has Been Approved (@DocumentNo@)', '27ec052f8a210ae4aeeafa35cdf2ec47', 0)
, ('946cea64-165d-4982-87e0-f5ef039ba601', 'Program Maintenance Has Been Rejected', 'Program Maintenance Has Been Rejected (@DocumentNo@)', '5ffa8eefa580f9303659c6ac6b833bc4', 0)
, ('cab3810e-021b-414e-8934-d1fe26da4365', 'REGISTRATION_OTP', 'Your MQA OTP Code', 'f46794c87c91564740991e5b8a7f28ef', 0)
, ('91ed6c30-e014-465a-890d-6a7e110f58ca', 'REGISTRATION_WELCOME', 'Welcome to MQA', 'c8c684f2eeba7bffec2b60a563ff3cc0', 0)
, ('e936277c-81d9-49cf-8fcf-29096e734719', 'Request for Extension Has Been Approved', 'Request for Extension Has Been Approved (@OrgName@)', '9223306367c870e00d92b552ed7a454f', 0)
, ('ef831f37-8cd4-497d-b989-cd4de35df525', 'Requests for Extension Has Been Submitted', 'Request for Extension Has Been Submitted (@OrgName@)', 'ce9783e357cfbed511a02a7515b9e9e7', 0)
, ('5f8909f9-0300-4a86-a6e7-d5bac935158c', 'Requests for Extensions (Batch) Approval Has Been Rejected', 'Requests for Extensions (Batch) Approval Has Been Rejected (@DocumentNo@)', '01163191a95ef9e061bd9fd8bcf3cfb4', 0)
, ('676a56a1-bf53-4195-9fcc-b432e9fdb340', 'Requests for Extensions (Batch) Recommendation', 'Requests for Extensions (Batch) Awaiting Recommendation  (@DocumentNo@)', '45d44f25f1d8adfb56603781ae3b4f37', 0)
, ('a7e35d44-1ef0-4e95-ba60-a04fae61f278', 'Requests for Extensions (Batch) Request Approval', 'Requests for Extensions (Batch) Awaiting Approval  (@DocumentNo@)', '7ae6dd504102cd1ad60933032062b578', 0)
, ('dacb87f8-2b90-4999-9401-b0ae12803700', 'Requests for Extensions Recommendation Has Been Rejected', 'Requests for Extensions (Batch) Recommendation Has Been Rejected (@DocumentNo@)', 'a1717df76ddb21d3adc4e92d3d022540', 0)
, ('b8938ab2-d3e8-4cc5-9eae-cf27670d2dae', 'Reset Password', 'MQA Reset Password ', '82ba9e6f389bb58077e1e96ed2378ce0', 0)
, ('6be8b4db-3ce0-44b4-850b-4138deabfcfe', 'SDF Org Link Approval Letter', 'SDF Approval Letter', '250629a82b8def55d21aa922a86220d4', 0)
, ('1eade0de-1c9e-41ca-8e9c-ab3edc5b2a48', 'SDF Org Link Not Approved Letter', 'SDF Not Approved Letter', '8d92d0280f7a9364d4a2c266ae9d8ecd', 0)
, ('00a3c0c0-93e6-40d1-ac00-962e92d0977e', 'SDF Request to Link to Organisation Approval', 'Approved: SDF Request to Link to Organisation', '0f6aad73f9500cc8f9b1097af6927583', 0)
, ('0fda3062-a8b0-43f6-aeef-006fe68989df', 'SDF Request to Link to Organisation Disapproval', 'Disapproved: SDF Request to Link to Organisation', '97a10640e0996cfd2af2a450f61e66d5', 0)
, ('97b377a4-383a-4bf2-8714-3e47accdc7fc', 'SDP User Login Credentials', 'Login Credentials', '8fd9a83e30359efbf60b9747a4902999', 0)
, ('bb8d6f79-4bea-448d-a55e-43f52116a03c', 'Successful Application Form Submission', 'Successful Application Form Submission @=appFormTitle@ - @=appFormDocno@', 'b566c35c3ce251c1133f7efd62e6842b', 0)
, ('8763dcdc-4b83-44e5-b84a-c54e6a5beafe', 'Successful WSP-ATR Submission', 'Successful WSP-ATR Submission', '1e6d368652fac3ba4f19d15dd457e1bd', 0)
, ('2734db4c-9708-4cdc-ae9d-b4db688e5317', 'System Access Request Awaiting Approval', 'System Access Request Awaiting Approval  (@DocumentNo@)', '6cf0b63f68fe91a5f9606abf3866ba8a', 0)
, ('f74a138c-40a9-41a1-b493-7ef254a1ff18', 'System Access Request Has Been Approved', 'System Access Request  Has Been Approved  (@DocumentNo@)', 'babe375fa91f06f0d463697332dd8b00', 0)
, ('d9bb2518-d2bd-4905-bee1-b225b0e658bd', 'System Access Request Line Manage Reject', 'System Access Request Has Been Rejected ', 'ca458a0d6f25c1a6a041c02952d05e27', 0)
, ('05011c3b-c1db-4241-8f11-a595598bb742', 'Temporary Org Branch Registration Complete', 'Temporary Org Branch Registration Complete: @OrganisationName@', '0f2875177649b1c95d7eb2c4ba1f078a', 0)
, ('4ace9d73-8349-44a6-8d2d-5a0838c79362', 'Temporary Registration Complete', 'Temporary Org Registration Complete: @OrganisationName@', 'd21765e17618ca7637d219d92042c02b', 0)
, ('9f4d0933-b50c-4c09-93ef-df899097af4a', 'WPA Application - CEO Approves', 'WPA Application approved', '614454bdd01edfe7e010d35a41591bf0', 0)
, ('36617dac-4fb0-474a-8a7e-2ac99714b7be', 'WPA Application - CRO Recommends', 'WPA Application awaiting your evaluation', 'a882baa09017be7622a160ef0dbda356', 0)
, ('34752f02-3fc3-4f93-95bb-d57e0bd38aa7', 'WPA Application - Manager QA - AC Recommends', 'WPA Application awaiting your evaluation', '7a48347b70ef3b921e136c1d0d6535e7', 0)
, ('9c2cd4bd-b071-454c-84c4-945dc11336c2', 'WPA Application - Not Recommended', 'WPA Application awaiting your evaluation', 'a970e49dba918e2fec39be27f3ca51df', 0)
, ('6baf3f09-aeb7-4c32-90b6-e4fb4f25f165', 'WPA Application - Officer - QA Accreditation Recommend', 'WPA Application awaiting your evaluation', 'b75a69a0136c5635b890a11fcf5d9d54', 0)
, ('8b04fe39-c8dc-48b6-a72e-e07e8f86190e', 'WPA Application - Snr Mgr QA Recommends', 'WPA Application awaiting your evaluation', '9c0d556dd99c7edae5b76838e1a1ce37', 0)
, ('c981b4f2-a103-4e62-a79f-f7401620bebe', 'WSP ATR Query Letter', 'WSP-ATR Query', '3809685e3aed9720dcd76f2bf68f6127', 0)
, ('1d732262-1ade-41b1-bf4f-20d4b5609c35', 'WSP ATR Submission Acknowledgement of Receipt Letter', 'WSP ATR Submission Approval ', '738e216a150432fd2e31d81609fb49d9', 0)
, ('6a3d10f8-8f15-4106-a491-e365dff4a7b2', 'WSP ATR Submission Approval Letter', 'WSP ATR Submission Approval ', '394ca7d0ca010a31cb515dd4a1d1328b', 0)
, ('07cbb3b1-73a6-42be-b0e9-c9a78c91cebd', 'WSP/ATR Submission Awaiting Final Approval', 'WSP/ATR Submission  Awaiting Final Approval  (@DocumentNo@)', 'f55147f03d7754c7d26392046d0a651e', 0)
, ('ae9be4e7-febd-49df-be5a-3e29056aaf1b', 'WSP/ATR Submission Awaiting Final Rejection', 'WSP/ATR Submission  Awaiting Final Rejection  (@DocumentNo@)', '86619a4ff26b1197bc9d921ee64a6672', 0)
, ('fbed9763-d4b8-4e12-9317-3876575e469b', 'WSP/ATR Submission Recommended For Evaluation', 'WSP/ATR Submission  Awaiting Recommendation  (@DocumentNo@)', 'f670f877a85226a41dd9dc486ba94703', 0)
, ('0dee6a74-ff9e-4e62-b4cc-457c2d822c09', 'WSP/ATR Submission Refer Back', 'WSP/ATR Submission  Referred back  (@DocumentNo@)', '2476446367819661e0563383daa82d3c', 0)
, ('7d15c862-bf37-4632-a89e-d91c1fe2618c', 'WSP/ATR Submission Rejected', 'WSP/ATR Submission  Rejected  (@DocumentNo@)', '0acb17154995ec2cf7108e53019ce2d5', 0)
, ('211d7f4f-949a-445c-8832-2e38cab46393', 'ZZ Asset Disposal Awaiting Approval', 'Asset Disposal For @A_Asset_ID.Name@ Awaiting Approval (@DocumentNo@)', '8843d87aacad18672906ae7f233f25b3', 0)
, ('75bf1652-fd8b-461c-8ed6-3959a69eb32a', 'ZZ Asset Disposal Has Been Approved', 'Asset Disposal For @A_Asset_ID.Name@ Has Been Approved (@DocumentNo@)', '42a7d29d6ae0c990e312b9a4684fa1eb', 0)
, ('91f0536e-89e5-489c-b667-71a7335d72a0', 'ZZ Asset Disposal Has Been Rejected', 'Asset Disposal For @A_Asset_ID.Name@ Has Been Rejected (@DocumentNo@)', 'd3db1c5c5289fc4c66d61e8fcdecec71', 0)
, ('876eb627-a518-4e97-a75a-636d58190eb1', 'ZZ Asset Revaluation Awaiting Approval', 'Asset Revaluation For @A_Asset_ID.Name@ Awaiting Approval (@DocumentNo@)	', 'b724c8bf07cdb3427a47134ba16904c1', 0)
, ('e168b3c6-4740-4014-93fd-1451d05337b1', 'ZZ Asset Revaluation Has Been Approved', 'Asset Revaluation For @A_Asset_ID.Name@ Has Been Approved (@DocumentNo@)', 'cfa16fb60359856bf1d44f2c2c494706', 0)
, ('527e7b15-08f6-4dd7-ae4c-60f7ebac8ce9', 'ZZ Asset Revaluation Has Been Rejected', 'Asset Revaluation For @A_Asset_ID.Name@ Has Been Rejected (@DocumentNo@)', '21af42c7f28c716133c3f45697f03bd3', 0)
, ('5d58f70c-88e2-4df2-9ada-edf72fb529c6', 'ZZ Asset Transfer Awaiting Approval', 'Asset Transfer For @A_Asset_ID.Name@ Awaiting Approval (@DocumentNo@)', '4c74842808d1a97d5addc630a1e8698f', 0)
, ('4c561c9b-bc4d-4fcc-a9db-9ba11c8d4dcb', 'ZZ Asset Transfer Has Been Approved', 'Asset Transfer For @A_Asset_ID.Name@ Has Been Approved (@DocumentNo@)', 'af336b692a074ff8faddd8567d829870', 0)
, ('14e7bd24-ab27-434c-ba25-c9e545e8659a', 'ZZ Asset Transfer Has Been Rejected', 'Asset Transfer For @A_Asset_ID.Name@ Has Been Rejected (@DocumentNo@)', '7dc7826252330d7fa094125b9c3d6646', 0)
, ('d6ec624b-b4f3-437e-a632-16535bc2d69a', 'ZZ Funding Policy Has Been Completed', 'Funding Policy For (@DocumentNo@) has been completed', 'dc792c6ad16c68d697956cc45ed657b8', 0)
, ('fdbe1ef0-9593-485a-bed5-08c62aa6c609', 'ZZ Inter SETA Transfer Notify Admin SDR Reject CEO', '[Action Required] Organization rejected by CEO: @=BPName@', '1355b9434e9ece7a3ca92a234dbde5d9', 0)
, ('893f194e-1c65-479a-b9fe-62aa4a5c624d', 'ZZ Inter SETA Transfer Notify Admin SDR Reject CFO', '[Action Required] Organization rejected by CFO: @=BPName@', '1ff98c78b34653d4a9226fd797a59cea', 0)
, ('262814b1-81ab-4a02-8459-cf4e77f58b21', 'ZZ Inter SETA Transfer Notify Admin SDR Reject COO', '[Action Required] Organization rejected by COO: @=BPName@', '288d1736b7d3aaa6980a1ef8642a8730', 0)
, ('20ed2b6c-f8ad-4360-96e6-623d286af0d6', 'ZZ Inter SETA Transfer NotifyAdminSDR Reject MgrSDR', '[Action Required] Organization rejected by Mgr SDR: @=BPName@', '06ffc50734248b6b6a240080170bc7ed', 0)
, ('5c88c333-39af-480b-bb16-a0b83ac1f62c', 'ZZ Inter SETA Transfer Notify Admin SDR Reject SnrFinance', '[Action Required] Organization rejected by Senior Mgr Finance: @=BPName@', '4c94a0cd79a65f11851846a10b0fd295', 0)
, ('feb0838f-37c7-449d-b0d3-536df74e11c9', 'ZZ Inter SETA Transfer Notify All Approved', '[Notification] Organization Approved: @=BPName@', 'b1bff964d8023d6503939ed209d285d4', 0)
, ('6e47bbbd-2093-42c1-b30b-389b7348c010', 'ZZ Inter SETA Transfer Notify CEO Prepared', '[Action Required] Organization prepared for CEO Approval: @=BPName@', '1da9169e4a5b8078a5fc072b39bae832', 0)
, ('fdec2765-6b9f-4daf-832c-0cfe86e251eb', 'ZZ Inter SETA Transfer Notify CFO Recommend', '[Action Required] Organization recommended by COO: @=BPName@', 'd22964dd2dcb2b707409cc117800d03e', 0)
, ('3a386229-31b0-41d6-a63d-37e9eae89c29', 'ZZ Inter SETA Transfer Notify COO Recommend', '[Action Required] Organization recommended by Senior Mgr Finance: @=BPName@', 'f8a56b0764e73fe2bd666975a4a97fe8', 0)
, ('cc606c26-3bb9-4a62-89f9-b9c03d0aae9c', 'ZZ Inter SETA Transfer NotifyMgrSDR Uploaded', '[Action Required] Request for Organisation: @=BPName@', '0b7563f5f1dfaf9897678ca265824760', 0)
, ('6b13b986-2f69-41b9-8cf8-d6e4f1164100', 'ZZ Inter SETA Transfer Notify Prepare CEO', '[Action Required] Organization ready for CEO review: @=BPName@', '967546df5e3208c4fc5cb70ae6ec3920', 0)
, ('578cb9be-5a5a-4608-9c8d-64e94a489a4b', 'ZZ Inter SETA Transfer NotifySnrMgrSDR Recommend', '[Action Required] Organization recommended by Mgr SDR: @=BPName@', '924fe85a5119d84da0d5cbc8bc3a6a03', 0)
, ('41e8c6d4-4053-4356-91cb-f4d9b2c2dd30', 'ZZ Open Application Awaiting Approval', 'Open Application Awaiting Approval (@DocumentNo@)', 'ad6b9a19ccfb221c0e03689ad65b9fc0', 0)
, ('f44905ca-c16a-4b1a-9e2b-1f9cc6776e8d', 'ZZ Open Application Awaiting Recommendation', 'Open Application Awaiting Recommendation (@DocumentNo@)', '7cee8fdb13f16495a248c9ec0f78cfbb', 0)
, ('2da51688-4957-4ea6-830c-822f5df6f620', 'ZZ Open Application Has Been Approved', 'Open Application Has Been Approved (@DocumentNo@)', '894c2f6b6ccfeb4091b1aeeedad37623', 0)
, ('3042134e-9206-47c5-bf8e-021835ff69f7', 'ZZ Open Application Has Been Rejected', 'Open Application Has Been Rejected (@DocumentNo@)', '0934b1a6edeb5da833dcbf7d57cc73ba', 0)
, ('96dc984d-af82-4dd3-9b10-a59386a5a03b', 'ZZ SDF Linked Organisations', 'SDF Linked Organisations (@DocumentNo@)', 'f756427347705ff3f26c1f8389017bc9', 0)

-- ===========================================
) AS v(uu, name, mailheader, text_hash, ad_client_id);

SELECT CASE
         WHEN p.r_mailtext_id IS NOT NULL AND md5(coalesce(p.mailheader, '') || '|' || coalesce(p.mailtext, '') || '|' ||
                                                  coalesce(p.mailtext2, '') || '|' || coalesce(p.mailtext3, '')) = v.text_hash
              THEN 'SAME'
         WHEN p.r_mailtext_id IS NOT NULL THEN 'TEXT DIFFERS'
         WHEN n.r_mailtext_uu IS NOT NULL THEN 'CLASH: same name, other UUID'
         ELSE 'MISSING'
       END AS status,
       v.name, v.mailheader, v.uu AS uat_uu, n.r_mailtext_uu AS prod_uu_same_name
FROM sdr_mail v
LEFT JOIN r_mailtext p ON p.r_mailtext_uu = v.uu
LEFT JOIN LATERAL (SELECT string_agg(x.r_mailtext_uu, ', ') AS r_mailtext_uu
                   FROM r_mailtext x WHERE x.name = v.name AND x.r_mailtext_uu <> v.uu) n ON true
ORDER BY 1, v.name;

-- Templates only in Prod
SELECT p.name, p.mailheader, p.r_mailtext_uu, p.isactive
FROM r_mailtext p
WHERE p.ad_client_id IN (0, 1000000)
  AND NOT EXISTS (SELECT 1 FROM sdr_mail v WHERE v.uu = p.r_mailtext_uu)
ORDER BY p.name;
