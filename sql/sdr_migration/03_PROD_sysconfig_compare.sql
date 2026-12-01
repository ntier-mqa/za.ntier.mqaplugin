-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 3, Prod side   |   System Configurator
--
-- Paste result of 03_UAT_sysconfig.sql where it says PASTE HERE. Read-only: it only SHOWS
-- fix statements in the fix_sql column. Nothing is changed until you copy and run them yourself.
--
-- Compared on Name + Tenant + Organisation.
--   S1  Rows that differ (status <> SAME), with a suggested fix_sql per row
--   S2  Rows that exist only in Prod (for information)
--
-- status:
--   MISSING IN PROD     fix_sql = INSERT with the UAT UUID
--   VALUE DIFFERS       fix_sql = UPDATE to the UAT value
--   UUID DIFFERS        same value, different UUID. Only matters when the code looks the row up by
--                       UUID (the WSP-ATR extension default CC, 84fc2f79-...). fix_sql sets the UAT UUID.
--   VALUE+UUID DIFFER   both of the above
--   SAME                not shown
--
-- check_first = 'YES' marks values that are usually environment-specific: URLs, hosts, paths,
-- email addresses / CC lists, IDs, credentials. Do NOT run fix_sql for those blindly - decide the
-- Prod value. For *_USER_ID / *_ROLE_ID keys the UAT ID is translated to the Prod record with the
-- same UUID (column prod_value_suggested); if that's empty, the user/role doesn't exist in Prod.
--
-- The INSERTs use nextval('ad_sysconfig_sq'), the native sequence, same as the other scripts in sql/.
-- Run the fix statements you keep inside BEGIN; ... COMMIT; and clear the cache afterwards
-- (Cache Reset, or restart) so the server picks up the new values.
-- =====================================================================================

DROP TABLE IF EXISTS sdr_sc;
CREATE TEMP TABLE sdr_sc AS
SELECT * FROM (VALUES
-- ===== PASTE HERE (result of 03_UAT_sysconfig.sql) =====

-- =======================================================
) AS v(name, value, description, configurationlevel, ad_client_id, ad_org_id, uu, isactive, ref_uu, ref_name);

DROP TABLE IF EXISTS sdr_sc_cmp;
CREATE TEMP TABLE sdr_sc_cmp AS
SELECT v.*,
       p.ad_sysconfig_id AS prod_id,
       p.value           AS prod_value,
       p.ad_sysconfig_uu AS prod_uu,
       coalesce(pu.ad_user_id, pr.ad_role_id)::text AS mapped_id,
       CASE
         WHEN p.ad_sysconfig_id IS NULL THEN 'MISSING IN PROD'
         WHEN p.value IS DISTINCT FROM v.value AND p.ad_sysconfig_uu IS DISTINCT FROM v.uu THEN 'VALUE+UUID DIFFER'
         WHEN p.value IS DISTINCT FROM v.value THEN 'VALUE DIFFERS'
         WHEN p.ad_sysconfig_uu IS DISTINCT FROM v.uu THEN 'UUID DIFFERS'
         ELSE 'SAME'
       END AS status,
       CASE WHEN v.name ~* '(URL|HOST|SERVER|PATH|DIR|FOLDER|MAIL|SMTP|_CC|_TO$|_ID$|PASSWORD|PWD|TOKEN|SECRET|KEY|DOMAIN|PORT)'
              OR coalesce(v.value, '') ~* '(https?://|@|/opt/|/home/|[a-z]:\\)'
            THEN 'YES' ELSE '' END AS check_first
FROM sdr_sc v
LEFT JOIN ad_sysconfig p ON p.name = v.name
                        AND p.ad_client_id = v.ad_client_id::numeric
                        AND p.ad_org_id = v.ad_org_id::numeric
LEFT JOIN ad_user pu ON v.ref_uu IS NOT NULL AND pu.ad_user_uu = v.ref_uu
LEFT JOIN ad_role pr ON v.ref_uu IS NOT NULL AND pr.ad_role_uu = v.ref_uu;

-- S1 Differences with suggested fixes
SELECT c.status, c.check_first, c.name, c.ad_client_id, c.ad_org_id,
       c.value AS uat_value, c.prod_value,
       CASE WHEN c.ref_uu IS NOT NULL
            THEN coalesce(c.mapped_id, '(no Prod record with UUID ' || c.ref_uu || ' - ' || coalesce(c.ref_name, '') || ')')
       END AS prod_value_suggested,
       c.ref_name AS id_points_to,
       CASE c.status
         WHEN 'MISSING IN PROD' THEN
           format('INSERT INTO AD_SysConfig (AD_SysConfig_ID, AD_Client_ID, AD_Org_ID, IsActive, Created, CreatedBy, Updated, UpdatedBy,'
                  || ' Name, Value, Description, EntityType, ConfigurationLevel, AD_SysConfig_UU)'
                  || ' VALUES (nextval(''ad_sysconfig_sq''), %s, %s, %L, now(), 100, now(), 100, %L, %L, %L, ''U'', %L, %L);',
                  c.ad_client_id, c.ad_org_id, c.isactive, c.name,
                  CASE WHEN c.ref_uu IS NOT NULL THEN coalesce(c.mapped_id, c.value) ELSE c.value END,
                  c.description, c.configurationlevel, c.uu)
         WHEN 'VALUE DIFFERS' THEN
           format('UPDATE AD_SysConfig SET Value = %L, Updated = now(), UpdatedBy = 100 WHERE AD_SysConfig_ID = %s;',
                  CASE WHEN c.ref_uu IS NOT NULL THEN coalesce(c.mapped_id, c.value) ELSE c.value END, c.prod_id)
         WHEN 'UUID DIFFERS' THEN
           format('UPDATE AD_SysConfig SET AD_SysConfig_UU = %L WHERE AD_SysConfig_ID = %s;', c.uu, c.prod_id)
         WHEN 'VALUE+UUID DIFFER' THEN
           format('UPDATE AD_SysConfig SET Value = %L, AD_SysConfig_UU = %L, Updated = now(), UpdatedBy = 100 WHERE AD_SysConfig_ID = %s;',
                  CASE WHEN c.ref_uu IS NOT NULL THEN coalesce(c.mapped_id, c.value) ELSE c.value END, c.uu, c.prod_id)
       END AS fix_sql,
       c.uu AS uat_uu, c.prod_uu
FROM sdr_sc_cmp c
WHERE c.status <> 'SAME'
ORDER BY CASE WHEN c.uu = '84fc2f79-d8a6-4a7e-a167-8c1190d05bf3' THEN 0 ELSE 1 END,
         c.status, c.check_first DESC, c.name;

-- S2 Only in Prod
SELECT p.name, p.value, p.ad_client_id, p.ad_org_id, p.isactive
FROM ad_sysconfig p
WHERE p.ad_client_id IN (0, 1000000)
  AND NOT EXISTS (SELECT 1 FROM sdr_sc v
                  WHERE v.name = p.name AND v.ad_client_id::numeric = p.ad_client_id AND v.ad_org_id::numeric = p.ad_org_id)
ORDER BY p.name;
