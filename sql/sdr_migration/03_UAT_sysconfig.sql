-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 3 (run on UAT)   |   System Configurator (AD_SysConfig)
--
-- Read-only. Produces PASTE LINES for 03_PROD_sysconfig_compare.sql: every active and inactive
-- AD_SysConfig row of System (0) and the tenant (1000000).
--
-- Keys whose value is a record ID (name ends in _USER_ID or _ROLE_ID, e.g. FROM_EMAIL_USER_ID,
-- SNR_MGR_SDR_ROLE_ID) also carry the UUID + name of that user/role, so Prod can translate the ID.
--
-- Line breaks in Description are replaced by spaces so each paste line stays on one row.
-- NOTE: the output contains every config value, possibly including passwords/API keys.
-- Don't save it anywhere shared.
-- =====================================================================================

SELECT CASE WHEN row_number() OVER (ORDER BY s.name, s.ad_client_id, s.ad_org_id) = 1 THEN '  ' ELSE ', ' END
       || format('(%L, %L, %L, %L, %s, %s, %L, %L, %L, %L)',
                 s.name, s.value, regexp_replace(s.description, '\s*[\r\n]+\s*', ' ', 'g'), s.configurationlevel,
                 s.ad_client_id, s.ad_org_id, s.ad_sysconfig_uu, s.isactive,
                 coalesce(u.ad_user_uu, r.ad_role_uu),
                 coalesce(u.name, r.name)) AS paste_line
FROM ad_sysconfig s
LEFT JOIN ad_user u ON upper(s.name) LIKE '%\_USER\_ID' AND s.value ~ '^\s*[0-9]+\s*$'
                   AND u.ad_user_id = CASE WHEN s.value ~ '^\s*[0-9]+\s*$' THEN trim(s.value)::numeric END
LEFT JOIN ad_role r ON upper(s.name) LIKE '%\_ROLE\_ID' AND s.value ~ '^\s*[0-9]+\s*$'
                   AND r.ad_role_id = CASE WHEN s.value ~ '^\s*[0-9]+\s*$' THEN trim(s.value)::numeric END
WHERE s.ad_client_id IN (0, 1000000)
ORDER BY s.name, s.ad_client_id, s.ad_org_id;
