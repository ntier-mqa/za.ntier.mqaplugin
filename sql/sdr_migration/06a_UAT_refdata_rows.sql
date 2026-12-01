-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 6a (run on UAT)   |   Reference data: row-level check
--
-- 01b showed these reference tables differ between UAT and Prod with Prod holding SOME rows,
-- so whole-table copying would overwrite Prod rows. This lists every UAT row (UUID + its
-- Value/Name) so 06b on Prod can find exactly which rows are missing.
--
-- Tables where Prod has NO rows at all (ZZ_LI_Disability, ZZLkpStatssaAreaCode) are not listed
-- here: they're copied whole (see 06c).
--
-- Read-only apart from session TEMP tables. Run with "Execute script" (Alt+X).
--   A1  rows per table (sanity check)
--   A2  PASTE LINES -> 06b_PROD_refdata_rows_check.sql   (~34 000 lines: press "Fetch all rows"
--       first, or export the result to CSV and send it, and the Prod script can be filled for you)
-- =====================================================================================

DROP TABLE IF EXISTS sdr_ref_tables;
CREATE TEMP TABLE sdr_ref_tables (tablename text, sort int);
INSERT INTO sdr_ref_tables VALUES
  ('ZZ_LI_HighestEducation', 1),
  ('ZZ_Year_Ref', 2),
  ('ZZ_Occupations_Ref', 3),
  ('ZZ_Specializations_Ref', 4),
  ('ZZ_Qualification_Type_Details_Ref', 5),
  ('ZZ_WF_Header', 6),
  ('ZZ_WF_Lines', 7),
  ('ZZ_WF_Line_Role', 8);

DROP TABLE IF EXISTS sdr_ref_rows;
CREATE TEMP TABLE sdr_ref_rows (tbl text, uu text, keycol text, keyval text);

-- Key column = Value if the table has one, otherwise Name, otherwise none (UUID only)
DO $$
DECLARE
  r RECORD;
  k TEXT;
BEGIN
  FOR r IN SELECT tablename FROM sdr_ref_tables ORDER BY sort LOOP
    SELECT column_name INTO k
    FROM information_schema.columns
    WHERE table_schema = current_schema() AND table_name = lower(r.tablename)
      AND column_name IN ('value', 'name')
    ORDER BY column_name DESC          -- 'value' before 'name'
    LIMIT 1;

    EXECUTE format('INSERT INTO sdr_ref_rows SELECT %L, %I::text, %L, %s FROM %I WHERE ad_client_id IN (0, 1000000)',
                   r.tablename, lower(r.tablename) || '_uu', k,
                   CASE WHEN k IS NULL THEN 'NULL::text' ELSE quote_ident(k) || '::text' END,
                   lower(r.tablename));
  END LOOP;
END $$;

-- A1 rows per table
SELECT tbl, keycol, count(*) AS uat_rows
FROM sdr_ref_rows
GROUP BY tbl, keycol
ORDER BY tbl;

-- A2 PASTE LINES -> 06b_PROD_refdata_rows_check.sql
SELECT CASE WHEN row_number() OVER (ORDER BY tbl, uu) = 1 THEN '  ' ELSE ', ' END
       || format('(%L, %L, %L, %L)', tbl, uu, keycol,
                 regexp_replace(keyval, '\s*[\r\n]+\s*', ' ', 'g')) AS paste_line
FROM sdr_ref_rows
ORDER BY tbl, uu;
