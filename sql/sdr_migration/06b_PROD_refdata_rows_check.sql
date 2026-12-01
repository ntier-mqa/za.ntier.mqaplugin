-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 6b (run on Prod)   |   Reference data: which rows are missing
--
-- Paste result A2 of 06a_UAT_refdata_rows.sql where it says PASTE HERE.
-- Read-only apart from session TEMP tables. Run with "Execute script" (Alt+X).
--
-- status per UAT row:
--   IN PROD             same UUID exists in Prod - leave it
--   MISSING             not in Prod, and no Prod row has the same Value/Name -> move it
--   SAME KEY, OTHER UUID  not in Prod by UUID, but Prod has a row with the same Value/Name.
--                       Moving it would create a duplicate. Decide per row (usually: don't move;
--                       note it). For ZZ_WF_Lines the Name is only unique within a header, so
--                       check those by hand.
--
--   B1  summary per table
--   B2  rows that are not in Prod (MISSING and SAME KEY, OTHER UUID)
--   B3  PASTE LINES -> 06c_UAT_missing_rows_packout.sql   (MISSING rows only)
-- =====================================================================================

DROP TABLE IF EXISTS sdr_ref_rows;
CREATE TEMP TABLE sdr_ref_rows AS
SELECT * FROM (VALUES
-- ===== PASTE HERE (result A2 from UAT) =====

-- ===========================================
) AS v(tbl, uu, keycol, keyval);

ALTER TABLE sdr_ref_rows ADD COLUMN in_prod boolean NOT NULL DEFAULT false;
ALTER TABLE sdr_ref_rows ADD COLUMN prod_uu_same_key text;
CREATE INDEX ON sdr_ref_rows (tbl, uu);

DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN SELECT DISTINCT tbl, keycol FROM sdr_ref_rows LOOP
    IF to_regclass(lower(r.tbl)) IS NULL THEN
      CONTINUE;
    END IF;

    EXECUTE format('UPDATE sdr_ref_rows s SET in_prod = true FROM %I t WHERE s.tbl = %L AND t.%I = s.uu',
                   lower(r.tbl), r.tbl, lower(r.tbl) || '_uu');

    IF r.keycol IS NOT NULL THEN
      EXECUTE format('UPDATE sdr_ref_rows s SET prod_uu_same_key = t.%I FROM %I t'
                     || ' WHERE s.tbl = %L AND NOT s.in_prod AND t.%I::text = s.keyval'
                     || ' AND t.ad_client_id IN (0, 1000000)',
                     lower(r.tbl) || '_uu', lower(r.tbl), r.tbl, r.keycol);
    END IF;
  END LOOP;
END $$;

DROP TABLE IF EXISTS sdr_ref_status;
CREATE TEMP TABLE sdr_ref_status AS
SELECT s.*,
       CASE WHEN s.in_prod THEN 'IN PROD'
            WHEN s.prod_uu_same_key IS NOT NULL THEN 'SAME KEY, OTHER UUID'
            ELSE 'MISSING' END AS status
FROM sdr_ref_rows s;

-- B1 summary
SELECT tbl,
       count(*)                                              AS uat_rows,
       count(*) FILTER (WHERE status = 'IN PROD')              AS in_prod,
       count(*) FILTER (WHERE status = 'MISSING')              AS missing_to_move,
       count(*) FILTER (WHERE status = 'SAME KEY, OTHER UUID') AS same_key_other_uuid
FROM sdr_ref_status
GROUP BY tbl
ORDER BY tbl;

-- B2 rows not in Prod
SELECT status, tbl, keycol, keyval, uu AS uat_uu, prod_uu_same_key
FROM sdr_ref_status
WHERE status <> 'IN PROD'
ORDER BY tbl, status, keyval;

-- B3 PASTE LINES -> 06c_UAT_missing_rows_packout.sql
SELECT CASE WHEN row_number() OVER (ORDER BY tbl, uu) = 1 THEN '  ' ELSE ', ' END
       || format('(%L, %L)', tbl, uu) AS paste_line
FROM sdr_ref_status
WHERE status = 'MISSING'
ORDER BY tbl, uu;
