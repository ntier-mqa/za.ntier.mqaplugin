-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 8, Prod side   |   PostgreSQL   |   *** WRITES (DDL) ***
--
-- Creates the database view behind AD_Table ZZ_WSP_ATR_INFOWINDOW_V (UUID 994f6691-...).
-- The AD_Table has no view components, so 2Pack will NOT create this view: run this script
-- on Prod BEFORE the dictionary pack-in. Taken from UAT with pg_get_viewdef on 2026-11-30.
--
-- Check first: 07 PROD Q5 must run without error (it runs this same SELECT with LIMIT 0, so it
-- proves every table/column/view the view uses exists in Prod).
-- =====================================================================================

CREATE OR REPLACE VIEW zz_wsp_atr_infowindow_v AS
 SELECT a.zz_wsp_atr_submitted_id,
    a.documentno,
    bp.referenceno,
    bp.value AS zz_sdl_no,
    parent_bp.value AS zz_parent_sdl_no,
    bp.name,
    bp.name2,
        CASE
            WHEN bp.zz_number_of_employees >= 0::numeric AND bp.zz_number_of_employees <= 49::numeric THEN 'Small'::text
            WHEN bp.zz_number_of_employees >= 50::numeric AND bp.zz_number_of_employees <= 149::numeric THEN 'Medium'::text
            WHEN bp.zz_number_of_employees >= 150::numeric THEN 'Large'::text
            ELSE 'Unknown'::text
        END AS numberemployees,
    -- SDF names live on AD_User since webform b7607d2; fall back to ZZSdf for old records
    concat_ws(' '::text,
        COALESCE(NULLIF(TRIM(usr.zzfirstname), ''), sdf.zzfirstname),
        COALESCE(NULLIF(TRIM(usr.zzsurname), ''), sdf.zzsurname)) AS name_surname,
    usr.phone,
    usr.email,
    bpl.c_region_id,
    bp.zz_number_of_employees,
    bp.zzterminatedemployees,
    a.submitteddate,
    a.zz_docstatus,
        CASE
            WHEN lp.c_bpartner_id IS NOT NULL AND cy.c_year_id IS NOT NULL THEN 'Y'::text
            ELSE 'N'::text
        END AS zz_levypaying,
    a.zz_approvedby_id,
    a.zz_approveddate,
    COALESCE(emp.emp_count, 0::bigint) AS zz_beneficiaries,
    COALESCE(net_train.non_emp_total, 0::numeric) AS zz_unemployed,
    COALESCE(term.term_count, 0::bigint) AS zz_terminated,
    COALESCE(emp_bio.employed_count, 0::bigint) AS zz_workers,
    bp.zzsubsector,
    a.ad_client_id,
    a.ad_org_id,
    a.isactive,
    a.zz_finyear_id,
    bp.c_bpartner_id,
    sdfo.zzsdforganisation_id,
    sdf.zzsdf_id,
    usr.ad_user_id,
    lp.zz_levy_paying_id,
    cy.c_year_id,
    a.zz_wsp_atr_submitted_id AS zz_wsp_atr_infowindow_v_id,
    a.zz_wsp_atr_submitted_uu AS zz_wsp_atr_infowindow_v_uu,
    doc_upload.last_uploaded AS zz_doc_last_uploaded
   FROM zz_wsp_atr_submitted a
     JOIN zzsdforganisation sdfo ON sdfo.zzsdforganisation_id = a.zzsdforganisation_id
     JOIN zzsdf sdf ON sdf.zzsdf_id = sdfo.zzsdf_id
     JOIN ad_user usr ON usr.ad_user_id = sdf.ad_user_id
     JOIN c_bpartner bp ON bp.c_bpartner_id = sdfo.c_bpartner_id
     LEFT JOIN c_year sub_year ON sub_year.c_year_id = a.zz_finyear_id
     LEFT JOIN (zz_levy_paying lp
     JOIN c_year cy ON cy.c_year_id = lp.c_year_id) ON lp.c_bpartner_id = bp.c_bpartner_id AND cy.fiscalyear::text = ((sub_year.fiscalyear::integer - 1)::text) AND cy.ad_client_id = a.ad_client_id
     LEFT JOIN zz_bpl_priority_v bpl ON bpl.c_bpartner_id = bp.c_bpartner_id
     LEFT JOIN zzorganisationlinkage ol ON ol.c_bpartner_id = bp.c_bpartner_id AND ol.isactive = 'Y'::bpchar
     LEFT JOIN c_bpartner parent_bp ON parent_bp.c_bpartner_id = ol.bpartner_parent_id
     LEFT JOIN ( SELECT zz_wsp_atr_atr_detail.zz_wsp_atr_submitted_id,
            count(DISTINCT zz_wsp_atr_atr_detail.zz_wsp_employees_id) AS emp_count
           FROM zz_wsp_atr_atr_detail
          GROUP BY zz_wsp_atr_atr_detail.zz_wsp_atr_submitted_id) emp ON emp.zz_wsp_atr_submitted_id = a.zz_wsp_atr_submitted_id
     LEFT JOIN ( SELECT net.zz_wsp_atr_submitted_id,
            COALESCE(sum(net.zz_male), 0::numeric) + COALESCE(sum(net.zz_female), 0::numeric) AS non_emp_total
           FROM zz_wsp_atr_non_employees_training net
             JOIN zz_wsp_non_employee_status_ref nesr ON nesr.zz_wsp_non_employee_status_ref_id = net.zz_non_emp_status_done_id
          WHERE nesr.isactive = 'Y'::bpchar AND net.isactive = 'Y'::bpchar AND nesr.zz_wsp_non_employee_status_ref_uu::text = '708f82fe-f780-456f-b678-ab567016db72'::text
          GROUP BY net.zz_wsp_atr_submitted_id) net_train ON net_train.zz_wsp_atr_submitted_id = a.zz_wsp_atr_submitted_id
     LEFT JOIN ( SELECT bio.zz_wsp_atr_submitted_id,
            count(*) AS term_count
           FROM zz_wsp_atr_biodata_detail bio
             JOIN zz_appointment_ref appr ON appr.zz_appointment_ref_id = bio.employment_status_id
          WHERE bio.isactive = 'Y'::bpchar AND appr.isactive = 'Y'::bpchar AND upper(appr.name::text) ~~ '%TERMINATED%'::text
          GROUP BY bio.zz_wsp_atr_submitted_id) term ON term.zz_wsp_atr_submitted_id = a.zz_wsp_atr_submitted_id
     LEFT JOIN ( SELECT bio.zz_wsp_atr_submitted_id,
            count(*) AS employed_count
           FROM zz_wsp_atr_biodata_detail bio
             JOIN zz_appointment_ref appr ON appr.zz_appointment_ref_id = bio.employment_status_id
          WHERE bio.isactive = 'Y'::bpchar AND appr.isactive = 'Y'::bpchar AND upper(appr.name::text) ~~ '%EMPLOYED%'::text
          GROUP BY bio.zz_wsp_atr_submitted_id) emp_bio ON emp_bio.zz_wsp_atr_submitted_id = a.zz_wsp_atr_submitted_id
     LEFT JOIN ( SELECT upl.zz_wsp_atr_submitted_id,
            max(GREATEST(upl.created, upl.updated)) AS last_uploaded
           FROM zz_wsp_atr_uploads upl
          WHERE upl.isactive = 'Y'::bpchar
          GROUP BY upl.zz_wsp_atr_submitted_id) doc_upload ON doc_upload.zz_wsp_atr_submitted_id = a.zz_wsp_atr_submitted_id;

-- verify
SELECT count(*) AS rows_in_view FROM zz_wsp_atr_infowindow_v;

SELECT pg_get_viewdef('zz_wsp_atr_infowindow_v'::regclass, true) LIKE '%usr.zzfirstname%' AS names_from_ad_user,
       count(*) FILTER (WHERE TRIM(name_surname) = '') AS blank_names
FROM zz_wsp_atr_infowindow_v;


SELECT v.documentno, v.zz_sdl_no, v.name AS organisation,
       v.ad_user_id, u.name AS user_name, v.email, v.phone
FROM zz_wsp_atr_infowindow_v v
JOIN ad_user u ON u.ad_user_id = v.ad_user_id
WHERE TRIM(v.name_surname) = '';

SELECT u.ad_user_id, u.value, u.name, u.created, cu.name AS created_by
FROM ad_user u
LEFT JOIN ad_user cu ON cu.ad_user_id = u.createdby
WHERE u.ad_user_id IN (1002068, 1002079, 1002080, 1002084);



