-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 2, Prod side   |   Mail templates
--
-- Paste result M2 of 02_UAT_mailtext.sql where it says PASTE HERE. Read-only.
-- status:
--   SAME                          same UUID, same subject and body
--   TEXT DIFFERS                  same UUID, different subject/body (the pack-in will overwrite Prod's text)
--   MISSING                       not in Prod
--   CLASH: same name, other UUID  Prod has a template with this name but another UUID. The code looks
--                                 templates up by UUID, so the pack-in will add a second one. Decide
--                                 whether to deactivate the old Prod one afterwards.
-- The second result lists templates that exist only in Prod (left alone by the copy).
-- =====================================================================================

DROP TABLE IF EXISTS sdr_mail;
CREATE TEMP TABLE sdr_mail AS
SELECT * FROM (VALUES
-- ===== PASTE HERE (result M2 from UAT) =====

-- ===========================================
) AS v(uu, name, mailheader, text_hash, ad_client_id);

SELECT CASE
         WHEN p.r_mailtext_id IS NOT NULL AND md5(coalesce(p.mailheader, '') || '|' || coalesce(p.mailtext, '') || '|' ||
                                                  coalesce(p.mailtext2, '') || '|' || coalesce(p.mailtext3, '')) = v.text_hash
              THEN 'SAME'
         WHEN p.r_mailtext_id IS NOT NULL THEN 'TEXT DIFFERS'
         WHEN n.r_mailtext_uu IS NOT NULL THEN 'CLASH: same name, other UUID'
         ELSE 'MISSING'
       END AS status,
       v.name, v.mailheader, v.uu AS uat_uu, n.r_mailtext_uu AS prod_uu_same_name
FROM sdr_mail v
LEFT JOIN r_mailtext p ON p.r_mailtext_uu = v.uu
LEFT JOIN LATERAL (SELECT string_agg(x.r_mailtext_uu, ', ') AS r_mailtext_uu
                   FROM r_mailtext x WHERE x.name = v.name AND x.r_mailtext_uu <> v.uu) n ON true
ORDER BY 1, v.name;

-- Templates only in Prod
SELECT p.name, p.mailheader, p.r_mailtext_uu, p.isactive
FROM r_mailtext p
WHERE p.ad_client_id IN (0, 1000000)
  AND NOT EXISTS (SELECT 1 FROM sdr_mail v WHERE v.uu = p.r_mailtext_uu)
ORDER BY p.name;
