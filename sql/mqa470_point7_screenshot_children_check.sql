-- MQA-470 point 7: the CHILD ORGANISATION screenshot shows T999990019/021/025/026/117, which are
-- not linked to BP 1053294. Find which parent(s) they are linked to, and every BP carrying L690713724.
SELECT 'child link' AS kind, l.zzorganisationlinkage_id, c.value AS child_value, c.name AS child_name,
       p.c_bpartner_id AS parent_bp_id, p.value AS parent_value, p.zz_sdl_no AS parent_sdl,
       l.isactive AS link_active, l.zz_parent_uploads
FROM adempiere.zzorganisationlinkage l
JOIN adempiere.c_bpartner c ON c.c_bpartner_id = l.c_bpartner_id
LEFT JOIN adempiere.c_bpartner p ON p.c_bpartner_id = l.bpartner_parent_id
WHERE c.value IN ('T999990019','T999990021','T999990025','T999990026','T999990117')
UNION ALL
SELECT 'parent BP', NULL, NULL, NULL, bp.c_bpartner_id, bp.value, bp.zz_sdl_no, bp.isactive, NULL
FROM adempiere.c_bpartner bp
WHERE bp.zz_sdl_no = 'L690713724' OR bp.value = 'L690713724'
ORDER BY 1, 3;
