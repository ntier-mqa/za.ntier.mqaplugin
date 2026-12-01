-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 2c, UAT side   |   read-only   |   Mail template pack-out
--
-- From 02 PROD (2026-11-30): 103 UAT templates -> 78 SAME, 11 TEXT DIFFERS, 14 MISSING, 0 CLASH,
-- 0 only in Prod. "Copy all from UAT": the 78 SAME ones need no change, so the pack holds the 25
-- that are missing or differ. All are client 0, so build and pack in as SYSTEM.
--
-- Pack Out (UAT, System): new package SDR_MailText_20261130, From Date empty, one detail:
--   Type = Data, Table = R_MailText, SQL Statement = the one in M2 below.
-- 2Pack adds each template's R_MailText_Trl rows automatically (translation handler).
--
--   M1  the 25 templates, found on UAT (all must be true)
--   M2  the pack-out SQL statement (expect 25 rows)
-- =====================================================================================

-- M1
SELECT v.status_in_prod, v.name, v.uu, m.r_mailtext_id IS NOT NULL AS found_on_uat, m.ad_client_id
FROM (VALUES
  ('MISSING', 'Assessor/Moderator Expiry', 'd47f65bc-48ad-4b0c-8042-bd0188a981bd')
, ('MISSING', 'Assessor Registration Non Recommended Quals or SKills', 'e9750b7e-5ccd-4e56-8c0f-e0f9d74bbdd2')
, ('MISSING', 'Assessor Scope Extension awaiting final Approval', 'ac15f34e-2327-4bf0-b8b6-c8ee9f03de77')
, ('MISSING', 'Assessor Scope Extension final Approval', '2da3098e-4e74-4881-88bb-cc91c6dc37d9')
, ('MISSING', 'Assessor Scope Extension Non Recommended Quals or SKills', '5d83ad12-003b-4401-afa2-f244979b3553')
, ('MISSING', 'Learner Confirmation', 'eac216ef-5331-4d12-980d-7d7710b9829c')
, ('MISSING', 'Learner Recommended', 'a11824e3-79b0-423f-b44f-2ba64decc32b')
, ('MISSING', 'Learner Registration Query', 'ba58e3ff-6b42-4f4c-be01-cfbe1255803e')
, ('MISSING', 'Moderator Registration Non Recommended Quals or SKills', '9b1d46cd-80bd-4014-8c7e-eaf8ba948057')
, ('MISSING', 'Moderator Scope Extension awaiting final Approval', '384532c5-b0f5-43bd-a712-fa87fdaf0499')
, ('MISSING', 'Moderator Scope Extension final Approval', 'e27ca630-dd33-4946-af9f-cc16a4bf2d7b')
, ('MISSING', 'Moderator Scope Extension Non Recommended Quals or SKills', 'ee081c70-ea83-44b4-950a-7293e8f28c29')
, ('MISSING', 'WPA Application - CRO Recommends', '36617dac-4fb0-474a-8a7e-2ac99714b7be')
, ('MISSING', 'WPA Application - Snr Mgr QA Recommends', '8b04fe39-c8dc-48b6-a72e-e07e8f86190e')
, ('TEXT DIFFERS', 'Assessor Registration Confirmation', 'c157e9e9-e05f-4286-b2b9-d9a95361d4cd')
, ('TEXT DIFFERS', 'Assessor Registration final Approval', '9f932747-a3e7-48ad-9c9f-5527b43c164d')
, ('TEXT DIFFERS', 'Consumable Awaiting Approval', '89d12263-ab09-4b24-9868-843642bf61b1')
, ('TEXT DIFFERS', 'Consumable Snr Admin Approval', '07724870-26c9-452c-baf0-cd2be2471429')
, ('TEXT DIFFERS', 'Consumable Snr Admin Manager Approval', '939ffb0c-7f9f-4939-9517-ac7e3d578bdd')
, ('TEXT DIFFERS', 'Moderator Registration final Approval', 'f8af2182-e4be-405a-9648-12fb4e1464f0')
, ('TEXT DIFFERS', 'WPA Application - CEO Approves', '9f4d0933-b50c-4c09-93ef-df899097af4a')
, ('TEXT DIFFERS', 'WPA Application - Manager QA - AC Recommends', '34752f02-3fc3-4f93-95bb-d57e0bd38aa7')
, ('TEXT DIFFERS', 'WPA Application - Not Recommended', '9c2cd4bd-b071-454c-84c4-945dc11336c2')
, ('TEXT DIFFERS', 'WPA Application - Officer - QA Accreditation Recommend', '6baf3f09-aeb7-4c32-90b6-e4fb4f25f165')
, ('TEXT DIFFERS', 'WSP ATR Submission Acknowledgement of Receipt Letter', '1d732262-1ade-41b1-bf4f-20d4b5609c35')
) AS v(status_in_prod, name, uu)
LEFT JOIN r_mailtext m ON m.r_mailtext_uu = v.uu
ORDER BY 1, 2;

-- M2
SELECT 'R_MailText' AS packout_table,
       'SELECT * FROM R_MailText WHERE R_MailText_UU IN (''d47f65bc-48ad-4b0c-8042-bd0188a981bd'', ''e9750b7e-5ccd-4e56-8c0f-e0f9d74bbdd2'', ''ac15f34e-2327-4bf0-b8b6-c8ee9f03de77'', ''2da3098e-4e74-4881-88bb-cc91c6dc37d9'', ''5d83ad12-003b-4401-afa2-f244979b3553'', ''eac216ef-5331-4d12-980d-7d7710b9829c'', ''a11824e3-79b0-423f-b44f-2ba64decc32b'', ''ba58e3ff-6b42-4f4c-be01-cfbe1255803e'', ''9b1d46cd-80bd-4014-8c7e-eaf8ba948057'', ''384532c5-b0f5-43bd-a712-fa87fdaf0499'', ''e27ca630-dd33-4946-af9f-cc16a4bf2d7b'', ''ee081c70-ea83-44b4-950a-7293e8f28c29'', ''36617dac-4fb0-474a-8a7e-2ac99714b7be'', ''8b04fe39-c8dc-48b6-a72e-e07e8f86190e'', ''c157e9e9-e05f-4286-b2b9-d9a95361d4cd'', ''9f932747-a3e7-48ad-9c9f-5527b43c164d'', ''89d12263-ab09-4b24-9868-843642bf61b1'', ''07724870-26c9-452c-baf0-cd2be2471429'', ''939ffb0c-7f9f-4939-9517-ac7e3d578bdd'', ''f8af2182-e4be-405a-9648-12fb4e1464f0'', ''9f4d0933-b50c-4c09-93ef-df899097af4a'', ''34752f02-3fc3-4f93-95bb-d57e0bd38aa7'', ''9c2cd4bd-b071-454c-84c4-945dc11336c2'', ''6baf3f09-aeb7-4c32-90b6-e4fb4f25f165'', ''1d732262-1ade-41b1-bf4f-20d4b5609c35'')' AS sql_statement,
       (SELECT count(*) FROM r_mailtext WHERE r_mailtext_uu IN ('d47f65bc-48ad-4b0c-8042-bd0188a981bd', 'e9750b7e-5ccd-4e56-8c0f-e0f9d74bbdd2', 'ac15f34e-2327-4bf0-b8b6-c8ee9f03de77', '2da3098e-4e74-4881-88bb-cc91c6dc37d9', '5d83ad12-003b-4401-afa2-f244979b3553', 'eac216ef-5331-4d12-980d-7d7710b9829c', 'a11824e3-79b0-423f-b44f-2ba64decc32b', 'ba58e3ff-6b42-4f4c-be01-cfbe1255803e', '9b1d46cd-80bd-4014-8c7e-eaf8ba948057', '384532c5-b0f5-43bd-a712-fa87fdaf0499', 'e27ca630-dd33-4946-af9f-cc16a4bf2d7b', 'ee081c70-ea83-44b4-950a-7293e8f28c29', '36617dac-4fb0-474a-8a7e-2ac99714b7be', '8b04fe39-c8dc-48b6-a72e-e07e8f86190e', 'c157e9e9-e05f-4286-b2b9-d9a95361d4cd', '9f932747-a3e7-48ad-9c9f-5527b43c164d', '89d12263-ab09-4b24-9868-843642bf61b1', '07724870-26c9-452c-baf0-cd2be2471429', '939ffb0c-7f9f-4939-9517-ac7e3d578bdd', 'f8af2182-e4be-405a-9648-12fb4e1464f0', '9f4d0933-b50c-4c09-93ef-df899097af4a', '34752f02-3fc3-4f93-95bb-d57e0bd38aa7', '9c2cd4bd-b071-454c-84c4-945dc11336c2', '6baf3f09-aeb7-4c32-90b6-e4fb4f25f165', '1d732262-1ade-41b1-bf4f-20d4b5609c35')) AS rows_on_uat;
