-- =====================================================================
-- Delete ZZ_WSP_ATR_Submitted records created on/after 01 Dec 2026,
-- including all FK-dependent child rows (e.g. ZZ_WSP_ATR_Report, tabs).
--
-- PRODUCTION SCRIPT. Run step by step in DBeaver, NOT as one script.
--
-- Order:
--   1. Preview
--   2. Create helper functions   (session-only, pg_temp)
--   3. Back up every affected table to t_<table>_09122026, then COMMIT
--   4. Verify backups
--   5. Switch DBeaver to MANUAL COMMIT, run the delete
--   6. Verify, then COMMIT (or ROLLBACK)
--
-- Steps 2-5 must run in the same editor tab / connection, because
-- pg_temp functions only exist for the current session.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. PREVIEW: submissions that will be deleted
-- ---------------------------------------------------------------------
SELECT s.zz_wsp_atr_submitted_id, s.created, bp.value, bp.name, u.email , u.name
FROM zz_wsp_atr_submitted s
LEFT JOIN zzsdforganisation o ON o.zzsdforganisation_id = s.zzsdforganisation_id
LEFT JOIN c_bpartner bp       ON bp.c_bpartner_id      = o.c_bpartner_id
join ad_user u on s.createdby = u.ad_user_id 
WHERE s.created >= DATE '2026-12-01'
ORDER BY s.created;


-- ---------------------------------------------------------------------
-- 2a. HELPER: full-table backup of a table and every FK-dependent table
--     Creates <schema>.t_<table><suffix>; skips tables already backed up.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION pg_temp.backup_tree(
    p_table regclass, p_suffix text DEFAULT '_09122026', p_depth int DEFAULT 0)
RETURNS void LANGUAGE plpgsql AS $f$
DECLARE
    r        record;
    v_schema name;
    v_rel    name;
    v_bak    text;
    v_cnt    bigint;
BEGIN
    IF p_depth > 15 THEN RAISE EXCEPTION 'FK recursion too deep at %', p_table; END IF;

    SELECT n.nspname, c.relname INTO v_schema, v_rel
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE c.oid = p_table;

    v_bak := 't_' || v_rel || p_suffix;
    IF length(v_bak) > 63 THEN
        RAISE EXCEPTION 'Backup name exceeds 63 chars (Postgres limit): %', v_bak;
    END IF;

    IF to_regclass(format('%I.%I', v_schema, v_bak)) IS NOT NULL THEN
        RAISE NOTICE '%Already exists, skipped: %', repeat('  ', p_depth), v_bak;
        RETURN;
    END IF;

    EXECUTE format('CREATE TABLE %I.%I AS SELECT * FROM %I.%I',
                   v_schema, v_bak, v_schema, v_rel);
    GET DIAGNOSTICS v_cnt = ROW_COUNT;
    RAISE NOTICE '%Backed up % rows: % -> %', repeat('  ', p_depth), v_cnt, v_rel, v_bak;

    -- recurse into every table with an FK pointing at this one
    FOR r IN
        SELECT DISTINCT c.conrelid::regclass AS child
        FROM pg_constraint c
        WHERE c.contype = 'f'
          AND c.confrelid = p_table
          AND c.conrelid <> p_table
    LOOP
        PERFORM pg_temp.backup_tree(r.child, p_suffix, p_depth + 1);
    END LOOP;
END
$f$;


-- ---------------------------------------------------------------------
-- 2b. HELPER: delete rows plus all FK-dependent children, bottom-up
--     Deletes from p_table where p_col = ANY(p_vals).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION pg_temp.delete_cascade(
    p_table regclass, p_col name, p_vals text[], p_depth int DEFAULT 0)
RETURNS void LANGUAGE plpgsql AS $f$
DECLARE
    fk           record;
    v_type       text;
    v_child_vals text[];
    v_cnt        bigint;
BEGIN
    IF p_vals IS NULL OR cardinality(p_vals) = 0 THEN RETURN; END IF;
    IF p_depth > 15 THEN RAISE EXCEPTION 'FK recursion too deep at %', p_table; END IF;

    SELECT format_type(atttypid, NULL) INTO v_type
    FROM pg_attribute WHERE attrelid = p_table AND attname = p_col;

    -- every table with an FK pointing at p_table
    FOR fk IN
        SELECT c.conrelid::regclass AS child_tbl,
               ca.attname           AS child_col,
               pa.attname           AS parent_col
        FROM pg_constraint c
        JOIN pg_attribute ca ON ca.attrelid = c.conrelid  AND ca.attnum = c.conkey[1]
        JOIN pg_attribute pa ON pa.attrelid = c.confrelid AND pa.attnum = c.confkey[1]
        WHERE c.contype = 'f'
          AND c.confrelid = p_table
          AND cardinality(c.conkey) = 1
    LOOP
        -- key values of the parent rows we're about to delete
        EXECUTE format('SELECT array_agg(%I::text) FROM %s WHERE %I = ANY($1::%s[])',
                       fk.parent_col, p_table, p_col, v_type)
           INTO v_child_vals USING p_vals;

        -- delete the children (and their children) first
        PERFORM pg_temp.delete_cascade(fk.child_tbl, fk.child_col, v_child_vals, p_depth + 1);
    END LOOP;

    EXECUTE format('DELETE FROM %s WHERE %I = ANY($1::%s[])', p_table, p_col, v_type)
       USING p_vals;
    GET DIAGNOSTICS v_cnt = ROW_COUNT;
    RAISE NOTICE '%Deleted % row(s) from %', repeat('  ', p_depth), v_cnt, p_table;
END
$f$;


-- ---------------------------------------------------------------------
-- 3. BACKUP every affected table, then COMMIT so the backups survive
--    any later rollback of the delete.
-- ---------------------------------------------------------------------
SELECT pg_temp.backup_tree('zz_wsp_atr_submitted');

COMMIT;   -- not needed if DBeaver is in auto-commit


-- ---------------------------------------------------------------------
-- 4. VERIFY backups exist and counts match
-- ---------------------------------------------------------------------
SELECT n.nspname, c.relname AS backup_table, c.reltuples::bigint AS approx_rows
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relname LIKE 't\_%\_09122026' AND c.relkind = 'r'
ORDER BY c.relname;

SELECT (SELECT count(*) FROM zz_wsp_atr_submitted)            AS live,
       (SELECT count(*) FROM t_zz_wsp_atr_submitted_09122026) AS backup;

SELECT b.relname AS backup_table,
       substr(b.relname, 3, length(b.relname) - 11) AS live_table,
       (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM %I.%I', n.nspname, b.relname), false, true, '')))[1]::text::bigint AS backup_rows,
       (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM %I.%I', n.nspname, substr(b.relname, 3, length(b.relname) - 11)), false, true, '')))[1]::text::bigint AS live_rows
FROM pg_class b JOIN pg_namespace n ON n.oid = b.relnamespace
WHERE b.relname LIKE 't\_zz\_wsp\_atr\_%\_09122026' AND b.relkind = 'r'
ORDER BY 1;




-- ---------------------------------------------------------------------
-- 5. DELETE  (switch DBeaver to MANUAL COMMIT first!)
--    Per-table counts appear as NOTICEs in the Output tab.
-- ---------------------------------------------------------------------
SELECT pg_temp.delete_cascade(
    'zz_wsp_atr_submitted',
    'zz_wsp_atr_submitted_id',
    (SELECT array_agg(zz_wsp_atr_submitted_id::text)
     FROM zz_wsp_atr_submitted
     WHERE created >= DATE '2026-12-01')
);

SELECT count(*) FROM zz_wsp_atr_submitted WHERE created >= DATE '2026-12-01';  -- expect 0
SELECT count(*) FROM zz_wsp_atr_submitted;                                     -- expect 1084 (1104 - 20)

-- ---------------------------------------------------------------------
-- 6. VERIFY (should return 0), then COMMIT or ROLLBACK
-- ---------------------------------------------------------------------
SELECT count(*) FROM zz_wsp_atr_submitted WHERE created >= DATE '2026-12-01';

-- COMMIT;
-- ROLLBACK;


-- ---------------------------------------------------------------------
-- RESTORE (only if needed) - parent first, then each child table
-- matched on its parent's id, e.g.:
-- ---------------------------------------------------------------------
-- INSERT INTO zz_wsp_atr_submitted
-- SELECT * FROM t_zz_wsp_atr_submitted_09122026
-- WHERE created >= DATE '2026-12-01';
