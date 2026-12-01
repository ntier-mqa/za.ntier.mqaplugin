-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 1b, Prod side   |   PostgreSQL
--
-- Paste result R6 of 01_UAT_dictionary_inventory.sql where it says PASTE HERE, then run on
-- Prod with "Execute script" (Alt+X). Read-only apart from session TEMP tables.
--
-- Compares, per table, the row count and a fingerprint of the set of UUIDs (tenant + System rows).
-- status:
--   NO TABLE IN PROD DB    the table comes with the pack-out; copy its data afterwards if it is reference data
--   SAME                   same rows (same UUIDs) on both sides - nothing to copy
--   DIFFERENT              row sets differ - if this is reference data, copy it (2Pack Data pack-out)
--   EMPTY ON BOTH          nothing to do
--   COUNTS ONLY            table too big or has no UUID column; compare uat_rows / prod_rows yourself
-- Transactional tables (role 'Table' only, e.g. ZZ_WSP_ATR_Submitted) will show DIFFERENT - that is
-- expected. Only copy the ones that are reference data.
-- =====================================================================================

DROP TABLE IF EXISTS sdr_settings;
CREATE TEMP TABLE sdr_settings AS SELECT 1000000::numeric AS ad_client_id;

DROP TABLE IF EXISTS sdr_pdata;
CREATE TEMP TABLE sdr_pdata AS
WITH v(tablename, uat_rows, uat_uu_hash, role) AS (VALUES
-- ===== PASTE HERE (result R6 from UAT) =====
  ('V_ZZ_Program_Master_Data', 52, NULL, 'Table (lookup target)')
, ('ZZ_Achievement_Status_Ref', 4, 'a66143f4aa0d47cb925ab311a5805e40', 'Table, Table (lookup target)')
, ('ZZ_Adult_Education_and_Training_Ref', 6, 'e1b51e9b70b3a157abd98dafebb92d6a', 'Table')
, ('ZZ_AlternateIDType', 14, 'f4a7ff26c6330a7474615971b30cb62a', 'Table, Table (lookup target)')
, ('ZZ_Application_Form', 202, '5bde08232fccdc1cd771fa36fa65ca7d', 'Table (lookup target)')
, ('ZZ_Appointment_Ref', 8, 'dc906d86adb9c421af67b972684d0600', 'Table, Table (lookup target)')
, ('ZZAssessorPerson', 88, 'ee71e0162d04c07624f1f38cca7b588d', 'Table (lookup target)')
, ('ZZBankingDetails', 249, 'a919a624f621556b46b7c62eb9df17e9', 'Table')
, ('ZZ_Bursary_Ref', 13, 'ee151dfd7baf1b25cbd56943324ab82b', 'Table')
, ('ZZ_Certificate_Ref', 3, 'deb3fd57f22095382f010b8560452445', 'Table')
, ('ZZ_Contractors_Learning_Programme_Ref', 29, 'ff85336e5e61c0399f15eff68a679c35', 'Table, Table (lookup target)')
, ('ZZ_Definition_Ref', 31, '54709bb8474cde0fcc88571f9bcc54cd', 'Table')
, ('ZZDocumentUpload', 96, '3a7986d15ca626161b156dcc4b3222ff', 'Table, Table (lookup target)')
, ('ZZDocumentUploadFile', 524, 'b9b9830675746d94af401c9f08b53ee6', 'Table')
, ('ZZ_Drop_out_Ref', 8, 'b13a6b31be45acc2cb3d5d3626c6cf42', 'Table')
, ('ZZ_Equity_Ref', 4, 'bbe8554509522b3e5b8d45081ce826d2', 'Table, Table (lookup target)')
, ('ZZ_Field_of_Study_Specify_Ref', 518, '5a347d7dec8236f50488469d171b32cd', 'Table, Table (lookup target)')
, ('ZZ_Gender_Ref', 2, '5cc83e0f8e0766b984b6ff5101c663d8', 'Table, Table (lookup target)')
, ('ZZ_Impact_Ref', 4, '712cff77ed487704adae008bfc1e279e', 'Table')
, ('ZZ_Internship_Ref', 13, '1573a29296622a1bdb9d5202f3dc1f48', 'Table')
, ('ZZ_Learning_Programme_Ref', 29, '4fc76197d03896f7498b8275ab361078', 'Table, Table (lookup target)')
, ('ZZ_Levy_Paying', 4991, 'e93ef47be88c5946490e0c7b5382f5c5', 'Table (lookup target)')
, ('ZZ_LI_CitizenResidentialStatus', 4, '411dbbac558b2ecaa974bc5279501a1c', 'Table (lookup target)')
, ('ZZ_LI_Disability', 12, '8933e805608649696a94e8bab6504075', 'Table (lookup target)')
, ('ZZ_LI_HighestEducation', 22, 'ec0a98352f45083cc80c25c4bd435566', 'Table (lookup target)')
, ('ZZ_LI_HomeLanguage', 13, 'd473f297aa1b7a6f7af7d37e8a30b028', 'Table (lookup target)')
, ('ZZ_LI_SocioEconomicStatus', 2, '245bbff6b0fd60ed0b814b8a0a031550', 'Table (lookup target)')
, ('ZZLkpSchoolEmis', 34795, '3276c5336f407cf28930fcb29a015d07', 'Table (lookup target)')
, ('ZZLkpStatssaAreaCode', 22108, '58034fc252ddac34ac63d4dc6ae7342d', 'Table (lookup target)')
, ('ZZ_Management_Equity_Ref', 6, '38fb1496b779366fa8b4d46faff42ea6', 'Table')
, ('ZZ_Municipality_Ref', 286, 'afe5374c6d7c0af80fcce9f1b35ff3b4', 'Table, Table (lookup target)')
, ('ZZ_Nationality', 23, 'e941cdae846b46b54773194e352b1182', 'Table, Table (lookup target)')
, ('ZZ_Not_Achieved_Ref', 12, '6e1775a5effbe7ef1b7d0886e498d349', 'Table, Table (lookup target)')
, ('ZZ_No_Yes_Ref', 2, '9062c0c1d26019cac2fd537f98d568f5', 'Table, Table (lookup target)')
, ('ZZ_NQF_Level_Ref', 11, '67a7153f33b686713e83585119bb2ad3', 'Table')
, ('ZZ_Occupations_Ref', 6047, 'c4d7c1dc92cdba2748863bbd7e4c65fb', 'Table, Table (lookup target)')
, ('ZZOrganisationLinkage', 91, '5c7e1974d1bfc07f4e44d5c5febfc102', 'Table')
, ('ZZOrgTrainingCommittee', 59, 'a50d739294aa57340ca31cea6490b46f', 'Table')
, ('ZZ_Org_Transfer', 12, '5ccc86be2e17afb7b8f5f92ed9ba6449', 'Table')
, ('ZZPerson', 40, '17dcdd8e2c859bc4d7ee1ecf094b2b74', 'Table, Table (lookup target)')
, ('ZZPersonAddress', 544, 'c61f004ba835fa712aac7d481848a60b', 'Table')
, ('ZZ_Province_Ref', 9, '9bbcec87be47bfaf1d7307c2c6e86aba', 'Table, Table (lookup target)')
, ('ZZ_Qualification_Type_Details_Ref', 19372, 'e2ae6da7035736707eb18a25599f78eb', 'Table, Table (lookup target)')
, ('ZZ_Qualification_Type_Ref', 27, '8593159070bc50521a641f3ba8057656', 'Table, Table (lookup target)')
, ('ZZ_Recognition_of_Prior_Learning_Ref', 256, '50b4cdb9bc6fa0a38c0ef8029ef247f4', 'Table')
, ('ZZ_Scarce_Reason_Ref', 8, 'f5062817e676249c256fb166c802f226', 'Table, Table (lookup target)')
, ('ZZSdf', 127, 'b5118b9e48322dc193192336cc513289', 'Table, Table (lookup target)')
, ('ZZSdfOrganisation', 244, 'f7da2f5dbcd12dd87b662cfb37c9fb7a', 'Table, Table (lookup target)')
, ('ZZSdfOrganisation_v', 244, 'f7da2f5dbcd12dd87b662cfb37c9fb7a', 'Table, Table (lookup target)')
, ('ZZ_SDR_Configuration', 1, '2e221c0d88f0cc1a1cbe1ffa0929ecfa', 'Table')
, ('ZZ_SDR_Temp_Branch', 9, 'cbea4c3995e31189872d1d71e9e69e05', 'Table')
, ('ZZ_SDR_Temp_Org', 18, 'd69a371aa956761ca5f7d0929cb48448', 'Table')
, ('ZZ_SETA_Master', 21, 'bc400e2dae3b17376419b7ca42dc1bfe', 'Table, Table (lookup target)')
, ('ZZ_Short_Course_Ref', 16, 'dbc70579bea6c7cb9f6403b35c71ece2', 'Table')
, ('ZZ_Specializations_Ref', 7710, 'cff17296972ab4c63613e40ac9bc9429', 'Table, Table (lookup target)')
, ('ZZ_Target_Beneficiary_Ref', 5, 'adb5efae4f09e46e4a85978e3ee286fd', 'Table, Table (lookup target)')
, ('ZZ_Topup_Skills_Ref', 31, 'f430878f63a06f6a231b820483757dd2', 'Table, Table (lookup target)')
, ('ZZ_Topup_Skills_Ref_V', 31, 'f430878f63a06f6a231b820483757dd2', 'Table (lookup target)')
, ('ZZ_Trade_Ref', 124, 'ca610212d4a82646740086761b295678', 'Table')
, ('ZZ_Unknown_Qualifications_Ref', 2, 'ab8d8d5e121489f3b5daa6bc6ff69ded', 'Table')
, ('ZZ_WF_Header', 21, '8999a95199d33e023b13cda1512d7421', 'Table, Table (lookup target)')
, ('ZZ_WF_Line_Role', 163, 'b0683f5aa45cfebf0669e8280fcbbeeb', 'Table')
, ('ZZ_WF_Lines', 75, '9e19e3e8577a3be94273b9c1a7006255', 'Table, Table (lookup target)')
, ('ZZ_WF_Next_Node', 1, 'b477cf634631575de6857a0f2adb2a8e', 'Table')
, ('ZZ_WSP_ATR_Approvals', 11867, '3e77aaf2b64ed5b59399ade6cd9fb9d4', 'Table')
, ('ZZ_WSP_ATR_ATR_Detail', 1627262, NULL, 'Table')
, ('ZZ_WSP_ATR_Biodata_Detail', 167358, '9f9bc33af31b4df0636282484d718a05', 'Table')
, ('ZZ_WSP_ATR_Checklist_Ref', 15, '91d867bc1326764b89fe6748e2d741d0', 'Table, Table (lookup target)')
, ('ZZ_WSP_ATR_Col_Check', 9, '05a815d4b1ed2abecb2673f4f333f9f0', 'Table')
, ('ZZ_WSP_ATR_Contractors', 1106, '7f4d91831de8159819d006a2d0e9d351', 'Table')
, ('ZZ_WSP_ATR_Contractors_Training_Rep', 551, '7bfe551185bda2aa9eff8d5934485833', 'Table')
, ('ZZ_WSP_ATR_Empl_Trained_Planned_Rep', 933, '41ab0b12843de08ee3622ade97eaffd0', 'Table')
, ('ZZ_WSP_ATR_EXTENSION', 15, 'd75a2cf112d4564d5fae82f51d628241', 'Table')
, ('ZZ_WSP_ATR_EXTENSION_BATCH', 4, 'b17e91fc8cd6239cdbe2ec3cbe617e75', 'Table, Table (lookup target)')
, ('ZZ_WSP_ATR_Finance', 2080, '3bd3bbb9128257a859ef4afcc19bb865', 'Table')
, ('ZZ_WSP_ATR_Finance_Train_Compare_Rep', 2280, '0fa279fbdcf8486c6a8ed2314fbf5b91', 'Table')
, ('ZZ_WSP_ATR_Geo_Dist_Rep', 422, '8bf963a4b4d8dbe0d40353b1c4e61f64', 'Table')
, ('ZZ_WSP_ATR_HTFV_Rep', 239, '72fa74e3dd4de49d468a8954da23d243', 'Table')
, ('ZZ_WSP_ATR_HTVF', 156, '136f9fa84eb08236f86ec7427643487d', 'Table')
, ('ZZ_WSP_ATR_Induct_Ex_Leave_Training_Rep', 966, '467389a6ad9667a1783ae3674382674b', 'Table')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 124, '0b721ce26d9d2317311ec371ef0689cb', 'Table, Table (lookup target)')
, ('ZZ_WSP_ATR_Lookup_Mapping', 16, '6912a025b6524b9352b936071cafb8e8', 'Table, Table (lookup target)')
, ('ZZ_WSP_ATR_Lookup_Mapping_Detail', 274, 'b578c705e6e635841f565c9ac3c528e9', 'Table')
, ('ZZ_WSP_ATR_Non_Emp_AET_Burs_Rep', 27, 'b542e09d06bbf39966634b812c14d572', 'Table')
, ('ZZ_WSP_ATR_Non_Emp_Burs_Rep', 428, 'e850646ff2afa82302690d3532836223', 'Table')
, ('ZZ_WSP_ATR_Non_Employees_Training', 3661, 'a38bab4b70a410af93bbf203774859e6', 'Table')
, ('ZZ_WSP_ATR_Non_Emp_Skills_Dev_Plan_Rep', 1042, '624fcce05b1b273d055d4d5bce8b69bd', 'Table')
, ('ZZ_WSP_ATR_Non_Emp_Skills_Dev_Rep', 1370, '934eae96c69d4b3c64c56100ea85b309', 'Table')
, ('ZZ_WSP_ATR_OFO_Major_Group_Ref', 38, '636166ff77686398a66e5982e03f8c7f', 'Table, Table (lookup target)')
, ('ZZ_WSP_ATR_Plan_Train_Per_Occ_Grp_Rep', 29686, 'a5f19e4ed1a6c3013b8f49eb36f052be', 'Table')
, ('ZZ_WSP_ATR_Report', 116, 'eaeec99dcc6d048746644977b1c8b5cf', 'Table, Table (lookup target)')
, ('zz_wsp_atr_report_v', 204, NULL, 'Table')
, ('ZZ_WSP_ATR_Sub_Levy_Orgs', 36, '96275d7d4d2d1d07fe93c75881d551ec', 'Table')
, ('ZZ_WSP_ATR_Submitted', 124, '0b721ce26d9d2317311ec371ef0689cb', 'Table, Table (lookup target)')
, ('ZZ_WSP_ATR_Summ_Ed_Level_Rep', 1749, '3a87fc2abae81ceeed604cb85cbe5a51', 'Table')
, ('ZZ_WSP_ATR_Summ_Emp_Train_Inter_Rep', 26951, '196fab21d0abb72acb822d91230b4435', 'Table')
, ('ZZ_WSP_ATR_Summ_Of_Emp_Training_Inter_Rep', 26780, '2aa6f1374a2a6b0cd8983c704c3e9ffd', 'Table')
, ('ZZ_WSP_ATR_Summ_Planned_Emp_Training_Inter_Rep', 13354, '3ca2da9ebbd2ebbf22c15cf3006f3842', 'Table')
, ('ZZ_WSP_ATR_Term_Emp_Rep', 238, 'b2f7633c889d1ac8e820b9f879d050cb', 'Table')
, ('ZZ_WSP_ATR_TopUp_Skills', 516, 'bb98553486e83acd4737d75d72f8bbeb', 'Table')
, ('ZZ_WSP_ATR_TopUp_Skills_Rep', 669, 'fc98af6abc751d672e3fdf20f388f446', 'Table')
, ('ZZ_WSP_ATR_Uploads', 258, '0a15175def7c9ce9e6b694b17f0043d9', 'Table')
, ('ZZ_WSP_ATR_Veri_Checklist', 1860, 'f870f33a757042814874242b544c5d39', 'Table')
, ('ZZ_WSP_ATR_WorkForce_Profile_Emp_Summ_Rep', 7957, '78dad775f7f6d6597fa388968d2111dc', 'Table')
, ('ZZ_WSP_ATR_WSP', 45141, '4bf37bfe1c1c5d9b96589612e109208e', 'Table')
, ('ZZ_WSP_Employees', 62333, '57ba204a0f4a70a59fe67e9349c9a899', 'Table, Table (lookup target)')
, ('ZZ_WSPlearningProgramme', 2419, '678968e29fa2b4b60e12606f3e718521', 'Table (lookup target)')
, ('ZZ_WSP_Non_Employee_Status_Ref', 2, '7d07b85152981aa9b7e829fb61e4831e', 'Table, Table (lookup target)')
, ('ZZ_Year_Ref', 225, '253040b51b972dd74af2f6e458e9eabc', 'Table, Table (lookup target)')

-- ===========================================
)
SELECT v.tablename, v.role, v.uat_rows::bigint AS uat_rows, v.uat_uu_hash,
       to_regclass(lower(v.tablename)) IS NOT NULL AS has_db_table,
       EXISTS (SELECT 1 FROM information_schema.columns c
               WHERE c.table_schema = current_schema() AND c.table_name = lower(v.tablename)
                 AND c.column_name = 'ad_client_id') AS has_client,
       EXISTS (SELECT 1 FROM information_schema.columns c
               WHERE c.table_schema = current_schema() AND c.table_name = lower(v.tablename)
                 AND c.column_name = lower(v.tablename) || '_uu') AS has_uu,
       NULL::bigint AS prod_rows,
       NULL::text   AS prod_uu_hash
FROM v;

UPDATE sdr_pdata d
SET prod_rows = (xpath('/table/row/c/text()',
                  query_to_xml(format('select count(*) as c from %I %s', lower(d.tablename),
                               CASE WHEN d.has_client
                                    THEN format('where ad_client_id in (0, %s)', (SELECT ad_client_id FROM sdr_settings))
                                    ELSE '' END),
                               true, false, '')))[1]::text::bigint
WHERE d.has_db_table;

UPDATE sdr_pdata d
SET prod_uu_hash = (xpath('/table/row/h/text()',
                     query_to_xml(format('select md5(coalesce(string_agg(%I::text, '','' order by %I::text), '''')) as h from %I %s',
                                         lower(d.tablename) || '_uu', lower(d.tablename) || '_uu', lower(d.tablename),
                                         CASE WHEN d.has_client
                                              THEN format('where ad_client_id in (0, %s)', (SELECT ad_client_id FROM sdr_settings))
                                              ELSE '' END),
                                  true, false, '')))[1]::text
WHERE d.has_db_table AND d.has_uu AND d.prod_rows <= 200000 AND d.uat_uu_hash IS NOT NULL;

SELECT CASE
         WHEN NOT has_db_table THEN 'NO TABLE IN PROD DB'
         WHEN coalesce(uat_rows, 0) = 0 AND coalesce(prod_rows, 0) = 0 THEN 'EMPTY ON BOTH'
         WHEN uat_uu_hash IS NULL OR prod_uu_hash IS NULL THEN 'COUNTS ONLY'
         WHEN uat_uu_hash = prod_uu_hash THEN 'SAME'
         ELSE 'DIFFERENT'
       END AS status,
       tablename, role, uat_rows, prod_rows
FROM sdr_pdata
ORDER BY (role LIKE '%lookup target%') DESC, status, tablename;
