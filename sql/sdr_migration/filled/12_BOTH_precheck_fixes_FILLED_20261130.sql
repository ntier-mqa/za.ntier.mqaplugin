-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 12   |   read-only   |   fixes for the 11 PROD findings
--
-- 11 PROD (2026-11-30) found:
--   a) 3 AD_Element rows Prod doesn't have, used by the new columns ZZ_WSP_ATR_Veri_Checklist.ZZ_WSPTotal,
--      .ZZ_ATRTotal and ZZ_WSP_ATR_Submitted.ZZ_UndoSubmission. The column Data detail didn't pack
--      them, so the pack-in couldn't resolve AD_Element_ID. Fix: add an AD_Element Data detail
--      (seq 15, before the columns) to SDR_Dictionary_20261130 and export it again.
--   b) 4 ZZ_WF_Line_Role rows: Prod already has SDR Admin on those workflow lines under another
--      UUID. Packing them would add a second SDR Admin row per line. Fix: rebuild SDR_RefData_20261130
--      with only the 4 line roles that are really new.
--
-- Run section A on UAT, section B on Prod.
-- =====================================================================================

-- ===== A. UAT =====

-- A1 the 3 elements (expect 3 rows, entity type not D)
SELECT columnname, name, entitytype, ad_element_uu
FROM ad_element
WHERE ad_element_uu IN ('5d4073e1-566c-49a8-a52c-ab3a9f036511', '419b587c-2138-4070-bb32-44ad642e9283',
                        '00a9331d-be2f-4a40-bc45-d480ca4bf961')
ORDER BY 1;

-- A2 new pack-out detail lines
SELECT * FROM (VALUES
  (15, 'AD_Element', 'Add to SDR_Dictionary_20261130, before seq 20',
   'SELECT * FROM AD_Element WHERE AD_Element_UU IN (''5d4073e1-566c-49a8-a52c-ab3a9f036511'', ''419b587c-2138-4070-bb32-44ad642e9283'', ''00a9331d-be2f-4a40-bc45-d480ca4bf961'')'),
  (30, 'ZZ_WF_Line_Role', 'REPLACE line 3 of SDR_RefData_20261130 (MQA client)',
   'SELECT * FROM ZZ_WF_Line_Role WHERE ZZ_WF_Line_Role_UU IN (''744c1c5b-cf4c-4082-b96d-211b3faa339b'', ''114ac958-8d53-4bf8-bd51-be3e6cbd0c69'', ''867f34d6-aefb-4b8d-a621-2b0f5246c6a1'', ''7a65b252-33d9-4cfc-8bdf-51c2688ef129'')')
) AS v(seq, packout_table, where_to_put_it, sql_statement);

-- A3 UAT values of the 4 clashing line roles (to compare with B2)
SELECT h.name AS wf_header, l.name AS wf_line, r.name AS role, lr.isactive, lr.zz_is_responsible, lr.zz_notify,
       lr.zz_nextstatus, lr.zz_wf_line_role_uu
FROM zz_wf_line_role lr
JOIN zz_wf_lines l ON l.zz_wf_lines_id = lr.zz_wf_lines_id
JOIN zz_wf_header h ON h.zz_wf_header_id = l.zz_wf_header_id
JOIN ad_role r ON r.ad_role_id = lr.ad_role_id
WHERE lr.zz_wf_line_role_uu IN ('5fddb60c-f496-4d0c-bbdb-556c80918614', '8565b0dd-afe9-4561-aa7e-206e27e41455',
                                'd94ba64d-a21a-4610-9a46-bb16644694fb', '1554675c-a408-4a85-ac75-9eb29e8dd606')
ORDER BY 1, 2;

-- ===== B. Prod =====

-- B1 no element with these column names under another UUID (expect 0 rows)
SELECT columnname, ad_element_uu FROM ad_element
WHERE upper(columnname) IN ('ZZ_WSPTOTAL', 'ZZ_ATRTOTAL', 'ZZ_UNDOSUBMISSION');

-- B2 Prod's own SDR Admin rows on those 4 lines (compare with A3)
SELECT h.name AS wf_header, l.name AS wf_line, r.name AS role, lr.isactive, lr.zz_is_responsible, lr.zz_notify,
       lr.zz_nextstatus, lr.zz_wf_line_role_uu
FROM zz_wf_line_role lr
JOIN zz_wf_lines l ON l.zz_wf_lines_id = lr.zz_wf_lines_id
JOIN zz_wf_header h ON h.zz_wf_header_id = l.zz_wf_header_id
JOIN ad_role r ON r.ad_role_id = lr.ad_role_id
WHERE lr.zz_wf_line_role_uu IN ('fe6f34ba-8c0b-4338-b113-7d35adb528f6', '14db5ab2-9ed8-497c-8b05-b62da3de8ec9',
                                '5993eb99-7620-4a1f-b9e8-0dbb0405376e', 'e811156c-6d15-439d-9475-ffd94929d5f4')
ORDER BY 1, 2;
