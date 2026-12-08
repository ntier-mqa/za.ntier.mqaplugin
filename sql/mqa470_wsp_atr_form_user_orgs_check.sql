-- Why is the WSP ATR Submissions form empty / Upload disabled for a user?
-- Replace the e-mail with the UAT user you log in as.
-- can_upload = Y      -> org appears in the Upload organisation picker
-- submission columns  -> what the list would show for that org
SELECT u.ad_user_id,
       u.name                                   AS user_name,
       v.zzsdforganisation_v_id,
       v.zz_sdl_no,
       v.orgname,
       v.zzsdfroletype,
       v.zz_docstatus                           AS sdf_org_status,
       v.isactive,
       EXISTS (SELECT 1 FROM adempiere.zzorganisationlinkage l
               JOIN adempiere.c_bpartner p ON p.c_bpartner_id = l.bpartner_parent_id AND p.isactive = 'Y'
               WHERE l.c_bpartner_id = v.c_bpartner_id AND l.isactive = 'Y'
                 AND COALESCE(l.zz_parent_uploads,'N') = 'Y') AS child_parent_uploads,
       CASE WHEN v.isactive = 'Y' AND v.zzsdfroletype = 'Primary'
                 AND v.zz_docstatus NOT IN ('DR','UnSdfOrg')
                 AND NOT EXISTS (SELECT 1 FROM adempiere.zzorganisationlinkage l
                                 JOIN adempiere.c_bpartner p ON p.c_bpartner_id = l.bpartner_parent_id AND p.isactive = 'Y'
                                 WHERE l.c_bpartner_id = v.c_bpartner_id AND l.isactive = 'Y'
                                   AND COALESCE(l.zz_parent_uploads,'N') = 'Y')
            THEN 'Y' ELSE 'N' END               AS can_upload,
       (SELECT string_agg(s.zz_wsp_atr_submitted_id || ':' || COALESCE(s.zz_docstatus,'?'), ', ')
          FROM adempiere.zz_wsp_atr_submitted s
         WHERE s.zzsdforganisation_id = v.zzsdforganisation_v_id) AS submissions
FROM adempiere.ad_user u
JOIN adempiere.zzsdforganisation_v v ON v.ad_user_id = u.ad_user_id
WHERE u.email ILIKE 'maugustine@ntier.co.za'
ORDER BY v.orgname;
L410833885