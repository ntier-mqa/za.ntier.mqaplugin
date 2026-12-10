-- =====================================================================
-- Find every table with rows created on/after 01 Dec 2026, with the
-- users who created them. Used to locate test data entered in prod.
-- READ-ONLY: nothing in this file changes data.
--
-- Reading the results:
--   * zz* tables (is_custom = true) are the custom app tables - most
--     likely place for test data.
--   * ad_session, ad_changelog, ad_pinstance, ad_wf_*, ad_note etc. are
--     normal system logging - not test data, leave alone.
--   * created_by separates test users from real ones.
--
-- Scans every table with created/createdby columns; large tables without
-- an index on created are read in full, so this may take a minute or two.
-- =====================================================================

WITH t AS (
    SELECT c.table_schema, c.table_name
    FROM information_schema.columns c
    JOIN information_schema.tables tb
      ON tb.table_schema = c.table_schema AND tb.table_name = c.table_name
     AND tb.table_type = 'BASE TABLE'
    JOIN information_schema.columns cb                 -- must also have createdby
      ON cb.table_schema = c.table_schema AND cb.table_name = c.table_name
     AND cb.column_name = 'createdby'
    WHERE c.table_schema = 'adempiere'
      AND c.column_name  = 'created'
      AND c.data_type LIKE 'timestamp%'
      AND c.table_name NOT LIKE 't\_%'                 -- skip backup tables
)
SELECT *
FROM (
    SELECT t.table_name,
           t.table_name LIKE 'zz%' AS is_custom,
           (xpath('/row/c/text()', query_to_xml(format(
               'SELECT count(*) AS c FROM %I.%I WHERE created >= DATE ''2026-12-01''',
               t.table_schema, t.table_name), false, true, '')))[1]::text::bigint AS rows_since_1dec,
           (xpath('/row/c/text()', query_to_xml(format(
               'SELECT string_agg(DISTINCT u.name, '', '') AS c
                FROM %I.%I x JOIN ad_user u ON u.ad_user_id = x.createdby
                WHERE x.created >= DATE ''2026-12-01''',
               t.table_schema, t.table_name), false, true, '')))[1]::text AS created_by
    FROM t
) r
WHERE rows_since_1dec > 0
ORDER BY is_custom DESC, rows_since_1dec DESC;
