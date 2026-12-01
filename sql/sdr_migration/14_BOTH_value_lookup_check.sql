-- =============================================================================================
-- SDR migration UAT -> Prod | STEP 14 (run on BOTH UAT and Prod) | Records the code finds by NAME
-- =============================================================================================
-- Step 04 checked records the code finds by UUID. Some code finds records by Search Key / Value
-- instead (e.g. the SDF "Statement" button looks for AD_Process Value 'MandatoryGrantStatementWeb').
-- Those were not covered. This lists every such name and whether the database has it.
-- Read-only. Run on UAT and on Prod and send both results; a row found on UAT but MISSING on Prod
-- has to be packed out from UAT.
-- =============================================================================================

-- V1 Processes looked up by Value (or by Classname) in the code
SELECT 'AD_Process' AS kind, k.key,
       CASE WHEN p.ad_process_id IS NULL THEN 'MISSING' WHEN p.isactive = 'N' THEN 'INACTIVE' ELSE 'found' END AS status,
       p.value, p.name, p.classname, p.accesslevel, p.entitytype, p.ad_process_uu,
       (SELECT count(*) FROM ad_process_para pp WHERE pp.ad_process_id = p.ad_process_id) AS params
FROM (VALUES ('MandatoryGrantStatementWeb'), ('GenerateSORProcess'), ('PrintLearnerRegistrationLetter')) AS k(key)
LEFT JOIN ad_process p ON p.value = k.key
UNION ALL
SELECT 'AD_Process (by class)', p.classname, CASE WHEN p.isactive = 'N' THEN 'INACTIVE' ELSE 'found' END,
       p.value, p.name, p.classname, p.accesslevel, p.entitytype, p.ad_process_uu,
       (SELECT count(*) FROM ad_process_para pp WHERE pp.ad_process_id = p.ad_process_id)
FROM ad_process p
WHERE p.classname ILIKE '%MandatoryGrantStatement%'
ORDER BY 1, 2;

-- V2 Menu entries / parameters of the statement process(es), to see what a pack-out must include
SELECT p.value AS process, 'AD_Process_Para' AS kind, pp.columnname AS item, pp.ad_reference_id::text AS detail, pp.ad_process_para_uu AS uu
FROM ad_process p JOIN ad_process_para pp ON pp.ad_process_id = p.ad_process_id
WHERE p.value = 'MandatoryGrantStatementWeb' OR p.classname ILIKE '%MandatoryGrantStatement%'
UNION ALL
SELECT p.value, 'AD_Menu', m.name, m.isactive, m.ad_menu_uu
FROM ad_process p JOIN ad_menu m ON m.ad_process_id = p.ad_process_id
WHERE p.value = 'MandatoryGrantStatementWeb' OR p.classname ILIKE '%MandatoryGrantStatement%'
ORDER BY 1, 2, 3;

-- V3 SysConfig read by name (the statement report path; it has a code default, so MISSING is OK)
SELECT 'AD_SysConfig' AS kind, k.key,
       CASE WHEN s.ad_sysconfig_id IS NULL THEN 'MISSING (code default used)' ELSE 'found' END AS status,
       s.value, s.ad_client_id, s.ad_sysconfig_uu
FROM (VALUES ('MQA_REPORT_JRXML_PATH'), ('FROM_EMAIL_USER_ID'), ('SNR_MGR_SDR_ROLE_ID')) AS k(key)
LEFT JOIN ad_sysconfig s ON s.name = k.key
ORDER BY 2, 5;

-- V4 Custom messages the code reads with Msg.getMsg (standard iDempiere ones left out)
SELECT 'AD_Message' AS kind, k.key,
       CASE WHEN m.ad_message_id IS NULL THEN 'MISSING' ELSE 'found' END AS status,
       left(m.msgtext, 60) AS msgtext, m.ad_message_uu
FROM (VALUES
  ('FINANCEDEPTCHECKLISTERROR'), ('FINANCEROLESINVOICEBATCHCREATE'), ('FINANCEROLESINVOICEBATCHINPROG'), 
  ('INVALIDPROGRAMID'), ('INVOICEBATCHSTATUSDRAFTED'), ('MANAGERINVOICEBATCHCOMPLETED'), 
  ('MANAGERINVOICEBATCHDRAFT'), ('OVERLAPPINGOPENAPP'), ('PROCEDURECHECKLISTMUSTBETICKED'), 
  ('STARTDATEBEFORENDDATE'), ('ZZAssessorMissingLinkQualificationSkillsProgramme'), ('ZZAssessorWrongStatus'), 
  ('ZZCellDataWrongDataType'), ('ZZLearnerRegisterSuccess'), ('ZZMaintainOrgAcceptChildOrgOnly'), 
  ('ZZMaintainOrgChildLinked'), ('ZZMaintainOrgChildOrgNotFound'), ('ZZMaintainOrgDuplicateSdlNoOtherRow'), 
  ('ZZMaintainOrgMissingOrg'), ('ZZMaintainOrgSelfReference'), ('ZZMissingMatchingDelegate'), 
  ('ZZOrgLinkChildParentUploads'), ('ZZOrgLinkMissingOrg'), ('ZZOrgLinksMissingOrg'), 
  ('ZZ_QAAuditAllocation_Observation'), ('ZZRequestOrgLinkRoleTypeUsed'), ('ZZRequestOrgLinkSdfUsed'), 
  ('ZZValidateFormFail'), ('ZZValidateNotNull'), ('ZZValidateOrgLinkRequiedSDFType'), 
  ('ZZValidateOrgLinkWrongSDFType'), ('ZZValidateRequiredCheck'), ('ZZWrongValueForDocUploadDef'), 
  ('ZZ_WrongWorkflowState')
) AS k(key)
LEFT JOIN ad_message m ON m.value = k.key
ORDER BY 3 DESC, 2;

-- V5 Element labels the web forms read by ColumnName (Msg.getElement / Msg.translate).
--    A missing element shows as a blank label on the form (e.g. Organisation Details > General Details).
SELECT 'AD_Element' AS kind, k.key,
       CASE WHEN e.ad_element_id IS NULL THEN 'MISSING' ELSE 'found' END AS status,
       e.name, e.printname, e.entitytype, e.ad_element_uu
FROM (VALUES
  ('Address1'), ('Address2'), ('Address3'), ('Address4'), ('Address5'), ('AD_PrintFormat_ID'), 
  ('C_Invoice_ID'), ('Comments'), ('C_Order_ID'), ('CreateFrom'), ('C_UOM_ID'), ('IsValid'), ('M_InOut_ID'), 
  ('M_Locator_ID'), ('M_Product_ID'), ('M_RMA_ID'), ('OrgName'), ('Quantity'), ('ValidateAddress'), 
  ('VendorProductNo'), ('ZZInterventionList'), ('ZZLastSchoolEmis'), ('ZZLegalName'), ('ZZOrgReferenceNo'), 
  ('ZZPayeNumber'), ('ZZ_SDL_No'), ('ZZTradeName')
) AS k(key)
LEFT JOIN ad_element e ON e.columnname = k.key
ORDER BY 3 DESC, 2;
