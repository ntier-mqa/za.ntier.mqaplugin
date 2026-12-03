-- zzsdforganisation_v: take SDF first/middle/surname from AD_User
--
-- Why: webform commit b7607d2 (hieplq, 2026-05-08, "move name column from sdf and
-- assessor to user") changed the SDF registration form to save names to
-- AD_User.ZZFirstName/ZZMiddleName/ZZSurname instead of ZZSdf. The view still read
-- ZZSdf, so SDFs who registered/edited after that show a blank name on the WSP-ATR
-- submission report (Section 1.2) and anything else using this view.
--
-- Names now come from AD_User, falling back to ZZSdf for older records where
-- AD_User was never filled. Column list/order is identical to the prod definition
-- (incl. zzsdfstatus), so CREATE OR REPLACE works without dropping dependants.

-- 1) Check column types first. CREATE OR REPLACE VIEW fails with
--    "cannot change data type of view column" if the new expression's type differs.
--    The casts below assume varchar(60); change them to match "view_type" here.
SELECT a.attname,
       format_type(a.atttypid, a.atttypmod) AS view_type
FROM pg_attribute a
WHERE a.attrelid = 'adempiere.zzsdforganisation_v'::regclass
  AND a.attname IN ('zzfirstname', 'zzmiddlename', 'zzsurname');

-- 2) Replace the view
CREATE OR REPLACE VIEW adempiere.zzsdforganisation_v AS
SELECT COALESCE(NULLIF(TRIM(usr.zzfirstname), ''),  sdf.zzfirstname)::varchar(60)  AS zzfirstname,
    COALESCE(NULLIF(TRIM(usr.zzmiddlename), ''), sdf.zzmiddlename)::varchar(60) AS zzmiddlename,
    COALESCE(NULLIF(TRIM(usr.zzsurname), ''),    sdf.zzsurname)::varchar(60)    AS zzsurname,
    usr.zz_id_passport_no,
    usr.phone,
    usr.phone2,
    usr.email,
    sdf.zz_li_highesteducation_id,
    sdf.zzhighesteducationdesc,
    sdf.zzaccreditedtrainingprovider,
    sdf.zzexperience,
    sdf.zzcurrentoccupation,
    sdf.zzyearsinoccupation,
    org.name AS orgname,
    org.c_bpartner_id,
    org.value AS zz_sdl_no,
    orglink.zzactingforemployer,
    orglink.zzsdffunction,
    orglink.zzappointmentprocedure,
    orglink.zzreplacingprimarysdf,
    orglink.zzsecondarysdf,
    orglink.ad_client_id,
    orglink.ad_org_id,
    orglink.created,
    orglink.createdby,
    orglink.isactive,
    orglink.updated,
    orglink.updatedby,
    orglink.zzsdforganisation_id,
    orglink.zzsdfstatus,
    orglink.zz_docstatus,
    orglink.zz_docaction,
    orglink.zz_date_approved,
    orglink.zzsdforganisation_id AS zzsdforganisation_v_id,
    orglink.zz_date_rejected,
    orglink.zzsdforganisation_uu AS zzsdforganisation_v_uu,
    orglink.zz_approved_id,
    orglink.zz_rejected_id,
    usr.ad_user_id,
    orglink.zzsdfroletype,
    orglink.documentno,
    org.zzmaintainstatus,
    orglink.zz_submission_date,
    (((org.value)::text || '-'::text) || (org.name)::text) AS sdl_no_name
FROM adempiere.zzsdforganisation orglink
JOIN adempiere.zzsdf sdf      ON orglink.zzsdf_id = sdf.zzsdf_id
JOIN adempiere.ad_user usr    ON sdf.ad_user_id = usr.ad_user_id
JOIN adempiere.c_bpartner org ON orglink.c_bpartner_id = org.c_bpartner_id;

-- 3) Verify: rows where ZZSdf is blank but the view now has a name
SELECT v.zzsdforganisation_id, v.zzfirstname, v.zzsurname, v.email
FROM adempiere.zzsdforganisation_v v
JOIN adempiere.zzsdforganisation so ON so.zzsdforganisation_id = v.zzsdforganisation_id
JOIN adempiere.zzsdf sdf ON sdf.zzsdf_id = so.zzsdf_id
WHERE COALESCE(TRIM(sdf.zzfirstname), '') = ''
LIMIT 50;
