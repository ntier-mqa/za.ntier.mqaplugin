-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 10, UAT side   |   read-only
--
-- The dictionary pack-out, built from 01/07/09 (2026-11-30). Only the specific missing objects
-- plus all 28 DIFFERS rows (UAT value wins). Every row is selected by UUID.
--
-- How to use (UAT, logged in as SYSTEM):
--   Pack Out -> new package, e.g. SDR_Dictionary_20261130. Leave "From Date" empty.
--   One detail per P2 row, in seq order: Type = Data, Table = packout_table,
--   SQL Statement = sql_statement. Then Export Package.
--   2Pack hands these rows to the AD_Column / AD_Field / ... handlers, so new columns get
--   created in the Prod database on pack-in (IsSyncDatabase = Y on UAT).
--
--   P1  every object in the pack, with why it's in (sanity: all found_on_uat = true)
--   P2  the pack-out detail lines, with the row count each returns on UAT
--
-- All 28 DIFFERS rows take UAT's value (decision 2026-11-30), including the 7 where Prod was
-- changed more recently; those are marked "Prod newer" in P1.
-- Not in this pack: the 5 messages Prod has under another UUID, learner/QA columns, ZZLkpSchoolEmis.
-- Optional extra detail: Type = Table, ZZ_WSP_ATR_INFOWINDOW_V (AD_Table only; the view already exists in Prod).
-- =====================================================================================

DROP TABLE IF EXISTS sdr_pack;
CREATE TEMP TABLE sdr_pack (seq int, tbl text, uucol text, label text, uu text);
INSERT INTO sdr_pack VALUES
  (10, 'AD_Process', 'AD_Process_UU', 'ZZ_UndoWspAtrSubmission - Undo WSP-ATR Submission (new)', '39152c75-8af7-418a-be3f-522044a74585'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_WSP_ATR_Submitted.ZZ_UndoSubmission (new, button for Undo process)', '33f384f9-aa2f-49ba-b91a-2fc9fadf75e1'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_WSP_ATR_Veri_Checklist.ZZ_ATRTotal (new)', '49c225a4-7c9e-4f5b-a3e2-72e43770adce'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_WSP_ATR_Veri_Checklist.ZZ_WSPTotal (new)', '25f994df-a5c7-4dc1-9566-d401189f2efb'),
  (20, 'AD_Column', 'AD_Column_UU', 'AD_User.Name_Surname (new, virtual)', '627470cc-f973-4ba9-98c0-ee95cf1ce376'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_WF_Header.AD_Org_ID (UAT: updateable Y)', '0d4940d3-f2b4-4cae-bf05-221f092661f9'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZPerson.ZZMiddleName (UAT: updateable Y)', '3bd74937-b934-40b4-a84a-b075d6d058c4'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_Application_Form.OrgName (UAT name; Prod newer)', 'd98b883d-f265-4646-90c6-fca8b8227f67'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_Occupations_Ref.Value (UAT name; Prod newer)', '050cb953-afd1-467d-93cc-68fb41e19f56'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_WF_Next_Node.ZZ_WF_Next_Node_ID (UAT name; Prod newer)', 'ad8280c1-16cb-4376-9954-e661f34f0bcd'),
  (20, 'AD_Column', 'AD_Column_UU', 'ZZ_WSP_Employees.Value (UAT name; Prod newer)', 'f2e6a9d0-60de-4645-83cf-3062007c6cea'),
  (30, 'AD_Field', 'AD_Field_UU', 'WSP-ATR Submission > Undo Submission (new)', 'b9cbcf64-b83f-4cb5-b7c5-7c7deedc3fcc'),
  (30, 'AD_Field', 'AD_Field_UU', 'Inter SETA Transfer to MQA > Date Requested (UAT layout)', '32dbe65d-5f5e-453d-a3e2-bc513ca45b30'),
  (30, 'AD_Field', 'AD_Field_UU', 'Inter SETA Transfer to MQA > Document Action (UAT: hidden)', 'ec8584fc-488c-419e-8ef0-0621d67a22ba'),
  (30, 'AD_Field', 'AD_Field_UU', 'Inter SETA Transfer to MQA > Document Status (UAT: hidden)', '7f61f647-14a4-4814-80cd-1baa733a510d'),
  (30, 'AD_Field', 'AD_Field_UU', 'Inter SETA Transfer to MQA > From SETA (UAT layout)', '506fa0da-3b84-41c9-a5ca-9b467ebc662e'),
  (30, 'AD_Field', 'AD_Field_UU', 'Inter SETA Transfer to MQA > Search Key (UAT: hidden)', '198a82f9-2cfc-4368-85a0-e223e68ddf38'),
  (30, 'AD_Field', 'AD_Field_UU', 'WSP-ATR Submission > Validate And Import Wsp Atr Data From Template (UAT: hidden)', 'd5d80850-ad43-4ecf-90c1-62a4e7837d67'),
  (30, 'AD_Field', 'AD_Field_UU', 'SDF Request Org Link > Rejected By (UAT name; Prod newer: "Rejected ID")', '6d167cd8-095a-4203-a72c-39e66e19d5c2'),
  (30, 'AD_Field', 'AD_Field_UU', 'SDF Request Org Link > WF Run Process (UAT name; Prod newer: "Document Action")', '9083e2de-4a0f-4cab-860d-2c858b086748'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Reason (new)', 'f1540d11-f5e2-416f-a0ef-3ed0d0004777'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.Approve (UAT)', '29775ab1-2681-47f0-8d6a-73b98f828ff3'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.Recommend (UAT)', '673b4059-ec3a-412a-b33c-a489025a5d60'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.Verify (UAT)', 'de16f85a-f4bf-4726-a101-8593b26938ca'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess_WSP_Submission.Approve (UAT)', 'd4cc1da7-16d5-434d-99d5-cbec5c16b7d8'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess_WSP_Submission.Recommend (UAT)', 'a388cabc-e3e9-4260-bee0-0dccb05c8a4e'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess_WSP_Submission.Verify (UAT)', '8bc10395-eead-4edd-9870-40efe3945e28'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Missing_Emp_Rep_Sign (UAT)', 'c701c7dd-139d-4b64-a9a0-f10701ea192e'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Missing_Sen_Fin_CFO_Sign (UAT)', '9bdad29a-e777-40fb-9d88-73b687a72b58'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Missing_Sen_Org_CEO_Sign (UAT)', 'e4dec9d3-4f01-4a6e-abf5-68cea8779902'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Missing_Union_Rep_Sign (UAT)', '268a6ca2-1f02-4dfa-b04c-d6eea15ebc93'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Person_Sign_Many_Times (UAT)', '54713da7-67a5-421a-ac3a-8c60b9ca2bf1'),
  (40, 'AD_Process_Para', 'AD_Process_Para_UU', 'ZZ_WF_RunProcess.ZZ_Sign_Pages_Not_Clear (UAT)', '609de623-afff-4e33-8b7e-30e549eaab10'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocAction = RG', 'a583ef96-0a3b-4b0d-bf5e-de0b76d5cbc1'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = AD', '5da1284a-57ae-4755-b056-d63595678c35'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = CR', '5914b6bc-9608-4f8e-899c-cb8c726d1bd2'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = R5', '97284213-ca8e-45ed-987f-3606623e5746'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = R6', 'dfe5c25d-613b-4053-9425-6c28f7c9f411'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = R7', 'c09cb09c-5e42-4e73-bc99-ed5e6822519a'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = R8', '36c82dda-6ea1-4ef1-b10c-5b071bcd6d1b'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = RG', 'a1159727-c583-418b-9284-1c3e67022a96'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = RR', '1afb9ad1-7615-4fd1-bc22-8dd541f7e0aa'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = RS', 'ae6c590d-3d7f-4c2e-8153-86c8c9bd33f0'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = SA', '355d6c37-2313-48e6-b31c-85c5aad37483'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = TR', 'fae2be73-996b-4fe2-a9b7-d0e4d03f8498'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZLkpSdfFunction = Single (UAT: "Single Organisation")', '40512dfd-90d6-43ff-b839-0ac0caa11d93'),
  (50, 'AD_Ref_List', 'AD_Ref_List_UU', 'ZZ_DocStatus = SC (UAT: "Submitted to Manager Admin Finance")', '8678915f-603c-46bf-a75a-5fab12de3d46'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorCreatedSuccess', '4fe6209e-a6a9-4419-86e1-92dc2a77ca41'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorMaintain', '77e14f80-657b-49f5-bc33-d3c241680f5b'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorNewAssessor', 'd8876962-d084-4481-997e-52284037db99'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorNewPerson', 'cb244ec2-4b46-43e7-a9db-46f948402cbd'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorNotExistsAssessor', '44e0d3cd-04c0-42de-a9c6-505cd9c2d2a7'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorReRegistryAssessor', 'a85f8097-671c-405e-9c1c-58dbeedf3b96'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorSavedSuccess', '5d4c109e-9a84-4403-ae69-f474482b5482'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorSubmitedSuccess', '82882c6a-5116-4575-987b-aba09818ba86'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZAssessorWrongStatus', 'a6596786-55de-4588-9981-a45ca7a313d5'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZ_ConsumablesUploadRequired', 'fd5a56da-d4f2-4d0e-b25a-dd4c97940919'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZExtReqDuplicate', '44e6d91c-e4f2-46bb-b71f-59df9b032887'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZExtReqNotAllowed', '3aa11f8f-00dd-4b1d-93a8-07c20eac1926'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZExtRequestSubmitSuccess', '47e4286e-1d5d-4b99-82d4-1f160a3da3b0'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZLearnerAssessmentsSuccess', '1945fccf-1b9a-4f5d-bb34-9ed640915d52'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZLearnerCreatedSuccess', 'c1ce3721-66a4-4357-b1fa-7171a48ae133'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZLearnerSavedSuccess', '07d0cfb3-8fd9-4456-8fcb-c9bf7c185022'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZMaintainOrgAcceptChildOrgOnly', '926c68cd-d25e-404c-ab4d-d0ed76aa0618'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZMaintainOrgChildLinked', '9c6a2478-e3dc-43a0-8e82-5f7c3833dfc9'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZMaintainOrgChildOrgNotFound', 'c4812059-c96c-4822-9959-fb30cf32e23b'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZMaintainOrgDuplicateSdlNoOtherRow', 'eee7e2d9-ee11-4556-bc37-1a0c1bee4110'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZMaintainOrgMissingOrg', '9acfbf07-f3b7-46eb-b0f8-dbb967506180'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZMaintainOrgSelfReference', '889fe52f-9839-4fe2-8839-c1813bf41e3b'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZOrganisationUnlink', '0936825f-e01e-4ed4-a696-fc9e5a9af329'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZOrgLinkChildParentUploads', 'f78bb8b8-8769-422b-9f6b-c7305e106fce'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZOrgLinksSDFWrongStatus', 'de704802-5247-4305-95dc-0c54d90f6d64'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZOrgMaintainNotFoundOrg', 'b8f53763-31e5-46a3-bd92-1a32ccad135c'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZOrgSavedSuccess', 'fee7abf2-3060-429e-a45b-cd74941b0a94'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZ_QAAuditAllocation_Observation', '95f22e2f-a26c-43cb-af53-77bf46237384'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZRequestOrgLinkRoleTypeUsed', '17dcd64e-d496-43ed-9dc6-814dfb37c617'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZRequestOrgLinkSaved', '236ee942-2023-4820-831b-1632ee60f874'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZRequestOrgLinkSdfUsed', 'ccc396cb-5a50-4e9a-a141-9479f23d4a8a'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZRequestOrgLinkTooMuchLink', 'e6f79517-49d9-4e9b-bf73-0aecde02f42a'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZSuccess', 'c47ad5d7-f6af-4dea-93bc-4112bf543561'),
  (60, 'AD_Message', 'AD_Message_UU', 'ZZValidateOrgLinkWrongSDFType', '2ae37891-72b5-4447-8910-904259c85485');

-- P1 every object, found on UAT?
SELECT p.seq, p.tbl, p.label, p.uu,
       cardinality(xpath('/table/row', query_to_xml(
         format('select 1 as x from %I where %I = %L', lower(p.tbl), lower(p.uucol), p.uu), true, false, ''))) > 0 AS found_on_uat
FROM sdr_pack p
ORDER BY p.seq, p.label;

-- P2 pack-out detail lines
SELECT g.seq, g.tbl AS packout_table,
       'SELECT * FROM ' || g.tbl || ' WHERE ' || g.uucol || ' IN (' || string_agg(quote_literal(g.uu), ', ' ORDER BY g.uu) || ')' AS sql_statement,
       count(*) AS expected_rows
FROM sdr_pack g
GROUP BY g.seq, g.tbl, g.uucol
ORDER BY g.seq;
