-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 7, Prod side   |   PostgreSQL   |   read-only
--
-- Paste result U2 of the 07 UAT script where it says PASTE HERE, then run on Prod with
-- "Execute script" (Alt+X). Uses session TEMP tables only.
--
-- Result tabs:
--   Q1  summary per kind and status
--   Q2  detail (not OK), with the attributes that differ
--   Q3  physical check: do the 58 missing columns / the view exist in the Prod database?
--   Q4  text of the 5 messages that exist under another UUID (compare with UAT U5)
--
-- status:
--   OK         same UUID, same attributes
--   DIFFERS    same UUID, attributes differ (listed). A pack-in would overwrite Prod with UAT.
--   MISSING    not in Prod
--   PROD ONLY  in Prod under one of these parents but not on UAT. A pack-in leaves it alone.
-- =====================================================================================

DROP TABLE IF EXISTS sdr_fp_uat;
CREATE TEMP TABLE sdr_fp_uat AS
SELECT * FROM (VALUES
-- ===== PASTE HERE (result U2 from UAT) =====

-- ===========================================
) AS v(kind, tbl, parent_uu, label, uu, fp);

DROP TABLE IF EXISTS sdr_fp_prod;
CREATE TEMP TABLE sdr_fp_prod AS
SELECT 'Menu'::text AS kind, 'AD_Menu'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_menu_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.action)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.issummary)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.issotrx)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_window_uu FROM ad_window z WHERE z.ad_window_id = x.ad_window_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_process_uu FROM ad_process z WHERE z.ad_process_id = x.ad_process_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_form_uu FROM ad_form z WHERE z.ad_form_id = x.ad_form_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_infowindow_uu FROM ad_infowindow z WHERE z.ad_infowindow_id = x.ad_infowindow_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_menu x
WHERE x.ad_menu_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Menu')
UNION ALL
SELECT 'Window'::text AS kind, 'AD_Window'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_window_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.windowtype)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.issotrx)::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_window x
WHERE x.ad_window_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Window')
UNION ALL
SELECT 'Tab'::text AS kind, 'AD_Tab'::text AS tbl, (SELECT z.ad_window_uu FROM ad_window z WHERE z.ad_window_id = x.ad_window_id) AS parent_uu,
       regexp_replace((SELECT w.name FROM ad_window w WHERE w.ad_window_id = x.ad_window_id) || ' > ' || x.name, '\s+', ' ', 'g') AS label,
       x.ad_tab_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.tablevel)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.whereclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.orderbyclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isreadonly)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isinsertrecord)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.displaylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.readonlylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.issinglerow)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_table_uu FROM ad_table z WHERE z.ad_table_id = x.ad_table_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_column_uu FROM ad_column z WHERE z.ad_column_id = x.ad_column_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_column_uu FROM ad_column z WHERE z.ad_column_id = x.parent_column_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_process_uu FROM ad_process z WHERE z.ad_process_id = x.ad_process_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_tab_uu FROM ad_tab z WHERE z.ad_tab_id = x.included_tab_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_tab x
WHERE x.ad_tab_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Tab')
    OR (x.entitytype <> 'D' AND x.ad_window_id IN (SELECT p.ad_window_id FROM ad_window p WHERE p.ad_window_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Window')))
UNION ALL
SELECT 'Field'::text AS kind, 'AD_Field'::text AS tbl, (SELECT z.ad_tab_uu FROM ad_tab z WHERE z.ad_tab_id = x.ad_tab_id) AS parent_uu,
       regexp_replace((SELECT w.name || ' > ' || t.name FROM ad_tab t JOIN ad_window w ON w.ad_window_id = t.ad_window_id WHERE t.ad_tab_id = x.ad_tab_id) || ' > ' || x.name, '\s+', ' ', 'g') AS label,
       x.ad_field_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isdisplayed)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isdisplayedgrid)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqnogrid)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.displaylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isreadonly)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.readonlylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.mandatorylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ismandatory)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.defaultvalue)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ad_reference_id)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.xposition)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.columnspan)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.numlines)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isquickentry)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isupdateable)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_column_uu FROM ad_column z WHERE z.ad_column_id = x.ad_column_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_reference_uu FROM ad_reference z WHERE z.ad_reference_id = x.ad_reference_value_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_val_rule_uu FROM ad_val_rule z WHERE z.ad_val_rule_id = x.ad_val_rule_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_fieldgroup_uu FROM ad_fieldgroup z WHERE z.ad_fieldgroup_id = x.ad_fieldgroup_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_field x
WHERE x.ad_field_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Field')
    OR (x.entitytype <> 'D' AND x.ad_tab_id IN (SELECT p.ad_tab_id FROM ad_tab p WHERE p.ad_tab_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Tab')))
UNION ALL
SELECT 'Table'::text AS kind, 'AD_Table'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.tablename, '\s+', ' ', 'g') AS label,
       x.ad_table_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.tablename)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isview)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.accesslevel)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ishighvolume)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isdeleteable)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ischangelog)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_window_uu FROM ad_window z WHERE z.ad_window_id = x.ad_window_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_window_uu FROM ad_window z WHERE z.ad_window_id = x.po_window_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_table x
WHERE x.ad_table_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Table')
UNION ALL
SELECT 'Column'::text AS kind, 'AD_Column'::text AS tbl, (SELECT z.ad_table_uu FROM ad_table z WHERE z.ad_table_id = x.ad_table_id) AS parent_uu,
       regexp_replace((SELECT t.tablename FROM ad_table t WHERE t.ad_table_id = x.ad_table_id) || '.' || x.columnname, '\s+', ' ', 'g') AS label,
       x.ad_column_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.columnname)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ad_reference_id)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.fieldlength)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ismandatory)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isupdateable)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isalwaysupdateable)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.iskey)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isparent)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isidentifier)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isselectioncolumn)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.defaultvalue)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.columnsql)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.callout)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.readonlylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.mandatorylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.istranslated)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.istoolbarbutton)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_reference_uu FROM ad_reference z WHERE z.ad_reference_id = x.ad_reference_value_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_val_rule_uu FROM ad_val_rule z WHERE z.ad_val_rule_id = x.ad_val_rule_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_process_uu FROM ad_process z WHERE z.ad_process_id = x.ad_process_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_column x
WHERE x.ad_column_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Column')
    OR (x.entitytype <> 'D' AND x.ad_table_id IN (SELECT p.ad_table_id FROM ad_table p WHERE p.ad_table_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Table')))
UNION ALL
SELECT 'Process'::text AS kind, 'AD_Process'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.value || ' - ' || x.name, '\s+', ' ', 'g') AS label,
       x.ad_process_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.value)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.classname)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.procedurename)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.jasperreport)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isreport)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.accesslevel)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_printformat_uu FROM ad_printformat z WHERE z.ad_printformat_id = x.ad_printformat_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_reportview_uu FROM ad_reportview z WHERE z.ad_reportview_id = x.ad_reportview_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_form_uu FROM ad_form z WHERE z.ad_form_id = x.ad_form_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_process x
WHERE x.ad_process_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Process')
UNION ALL
SELECT 'Process Para'::text AS kind, 'AD_Process_Para'::text AS tbl, (SELECT z.ad_process_uu FROM ad_process z WHERE z.ad_process_id = x.ad_process_id) AS parent_uu,
       regexp_replace((SELECT p.value FROM ad_process p WHERE p.ad_process_id = x.ad_process_id) || '.' || x.columnname, '\s+', ' ', 'g') AS label,
       x.ad_process_para_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.columnname)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ad_reference_id)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.defaultvalue)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ismandatory)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isrange)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.displaylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.readonlylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.fieldlength)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_reference_uu FROM ad_reference z WHERE z.ad_reference_id = x.ad_reference_value_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_val_rule_uu FROM ad_val_rule z WHERE z.ad_val_rule_id = x.ad_val_rule_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_process_para x
WHERE x.ad_process_para_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Process Para')
    OR (x.entitytype <> 'D' AND x.ad_process_id IN (SELECT p.ad_process_id FROM ad_process p WHERE p.ad_process_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Process')))
UNION ALL
SELECT 'Info Window'::text AS kind, 'AD_InfoWindow'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_infowindow_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.fromclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.whereclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.orderbyclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.otherclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isdistinct)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isshowindashboard)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_table_uu FROM ad_table z WHERE z.ad_table_id = x.ad_table_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_window_uu FROM ad_window z WHERE z.ad_window_id = x.ad_window_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_infowindow x
WHERE x.ad_infowindow_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Info Window')
UNION ALL
SELECT 'Info Column'::text AS kind, 'AD_InfoColumn'::text AS tbl, (SELECT z.ad_infowindow_uu FROM ad_infowindow z WHERE z.ad_infowindow_id = x.ad_infowindow_id) AS parent_uu,
       regexp_replace((SELECT i.name FROM ad_infowindow i WHERE i.ad_infowindow_id = x.ad_infowindow_id) || '.' || x.columnname, '\s+', ' ', 'g') AS label,
       x.ad_infocolumn_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.columnname)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.selectclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqnoselection)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isdisplayed)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isquerycriteria)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isidentifier)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.iskey)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ad_reference_id)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.queryoperator)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.queryfunction)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.defaultvalue)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.displaylogic)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isreadonly)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.ismandatory)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_reference_uu FROM ad_reference z WHERE z.ad_reference_id = x.ad_reference_value_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_val_rule_uu FROM ad_val_rule z WHERE z.ad_val_rule_id = x.ad_val_rule_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_infocolumn x
WHERE x.ad_infocolumn_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Info Column')
    OR (x.entitytype <> 'D' AND x.ad_infowindow_id IN (SELECT p.ad_infowindow_id FROM ad_infowindow p WHERE p.ad_infowindow_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Info Window')))
UNION ALL
SELECT 'Form'::text AS kind, 'AD_Form'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_form_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.classname)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.accesslevel)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_form x
WHERE x.ad_form_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Form')
UNION ALL
SELECT 'Print Format'::text AS kind, 'AD_PrintFormat'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_printformat_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isform)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.istablebased)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_table_uu FROM ad_table z WHERE z.ad_table_id = x.ad_table_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_printformat x
WHERE x.ad_printformat_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Print Format')
UNION ALL
SELECT 'Print Format Item'::text AS kind, 'AD_PrintFormatItem'::text AS tbl, (SELECT z.ad_printformat_uu FROM ad_printformat z WHERE z.ad_printformat_id = x.ad_printformat_id) AS parent_uu,
       regexp_replace((SELECT p.name FROM ad_printformat p WHERE p.ad_printformat_id = x.ad_printformat_id) || '.' || x.name, '\s+', ' ', 'g') AS label,
       x.ad_printformatitem_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.printname)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.seqno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isprinted)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.sortno)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isorderby)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_column_uu FROM ad_column z WHERE z.ad_column_id = x.ad_column_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_printformatitem x
WHERE x.ad_printformatitem_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Print Format Item')
    OR (x.ad_printformat_id IN (SELECT p.ad_printformat_id FROM ad_printformat p WHERE p.ad_printformat_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Print Format')))
UNION ALL
SELECT 'Reference'::text AS kind, 'AD_Reference'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_reference_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.validationtype)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.vformat)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_reference x
WHERE x.ad_reference_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Reference')
UNION ALL
SELECT 'Reference table def'::text AS kind, 'AD_Ref_Table'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace((SELECT r.name FROM ad_reference r WHERE r.ad_reference_id = x.ad_reference_id), '\s+', ' ', 'g') AS label,
       x.ad_ref_table_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.whereclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.orderbyclause)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isvaluedisplayed)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_table_uu FROM ad_table z WHERE z.ad_table_id = x.ad_table_id))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_column_uu FROM ad_column z WHERE z.ad_column_id = x.ad_key))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_column_uu FROM ad_column z WHERE z.ad_column_id = x.ad_display))::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim(((SELECT z.ad_window_uu FROM ad_window z WHERE z.ad_window_id = x.ad_window_id))::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_ref_table x
WHERE x.ad_ref_table_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Reference table def')
UNION ALL
SELECT 'Validation Rule'::text AS kind, 'AD_Val_Rule'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.name, '\s+', ' ', 'g') AS label,
       x.ad_val_rule_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.type)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.code)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_val_rule x
WHERE x.ad_val_rule_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Validation Rule')
UNION ALL
SELECT 'List value'::text AS kind, 'AD_Ref_List'::text AS tbl, (SELECT z.ad_reference_uu FROM ad_reference z WHERE z.ad_reference_id = x.ad_reference_id) AS parent_uu,
       regexp_replace((SELECT r.name FROM ad_reference r WHERE r.ad_reference_id = x.ad_reference_id) || ' = ' || x.value, '\s+', ' ', 'g') AS label,
       x.ad_ref_list_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.value)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.name)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_ref_list x
WHERE x.ad_ref_list_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'List value')
    OR (x.entitytype <> 'D' AND x.ad_reference_id IN (SELECT p.ad_reference_id FROM ad_reference p WHERE p.ad_reference_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Reference')))
UNION ALL
SELECT 'Message'::text AS kind, 'AD_Message'::text AS tbl, NULL::text AS parent_uu,
       regexp_replace(x.value, '\s+', ' ', 'g') AS label,
       x.ad_message_uu AS uu,
       concat_ws(',',
         left(md5(coalesce(regexp_replace(trim((x.value)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.msgtext)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.msgtip)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.msgtype)::text), '\s+', ' ', 'g'), '~')), 8),
         left(md5(coalesce(regexp_replace(trim((x.isactive)::text), '\s+', ' ', 'g'), '~')), 8)) AS fp
FROM ad_message x
WHERE x.ad_message_uu IN (SELECT uu FROM sdr_fp_uat WHERE kind = 'Message');

DROP TABLE IF EXISTS sdr_fp_cmp;
CREATE TEMP TABLE sdr_fp_cmp AS
WITH attr(kind, names) AS (VALUES
  ('Menu', ARRAY['name', 'action', 'isactive', 'issummary', 'issotrx', 'ad_window', 'ad_process', 'ad_form', 'ad_infowindow']::text[]),
  ('Window', ARRAY['name', 'windowtype', 'isactive', 'issotrx']::text[]),
  ('Tab', ARRAY['name', 'seqno', 'tablevel', 'whereclause', 'orderbyclause', 'isreadonly', 'isinsertrecord', 'displaylogic', 'readonlylogic', 'issinglerow', 'isactive', 'ad_table', 'ad_column', 'parent_column', 'ad_process', 'included_tab']::text[]),
  ('Field', ARRAY['name', 'isdisplayed', 'isdisplayedgrid', 'seqno', 'seqnogrid', 'displaylogic', 'isreadonly', 'readonlylogic', 'mandatorylogic', 'ismandatory', 'defaultvalue', 'ad_reference_id', 'xposition', 'columnspan', 'numlines', 'isquickentry', 'isupdateable', 'isactive', 'ad_column', 'ad_reference_value', 'ad_val_rule', 'ad_fieldgroup']::text[]),
  ('Table', ARRAY['tablename', 'name', 'isview', 'accesslevel', 'ishighvolume', 'isdeleteable', 'ischangelog', 'isactive', 'ad_window', 'po_window']::text[]),
  ('Column', ARRAY['columnname', 'name', 'ad_reference_id', 'fieldlength', 'ismandatory', 'isupdateable', 'isalwaysupdateable', 'iskey', 'isparent', 'isidentifier', 'seqno', 'isselectioncolumn', 'defaultvalue', 'columnsql', 'callout', 'readonlylogic', 'mandatorylogic', 'istranslated', 'istoolbarbutton', 'isactive', 'ad_reference_value', 'ad_val_rule', 'ad_process']::text[]),
  ('Process', ARRAY['value', 'name', 'classname', 'procedurename', 'jasperreport', 'isreport', 'accesslevel', 'isactive', 'ad_printformat', 'ad_reportview', 'ad_form']::text[]),
  ('Process Para', ARRAY['name', 'columnname', 'seqno', 'ad_reference_id', 'defaultvalue', 'ismandatory', 'isrange', 'displaylogic', 'readonlylogic', 'fieldlength', 'isactive', 'ad_reference_value', 'ad_val_rule']::text[]),
  ('Info Window', ARRAY['name', 'fromclause', 'whereclause', 'orderbyclause', 'otherclause', 'isdistinct', 'isshowindashboard', 'isactive', 'ad_table', 'ad_window']::text[]),
  ('Info Column', ARRAY['name', 'columnname', 'selectclause', 'seqno', 'seqnoselection', 'isdisplayed', 'isquerycriteria', 'isidentifier', 'iskey', 'ad_reference_id', 'queryoperator', 'queryfunction', 'defaultvalue', 'displaylogic', 'isreadonly', 'ismandatory', 'isactive', 'ad_reference_value', 'ad_val_rule']::text[]),
  ('Form', ARRAY['name', 'classname', 'accesslevel', 'isactive']::text[]),
  ('Print Format', ARRAY['name', 'isform', 'istablebased', 'isactive', 'ad_table']::text[]),
  ('Print Format Item', ARRAY['name', 'printname', 'seqno', 'isprinted', 'sortno', 'isorderby', 'isactive', 'ad_column']::text[]),
  ('Reference', ARRAY['name', 'validationtype', 'vformat', 'isactive']::text[]),
  ('Reference table def', ARRAY['whereclause', 'orderbyclause', 'isvaluedisplayed', 'isactive', 'ad_table', 'ad_key', 'ad_display', 'ad_window']::text[]),
  ('Validation Rule', ARRAY['name', 'type', 'code', 'isactive']::text[]),
  ('List value', ARRAY['value', 'name', 'isactive']::text[]),
  ('Message', ARRAY['value', 'msgtext', 'msgtip', 'msgtype', 'isactive']::text[])
)
SELECT CASE WHEN p.uu IS NULL THEN 'MISSING'
            WHEN u.uu IS NULL THEN 'PROD ONLY'
            WHEN u.fp = p.fp  THEN 'OK'
            ELSE 'DIFFERS' END AS status,
       coalesce(u.kind, p.kind) AS kind,
       coalesce(u.label, p.label) AS label,
       coalesce(u.tbl, p.tbl) AS tbl,
       coalesce(u.uu, p.uu) AS uu,
       CASE WHEN u.uu IS NOT NULL AND p.uu IS NOT NULL AND u.fp <> p.fp THEN
         (SELECT string_agg(d.nm, ', ')
          FROM unnest(a.names, string_to_array(u.fp, ','), string_to_array(p.fp, ',')) AS d(nm, fu, fpr)
          WHERE d.fu IS DISTINCT FROM d.fpr)
       END AS differs_in
FROM sdr_fp_uat u
FULL JOIN sdr_fp_prod p ON p.uu = u.uu AND p.kind = u.kind
LEFT JOIN attr a ON a.kind = coalesce(u.kind, p.kind);

-- Q1 summary
SELECT kind, status, count(*) AS n FROM sdr_fp_cmp GROUP BY kind, status ORDER BY kind, status;

-- Q2 detail (everything except OK)
SELECT status, kind, label, differs_in, tbl, uu FROM sdr_fp_cmp
WHERE status <> 'OK'
ORDER BY CASE status WHEN 'DIFFERS' THEN 1 WHEN 'MISSING' THEN 2 ELSE 3 END, kind, label;

-- Q3 physical check of the AD_Column rows missing in Prod
SELECT m.tbl, m.col,
       to_regclass(lower(m.tbl)) IS NOT NULL AS db_table_exists,
       EXISTS (SELECT 1 FROM information_schema.columns ic
               WHERE ic.table_schema = current_schema() AND ic.table_name = lower(m.tbl)
                 AND ic.column_name = lower(m.col)) AS db_column_exists,
       (SELECT c.ad_column_uu FROM ad_column c JOIN ad_table t ON t.ad_table_id = c.ad_table_id
         WHERE lower(t.tablename) = lower(m.tbl) AND lower(c.columnname) = lower(m.col)) AS prod_ad_column_uu
FROM (VALUES
  ('AD_User', 'Name_Surname', '627470cc-f973-4ba9-98c0-ee95cf1ce376')
, ('C_BPartner', 'ZZ_Agent', 'b5e7b3cb-00a0-4d2a-afce-8bf5ef0c47ea')
, ('C_Year', 'ZZMigrationCode', '8c24e5d9-b16e-4e9a-bcdc-db21d98b08cc')
, ('ZZAssessorPerson', 'C_BPartner_ID', '50af54c6-b454-4c8d-b67a-a2775d15b67c')
, ('ZZAssessorPerson', 'Parent_ID', 'c1ca071d-d854-4f9e-bf93-3c15d04eb0b8')
, ('ZZAssessorPerson', 'ZZLkpSchoolEmisText', '856c8d5a-367c-4f53-acc7-ef831e586d3a')
, ('ZZAssessorPerson', 'ZZRegistrationType', '3a0f004e-ee09-4d62-aac0-3df398e6ea11')
, ('ZZLkpSchoolEmis', 'AD_Client_ID', 'f81a992b-4152-4cb6-be78-968599074a3f')
, ('ZZLkpSchoolEmis', 'AD_Org_ID', 'b0b8cab3-4a8d-402e-8aaf-b4df6500e8e1')
, ('ZZLkpSchoolEmis', 'Created', 'aff424c3-6a84-4781-bcd0-971a5853216b')
, ('ZZLkpSchoolEmis', 'CreatedBy', '1377f703-382c-444d-9d5a-7ff0274b2bce')
, ('ZZLkpSchoolEmis', 'Description', '7c5120e7-6813-4f71-8a06-8d5c1fc8ecaa')
, ('ZZLkpSchoolEmis', 'IsActive', '090f72b4-80ec-461a-97a5-f7add946427a')
, ('ZZLkpSchoolEmis', 'Name', 'dbf6e8f2-2932-4886-bf57-fa04773f6a0a')
, ('ZZLkpSchoolEmis', 'Updated', '1b99ca4a-0029-4b5f-a1fa-8e4aef6df19f')
, ('ZZLkpSchoolEmis', 'UpdatedBy', 'de00d737-f0d4-4c8c-be3d-3f8d7dd51d7b')
, ('ZZLkpSchoolEmis', 'Value', '18aae497-8a4b-4027-bdb7-69c03c101a0b')
, ('ZZLkpSchoolEmis', 'ZZLkpSchoolEmis_ID', '64146806-bd7e-4326-9d5b-859e67a5ad95')
, ('ZZLkpSchoolEmis', 'ZZLkpSchoolEmis_UU', '7a252893-a79b-4256-a0f7-ff1f80355f91')
, ('ZZPerson', 'ZZ_IsDisability', '8e3bb3b6-0398-447c-b5f9-134821eca959')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'AD_Client_ID', '5e365e57-44cf-4aca-83eb-a743022c628b')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'AD_Org_ID', 'bd149cfa-e6fa-4484-9155-c9d9c13a5ec9')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'AD_User_ID', 'c41f51fc-f929-4cba-ba89-5ae5f250916a')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'C_BPartner_ID', '656dc716-de2a-4a90-bca1-ac75b85da8f0')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'C_Region_ID', '156438d6-da38-47db-840a-1c5aac9f5d4c')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'C_Year_ID', '35ba9427-f6fc-496b-b3cc-baebae317710')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'DocumentNo', '24b5e4ab-3705-417d-aa39-937e8be926b4')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'EMail', '1baf83d6-86dd-4413-b361-5978b65928ae')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'IsActive', '01eb509b-13b2-427a-b113-f8d94f0b88c4')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'Name', '6ba2b042-6000-46ed-a718-60b54f0c6aad')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'Name2', '8ba48feb-a0d6-4f32-a6bf-91395d8d03fe')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'Name_Surname', '4f89c8fc-3ba2-40d7-bb90-66b85d33eab1')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'NumberEmployees', 'fa6bbbfb-50c8-49eb-bcfd-8acb3724b635')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'Phone', 'bb539f07-2ea2-4caf-8d5a-f8d08c4dc1a9')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ReferenceNo', '8e132fa9-4ddb-44c5-bbb4-714aa1de7a1e')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'SubmittedDate', '881b0fd7-af2b-4b60-9afa-a0d1f3c2a415')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_ApprovedBy_ID', '8769965d-01d5-4b79-a655-810ea649ae58')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_ApprovedDate', 'bd0f3043-510a-4831-8c10-b27a7a649a58')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'zz_beneficiaries', 'f192838e-b8b3-4560-a9e1-d239b5c3b187')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_DocStatus', '9544e8bb-9c22-4c78-88ca-d0b8652136a0')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_FinYear_ID', 'd6d9a2e5-fd3c-4d53-9380-98632028bf07')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_LevyPaying', '1b8184c1-faca-4559-8c1b-7704b0364270')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_Levy_Paying_ID', '5c7739fb-b9bb-4071-88f7-f715c6e147af')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_Number_Of_Employees', 'a1694318-5109-478d-af3d-9f06c567ef43')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZSdf_ID', '6195d107-26f8-4925-8a3c-b22d644be457')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZSdfOrganisation_ID', '94f56f6d-852b-4bb9-8d82-016c73d85004')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_SDL_No', '80fb5f95-2cd7-45d8-ae61-91630e4eef75')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZSubSector', 'eef2a769-6dce-4015-9beb-622bf562d2b4')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'zz_terminated', '9bd24a6b-039b-4fad-ab7f-cfa211a2deb9')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZTerminatedEmployees', '12134358-251a-4c71-b2ce-ca49d03776b9')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'zz_unemployed', '4b54e8f9-62eb-4b25-a49b-a4953c27edf9')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'zz_workers', 'dba38103-60cb-4e95-be80-b46008918b4c')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_WSP_ATR_INFOWINDOW_V_ID', 'd4b1d26c-f478-4f56-ba2e-58794a0fecbf')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_WSP_ATR_INFOWINDOW_V_UU', '09bf01ba-e6c6-4656-9d0a-9a40f6fd9752')
, ('ZZ_WSP_ATR_INFOWINDOW_V', 'ZZ_WSP_ATR_Submitted_ID', '968d4d97-bed5-4ee2-b173-50ebc8a0532d')
, ('ZZ_WSP_ATR_Submitted', 'ZZ_UndoSubmission', '33f384f9-aa2f-49ba-b91a-2fc9fadf75e1')
, ('ZZ_WSP_ATR_Veri_Checklist', 'ZZ_ATRTotal', '49c225a4-7c9e-4f5b-a3e2-72e43770adce')
, ('ZZ_WSP_ATR_Veri_Checklist', 'ZZ_WSPTotal', '25f994df-a5c7-4dc1-9566-d401189f2efb')
) AS m(tbl, col, uu)
ORDER BY m.tbl, m.col;

-- Q4 messages that exist under another UUID
SELECT value, ad_message_uu, msgtype, msgtext, msgtip FROM ad_message
WHERE value IN ('ZZDGAEdpDuplicateID', 'ZZRequestOrgLinkSubmited', 'ZZValidateFormFail', 'ZZValidateNotNull', 'ZZValidateRequiredCheck') ORDER BY value;
