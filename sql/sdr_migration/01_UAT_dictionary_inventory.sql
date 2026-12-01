-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 1 (run on UAT)   |   PostgreSQL
--
-- Builds an inventory of every dictionary object behind the SDR menu items, plus the
-- tables they read from, and generates "paste lines" for the matching Prod check scripts.
--
-- Read-only: the only writes are to session TEMP tables, which disappear when you disconnect.
--
-- HOW TO RUN (DBeaver): open on the UAT connection and use "Execute script" (Alt+X), NOT
-- "Execute statement". Everything must run in one session because of the temp tables.
-- Result tabs:
--   R1  Menu name check   - every name must show matches >= 1 ('SDF Request Org Link' = 2). Fix sdr_menu_names if not.
--   R1b Info window name check (info windows without a menu entry)
--   R2  Inventory         - what has to go into the pack-outs (custom objects only)
--   R3  Role access       - which roles get to the SDR windows/forms/processes/info windows
--   R4  Data tables       - row counts of the tables used (helps decide what is reference data)
--   R5  PASTE LINES -> 01_PROD_dictionary_check.sql
--   R6  PASTE LINES -> 01b_PROD_data_check.sql
--
-- To copy paste lines: click the "paste_line" column header (selects the column),
-- Ctrl+C, then paste into the Prod script where it says PASTE HERE.
-- If DBeaver only fetched the first 200 rows, press "Fetch all rows" first.
-- =====================================================================================

-- ---------- Settings --------------------------------------------------------------
-- Tenant ID (same on UAT and Prod)
DROP TABLE IF EXISTS sdr_settings;
CREATE TEMP TABLE sdr_settings AS SELECT 1000000::numeric AS ad_client_id;

-- The 14 menu items (names as they show in the menu)
DROP TABLE IF EXISTS sdr_menu_names;
CREATE TEMP TABLE sdr_menu_names (name text);
INSERT INTO sdr_menu_names VALUES
  ('SDF Details'),
  ('SDF Request Org Link'),                         -- two menus: the web form and the window (= "SDR Request Org Link")
  ('SDF Linked Organisations'),
  ('WSP ATR Upload'),
  ('WSP ATR Submissions'),
  ('Request for Extension of WSP-ATR Submission'),
  ('WSP-ATR Info'),
  ('WSP-ATR Submission'),
  ('Requests for Extensions (Batch) - WSP-ATR'),
  ('Inter SETA Transfer to MQA'),
  ('Inter SETA Transfer from MQA'),
  ('WSP ATR Submission Report');

-- Info windows with no menu entry (they only show in the dashboard "Views" panel)
DROP TABLE IF EXISTS sdr_infowindow_names;
CREATE TEMP TABLE sdr_infowindow_names (name text);
INSERT INTO sdr_infowindow_names VALUES
  ('WSP-ATR Recommended for Approval');

-- Tables the code (custom forms / model classes) uses directly. Forms built in code
-- don't reference tables in the dictionary, so these can't be discovered from the menu.
-- Names that don't exist are ignored.
DROP TABLE IF EXISTS sdr_seed_tables;
CREATE TEMP TABLE sdr_seed_tables (tablename text);
INSERT INTO sdr_seed_tables VALUES
  ('ZZSdf'), ('ZZSdfOrganisation'), ('ZZSdfOrganisation_v'), ('ZZOrganisationLinkage'),
  ('ZZOrgTrainingCommittee'), ('ZZPerson'), ('ZZPersonAddress'), ('ZZBankingDetails'),
  ('ZZDocumentUpload'), ('ZZDocumentUploadFile'), ('ZZ_SETA_Master'), ('ZZ_AlternateIDType'),
  ('ZZ_Nationality'), ('ZZ_SDR_Temp_Org'), ('ZZ_SDR_Temp_Branch'), ('ZZ_Org_Transfer'),
  ('ZZ_SDR_Configuration'), ('ZZ_WSP_ATR_EXTENSION'), ('ZZ_WSP_ATR_EXTENSION_BATCH'),
  ('ZZ_WF_Header'), ('ZZ_WF_Lines'), ('ZZ_WF_Line_Role'), ('ZZ_WF_Next_Node'),
  ('ZZ_Year_Ref'), ('ZZ_WSP_Non_Employee_Status_Ref');

-- ---------- Inventory table ---------------------------------------------------------
DROP TABLE IF EXISTS sdr_inv;
CREATE TEMP TABLE sdr_inv (
  lvl        int,
  kind       text,
  tbl        text,      -- AD table the record lives in
  rec_id     numeric,
  uu         text,
  label      text,
  entitytype text,
  via        text,      -- why it is in the list
  name_sql   text       -- Prod: finds a record with the same name (to spot UUID clashes)
);

-- 1. Menu items
INSERT INTO sdr_inv
SELECT 1, 'Menu', 'AD_Menu', m.ad_menu_id, m.ad_menu_uu, m.name, m.entitytype, 'menu list',
       format('select ad_menu_uu as x from ad_menu where name = %L', m.name)
FROM ad_menu m
JOIN sdr_menu_names n ON lower(trim(m.name)) = lower(trim(n.name));

-- 1b. Their parent menu folders (so the menu tree can be rebuilt in Prod)
WITH RECURSIVE p AS (
    SELECT tn.ad_tree_id, tn.parent_id
    FROM ad_treenodemm tn
    JOIN ad_tree t ON t.ad_tree_id = tn.ad_tree_id AND t.treetype = 'MM'
    JOIN sdr_inv i ON i.tbl = 'AD_Menu' AND tn.node_id = i.rec_id
  UNION
    SELECT tn.ad_tree_id, tn.parent_id
    FROM ad_treenodemm tn
    JOIN p ON tn.node_id = p.parent_id AND tn.ad_tree_id = p.ad_tree_id
    WHERE p.parent_id <> 0
)
INSERT INTO sdr_inv
SELECT DISTINCT 1, 'Menu (parent folder)', 'AD_Menu', m.ad_menu_id, m.ad_menu_uu, m.name, m.entitytype,
       'parent of SDR menu', format('select ad_menu_uu as x from ad_menu where name = %L', m.name)
FROM p JOIN ad_menu m ON m.ad_menu_id = p.parent_id
WHERE p.parent_id > 0
  AND NOT EXISTS (SELECT 1 FROM sdr_inv i WHERE i.tbl = 'AD_Menu' AND i.rec_id = m.ad_menu_id);

-- 2. What the menu items open
INSERT INTO sdr_inv
SELECT 2, 'Window', 'AD_Window', w.ad_window_id, w.ad_window_uu, w.name, w.entitytype, 'menu: ' || i.label,
       format('select ad_window_uu as x from ad_window where name = %L', w.name)
FROM sdr_inv i JOIN ad_menu m ON i.tbl = 'AD_Menu' AND m.ad_menu_id = i.rec_id
JOIN ad_window w ON w.ad_window_id = m.ad_window_id
UNION ALL
SELECT 2, 'Form', 'AD_Form', f.ad_form_id, f.ad_form_uu, f.name || '  [' || coalesce(f.classname, '') || ']',
       f.entitytype, 'menu: ' || i.label,
       format('select ad_form_uu as x from ad_form where name = %L', f.name)
FROM sdr_inv i JOIN ad_menu m ON i.tbl = 'AD_Menu' AND m.ad_menu_id = i.rec_id
JOIN ad_form f ON f.ad_form_id = m.ad_form_id
UNION ALL
SELECT 2, 'Info Window', 'AD_InfoWindow', iw.ad_infowindow_id, iw.ad_infowindow_uu, iw.name, iw.entitytype,
       'menu: ' || i.label, format('select ad_infowindow_uu as x from ad_infowindow where name = %L', iw.name)
FROM sdr_inv i JOIN ad_menu m ON i.tbl = 'AD_Menu' AND m.ad_menu_id = i.rec_id
JOIN ad_infowindow iw ON iw.ad_infowindow_id = m.ad_infowindow_id
UNION ALL
SELECT 2, 'Process/Report', 'AD_Process', pr.ad_process_id, pr.ad_process_uu, pr.value || ' - ' || pr.name,
       pr.entitytype, 'menu: ' || i.label,
       format('select ad_process_uu as x from ad_process where value = %L', pr.value)
FROM sdr_inv i JOIN ad_menu m ON i.tbl = 'AD_Menu' AND m.ad_menu_id = i.rec_id
JOIN ad_process pr ON pr.ad_process_id = m.ad_process_id;

-- 2b. Info windows that have no menu (dashboard Views panel)
INSERT INTO sdr_inv
SELECT 2, 'Info Window', 'AD_InfoWindow', iw.ad_infowindow_id, iw.ad_infowindow_uu, iw.name, iw.entitytype,
       'info window list (no menu)', format('select ad_infowindow_uu as x from ad_infowindow where name = %L', iw.name)
FROM ad_infowindow iw
JOIN sdr_infowindow_names n ON lower(trim(iw.name)) = lower(trim(n.name));

-- 3. Tabs of the windows
INSERT INTO sdr_inv
SELECT 3, 'Tab', 'AD_Tab', t.ad_tab_id, t.ad_tab_uu, w.name || ' > ' || t.name, t.entitytype,
       'window: ' || w.name, NULL
FROM sdr_inv i
JOIN ad_tab t ON i.tbl = 'AD_Window' AND t.ad_window_id = i.rec_id
JOIN ad_window w ON w.ad_window_id = t.ad_window_id;

-- 4. Tables: behind tabs, behind info windows, and the seed list
INSERT INTO sdr_inv
SELECT 4, 'Table', 'AD_Table', tb.ad_table_id, tb.ad_table_uu, tb.tablename, tb.entitytype, 'tab: ' || i.label,
       format('select ad_table_uu as x from ad_table where upper(tablename) = upper(%L)', tb.tablename)
FROM sdr_inv i JOIN ad_tab t ON i.tbl = 'AD_Tab' AND t.ad_tab_id = i.rec_id
JOIN ad_table tb ON tb.ad_table_id = t.ad_table_id
UNION ALL
SELECT 4, 'Table', 'AD_Table', tb.ad_table_id, tb.ad_table_uu, tb.tablename, tb.entitytype, 'info window: ' || i.label,
       format('select ad_table_uu as x from ad_table where upper(tablename) = upper(%L)', tb.tablename)
FROM sdr_inv i JOIN ad_infowindow iw ON i.tbl = 'AD_InfoWindow' AND iw.ad_infowindow_id = i.rec_id
JOIN ad_table tb ON tb.ad_table_id = iw.ad_table_id
UNION ALL
SELECT 4, 'Table', 'AD_Table', tb.ad_table_id, tb.ad_table_uu, tb.tablename, tb.entitytype, 'used in code',
       format('select ad_table_uu as x from ad_table where upper(tablename) = upper(%L)', tb.tablename)
FROM ad_table tb
WHERE upper(tb.tablename) IN (SELECT upper(tablename) FROM sdr_seed_tables)
   OR tb.tablename ILIKE 'ZZ\_WSP\_%'
   OR (tb.tablename ILIKE 'ZZ\_%' AND tb.tablename ILIKE '%\_Ref');

-- 5. Processes started from tabs, toolbar buttons, button columns and info windows
INSERT INTO sdr_inv
SELECT DISTINCT 5, 'Process/Report', 'AD_Process', pr.ad_process_id, pr.ad_process_uu, pr.value || ' - ' || pr.name,
       pr.entitytype, src.via, format('select ad_process_uu as x from ad_process where value = %L', pr.value)
FROM (
    SELECT t.ad_process_id, 'tab process: ' || i.label AS via
    FROM sdr_inv i JOIN ad_tab t ON i.tbl = 'AD_Tab' AND t.ad_tab_id = i.rec_id
  UNION ALL
    SELECT b.ad_process_id, 'toolbar button: ' || i.label
    FROM sdr_inv i JOIN ad_toolbarbutton b ON i.tbl = 'AD_Tab' AND b.ad_tab_id = i.rec_id
  UNION ALL
    SELECT c.ad_process_id, 'button column: ' || i.label || '.' || c.columnname
    FROM sdr_inv i JOIN ad_column c ON i.tbl = 'AD_Table' AND c.ad_table_id = i.rec_id
  UNION ALL
    SELECT ip.ad_process_id, 'info window process: ' || i.label
    FROM sdr_inv i JOIN ad_infoprocess ip ON i.tbl = 'AD_InfoWindow' AND ip.ad_infowindow_id = i.rec_id
) src
JOIN ad_process pr ON pr.ad_process_id = src.ad_process_id;

-- 6. What the processes point at: forms and print formats
INSERT INTO sdr_inv
SELECT DISTINCT 6, 'Form', 'AD_Form', f.ad_form_id, f.ad_form_uu, f.name || '  [' || coalesce(f.classname, '') || ']',
       f.entitytype, 'process: ' || i.label, format('select ad_form_uu as x from ad_form where name = %L', f.name)
FROM sdr_inv i JOIN ad_process pr ON i.tbl = 'AD_Process' AND pr.ad_process_id = i.rec_id
JOIN ad_form f ON f.ad_form_id = pr.ad_form_id
UNION ALL
SELECT DISTINCT 6, 'Print Format', 'AD_PrintFormat', pf.ad_printformat_id, pf.ad_printformat_uu, pf.name,
       NULL, 'process: ' || i.label,
       format('select ad_printformat_uu as x from ad_printformat where name = %L and ad_client_id in (0, %s)',
              pf.name, (SELECT ad_client_id FROM sdr_settings))
FROM sdr_inv i JOIN ad_process pr ON i.tbl = 'AD_Process' AND pr.ad_process_id = i.rec_id
JOIN ad_printformat pf ON pf.ad_printformat_id = pr.ad_printformat_id;

-- 7. References and validation rules used by columns, fields, process parameters, info columns
DROP TABLE IF EXISTS sdr_refs;
CREATE TEMP TABLE sdr_refs AS
SELECT c.ad_reference_value_id AS ref_id, c.ad_val_rule_id AS valrule_id,
       CASE WHEN c.ad_reference_id >= 1000000 THEN c.ad_reference_id END AS ref_type_id,
       i.label || '.' || c.columnname AS via
FROM sdr_inv i JOIN ad_column c ON i.tbl = 'AD_Table' AND c.ad_table_id = i.rec_id
UNION ALL
SELECT f.ad_reference_value_id, f.ad_val_rule_id,
       CASE WHEN f.ad_reference_id >= 1000000 THEN f.ad_reference_id END,
       'field on ' || i.label
FROM sdr_inv i JOIN ad_field f ON i.tbl = 'AD_Tab' AND f.ad_tab_id = i.rec_id
UNION ALL
SELECT pp.ad_reference_value_id, pp.ad_val_rule_id,
       CASE WHEN pp.ad_reference_id >= 1000000 THEN pp.ad_reference_id END,
       'parameter ' || pp.columnname || ' of ' || i.label
FROM sdr_inv i JOIN ad_process_para pp ON i.tbl = 'AD_Process' AND pp.ad_process_id = i.rec_id
UNION ALL
SELECT ic.ad_reference_value_id, ic.ad_val_rule_id,
       CASE WHEN ic.ad_reference_id >= 1000000 THEN ic.ad_reference_id END,
       'info column ' || ic.columnname || ' of ' || i.label
FROM sdr_inv i JOIN ad_infocolumn ic ON i.tbl = 'AD_InfoWindow' AND ic.ad_infowindow_id = i.rec_id;

INSERT INTO sdr_inv
SELECT 7, 'Reference', 'AD_Reference', r.ad_reference_id, r.ad_reference_uu,
       r.name || '  (' || r.validationtype || ')', r.entitytype, min(s.via),
       format('select ad_reference_uu as x from ad_reference where name = %L', r.name)
FROM sdr_refs s JOIN ad_reference r ON r.ad_reference_id IN (s.ref_id, s.ref_type_id)
GROUP BY r.ad_reference_id, r.ad_reference_uu, r.name, r.validationtype, r.entitytype;

INSERT INTO sdr_inv
SELECT 7, 'Validation Rule', 'AD_Val_Rule', v.ad_val_rule_id, v.ad_val_rule_uu, v.name, v.entitytype, min(s.via),
       format('select ad_val_rule_uu as x from ad_val_rule where name = %L', v.name)
FROM sdr_refs s JOIN ad_val_rule v ON v.ad_val_rule_id = s.valrule_id
GROUP BY v.ad_val_rule_id, v.ad_val_rule_uu, v.name, v.entitytype;

-- 8. Table references: their definition row and the table they look up
INSERT INTO sdr_inv
SELECT 8, 'Reference table def', 'AD_Ref_Table', rt.ad_reference_id, rt.ad_ref_table_uu,
       i.label || ' -> ' || tb.tablename, rt.entitytype, 'reference: ' || i.label, NULL
FROM sdr_inv i JOIN ad_ref_table rt ON i.tbl = 'AD_Reference' AND rt.ad_reference_id = i.rec_id
JOIN ad_table tb ON tb.ad_table_id = rt.ad_table_id;

INSERT INTO sdr_inv
SELECT 8, 'Table (lookup target)', 'AD_Table', tb.ad_table_id, tb.ad_table_uu, tb.tablename, tb.entitytype,
       'looked up by reference: ' || i.label,
       format('select ad_table_uu as x from ad_table where upper(tablename) = upper(%L)', tb.tablename)
FROM sdr_inv i JOIN ad_ref_table rt ON i.tbl = 'AD_Reference' AND rt.ad_reference_id = i.rec_id
JOIN ad_table tb ON tb.ad_table_id = rt.ad_table_id;

-- TableDir (19) / Search (30) columns without a reference: the target is <ColumnName minus _ID>
INSERT INTO sdr_inv
SELECT DISTINCT 8, 'Table (lookup target)', 'AD_Table', tb.ad_table_id, tb.ad_table_uu, tb.tablename, tb.entitytype,
       'looked up by column ' || i.label || '.' || c.columnname,
       format('select ad_table_uu as x from ad_table where upper(tablename) = upper(%L)', tb.tablename)
FROM sdr_inv i
JOIN ad_column c ON i.tbl = 'AD_Table' AND i.lvl = 4 AND c.ad_table_id = i.rec_id
                 AND c.ad_reference_id IN (19, 30) AND c.ad_reference_value_id IS NULL
                 AND upper(c.columnname) LIKE '%\_ID'
JOIN ad_table tb ON upper(tb.tablename) = upper(left(c.columnname, length(c.columnname) - 3));

-- List values that are custom (new values on a list, even on a standard list such as DocStatus)
INSERT INTO sdr_inv
SELECT 8, 'List value', 'AD_Ref_List', l.ad_ref_list_id, l.ad_ref_list_uu,
       r.name || ' = ' || l.value || ' (' || l.name || ')', l.entitytype, 'reference: ' || r.name,
       format('select l.ad_ref_list_uu as x from ad_ref_list l join ad_reference r on r.ad_reference_id = l.ad_reference_id'
              || ' where r.ad_reference_uu = %L and l.value = %L', r.ad_reference_uu, l.value)
FROM sdr_inv i JOIN ad_reference r ON i.tbl = 'AD_Reference' AND r.ad_reference_id = i.rec_id
JOIN ad_ref_list l ON l.ad_reference_id = r.ad_reference_id
WHERE l.entitytype <> 'D';

-- 9. Custom columns of every table found (shows columns added on UAT to tables Prod already has)
INSERT INTO sdr_inv
SELECT 9, 'Column', 'AD_Column', c.ad_column_id, c.ad_column_uu, tb.tablename || '.' || c.columnname, c.entitytype,
       'table: ' || tb.tablename,
       format('select c.ad_column_uu as x from ad_column c join ad_table t on t.ad_table_id = c.ad_table_id'
              || ' where upper(t.tablename) = upper(%L) and upper(c.columnname) = upper(%L)', tb.tablename, c.columnname)
FROM (SELECT DISTINCT rec_id FROM sdr_inv WHERE tbl = 'AD_Table') x
JOIN ad_table tb ON tb.ad_table_id = x.rec_id
JOIN ad_column c ON c.ad_table_id = tb.ad_table_id
WHERE c.entitytype <> 'D';

-- 10. Role access to the windows / forms / processes / info windows
DROP TABLE IF EXISTS sdr_access;
CREATE TEMP TABLE sdr_access AS
SELECT 'Window' AS obj_kind, i.label AS obj, ro.name AS role_name, ro.ad_role_uu,
       a.isreadwrite, a.isactive, 'AD_Window_Access' AS tbl, a.ad_window_access_uu AS uu,
       format('select a.ad_window_access_uu as x from ad_window_access a join ad_role r on r.ad_role_id = a.ad_role_id'
              || ' join ad_window w on w.ad_window_id = a.ad_window_id where r.ad_role_uu = %L and w.ad_window_uu = %L',
              ro.ad_role_uu, i.uu) AS name_sql
FROM sdr_inv i JOIN ad_window_access a ON i.tbl = 'AD_Window' AND a.ad_window_id = i.rec_id
JOIN ad_role ro ON ro.ad_role_id = a.ad_role_id
UNION ALL
SELECT 'Form', i.label, ro.name, ro.ad_role_uu, a.isreadwrite, a.isactive, 'AD_Form_Access', a.ad_form_access_uu,
       format('select a.ad_form_access_uu as x from ad_form_access a join ad_role r on r.ad_role_id = a.ad_role_id'
              || ' join ad_form f on f.ad_form_id = a.ad_form_id where r.ad_role_uu = %L and f.ad_form_uu = %L',
              ro.ad_role_uu, i.uu)
FROM sdr_inv i JOIN ad_form_access a ON i.tbl = 'AD_Form' AND a.ad_form_id = i.rec_id
JOIN ad_role ro ON ro.ad_role_id = a.ad_role_id
UNION ALL
SELECT 'Process', i.label, ro.name, ro.ad_role_uu, a.isreadwrite, a.isactive, 'AD_Process_Access', a.ad_process_access_uu,
       format('select a.ad_process_access_uu as x from ad_process_access a join ad_role r on r.ad_role_id = a.ad_role_id'
              || ' join ad_process p on p.ad_process_id = a.ad_process_id where r.ad_role_uu = %L and p.ad_process_uu = %L',
              ro.ad_role_uu, i.uu)
FROM sdr_inv i JOIN ad_process_access a ON i.tbl = 'AD_Process' AND a.ad_process_id = i.rec_id
JOIN ad_role ro ON ro.ad_role_id = a.ad_role_id
UNION ALL
SELECT 'Info Window', i.label, ro.name, ro.ad_role_uu, 'Y', a.isactive, 'AD_InfoWindow_Access', a.ad_infowindow_access_uu,
       format('select a.ad_infowindow_access_uu as x from ad_infowindow_access a join ad_role r on r.ad_role_id = a.ad_role_id'
              || ' join ad_infowindow w on w.ad_infowindow_id = a.ad_infowindow_id where r.ad_role_uu = %L and w.ad_infowindow_uu = %L',
              ro.ad_role_uu, i.uu)
FROM sdr_inv i JOIN ad_infowindow_access a ON i.tbl = 'AD_InfoWindow' AND a.ad_infowindow_id = i.rec_id
JOIN ad_role ro ON ro.ad_role_id = a.ad_role_id;

INSERT INTO sdr_inv
SELECT 10, 'Access: ' || obj_kind, tbl, NULL, uu, role_name || ' -> ' || obj, NULL, 'role access', name_sql
FROM sdr_access;

-- 11. Custom messages (the SDR forms show the raw key when one is missing)
INSERT INTO sdr_inv
SELECT 11, 'Message', 'AD_Message', m.ad_message_id, m.ad_message_uu, m.value, m.entitytype, 'ZZ% message',
       format('select ad_message_uu as x from ad_message where value = %L', m.value)
FROM ad_message m
WHERE m.value LIKE 'ZZ%';

-- ---------- De-duplicated view of custom objects -----------------------------------
DROP TABLE IF EXISTS sdr_out;
CREATE TEMP TABLE sdr_out AS
SELECT min(lvl) AS lvl,
       min(kind) AS kind,
       tbl, min(uu) AS uu,
       min(label) AS label,
       min(entitytype) AS entitytype,
       string_agg(DISTINCT via, ' | ') AS via,
       min(name_sql) AS name_sql
FROM sdr_inv
WHERE coalesce(entitytype, 'U') <> 'D'
GROUP BY tbl, coalesce(uu, 'no-uuid:' || coalesce(rec_id::text, label));
-- (records with no UUID on UAT are kept: the Prod check then matches them by name only)

-- =====================================================================================
-- R1  Menu name check  (every row must show matches = 1)
-- =====================================================================================
SELECT n.name AS menu_name_in_list,
       count(m.ad_menu_id) AS matches,
       string_agg(m.ad_menu_id || ' ' || coalesce(m.action, '') || ' active=' || m.isactive, '; ') AS found
FROM sdr_menu_names n
LEFT JOIN ad_menu m ON lower(trim(m.name)) = lower(trim(n.name))
GROUP BY n.name
ORDER BY matches, n.name;

-- R1b Info window name check (every row must show matches = 1)
SELECT n.name AS infowindow_name_in_list, count(iw.ad_infowindow_id) AS matches
FROM sdr_infowindow_names n
LEFT JOIN ad_infowindow iw ON lower(trim(iw.name)) = lower(trim(n.name))
GROUP BY n.name;

-- =====================================================================================
-- R2  Inventory of custom objects (Columns and Access are left out here; see R3 / Prod check)
-- =====================================================================================
SELECT lvl, kind, label, tbl, uu, entitytype, via
FROM sdr_out
WHERE kind NOT IN ('Column') AND kind NOT LIKE 'Access:%'
ORDER BY lvl, kind, label;

-- =====================================================================================
-- R3  Role access
-- =====================================================================================
SELECT role_name, obj_kind, obj, isreadwrite, isactive
FROM sdr_access
ORDER BY role_name, obj_kind, obj;


-- =====================================================================================
-- R4  Data tables: row counts on UAT for this tenant (+ System)
--     role says how the table is used:
--       'Table'                 = behind a window/info window, or used in code -> usually transactional
--       'Table (lookup target)' = something else looks values up in it    -> reference data candidate
--     packout_sql = statement to put in a 2Pack "Data" pack-out line if you decide to copy it
-- =====================================================================================
DROP TABLE IF EXISTS sdr_data;
CREATE TEMP TABLE sdr_data AS
SELECT t.tablename, t.role,
       to_regclass(lower(t.tablename)) IS NOT NULL AS has_db_table,
       EXISTS (SELECT 1 FROM information_schema.columns c
               WHERE c.table_schema = current_schema() AND c.table_name = lower(t.tablename)
                 AND c.column_name = 'ad_client_id') AS has_client,
       EXISTS (SELECT 1 FROM information_schema.columns c
               WHERE c.table_schema = current_schema() AND c.table_name = lower(t.tablename)
                 AND c.column_name = lower(t.tablename) || '_uu') AS has_uu,
       NULL::bigint AS uat_rows,
       NULL::text   AS uat_uu_hash
FROM (SELECT label AS tablename, string_agg(DISTINCT kind, ', ') AS role
      FROM sdr_inv
      WHERE tbl = 'AD_Table' AND coalesce(entitytype, 'U') <> 'D'
      GROUP BY label) t;

-- row counts
UPDATE sdr_data d
SET uat_rows = (xpath('/table/row/c/text()',
                 query_to_xml(format('select count(*) as c from %I %s', lower(d.tablename),
                              CASE WHEN d.has_client
                                   THEN format('where ad_client_id in (0, %s)', (SELECT ad_client_id FROM sdr_settings))
                                   ELSE '' END),
                              true, false, '')))[1]::text::bigint
WHERE d.has_db_table;

-- fingerprint of the set of UUIDs (only for tables up to 200k rows), compared with Prod in 01b
UPDATE sdr_data d
SET uat_uu_hash = (xpath('/table/row/h/text()',
                    query_to_xml(format('select md5(coalesce(string_agg(%I::text, '','' order by %I::text), '''')) as h from %I %s',
                                        lower(d.tablename) || '_uu', lower(d.tablename) || '_uu', lower(d.tablename),
                                        CASE WHEN d.has_client
                                             THEN format('where ad_client_id in (0, %s)', (SELECT ad_client_id FROM sdr_settings))
                                             ELSE '' END),
                                 true, false, '')))[1]::text
WHERE d.has_db_table AND d.has_uu AND d.uat_rows <= 200000;

SELECT tablename, role, uat_rows, has_db_table, has_uu,
       format('SELECT * FROM %s WHERE AD_Client_ID IN (0, %s)', tablename, (SELECT ad_client_id FROM sdr_settings)) AS packout_sql
FROM sdr_data
ORDER BY (role LIKE '%lookup target%') DESC, tablename;

-- =====================================================================================
-- R5  PASTE LINES  ->  01_PROD_dictionary_check.sql
-- =====================================================================================
SELECT CASE WHEN row_number() OVER (ORDER BY lvl, kind, label) = 1 THEN '  ' ELSE ', ' END
       || format('(%L, %L, %L, %L, %L)', kind, tbl, label, uu, name_sql) AS paste_line
FROM sdr_out
ORDER BY lvl, kind, label;

-- =====================================================================================
-- R6  PASTE LINES  ->  01b_PROD_data_check.sql
-- =====================================================================================
SELECT CASE WHEN row_number() OVER (ORDER BY tablename) = 1 THEN '  ' ELSE ', ' END
       || format('(%L, %s, %L, %L)', tablename, coalesce(uat_rows::text, 'NULL'), uat_uu_hash, role) AS paste_line
FROM sdr_data
ORDER BY tablename;
