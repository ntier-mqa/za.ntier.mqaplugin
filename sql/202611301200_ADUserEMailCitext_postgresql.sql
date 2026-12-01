-- MQA customization: make e-mail login case-insensitive by converting AD_User.EMail (and
-- AD_User.LDAPUser) to the PostgreSQL citext type.
--
-- Works together with idempiere commit aa51ea6611 (ntier branch), which adds
-- stringtype=unspecified to the JDBC URL. With that setting the "?" in
--   COALESCE(LDAPUser,EMail)=?        (Login.java / MUser.java)
-- is sent untyped, so PostgreSQL types it from the column and uses citext's case-insensitive "=".
-- Without the JDBC setting the parameter arrives as varchar and the comparison is case-sensitive
-- again, so both pieces are needed.
--
-- Why LDAPUser too: COALESCE(varchar, citext) resolves to varchar (citext -> varchar is an
-- implicit cast, varchar -> citext is only an assignment cast). If only EMail became citext, the
-- COALESCE(LDAPUser,EMail) used at login would still compare as varchar, case-sensitively.
--
-- Dependent views: PostgreSQL refuses ALTER COLUMN ... TYPE while any view references the
-- column. The DO block below finds every view that uses AD_User.EMail / AD_User.LDAPUser (plus
-- views built on those views), saves their definitions and grants, drops them, changes the
-- column types and recreates the views in dependency order. Run as the database owner
-- (normally "adempiere") so the recreated views keep the same owner.
--
-- WARNING: iDempiere's "Synchronize Column" on AD_User.EMail or AD_User.LDAPUser will issue
-- ALTER ... TYPE VARCHAR(n) and silently undo this. Do not sync those two columns afterwards;
-- if it happens, re-run this script.
--
-- Field length: citext has no length limit. The application still enforces the AD_Column
-- FieldLength on input, so no CHECK constraint is added here.
--
-- The script is safe to re-run: columns already of type citext are skipped.

-- citext is a "trusted" extension from PostgreSQL 13 on, so the DB owner can create it.
-- On older servers a superuser has to run this line first.
CREATE EXTENSION IF NOT EXISTS citext;

DO $$
DECLARE
    v_rec   record;
    v_todo  text[];
BEGIN
    SELECT array_agg(a.attname::text)
      INTO v_todo
      FROM pg_attribute a
     WHERE a.attrelid = 'ad_user'::regclass
       AND a.attname IN ('email', 'ldapuser')
       AND NOT a.attisdropped
       AND a.atttypid <> 'citext'::regtype;

    IF v_todo IS NULL THEN
        RAISE NOTICE 'AD_User.EMail and AD_User.LDAPUser are already citext - nothing to do';
        RETURN;
    END IF;

    -- 1. Collect dependent views (direct users of the columns, then views on those views).
    CREATE TEMP TABLE tmp_citext_views ON COMMIT DROP AS
    WITH RECURSIVE deps(oid, lvl) AS (
        SELECT DISTINCT rw.ev_class, 1
          FROM pg_depend d
          JOIN pg_rewrite rw ON rw.oid = d.objid
          JOIN pg_attribute a ON a.attrelid = d.refobjid AND a.attnum = d.refobjsubid
         WHERE d.classid = 'pg_rewrite'::regclass
           AND d.refobjid = 'ad_user'::regclass
           AND a.attname = ANY (v_todo)
           AND rw.ev_class <> 'ad_user'::regclass
        UNION
        SELECT rw.ev_class, deps.lvl + 1
          FROM deps
          JOIN pg_depend d  ON d.refobjid = deps.oid AND d.classid = 'pg_rewrite'::regclass
          JOIN pg_rewrite rw ON rw.oid = d.objid
         WHERE rw.ev_class <> deps.oid
    )
    SELECT c.oid,
           format('%I.%I', n.nspname, c.relname) AS qname,
           c.relkind,
           max(deps.lvl)                         AS lvl,
           pg_get_viewdef(c.oid)                 AS def,
           obj_description(c.oid, 'pg_class')    AS cmt,
           c.relacl
      FROM deps
      JOIN pg_class c     ON c.oid = deps.oid
      JOIN pg_namespace n ON n.oid = c.relnamespace
     WHERE c.relkind IN ('v', 'm')
     GROUP BY c.oid, n.nspname, c.relname, c.relkind;

    -- 2. Drop them, deepest first.
    FOR v_rec IN SELECT * FROM tmp_citext_views ORDER BY lvl DESC LOOP
        RAISE NOTICE 'Dropping dependent view %', v_rec.qname;
        EXECUTE format('DROP %s IF EXISTS %s',
                       CASE v_rec.relkind WHEN 'm' THEN 'MATERIALIZED VIEW' ELSE 'VIEW' END,
                       v_rec.qname);
    END LOOP;

    -- 3. Change the column types.
    IF 'email' = ANY (v_todo) THEN
        RAISE NOTICE 'Converting AD_User.EMail to citext';
        ALTER TABLE AD_User ALTER COLUMN EMail TYPE citext USING EMail::citext;
    END IF;
    IF 'ldapuser' = ANY (v_todo) THEN
        RAISE NOTICE 'Converting AD_User.LDAPUser to citext';
        ALTER TABLE AD_User ALTER COLUMN LDAPUser TYPE citext USING LDAPUser::citext;
    END IF;

    -- 4. Recreate the views, shallowest first, with their comments and grants.
    FOR v_rec IN SELECT * FROM tmp_citext_views ORDER BY lvl ASC LOOP
        RAISE NOTICE 'Recreating view %', v_rec.qname;
        EXECUTE format('CREATE %s %s AS %s',
                       CASE v_rec.relkind WHEN 'm' THEN 'MATERIALIZED VIEW' ELSE 'VIEW' END,
                       v_rec.qname, v_rec.def);
        IF v_rec.cmt IS NOT NULL THEN
            EXECUTE format('COMMENT ON %s %s IS %L',
                           CASE v_rec.relkind WHEN 'm' THEN 'MATERIALIZED VIEW' ELSE 'VIEW' END,
                           v_rec.qname, v_rec.cmt);
        END IF;
    END LOOP;

    FOR v_rec IN
        SELECT t.qname, acl.privilege_type,
               CASE acl.grantee WHEN 0 THEN 'PUBLIC'
                    ELSE quote_ident(pg_get_userbyid(acl.grantee)) END AS grantee
          FROM tmp_citext_views t
          CROSS JOIN LATERAL aclexplode(t.relacl) acl
         WHERE t.relacl IS NOT NULL
           AND acl.grantee <> acl.grantor        -- skip the owner's own implicit rights
    LOOP
        EXECUTE format('GRANT %s ON %s TO %s', v_rec.privilege_type, v_rec.qname, v_rec.grantee);
    END LOOP;
END
$$;

-- Check: both should report citext, and the second query should find mixed-case matches.
 SELECT column_name, data_type, udt_name
   FROM information_schema.columns
  WHERE table_name = 'ad_user' AND column_name IN ('email', 'ldapuser');
 SELECT AD_User_ID, EMail FROM AD_User WHERE COALESCE(LDAPUser, EMail) = 'mAUgustine@ntier.co.za';

-- Before relying on this, look for addresses that only differ by case. After the change they
-- match the same login, and Login will refuse it as ambiguous / pick the wrong user:
-- SELECT lower(EMail), AD_Client_ID, count(*), string_agg(AD_User_ID::text, ',')
 --  FROM AD_User WHERE IsActive = 'Y' AND Password IS NOT NULL AND EMail IS NOT NULL
--  GROUP BY lower(EMail), AD_Client_ID HAVING count(*) > 1;

SELECT register_migration_script('202611301200_ADUserEMailCitext_postgresql.sql') FROM dual
;
