-- =====================================================================
-- BP window (MQA) reference data: compare UAT vs PROD
-- Tables: ZZOfoYear, ZZLkpOfoOccupationTree, ZZQctoQualification,
--         ZZSkillsProgramme, ZZQualification
-- All queries are read-only. Run each block on BOTH UAT and PROD
-- unless marked otherwise, and compare the output side by side.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Summary per table (run on BOTH)
--    Same n + same uu_hash  => identical set of records (by UUID).
--    Same n, different uu_hash => same count, different records.
-- ---------------------------------------------------------------------
SELECT 'ZZOfoYear' AS tbl, count(*) AS n, count(*) FILTER (WHERE isactive='Y') AS n_active,
       min(zzofoyear_id) AS min_id, max(zzofoyear_id) AS max_id, max(updated) AS last_updated,
       md5(string_agg(zzofoyear_uu::text, ',' ORDER BY zzofoyear_uu)) AS uu_hash
FROM zzofoyear
UNION ALL
SELECT 'ZZLkpOfoOccupationTree', count(*), count(*) FILTER (WHERE isactive='Y'),
       min(zzlkpofooccupationtree_id), max(zzlkpofooccupationtree_id), max(updated),
       md5(string_agg(zzlkpofooccupationtree_uu::text, ',' ORDER BY zzlkpofooccupationtree_uu))
FROM zzlkpofooccupationtree
UNION ALL
SELECT 'ZZQctoQualification', count(*), count(*) FILTER (WHERE isactive='Y'),
       min(zzqctoqualification_id), max(zzqctoqualification_id), max(updated),
       md5(string_agg(zzqctoqualification_uu::text, ',' ORDER BY zzqctoqualification_uu))
FROM zzqctoqualification
UNION ALL
SELECT 'ZZSkillsProgramme', count(*), count(*) FILTER (WHERE isactive='Y'),
       min(zzskillsprogramme_id), max(zzskillsprogramme_id), max(updated),
       md5(string_agg(zzskillsprogramme_uu::text, ',' ORDER BY zzskillsprogramme_uu))
FROM zzskillsprogramme
UNION ALL
SELECT 'ZZQualification', count(*), count(*) FILTER (WHERE isactive='Y'),
       min(zzqualification_id), max(zzqualification_id), max(updated),
       md5(string_agg(zzqualification_uu::text, ',' ORDER BY zzqualification_uu))
FROM zzqualification;


-- ---------------------------------------------------------------------
-- 2. Tenant / org of the data (run on BOTH)
--    The rows must land in a tenant/org that exists in PROD with the
--    same IDs, otherwise they are invisible or fail FK checks.
-- ---------------------------------------------------------------------
SELECT x.tbl, x.ad_client_id, c.name AS client, x.ad_org_id, o.name AS org, x.n
FROM (
  SELECT 'ZZOfoYear' tbl, ad_client_id, ad_org_id, count(*) n FROM zzofoyear GROUP BY 2,3
  UNION ALL SELECT 'ZZLkpOfoOccupationTree', ad_client_id, ad_org_id, count(*) FROM zzlkpofooccupationtree GROUP BY 2,3
  UNION ALL SELECT 'ZZQctoQualification', ad_client_id, ad_org_id, count(*) FROM zzqctoqualification GROUP BY 2,3
  UNION ALL SELECT 'ZZSkillsProgramme', ad_client_id, ad_org_id, count(*) FROM zzskillsprogramme GROUP BY 2,3
  UNION ALL SELECT 'ZZQualification', ad_client_id, ad_org_id, count(*) FROM zzqualification GROUP BY 2,3
) x
LEFT JOIN ad_client c ON c.ad_client_id = x.ad_client_id
LEFT JOIN ad_org o    ON o.ad_org_id    = x.ad_org_id
ORDER BY 1,2,4;


-- ---------------------------------------------------------------------
-- 3. Foreign keys the data points at that live OUTSIDE the new tables
--    (run on BOTH). The IDs + UUs must match between UAT and PROD,
--    otherwise the copied rows point at the wrong / missing record.
-- ---------------------------------------------------------------------
-- 3a. C_Year used by the OFO occupation tree
SELECT y.c_year_id, y.c_year_uu, y.fiscalyear, y.c_calendar_id, y.ad_client_id
FROM c_year y
WHERE y.c_year_id IN (SELECT DISTINCT c_year_id FROM zzlkpofooccupationtree WHERE c_year_id IS NOT NULL)
ORDER BY y.fiscalyear;
-- On PROD the tree is still empty, so instead check the UAT ids directly:
-- SELECT c_year_id, c_year_uu, fiscalyear FROM c_year WHERE c_year_id IN (<ids from UAT>);

-- 3b. ZZQualification rows referenced by the new / changed data (UAT)
SELECT q.zzqualification_id, q.zzqualification_uu, count(*) AS used_by
FROM zzqualification q
JOIN (
  SELECT zzqualification_id FROM zzqctoqualification
  UNION ALL SELECT zzqualification_id FROM zzskillsprogramme
) r ON r.zzqualification_id = q.zzqualification_id
GROUP BY 1,2 ORDER BY 1;


-- ---------------------------------------------------------------------
-- 4. Row-level diff by UUID for tables that already have data in PROD
--    (ZZSkillsProgramme, ZZQualification).
--    Step A (UAT): produce a literal UUID list, copy the single cell.
--    Step B (PROD): paste it into the VALUES list and run.
-- ---------------------------------------------------------------------
-- Step A — UAT
SELECT string_agg('(' || quote_literal(zzskillsprogramme_uu) || ')', ',' ORDER BY zzskillsprogramme_uu)
FROM zzskillsprogramme;

-- Step B — PROD: UAT rows missing in PROD
-- SELECT u.uu AS missing_in_prod
-- FROM (VALUES <paste here>) AS u(uu)
-- WHERE NOT EXISTS (SELECT 1 FROM zzskillsprogramme p WHERE p.zzskillsprogramme_uu = u.uu);

-- Step B — PROD: PROD rows not in UAT
-- SELECT p.zzskillsprogramme_id, p.zzskillsprogramme_uu, p.value, p.name
-- FROM zzskillsprogramme p
-- WHERE p.zzskillsprogramme_uu NOT IN (SELECT uu FROM (VALUES <paste here>) AS u(uu));

-- Repeat A/B with zzqualification / zzqualification_uu.

-- Same UUID, different ID? (would break FK copies) — run on BOTH, compare
SELECT zzskillsprogramme_id, zzskillsprogramme_uu FROM zzskillsprogramme ORDER BY zzskillsprogramme_uu;


-- ---------------------------------------------------------------------
-- 5. Is ZZ_SkillsProgCodeAndTitle a virtual column? (run on PROD)
--    columnsql filled  => virtual, nothing to load.
--    columnsql empty   => real column, existing PROD rows are NULL and
--                         need an UPDATE from UAT values.
-- ---------------------------------------------------------------------
SELECT c.columnname, c.columnsql, c.ad_reference_id, c.fieldlength
FROM ad_column c JOIN ad_table t ON t.ad_table_id = c.ad_table_id
WHERE t.tablename = 'ZZSkillsProgramme'
  AND c.columnname IN ('ZZ_SkillsProgCodeAndTitle','ZZLkpOfoOccupationTree_ID','ZZQualification_ID');


-- ---------------------------------------------------------------------
-- 6. After loading data into PROD: move the ID sequences past the
--    copied IDs, otherwise the next new record in PROD collides.
--    (PROD only — run after the inserts, inside a transaction.)
-- ---------------------------------------------------------------------
-- SELECT name, currentnext FROM ad_sequence
-- WHERE istableid='Y' AND name IN ('ZZOfoYear','ZZLkpOfoOccupationTree','ZZQctoQualification');
--
-- UPDATE ad_sequence s SET currentnext = GREATEST(s.currentnext, m.next_id)
-- FROM (
--   SELECT 'ZZOfoYear' n, coalesce(max(zzofoyear_id),0)+1 next_id FROM zzofoyear
--   UNION ALL SELECT 'ZZLkpOfoOccupationTree', coalesce(max(zzlkpofooccupationtree_id),0)+1 FROM zzlkpofooccupationtree
--   UNION ALL SELECT 'ZZQctoQualification', coalesce(max(zzqctoqualification_id),0)+1 FROM zzqctoqualification
-- ) m
-- WHERE s.istableid='Y' AND s.name = m.n;
--
-- If the system uses native DB sequences instead (SysConfig
-- SYSTEM_NATIVE_SEQUENCE='Y'):
-- SELECT setval('zzofoyear_sq', (SELECT max(zzofoyear_id) FROM zzofoyear));  -- etc.
