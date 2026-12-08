-- MQA-470: WSP-ATR submissions for Rustenburg Platinum Mines (SDL L690713724) and/or made by Natalie Venter.
-- Shows who created / submitted each one, so the one Natalie made stands out.
SELECT s.zz_wsp_atr_submitted_id,
       s.documentno,
       y.fiscalyear,
       s.zz_docstatus,
       s.zz_wsp_atr_status,
       bp.value                         AS bp_value,
       bp.zz_sdl_no,
       bp.name                          AS organisation,
       cu.name                          AS created_by,
       su.name                          AS submitted_by,
       s.created,
       COALESCE(s.zz_submitteddate, s.submitteddate) AS submitted_date,
       s.filename,
       s.isactive
FROM adempiere.zz_wsp_atr_submitted s
JOIN adempiere.zzsdforganisation so ON so.zzsdforganisation_id = s.zzsdforganisation_id
JOIN adempiere.c_bpartner bp        ON bp.c_bpartner_id = so.c_bpartner_id
LEFT JOIN adempiere.c_year y        ON y.c_year_id = s.zz_finyear_id
LEFT JOIN adempiere.ad_user cu      ON cu.ad_user_id = s.createdby
LEFT JOIN adempiere.ad_user su      ON su.ad_user_id = s.zz_submittedby_id
WHERE bp.zz_sdl_no = 'L690713724'
   OR cu.name ILIKE '%natalie%venter%'
   OR su.name ILIKE '%natalie%venter%'
ORDER BY s.created DESC;
