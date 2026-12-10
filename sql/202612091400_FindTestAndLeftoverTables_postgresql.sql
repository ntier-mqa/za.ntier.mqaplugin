-- =====================================================================
-- Find tables created for testing / backups / one-off copies.
-- READ-ONLY: nothing in this file changes data.
--
-- Review results before dropping anything. Some genuine iDempiere tables
-- (e.g. T_Report, T_InventoryValue) match the name patterns, and some
-- plugin/system tables are not registered in AD_Table.
--
-- Strong leftover signals: not in AD_Table + date in name + no recent
-- scan/analyze. Postgres does not record table creation time.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Tables not registered in AD_Table (most reliable signal)
-- ---------------------------------------------------------------------
SELECT n.nspname                                     AS schema,
       c.relname                                     AS table_name,
       pg_size_pretty(pg_total_relation_size(c.oid)) AS size,
       s.n_live_tup                                  AS approx_rows,
       s.seq_scan, s.idx_scan,                       -- reads since stats reset (0 = unused)
       s.n_tup_ins + s.n_tup_upd + s.n_tup_del       AS writes,  -- since stats reset
       greatest(s.last_autoanalyze, s.last_analyze)  AS last_analyzed
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN pg_stat_user_tables s ON s.relid = c.oid
WHERE c.relkind = 'r'
  AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND n.nspname NOT LIKE 'pg_toast%'
  AND NOT EXISTS (SELECT 1 FROM ad_table t WHERE lower(t.tablename) = c.relname)
  AND c.relname NOT LIKE '%\_09122026'              -- WSP-ATR cleanup backups (MQA-470)
ORDER BY pg_total_relation_size(c.oid) DESC;


-- ---------------------------------------------------------------------
-- 2. Tables with test / backup style names
-- ---------------------------------------------------------------------
SELECT n.nspname, c.relname,
       pg_size_pretty(pg_total_relation_size(c.oid)) AS size,
       (SELECT count(*) FROM ad_table t WHERE lower(t.tablename) = c.relname) > 0 AS in_ad_table
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind = 'r'
  AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND c.relname ~* '(test|tmp|temp|bak|backup|copy|old|_x$|^x_|_[0-9]{6,8}$|_v[0-9]+$)'
  AND c.relname NOT LIKE '%\_09122026'
ORDER BY 1, 2;


-- ---------------------------------------------------------------------
-- 3. Unexpected schemas
-- ---------------------------------------------------------------------
SELECT nspname FROM pg_namespace
WHERE nspname NOT IN ('pg_catalog', 'information_schema', 'public', 'adempiere')
  AND nspname NOT LIKE 'pg_%';


-- ---------------------------------------------------------------------
-- 4. Before dropping: views/rules that depend on a table
--    Replace schema.table_name / table_name.
-- ---------------------------------------------------------------------
SELECT DISTINCT dependent.relname AS dependent_object
FROM pg_depend d
JOIN pg_rewrite r       ON r.oid = d.objid
JOIN pg_class dependent ON dependent.oid = r.ev_class
WHERE d.refobjid = 'schema.table_name'::regclass
  AND dependent.relname <> 'table_name';
