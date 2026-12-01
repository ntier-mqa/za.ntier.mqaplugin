-- =============================================================================================
-- SDR migration UAT -> Prod | STEP 15 (run on BOTH UAT and Prod) | WSP-ATR submission issues
-- =============================================================================================
-- Two Prod test findings (2026-12-01), both worked on UAT:
--   A. WSP-ATR Submission > Verify: choosing "No" does not show the query reasons
--      (Missing CFO / CEO / Employee Rep / Union Rep signature, signed more than once, pages not
--      clear, missing SDF signature). Those are parameters of the WF Run Process with display
--      logic, so compare the parameters of every process behind a button on that window.
--   B. WSP-ATR Submissions form: the parent/child rules for the Upload / Submit buttons look
--      wrong for CHAMOTTE HOLDINGS (L010711986). The rules are driven only by data
--      (ZZOrganisationLinkage.ZZ_Parent_Uploads, both organisations' ZZ_DocStatus = 'AP'),
--      so compare that data.
-- Read-only. Run on UAT and on Prod and send both results.
-- =============================================================================================

-- A1 Processes behind buttons on the WSP-ATR submission table, and their parameters
SELECT p.name AS process, p.value AS process_value, p.ad_process_uu,
       pp.seqno, pp.columnname, pp.name AS param_name, pp.isactive, pp.ad_reference_id,
       pp.defaultvalue, pp.displaylogic, pp.readonlylogic, pp.ismandatory, pp.ad_process_para_uu
FROM ad_column c
JOIN ad_table t  ON t.ad_table_id = c.ad_table_id
JOIN ad_process p ON p.ad_process_id = c.ad_process_id
LEFT JOIN ad_process_para pp ON pp.ad_process_id = p.ad_process_id
WHERE lower(t.tablename) = 'zz_wsp_atr_submitted'
ORDER BY p.name, pp.seqno;

-- A2 Same, for any process whose name mentions WSP Submission (in case the button is set on the field/tab)
SELECT p.name AS process, p.ad_process_uu, p.isactive, pp.seqno, pp.columnname, pp.isactive AS para_active,
       pp.displaylogic, pp.ad_process_para_uu
FROM ad_process p
LEFT JOIN ad_process_para pp ON pp.ad_process_id = p.ad_process_id
WHERE p.name ILIKE '%WSP%Submission%'
ORDER BY p.name, pp.seqno;

-- B1 The organisation, and every linkage where it is the child or the parent
WITH org AS (
  SELECT so.zzsdforganisation_id, so.c_bpartner_id, bp.value AS sdl_no, bp.name
  FROM zzsdforganisation so JOIN c_bpartner bp ON bp.c_bpartner_id = so.c_bpartner_id
  WHERE bp.value = 'L010711986'                                  -- change SDL number here
)
SELECT 'org' AS what, o.sdl_no, o.name, so.zz_docstatus AS org_status, so.isactive AS org_active,
       NULL::text AS other_sdl, NULL::text AS other_status, NULL::text AS link_active, NULL::text AS zz_parent_uploads,
       NULL::text AS link_uu
FROM org o JOIN zzsdforganisation so ON so.zzsdforganisation_id = o.zzsdforganisation_id
UNION ALL
SELECT 'child of', o.sdl_no, o.name, cso.zz_docstatus, cso.isactive,
       pbp.value, pso.zz_docstatus, l.isactive, COALESCE(l.zz_parent_uploads, 'NULL'), l.zzorganisationlinkage_uu
FROM org o
JOIN zzorganisationlinkage l ON l.c_bpartner_id = o.c_bpartner_id AND l.bpartner_parent_id IS NOT NULL
JOIN zzsdforganisation cso ON cso.zzsdforganisation_id = o.zzsdforganisation_id
LEFT JOIN c_bpartner pbp ON pbp.c_bpartner_id = l.bpartner_parent_id
LEFT JOIN zzsdforganisation pso ON pso.c_bpartner_id = l.bpartner_parent_id
UNION ALL
SELECT 'parent of', o.sdl_no, o.name, pso.zz_docstatus, pso.isactive,
       cbp.value, cso.zz_docstatus, l.isactive, COALESCE(l.zz_parent_uploads, 'NULL'), l.zzorganisationlinkage_uu
FROM org o
JOIN zzorganisationlinkage l ON l.bpartner_parent_id = o.c_bpartner_id
JOIN zzsdforganisation pso ON pso.zzsdforganisation_id = o.zzsdforganisation_id
LEFT JOIN c_bpartner cbp ON cbp.c_bpartner_id = l.c_bpartner_id
LEFT JOIN zzsdforganisation cso ON cso.c_bpartner_id = l.c_bpartner_id
ORDER BY 1, 6;

-- B2 Its WSP-ATR submissions and their consolidation (sub-levy) rows
SELECT s.zz_wsp_atr_submitted_id, s.documentno, s.zz_docstatus, s.isactive, s.created::date,
       (SELECT count(*) FROM zz_wsp_atr_sub_levy_orgs slo WHERE slo.zz_wsp_atr_submitted_id = s.zz_wsp_atr_submitted_id) AS sub_levy_rows
FROM zz_wsp_atr_submitted s
JOIN zzsdforganisation so ON so.zzsdforganisation_id = s.zzsdforganisation_id
JOIN c_bpartner bp ON bp.c_bpartner_id = so.c_bpartner_id
WHERE bp.value = 'L010711986'                                    -- change SDL number here
ORDER BY s.created DESC;

-- A3 The query reasons only show when the workflow has a line for the current status whose
--    NextStatusOnReject = 'QR' (see the parameters' @SQL display logic). List the workflow lines
--    of the WSP-ATR submission table so UAT and Prod can be compared.
SELECT h.name AS workflow, h.isactive AS wf_active, h.zz_wf_header_uu,
       l.seqno, l.allowedfromstatus, l.setdocaction, l.nextstatusonapprove, l.nextstatusonreject, l.isactive AS line_active,
       l.zz_wf_lines_uu
FROM zz_wf_header h
JOIN ad_table t ON t.ad_table_id = h.ad_table_id
LEFT JOIN zz_wf_lines l ON l.zz_wf_header_id = h.zz_wf_header_id
WHERE lower(t.tablename) = 'zz_wsp_atr_submitted'
ORDER BY h.name, l.seqno, l.allowedfromstatus;

-- B3 The children's own SDF organisation records (B1 showed no status for them on Prod)
SELECT bp.value AS sdl_no, bp.name, so.zzsdforganisation_id, so.zz_docstatus, so.isactive
FROM c_bpartner bp
LEFT JOIN zzsdforganisation so ON so.c_bpartner_id = bp.c_bpartner_id
WHERE bp.value IN ('L010714139', 'L010717595')
ORDER BY 1;

-- A4 The reason parameters' display-logic SQL with the dialog's values filled in by hand
--    (status Submitted = 'SU', Verify/Recommend/Approve = 'N'). Expect one row with 1;
--    if it returns 1 on Prod, the data is right and the difference is in the screen/session.
SELECT 1 AS shows
FROM ZZ_WF_Header h
JOIN ZZ_WF_Lines l ON h.ZZ_WF_Header_ID = l.ZZ_WF_Header_ID
WHERE h.ad_table_id = (SELECT ad_table_id FROM ad_table WHERE lower(tablename) = 'zz_wsp_atr_submitted')
  AND l.allowedfromstatus = 'SU'
  AND 'N' = 'N' AND 'N' = 'N' AND 'N' = 'N'
  AND l.NextStatusOnReject = 'QR';

-- B4 Every organisation the WSP-ATR Submissions form treats as a PARENT (same test as
--    WspAtrUploadsADForm.isParentOrganisation), with its children. On UAT this shows which
--    parents the parent/child changes were tested with; on Prod, which parents will get them.
--    child_has_sdf_org = N rows are children the form ignores (no SDF organisation).
--    (ZZSdfOrganisation can hold one row per SDF, hence DISTINCT.)
SELECT DISTINCT pbp.value AS parent_sdl, pbp.name AS parent_name, pbp.zzorganisationtype AS parent_type,
       cbp.value AS child_sdl, cbp.name AS child_name,
       COALESCE(l.zz_parent_uploads, 'NULL') AS zz_parent_uploads,
       CASE WHEN cso.zzsdforganisation_id IS NULL THEN 'N' ELSE 'Y' END AS child_has_sdf_org,
       cso.zz_docstatus AS child_sdf_status,
       (SELECT s.zz_docstatus FROM zz_wsp_atr_submitted s WHERE s.zzsdforganisation_id = pso.zzsdforganisation_id
         ORDER BY s.created DESC LIMIT 1) AS parent_last_submission_status,
       CASE WHEN EXISTS (
              SELECT 1 FROM zzorganisationlinkage l2
              JOIN zzsdforganisation c2 ON c2.c_bpartner_id = l2.c_bpartner_id
              WHERE l2.bpartner_parent_id = pso.c_bpartner_id AND l2.isactive = 'Y'
                AND c2.isactive = 'Y' AND COALESCE(c2.zz_docstatus, '') = 'AP'
                AND COALESCE(l2.zz_parent_uploads, 'N') = 'N')
            THEN 'Y' ELSE 'N' END AS form_treats_as_parent
FROM zzorganisationlinkage l
JOIN zzsdforganisation pso ON pso.c_bpartner_id = l.bpartner_parent_id
                          AND pso.isactive = 'Y' AND COALESCE(pso.zz_docstatus, '') = 'AP'
JOIN c_bpartner pbp ON pbp.c_bpartner_id = l.bpartner_parent_id
JOIN c_bpartner cbp ON cbp.c_bpartner_id = l.c_bpartner_id
LEFT JOIN zzsdforganisation cso ON cso.c_bpartner_id = l.c_bpartner_id
WHERE l.isactive = 'Y'
ORDER BY form_treats_as_parent DESC, parent_sdl, child_sdl;
