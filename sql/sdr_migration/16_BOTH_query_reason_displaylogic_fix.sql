-- 16_BOTH_query_reason_displaylogic_fix.sql
-- WSP-ATR Submission -> Verify = No does not show the query-reason checkboxes.
--
-- Cause: the reason parameters of process "WF Run Process For WSP Submission"
-- (bbb5e1e3-2d4f-4cad-b5b9-81cb1707a8b2) use @SQL= display logic containing
--   '@Approve@' = 'N' and '@Recommend@' = 'N' and '@Verify@' = 'N'
-- Env.parseContext(..., ignoreUnparsable=false) returns "" when ANY variable is
-- empty, so the field is hidden. In a Verify dialog, Approve and Recommend are
-- hidden params with no default -> empty -> reasons never show. (It only works
-- when an earlier Approve/Recommend dialog in the same window left a value in
-- the window context, which is why it can look fine on UAT.)
--
-- Fix: use the default-value syntax @Var:N@ so an empty variable counts as N.
-- Run on BOTH UAT and Prod (same UUIDs). Then Cache Reset + log out/in.

-- P0. Diagnostic: does the process exist, and do the 7 params contain @Approve@ ?
SELECT p.ad_process_id, p.value, pp.seqno, pp.columnname,
       position('@Approve@' in pp.displaylogic)   AS pos_approve,
       position('@Approve:N@' in pp.displaylogic) AS pos_approve_fixed,
       length(pp.displaylogic) AS len
FROM ad_process p
LEFT JOIN ad_process_para pp ON pp.ad_process_id = p.ad_process_id
WHERE p.value = 'ZZ_WF_RunProcess_WSP_Submission'
ORDER BY pp.seqno;
-- Expect 10 rows; the 7 reason params have pos_approve > 0 before the fix.

-- P1. Preview: the 7 reason params and their new display logic (expect 7 rows)
SELECT pp.seqno, pp.columnname, pp.ad_process_para_uu,
       pp.displaylogic AS old_displaylogic,
       replace(replace(replace(pp.displaylogic,
               '@Approve@',   '@Approve:N@'),
               '@Recommend@', '@Recommend:N@'),
               '@Verify@',    '@Verify:N@') AS new_displaylogic
FROM ad_process_para pp
JOIN ad_process p ON p.ad_process_id = pp.ad_process_id
WHERE p.value = 'ZZ_WF_RunProcess_WSP_Submission'
  AND pp.columnname IN ('ZZ_Missing_Sen_Fin_CFO_Sign','ZZ_Missing_Sen_Org_CEO_Sign',
        'ZZ_Missing_Emp_Rep_Sign','ZZ_Missing_Union_Rep_Sign','ZZ_Person_Sign_Many_Times',
        'ZZ_Sign_Pages_Not_Clear','ZZ_Missing_SDF_Signature')
ORDER BY pp.seqno;

-- U1. Apply (expect UPDATE 7)
BEGIN;

UPDATE ad_process_para pp
SET displaylogic = replace(replace(replace(pp.displaylogic,
                   '@Approve@',   '@Approve:N@'),
                   '@Recommend@', '@Recommend:N@'),
                   '@Verify@',    '@Verify:N@'),
    updated = now(),
    updatedby = 100
FROM ad_process p
WHERE p.ad_process_id = pp.ad_process_id
  AND p.value = 'ZZ_WF_RunProcess_WSP_Submission'
  AND pp.columnname IN ('ZZ_Missing_Sen_Fin_CFO_Sign','ZZ_Missing_Sen_Org_CEO_Sign',
        'ZZ_Missing_Emp_Rep_Sign','ZZ_Missing_Union_Rep_Sign','ZZ_Person_Sign_Many_Times',
        'ZZ_Sign_Pages_Not_Clear','ZZ_Missing_SDF_Signature')
  AND position('@Approve@' in pp.displaylogic) > 0;

COMMIT;

-- C1. Check: expect old_form = 0, new_form = 7
SELECT count(*) FILTER (WHERE position('@Approve@'   in pp.displaylogic) > 0) AS old_form,
       count(*) FILTER (WHERE position('@Approve:N@' in pp.displaylogic) > 0) AS new_form
FROM ad_process_para pp
JOIN ad_process p ON p.ad_process_id = pp.ad_process_id
WHERE p.value = 'ZZ_WF_RunProcess_WSP_Submission';
