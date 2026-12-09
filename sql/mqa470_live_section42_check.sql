-- MQA-470 live: Section 4.2 missing Operator Licence and Short Course for RPM (L690713724).
-- Run in prod AFTER regenerating the report.

-- 1) Raw ATR rows in the submission, per programme type: how many have no Learning Programme detail.
--    Before the 4.2 fix (aea284c), rows with no detail were dropped from 4.2 entirely.
SELECT s.zz_wsp_atr_submitted_id,
       qt.name                                                    AS programme_type,
       COUNT(*)                                                   AS atr_rows,
       COUNT(*) FILTER (WHERE d.learning_programme_detail_id IS NULL) AS rows_without_detail,
       COUNT(DISTINCT d.zz_wsp_employees_id)                      AS employees
FROM adempiere.zz_wsp_atr_submitted s
JOIN adempiere.zzsdforganisation so ON so.zzsdforganisation_id = s.zzsdforganisation_id
JOIN adempiere.c_bpartner bp        ON bp.c_bpartner_id = so.c_bpartner_id
JOIN adempiere.zz_wsp_atr_atr_detail d ON d.zz_wsp_atr_submitted_id = s.zz_wsp_atr_submitted_id
                                      AND d.isactive = 'Y'
LEFT JOIN adempiere.zz_learning_programme_ref qt ON qt.zz_learning_programme_ref_id = d.qualification_type_id
WHERE (bp.zz_sdl_no = 'L690713724' OR bp.value = 'L690713724')
  AND s.isactive = 'Y'
  AND (qt.name ILIKE '%short%' OR qt.name ILIKE '%operator%')
GROUP BY s.zz_wsp_atr_submitted_id, qt.name
ORDER BY 1, 2;

-- 2) What the last generated report actually holds for 4.2. report_updated shows whether it was
--    regenerated after the deploy; detail = NULL rows only appear once the fixed builder runs.
SELECT r.zz_wsp_atr_report_id,
       r.updated                       AS report_updated,
       qt.name                         AS programme_type,
       COALESCE(qd.name, '<no detail>') AS detail,
       x.zz_total_male_cnt + x.zz_total_female_cnt AS total
FROM adempiere.zz_wsp_atr_report r
JOIN adempiere.zz_wsp_atr_submitted s ON s.zz_wsp_atr_submitted_id = r.zz_wsp_atr_submitted_id
JOIN adempiere.zzsdforganisation so  ON so.zzsdforganisation_id = s.zzsdforganisation_id
JOIN adempiere.c_bpartner bp         ON bp.c_bpartner_id = so.c_bpartner_id
JOIN adempiere.zz_wsp_atr_summ_of_emp_training_inter_rep x
     ON x.zz_wsp_atr_report_id = r.zz_wsp_atr_report_id AND x.zz_report_section = '4.2'
LEFT JOIN adempiere.zz_learning_programme_ref qt ON qt.zz_learning_programme_ref_id = x.qualification_type_id
LEFT JOIN adempiere.zz_qualification_type_details_ref qd
       ON qd.zz_qualification_type_details_ref_id = x.learning_programme_detail_id
WHERE (bp.zz_sdl_no = 'L690713724' OR bp.value = 'L690713724')
  AND (qt.name ILIKE '%short%' OR qt.name ILIKE '%operator%')
ORDER BY r.updated DESC, 3, 4;
