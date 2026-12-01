-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 1, Prod side   |   PostgreSQL
--
-- Paste result R5 of 01_UAT_dictionary_inventory.sql where it says PASTE HERE, then run on
-- Prod with "Execute script" (Alt+X). Read-only apart from one session TEMP table.
--
-- Result tabs:
--   P1  Summary: count per kind and status
--   P2  Detail, worst first
--
-- status:
--   OK                              found in Prod with the same UUID
--   MISSING                         not in Prod -> must be in a pack-out
--   CLASH: same name, other UUID    Prod has a record with this name but a different UUID.
--                                   2Pack would create a SECOND record (or fail on a unique key).
--                                   Decide per row: usually set the Prod record's UUID to the UAT one
--                                   before packing in. For "Access:" rows it just means the role
--                                   already has access - nothing to do.
--   FOUND BY NAME (no UUID on UAT)  UAT record has no UUID; matched by name only
-- =====================================================================================

DROP TABLE IF EXISTS sdr_chk;
CREATE TEMP TABLE sdr_chk AS
WITH v(kind, tbl, label, uu, name_sql) AS (VALUES
-- ===== PASTE HERE (result R5 from UAT) =====

-- ===========================================
), c AS (
  SELECT v.*,
         CASE WHEN v.uu IS NULL THEN NULL
              ELSE cardinality(xpath('/table/row',
                     query_to_xml(format('select 1 as x from %I where %I = %L',
                                         lower(v.tbl), lower(v.tbl) || '_uu', v.uu),
                                  true, false, ''))) > 0
         END AS found_by_uu,
         CASE WHEN v.name_sql IS NULL THEN ''
              ELSE coalesce(array_to_string(
                     xpath('/table/row/x/text()', query_to_xml(v.name_sql, true, false, ''))::text[], ', '), '')
         END AS prod_uu_by_name
  FROM v
)
SELECT CASE
         WHEN found_by_uu THEN 'OK'
         WHEN uu IS NULL AND prod_uu_by_name <> '' THEN 'FOUND BY NAME (no UUID on UAT)'
         WHEN prod_uu_by_name <> '' THEN 'CLASH: same name, other UUID'
         ELSE 'MISSING'
       END AS status,
       kind, label, tbl, uu AS uat_uu, prod_uu_by_name
FROM c;

-- P1 Summary
SELECT kind, status, count(*) AS n
FROM sdr_chk
GROUP BY kind, status
ORDER BY kind, status;

-- P2 Detail (OK rows last)
SELECT status, kind, label, tbl, uat_uu, prod_uu_by_name
FROM sdr_chk
ORDER BY CASE status WHEN 'CLASH: same name, other UUID' THEN 1 WHEN 'MISSING' THEN 2
                     WHEN 'FOUND BY NAME (no UUID on UAT)' THEN 3 ELSE 4 END,
         kind, label;
