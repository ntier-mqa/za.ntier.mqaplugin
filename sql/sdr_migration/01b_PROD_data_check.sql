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
