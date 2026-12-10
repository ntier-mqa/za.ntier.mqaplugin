-- MQA customization: Reverse Prepare Payment (Selected) — enable the toolbar button
-- On UAT the "Reverse Selected Payment(s)" button on Payment Selection > Prepared Payment rendered
-- greyed out because the tab was still AD_Tab.IsReadOnly='Y'. GridField.isEditable() rejects every
-- field on a read-only tab before IsAlwaysUpdateable is consulted, so the button can never enable.
-- 202609091200_PrepPaymentTabReadOnlyLogic_postgresql.sql (the fix) and 202609091100 (process access)
-- had not been run there, and none of the 2026-09 scripts were registered in AD_MigrationScript.
--
-- This one script brings any database to the intended state and is safe to re-run:
-- 1) Grants AD_Process_Access for the new process to every role that has the core
--    "Reverse Prepare Payment" (AD_Process_ID=200136)              — same as 202609091100.
-- 2) Tab: IsReadOnly='N', ReadOnlyLogic='@Processed@=Y'             — same as 202609091200.
-- 3) Pins every other field on the tab to IsReadOnly='Y'            — same as 202609091200.
-- 4) Tab: IsInsertRecord='N' — making the tab writable would otherwise enable New. Prepared
--    Payments are only ever created by the Prepare Payment process.
-- 5) Clears the button's DisplayLogic. 202609091030 set it to '@Processed@=Y', which hides the
--    button on exactly the rows it can reverse (Processed=N). That script is retired.
--
-- The tab's Delete button also becomes active on Processed=N rows. Direct deletes are blocked in
-- za.ntier.modelvalidator.NtierModelValidator (C_PaySelectionCheck BEFORE_DELETE): a check may only be
-- deleted once its C_PaySelectionLine rows have been released, which both reversal processes do first.
-- Deploy the plugin with that change together with this script.
--
-- Log out and back in after running: window/tab definitions are cached per session.

DO $$
DECLARE
  v_tab_id        INTEGER;
  v_table_id      INTEGER;
  v_column_id     INTEGER;
  v_process_id    INTEGER;
  v_grant         RECORD;
  v_granted       INTEGER := 0;
  v_locked        INTEGER;
BEGIN
  SELECT t.AD_Tab_ID INTO v_tab_id
  FROM AD_Tab t
  JOIN AD_Window w ON w.AD_Window_ID = t.AD_Window_ID
  WHERE w.Name = 'Payment Selection' AND t.Name = 'Prepared Payment';
  IF v_tab_id IS NULL THEN
    RAISE EXCEPTION 'Tab "Prepared Payment" on window "Payment Selection" not found';
  END IF;

  SELECT AD_Table_ID INTO v_table_id FROM AD_Table WHERE TableName = 'C_PaySelectionCheck';
  SELECT AD_Column_ID INTO v_column_id FROM AD_Column
  WHERE ColumnName = 'ReversePrepPaymentSel' AND AD_Table_ID = v_table_id;
  IF v_column_id IS NULL THEN
    RAISE EXCEPTION 'Column ReversePrepPaymentSel on C_PaySelectionCheck not found — run 202609071500_ReversePreparePaymentSelected_postgresql.sql first';
  END IF;

  SELECT AD_Process_ID INTO v_process_id FROM AD_Process WHERE Value = 'ReversePrepPaymentSel';
  IF v_process_id IS NULL THEN
    RAISE EXCEPTION 'Process with Value=ReversePrepPaymentSel not found';
  END IF;

  -- 1) Process access
  FOR v_grant IN
    SELECT AD_Role_ID, IsReadWrite FROM AD_Process_Access
    WHERE AD_Process_ID = 200136 AND IsActive = 'Y'
  LOOP
    IF NOT EXISTS (SELECT 1 FROM AD_Process_Access
                   WHERE AD_Process_ID = v_process_id AND AD_Role_ID = v_grant.AD_Role_ID) THEN
      INSERT INTO AD_Process_Access (AD_Process_ID, AD_Role_ID, AD_Client_ID, AD_Org_ID,
          IsActive, Created, CreatedBy, Updated, UpdatedBy, IsReadWrite, AD_Process_Access_UU)
      VALUES (v_process_id, v_grant.AD_Role_ID, 0, 0,
          'Y', now(), 0, now(), 0, v_grant.IsReadWrite, md5(random()::text || clock_timestamp()::text)::uuid);
      v_granted := v_granted + 1;
    END IF;
  END LOOP;

  -- 2) + 4) Tab writable only while not processed, no manual inserts
  UPDATE AD_Tab
  SET IsReadOnly = 'N', ReadOnlyLogic = '@Processed@=Y', IsInsertRecord = 'N',
      Updated = now(), UpdatedBy = 0
  WHERE AD_Tab_ID = v_tab_id;

  -- 3) Keep every other field locked
  UPDATE AD_Field
  SET IsReadOnly = 'Y', Updated = now(), UpdatedBy = 0
  WHERE AD_Tab_ID = v_tab_id
    AND AD_Column_ID <> v_column_id
    AND (IsReadOnly IS DISTINCT FROM 'Y');
  GET DIAGNOSTICS v_locked = ROW_COUNT;

  -- 5) Button always shown, editable state comes from the tab
  UPDATE AD_Field
  SET DisplayLogic = NULL, IsReadOnly = 'N', Updated = now(), UpdatedBy = 0
  WHERE AD_Tab_ID = v_tab_id AND AD_Column_ID = v_column_id;

  RAISE NOTICE 'Process %: granted to % new role(s). Tab %: IsReadOnly=N, ReadOnlyLogic=@Processed@=Y, IsInsertRecord=N. Pinned % other field(s) read-only. Button DisplayLogic cleared.',
      v_process_id, v_granted, v_tab_id, v_locked;
END $$;

SELECT register_migration_script('202612101000_RevPrepPaySelEnableButton_postgresql.sql') FROM dual
;
