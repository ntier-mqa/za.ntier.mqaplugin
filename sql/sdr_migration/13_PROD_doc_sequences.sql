-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 13 (run on PROD)   |   Document number sequences
--
-- From 05 X2 (2026-11-30): Prod has no DocumentNo sequence for 5 SDR tables that UAT numbers.
-- Two of them carry a prefix on UAT (Temp Org 'T0', Temp Branch 'T9'). Without a sequence, new
-- records get no number or a number without the prefix. iDempiere's Sequence Check process would
-- create the sequences, but without the prefixes, so this script creates them with UAT's
-- prefix/UUID. Numbering starts at 1000000; if Prod already holds rows in a table, Q1 shows the
-- highest existing number so you can raise CurrentNext before COMMIT.
--
-- Safe to re-run: each INSERT is guarded on Name + AD_Client_ID.
-- After COMMIT: Cache Reset.
-- =====================================================================================

-- Q1 Do the tables exist in Prod, and how many rows / highest DocumentNo do they already hold?
SELECT t.tbl,
       to_regclass(t.tbl) IS NOT NULL AS table_exists,
       EXISTS (SELECT 1 FROM information_schema.columns c
               WHERE c.table_schema = 'adempiere' AND c.table_name = t.tbl AND c.column_name = 'documentno') AS has_documentno,
       CASE WHEN to_regclass(t.tbl) IS NOT NULL THEN (xpath('/table/row/c/text()', query_to_xml(
              format('select count(*) as c from %s', t.tbl), true, false, '')))[1]::text END AS row_count,
       CASE WHEN EXISTS (SELECT 1 FROM information_schema.columns c
                         WHERE c.table_schema = 'adempiere' AND c.table_name = t.tbl AND c.column_name = 'documentno')
            THEN (xpath('/table/row/m/text()', query_to_xml(
              format('select max(documentno) as m from %s', t.tbl), true, false, '')))[1]::text END AS max_documentno
FROM (VALUES ('zz_org_transfer'), ('zz_sdr_temp_branch'), ('zz_sdr_temp_org'),
             ('zz_wsp_atr_extension'), ('zz_wsp_atr_extension_batch')) AS t(tbl);

BEGIN;

INSERT INTO AD_Sequence (AD_Sequence_ID, AD_Client_ID, AD_Org_ID, IsActive, Created, CreatedBy, Updated, UpdatedBy,
                         Name, Description, IsAutoSequence, IncrementNo, StartNo, CurrentNext, CurrentNextSys,
                         IsTableID, Prefix, StartNewYear, IsAudited, IsOrgLevelSequence, StartNewMonth, AD_Sequence_UU)
SELECT nextval('ad_sequence_sq'), 1000000, 0, 'Y', now(), 100, now(), 100,
       v.name, 'DocumentNo/Value for Table ' || substr(v.name, 12), 'Y', 1, 1000000, 1000000, 200000,
       'N', v.prefix, 'N', 'N', 'N', 'N', v.uu
FROM (VALUES
  ('DocumentNo_ZZ_Org_Transfer',             NULL, 'aa050c48-92d5-4c3d-b00f-651f8fe4d094'),
  ('DocumentNo_ZZ_SDR_Temp_Branch',          'T9', '3f544f37-f13d-44f0-8c74-7ae3a39aaa7c'),
  ('DocumentNo_ZZ_SDR_Temp_Org',             'T0', '90d75052-d4a4-4f9e-8eac-6e7fbe06e5c9'),
  ('DocumentNo_ZZ_WSP_ATR_EXTENSION',        NULL, 'de2f57e5-e46d-41ad-b2ef-cf942fefc416'),
  ('DocumentNo_ZZ_WSP_ATR_EXTENSION_BATCH',  NULL, '94d6484b-f866-4f39-95f7-d9b3434163b8')
) AS v(name, prefix, uu)
WHERE NOT EXISTS (SELECT 1 FROM AD_Sequence s WHERE s.Name = v.name AND s.AD_Client_ID = 1000000);

-- Q2 Check: expect 5 rows
SELECT name, prefix, currentnext, isautosequence, ad_sequence_uu
FROM AD_Sequence
WHERE AD_Client_ID = 1000000
  AND Name IN ('DocumentNo_ZZ_Org_Transfer', 'DocumentNo_ZZ_SDR_Temp_Branch', 'DocumentNo_ZZ_SDR_Temp_Org',
               'DocumentNo_ZZ_WSP_ATR_EXTENSION', 'DocumentNo_ZZ_WSP_ATR_EXTENSION_BATCH')
ORDER BY name;

-- If Q1 showed existing rows, raise CurrentNext above max_documentno here, e.g.:
-- UPDATE AD_Sequence SET CurrentNext = 1000050 WHERE AD_Client_ID = 1000000 AND Name = 'DocumentNo_ZZ_SDR_Temp_Org';

COMMIT;
