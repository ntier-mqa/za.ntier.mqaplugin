-- Point 7: every child the webform's CHILD ORGANISATION tab shows for RPM (BP 1053294),
-- and whether / why the Section 1 report drops it.
SELECT l.zzorganisationlinkage_id,
       bp.value                                   AS bp_value,
       bp.zz_sdl_no,
       bp.name,
       l.isactive                                 AS link_active,
       bp.isactive                                AS bp_active,
       l.zz_parent_uploads,
       (SELECT string_agg(so.zzsdforganisation_id || ':' || COALESCE(so.zz_docstatus,'<null>') || ':' || so.isactive, ', ')
          FROM adempiere.zzsdforganisation so
         WHERE so.c_bpartner_id = l.c_bpartner_id) AS child_sdf_orgs,
       CASE
         WHEN l.isactive <> 'Y' THEN 'DROPPED: linkage inactive'
         WHEN bp.isactive <> 'Y' THEN 'DROPPED: child BP inactive'
         WHEN NOT EXISTS (SELECT 1 FROM adempiere.zzsdforganisation so
                           WHERE so.c_bpartner_id = l.c_bpartner_id AND so.isactive = 'Y'
                             AND so.zz_docstatus IS DISTINCT FROM 'UnSdfOrg')
              AND EXISTS (SELECT 1 FROM adempiere.zzsdforganisation d
                           WHERE d.c_bpartner_id = l.c_bpartner_id AND d.zz_docstatus = 'UnSdfOrg')
           THEN 'DROPPED: only delinked (UnSdfOrg) SDF orgs'
         WHEN NOT EXISTS (SELECT 1 FROM adempiere.zzsdforganisation so
                           WHERE so.c_bpartner_id = l.c_bpartner_id)
           THEN 'SHOWN only with MQA-454 jrxml (no SDF org record)'
         ELSE 'SHOWN'
       END AS report_outcome
FROM adempiere.zzorganisationlinkage l
LEFT JOIN adempiere.c_bpartner bp ON bp.c_bpartner_id = l.c_bpartner_id
WHERE l.bpartner_parent_id = 1053294
ORDER BY report_outcome, bp.value;
