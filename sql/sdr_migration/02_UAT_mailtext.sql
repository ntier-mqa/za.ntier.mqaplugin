-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 2 (run on UAT)   |   Mail templates (R_MailText)
--
-- Read-only. Run with "Execute script" (Alt+X).
--   M1  Every template, with the URLs and email addresses found in it. Look for UAT links /
--       test addresses that must not reach Prod.
--   M2  PASTE LINES -> 02_PROD_mailtext_check.sql
--   M3  Statements for the 2Pack "Data" pack-out (copy all templates, UUIDs kept)
-- =====================================================================================

-- M1 Templates with the URLs / email addresses they contain
WITH t AS (
  SELECT m.r_mailtext_id, m.r_mailtext_uu, m.name, m.mailheader, m.ad_client_id, m.isactive, m.ishtml,
         coalesce(m.mailheader, '') || ' ' || coalesce(m.mailtext, '') || ' ' ||
         coalesce(m.mailtext2, '') || ' ' || coalesce(m.mailtext3, '') AS content
  FROM r_mailtext m
  WHERE m.ad_client_id IN (0, 1000000)
)
SELECT t.name, t.mailheader, t.r_mailtext_uu, t.ad_client_id, t.isactive,
       (SELECT string_agg(DISTINCT u[1], '  ')
          FROM regexp_matches(t.content, '(https?://[^\s"''<>]+)', 'gi') u) AS urls_in_text,
       (SELECT string_agg(DISTINCT e[1], '  ')
          FROM regexp_matches(t.content, '([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})', 'g') e) AS emails_in_text,
       t.content ~* '\muat\M|localhost|127\.0\.0\.1' AS mentions_uat_or_localhost
FROM t
ORDER BY mentions_uat_or_localhost DESC, t.name;

-- M2 PASTE LINES -> 02_PROD_mailtext_check.sql
SELECT CASE WHEN row_number() OVER (ORDER BY m.name, m.r_mailtext_uu) = 1 THEN '  ' ELSE ', ' END
       || format('(%L, %L, %L, %L, %s)',
                 m.r_mailtext_uu, m.name, regexp_replace(m.mailheader, '\s*[\r\n]+\s*', ' ', 'g'),
                 md5(coalesce(m.mailheader, '') || '|' || coalesce(m.mailtext, '') || '|' ||
                     coalesce(m.mailtext2, '') || '|' || coalesce(m.mailtext3, '')),
                 m.ad_client_id) AS paste_line
FROM r_mailtext m
WHERE m.ad_client_id IN (0, 1000000)
ORDER BY m.name, m.r_mailtext_uu;

-- M3 2Pack "Data" pack-out lines (Pack Out > detail Type = Data, Table + SQL Statement)
SELECT 'R_MailText'     AS packout_table, 'SELECT * FROM R_MailText WHERE AD_Client_ID IN (0, 1000000)' AS sql_statement
UNION ALL
SELECT 'R_MailText_Trl', 'SELECT * FROM R_MailText_Trl WHERE AD_Client_ID IN (0, 1000000)';
