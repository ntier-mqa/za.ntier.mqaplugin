-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 9, run on BOTH UAT and Prod   |   read-only
--
-- 07 PROD found 28 objects that exist on both sides but DIFFER, and showed that the view
-- zz_wsp_atr_infowindow_v already exists in the Prod database. This shows the actual values
-- plus who/when last changed them, so we can decide per row whether UAT or Prod is right.
--
-- Run on UAT, export all result tabs; run on Prod, export all result tabs.
--
--   D1  AD_Column (6)        D2  AD_Field (8)        D3  AD_Ref_List (2)
--   D4  AD_Process_Para (12) V1  view definition fingerprint (compare UAT vs Prod)
-- =====================================================================================

-- D1 columns
SELECT t.tablename || '.' || c.columnname AS object, c.name, c.isupdateable,
       c.updated, u.name AS updated_by, c.ad_column_uu AS uu
FROM ad_column c
JOIN ad_table t ON t.ad_table_id = c.ad_table_id
LEFT JOIN ad_user u ON u.ad_user_id = c.updatedby
WHERE c.ad_column_uu IN ('d98b883d-f265-4646-90c6-fca8b8227f67', '050cb953-afd1-467d-93cc-68fb41e19f56',
  '3bd74937-b934-40b4-a84a-b075d6d058c4', '0d4940d3-f2b4-4cae-bf05-221f092661f9',
  'ad8280c1-16cb-4376-9954-e661f34f0bcd', 'f2e6a9d0-60de-4645-83cf-3062007c6cea')
ORDER BY 1;

-- D2 fields
SELECT w.name || ' > ' || tb.name || ' > ' || f.name AS object, f.name, f.isdisplayed, f.isdisplayedgrid,
       f.xposition, f.seqno, f.updated, u.name AS updated_by, f.ad_field_uu AS uu
FROM ad_field f
JOIN ad_tab tb ON tb.ad_tab_id = f.ad_tab_id
JOIN ad_window w ON w.ad_window_id = tb.ad_window_id
LEFT JOIN ad_user u ON u.ad_user_id = f.updatedby
WHERE f.ad_field_uu IN ('32dbe65d-5f5e-453d-a3e2-bc513ca45b30', 'ec8584fc-488c-419e-8ef0-0621d67a22ba',
  '7f61f647-14a4-4814-80cd-1baa733a510d', '506fa0da-3b84-41c9-a5ca-9b467ebc662e',
  '198a82f9-2cfc-4368-85a0-e223e68ddf38', '6d167cd8-095a-4203-a72c-39e66e19d5c2',
  '9083e2de-4a0f-4cab-860d-2c858b086748', 'd5d80850-ad43-4ecf-90c1-62a4e7837d67')
ORDER BY 1;

-- D3 list values
SELECT r.name || ' = ' || l.value AS object, l.name, l.updated, u.name AS updated_by, l.ad_ref_list_uu AS uu
FROM ad_ref_list l
JOIN ad_reference r ON r.ad_reference_id = l.ad_reference_id
LEFT JOIN ad_user u ON u.ad_user_id = l.updatedby
WHERE l.ad_ref_list_uu IN ('8678915f-603c-46bf-a75a-5fab12de3d46', '40512dfd-90d6-43ff-b839-0ac0caa11d93')
ORDER BY 1;

-- D4 process parameters
SELECT p.value || '.' || pp.columnname AS object, pp.defaultvalue, pp.displaylogic,
       pp.updated, u.name AS updated_by, pp.ad_process_para_uu AS uu
FROM ad_process_para pp
JOIN ad_process p ON p.ad_process_id = pp.ad_process_id
LEFT JOIN ad_user u ON u.ad_user_id = pp.updatedby
WHERE pp.ad_process_para_uu IN ('29775ab1-2681-47f0-8d6a-73b98f828ff3', '673b4059-ec3a-412a-b33c-a489025a5d60',
  'de16f85a-f4bf-4726-a101-8593b26938ca', 'd4cc1da7-16d5-434d-99d5-cbec5c16b7d8',
  'a388cabc-e3e9-4260-bee0-0dccb05c8a4e', '8bc10395-eead-4edd-9870-40efe3945e28',
  'c701c7dd-139d-4b64-a9a0-f10701ea192e', '9bdad29a-e777-40fb-9d88-73b687a72b58',
  'e4dec9d3-4f01-4a6e-abf5-68cea8779902', '268a6ca2-1f02-4dfa-b04c-d6eea15ebc93',
  '54713da7-67a5-421a-ac3a-8c60b9ca2bf1', '609de623-afff-4e33-8b7e-30e549eaab10')
ORDER BY 1;

-- V1 view definition: same md5 on both sides = same view, and step 08 is not needed
SELECT md5(pg_get_viewdef('zz_wsp_atr_infowindow_v'::regclass, true)) AS view_md5,
       pg_get_viewdef('zz_wsp_atr_infowindow_v'::regclass, true) AS view_sql;
