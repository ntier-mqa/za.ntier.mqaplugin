-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 6c FILLED (run on UAT)   |   2026-11-29
-- Reference data pack-out: only the rows Prod is missing and that belong to SDR.
--
-- !! WRITES to UAT: creates helper table zz_sdr_mig_missing. Drop it after the pack-out (last line).
--
-- Contents decided from 06b (Prod) and 06d (UAT):
--   ZZ_LI_Disability        whole table (12 rows, Prod has none)
--   ZZ_LI_HighestEducation  1 row (value 22)
--   ZZ_WF_Line_Role         8 rows: the "SDR Admin" role on existing SDR workflow lines.
--                           Filtered to these SDR workflow headers (all already in Prod):
--     604b5c0e-7e7a-4ff4-adaf-19d4aaff2906  Organization Transfer Out
--     5a022674-b8d7-42cd-adbb-2f3bcdc00b9b  Request Extension
--     3c629f31-eaa6-488f-8e5a-cfea76ef8167  SDF Org Link Request
--     3869a9bc-f325-436f-919d-0b9c2ba6ba4a  SDR Temp Branch
--     e0989275-d2eb-4cdb-9b6b-9f46447401e2  SDR Temp Org
--     1cf254ff-19e0-42ad-966c-05be35c6d1f9  WSP ATR Evaluation Workflow
--   NOT included: Learner workflows (9 headers, MQA-420), WPA Application lines/roles (QA),
--   ADDED_* qualification placeholders, duplicate years. ZZLkpStatssaAreaCode (line 4) goes in its own package
--   (22 108 rows; Prod table is empty, so no clash).
--
-- Prerequisite in Prod: the role "SDR Admin" must exist with the same UUID (05 X4 / 01 PROD).
--
-- C1 gives one row per pack-out "Data" line (Table + SQL Statement). Create them in this order.
-- =====================================================================================

CREATE TABLE IF NOT EXISTS zz_sdr_mig_missing (tbl text NOT NULL, uu text NOT NULL);
DELETE FROM zz_sdr_mig_missing;

INSERT INTO zz_sdr_mig_missing (tbl, uu) VALUES
  ('ZZ_LI_HighestEducation', 'c727510e-f30a-4012-85d2-d8ebdbbdb638')
, ('ZZ_WF_Line_Role', '003d0ae9-929f-4d4f-9f7b-21b9dbdfdddb')
, ('ZZ_WF_Line_Role', '0165fa3e-a580-465d-a4d4-b1839a0ddef9')
, ('ZZ_WF_Line_Role', '03771aca-21da-4064-923d-55926169ca8e')
, ('ZZ_WF_Line_Role', '08bd7adf-6bab-439a-877e-c2a0b89747ef')
, ('ZZ_WF_Line_Role', '0b7b546c-473b-4666-9b96-932f49382af0')
, ('ZZ_WF_Line_Role', '0e827ef1-08ed-4e35-b3d3-29df8d8b6650')
, ('ZZ_WF_Line_Role', '114ac958-8d53-4bf8-bd51-be3e6cbd0c69')
, ('ZZ_WF_Line_Role', '1371da42-610a-4669-bc16-424b37987b75')
, ('ZZ_WF_Line_Role', '1554675c-a408-4a85-ac75-9eb29e8dd606')
, ('ZZ_WF_Line_Role', '1903e56a-eed2-4735-82d9-e30e9dcb1179')
, ('ZZ_WF_Line_Role', '194a3522-1014-438d-8d57-fe8553e1bace')
, ('ZZ_WF_Line_Role', '1a30621f-c9c7-4316-8045-2ebf93965305')
, ('ZZ_WF_Line_Role', '1e23de19-afda-4f8f-8df0-b1b53211eae8')
, ('ZZ_WF_Line_Role', '1f25b770-6d09-44e4-a812-5f3a7aa3efce')
, ('ZZ_WF_Line_Role', '22c7f7a5-0e03-4650-af46-fbd0661297b5')
, ('ZZ_WF_Line_Role', '231af865-919c-428c-bb72-f24733039baa')
, ('ZZ_WF_Line_Role', '232654eb-401c-4794-b9ff-9526bb2d5fa7')
, ('ZZ_WF_Line_Role', '2a6fcd78-ef2e-4b5b-aaee-fbbf52fe59e7')
, ('ZZ_WF_Line_Role', '2b2f4e91-22a9-41f2-9de0-3c2bb9c42563')
, ('ZZ_WF_Line_Role', '2f78b27c-5e50-4202-871a-23f6eba99d03')
, ('ZZ_WF_Line_Role', '2ffbc722-d5d2-410b-9960-0b8781979b2b')
, ('ZZ_WF_Line_Role', '305e9170-4044-4148-a5ea-8820e9170ba9')
, ('ZZ_WF_Line_Role', '31c82059-cc99-46f8-add7-0b3531dd26d5')
, ('ZZ_WF_Line_Role', '345f3474-60a6-4cf3-95d3-8741c3f976b5')
, ('ZZ_WF_Line_Role', '3b571e04-a3a2-4e98-9f96-6021c54f67bd')
, ('ZZ_WF_Line_Role', '3dbb4db6-896c-4312-a794-08ef3f772008')
, ('ZZ_WF_Line_Role', '467b2683-9a34-4c3f-ac28-7d23ff41f91f')
, ('ZZ_WF_Line_Role', '4872b3b6-be52-4e2d-89aa-7822c5cabf2d')
, ('ZZ_WF_Line_Role', '4987d13e-1ea0-4ae9-a8cc-886d38a24b4d')
, ('ZZ_WF_Line_Role', '4aa157ca-59d4-4e9a-8b21-54abcb2a53ad')
, ('ZZ_WF_Line_Role', '4d15cd02-d934-4568-a65b-9254774a2229')
, ('ZZ_WF_Line_Role', '4dd76ac0-fc49-4c05-b0a9-b8c5ba6adc87')
, ('ZZ_WF_Line_Role', '50afad05-a5c5-4733-b53b-5ba3cda9fe5b')
, ('ZZ_WF_Line_Role', '53d2b8af-715e-4536-bf9b-a671eb0a78ee')
, ('ZZ_WF_Line_Role', '5d633293-69b7-4159-80ee-c84177e65f45')
, ('ZZ_WF_Line_Role', '5e900525-1a46-4d91-a83d-f4d0f23c790e')
, ('ZZ_WF_Line_Role', '5edc3782-b419-4fe7-ac00-1407f9b911aa')
, ('ZZ_WF_Line_Role', '5fddb60c-f496-4d0c-bbdb-556c80918614')
, ('ZZ_WF_Line_Role', '6d063273-f9b2-4413-9616-ec908850bea9')
, ('ZZ_WF_Line_Role', '70c82ff7-dc2e-43b9-9e53-2c827816c077')
, ('ZZ_WF_Line_Role', '714f51bc-166e-4bce-95ab-46e7fc294ea5')
, ('ZZ_WF_Line_Role', '744c1c5b-cf4c-4082-b96d-211b3faa339b')
, ('ZZ_WF_Line_Role', '748a7069-ee20-471f-af90-3c059fb01624')
, ('ZZ_WF_Line_Role', '7495be16-0146-4b63-8458-d23665036a4f')
, ('ZZ_WF_Line_Role', '74f01f20-dc83-4626-a6c9-eae8e225e674')
, ('ZZ_WF_Line_Role', '756a6def-3d76-4c01-9b2e-7d2bb53723e0')
, ('ZZ_WF_Line_Role', '798cb35e-ce8f-4e27-8ea0-f04095d3ff0a')
, ('ZZ_WF_Line_Role', '7a65b252-33d9-4cfc-8bdf-51c2688ef129')
, ('ZZ_WF_Line_Role', '7c570cc9-a3e4-4f3f-bd02-8a0dc4e32bca')
, ('ZZ_WF_Line_Role', '7d8131a7-8b91-43c9-852b-bff207548bff')
, ('ZZ_WF_Line_Role', '852967f8-cc2f-427d-834b-150a49b32473')
, ('ZZ_WF_Line_Role', '8565b0dd-afe9-4561-aa7e-206e27e41455')
, ('ZZ_WF_Line_Role', '867f34d6-aefb-4b8d-a621-2b0f5246c6a1')
, ('ZZ_WF_Line_Role', '86871945-5ef7-42f7-b30e-6b708ed87fdd')
, ('ZZ_WF_Line_Role', '8cdf0c75-67c2-44a8-bdb9-0ac072f5978a')
, ('ZZ_WF_Line_Role', '8f4ff459-8a77-4531-b5eb-34c4ed049c38')
, ('ZZ_WF_Line_Role', '900a0963-68f9-4741-b513-ed613f9d940f')
, ('ZZ_WF_Line_Role', '96258e63-1302-4fe3-acdd-18e0a43a7679')
, ('ZZ_WF_Line_Role', '9802af58-dfd4-4412-942c-92709f415667')
, ('ZZ_WF_Line_Role', '981eed02-124b-4d35-891c-54acb0bbefbc')
, ('ZZ_WF_Line_Role', '99b3a337-51a8-4280-b561-69f3819b841e')
, ('ZZ_WF_Line_Role', '9fd54238-611f-45bb-af02-ddae42c5cace')
, ('ZZ_WF_Line_Role', 'a18e34bc-0238-4e3c-9b6f-0a674e2a595b')
, ('ZZ_WF_Line_Role', 'a1f2cb6f-13fb-4ad2-a02a-0987419aa9b6')
, ('ZZ_WF_Line_Role', 'a369147b-86c3-47aa-a7b3-29b1e44cd76f')
, ('ZZ_WF_Line_Role', 'a4040d2e-d263-4df1-a5ed-a2cb35bad75c')
, ('ZZ_WF_Line_Role', 'a7fe363e-2968-4b14-88d5-95ae03bd2e28')
, ('ZZ_WF_Line_Role', 'aaf03316-7856-4f6f-b735-6d148f3d523b')
, ('ZZ_WF_Line_Role', 'b01d408c-0f6d-489e-a344-8be4d0701a4f')
, ('ZZ_WF_Line_Role', 'b367ace5-57f8-4514-a21a-abdfbc77d769')
, ('ZZ_WF_Line_Role', 'b3fe26ea-6c45-4c01-9bfb-3439414415d4')
, ('ZZ_WF_Line_Role', 'b50ab6aa-b923-4551-8e58-bef52fd0dcc4')
, ('ZZ_WF_Line_Role', 'b5a8f205-fc4c-4f0e-8901-2e9a1449a93e')
, ('ZZ_WF_Line_Role', 'ba821050-256c-405a-bfc2-95ec01611c6f')
, ('ZZ_WF_Line_Role', 'bdfe6cb8-39ad-4c56-8222-ca765e144ae6')
, ('ZZ_WF_Line_Role', 'bfdc67b1-dfba-4f22-97ba-71361f04cda7')
, ('ZZ_WF_Line_Role', 'c055e505-785e-4582-b974-984acf070060')
, ('ZZ_WF_Line_Role', 'c25b5083-bbe1-40fe-9af5-87130b74460a')
, ('ZZ_WF_Line_Role', 'c30f05a5-9401-4490-9c4f-d6c5a31b7171')
, ('ZZ_WF_Line_Role', 'cc8aaf27-b0f4-4378-b669-6b70c56336f7')
, ('ZZ_WF_Line_Role', 'cd662be8-8f90-44e5-a872-aa7869ebb95e')
, ('ZZ_WF_Line_Role', 'd06561a4-a4e0-48b7-b821-94ff4aa4d2e7')
, ('ZZ_WF_Line_Role', 'd7b41bd7-ec64-4f82-b56d-310c26be1358')
, ('ZZ_WF_Line_Role', 'd94ba64d-a21a-4610-9a46-bb16644694fb')
, ('ZZ_WF_Line_Role', 'dabdb709-651a-4fda-aac8-837fdd93159e')
, ('ZZ_WF_Line_Role', 'dcfc622c-9439-4059-8ffd-f667b9776856')
, ('ZZ_WF_Line_Role', 'e3571ac8-2ed4-4d73-9a1b-12d7e521db30')
, ('ZZ_WF_Line_Role', 'e64687ea-3209-4efa-9e2e-45b9b02fbdf1')
, ('ZZ_WF_Line_Role', 'ec5c2f8c-96ff-42fd-95fb-53dc7463d09d')
, ('ZZ_WF_Line_Role', 'f0be3755-39d5-47b3-b3f9-c0685d1ceb3c')
, ('ZZ_WF_Line_Role', 'f25b4913-29c3-4d38-b29c-a9bdc0ba916f')
, ('ZZ_WF_Line_Role', 'f4663ea8-c877-4d8b-a84a-a976535eec6a')
, ('ZZ_WF_Line_Role', 'fa837961-2fb6-4231-a4fc-0503d463315d')
, ('ZZ_WF_Line_Role', 'faef6cbe-f421-4736-92e4-9ebbe13a6f3a')
;

-- C0 sanity check: the 8 SDR line roles that will be packed (expect 8 rows, all role SDR Admin)
SELECT h.name AS wf_header, l.name AS wf_line, r.name AS role, lr.zz_wf_line_role_uu
FROM zz_wf_line_role lr
JOIN zz_wf_lines l  ON l.zz_wf_lines_id = lr.zz_wf_lines_id
JOIN zz_wf_header h ON h.zz_wf_header_id = l.zz_wf_header_id
JOIN ad_role r      ON r.ad_role_id = lr.ad_role_id
WHERE lr.zz_wf_line_role_uu IN (SELECT uu FROM zz_sdr_mig_missing WHERE tbl = 'ZZ_WF_Line_Role')
  AND h.zz_wf_header_uu IN ('604b5c0e-7e7a-4ff4-adaf-19d4aaff2906', '5a022674-b8d7-42cd-adbb-2f3bcdc00b9b', '3c629f31-eaa6-488f-8e5a-cfea76ef8167', '3869a9bc-f325-436f-919d-0b9c2ba6ba4a', 'e0989275-d2eb-4cdb-9b6b-9f46447401e2', '1cf254ff-19e0-42ad-966c-05be35c6d1f9')
ORDER BY h.name, l.name;

-- C1 pack-out "Data" lines
SELECT * FROM (VALUES
  (1, 'ZZ_LI_Disability',
      'SELECT * FROM ZZ_LI_Disability WHERE AD_Client_ID IN (0, 1000000)'),
  (2, 'ZZ_LI_HighestEducation',
      'SELECT * FROM ZZ_LI_HighestEducation WHERE ZZ_LI_HighestEducation_UU IN (SELECT uu FROM zz_sdr_mig_missing WHERE tbl = ''ZZ_LI_HighestEducation'')'),
  (3, 'ZZ_WF_Line_Role',
      'SELECT * FROM ZZ_WF_Line_Role WHERE ZZ_WF_Line_Role_UU IN (SELECT uu FROM zz_sdr_mig_missing WHERE tbl = ''ZZ_WF_Line_Role'') AND ZZ_WF_Lines_ID IN (SELECT l.ZZ_WF_Lines_ID FROM ZZ_WF_Lines l JOIN ZZ_WF_Header h ON h.ZZ_WF_Header_ID = l.ZZ_WF_Header_ID WHERE h.ZZ_WF_Header_UU IN (''604b5c0e-7e7a-4ff4-adaf-19d4aaff2906'', ''5a022674-b8d7-42cd-adbb-2f3bcdc00b9b'', ''3c629f31-eaa6-488f-8e5a-cfea76ef8167'', ''3869a9bc-f325-436f-919d-0b9c2ba6ba4a'', ''e0989275-d2eb-4cdb-9b6b-9f46447401e2'', ''1cf254ff-19e0-42ad-966c-05be35c6d1f9''))')
  , (4, 'ZZLkpStatssaAreaCode', 'SELECT * FROM ZZLkpStatssaAreaCode WHERE AD_Client_ID IN (0, 1000000)')   -- 22 108 rows, Prod table empty. Put in its OWN package (large).
) AS t(sort, packout_table, sql_statement)
ORDER BY sort;

-- After the pack-out zip has been created:
-- DROP TABLE zz_sdr_mig_missing;

SELECT 'ZZ_LI_Disability' AS tbl, ad_client_id, count(*) FROM ZZ_LI_Disability GROUP BY 2
UNION ALL
SELECT 'ZZ_LI_HighestEducation', ad_client_id, count(*) FROM ZZ_LI_HighestEducation
 WHERE ZZ_LI_HighestEducation_UU IN (SELECT uu FROM zz_sdr_mig_missing WHERE tbl = 'ZZ_LI_HighestEducation') GROUP BY 2
UNION ALL
SELECT 'ZZ_WF_Line_Role', ad_client_id, count(*) FROM ZZ_WF_Line_Role
 WHERE ZZ_WF_Line_Role_UU IN ('744c1c5b-cf4c-4082-b96d-211b3faa339b','7a65b252-33d9-4cfc-8bdf-51c2688ef129',
   '8565b0dd-afe9-4561-aa7e-206e27e41455','867f34d6-aefb-4b8d-a621-2b0f5246c6a1','114ac958-8d53-4bf8-bd51-be3e6cbd0c69',
   'd94ba64d-a21a-4610-9a46-bb16644694fb','1554675c-a408-4a85-ac75-9eb29e8dd606','5fddb60c-f496-4d0c-bbdb-556c80918614') GROUP BY 2
UNION ALL
SELECT 'ZZLkpStatssaAreaCode', ad_client_id, count(*) FROM ZZLkpStatssaAreaCode GROUP BY 2
ORDER BY 1, 2;
