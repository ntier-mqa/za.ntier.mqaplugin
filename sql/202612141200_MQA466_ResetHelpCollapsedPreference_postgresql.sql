-- MQA-466: Reset every user's saved help panel setting so the new default applies.
-- The idempiere build now defaults HelpCollapsed to 'Y' (UserPreference.DEFAULT_HELP_COLLAPSED),
-- but users who already have a saved AD_Preference row keep their old value.
-- Deleting those rows makes everyone start collapsed at their next login.
--
-- Only run on a server whose deployed build includes MQA-466; otherwise logins write 'N' back.
-- Logged-in users keep the old value in memory and can re-save it, so run when few users are on.
-- Run the steps one at a time.

-- 1. Preview: saved help panel settings by value
SELECT Value, COUNT(*)
FROM AD_Preference
WHERE Attribute = 'HelpCollapsed'
  AND AD_Window_ID IS NULL AND AD_Process_ID IS NULL
  AND PreferenceFor = 'W'
GROUP BY Value;

-- 2. Backup the whole table
CREATE TABLE t_AD_Preference_bkp_20261214 AS
SELECT * FROM AD_Preference;

-- 3. Check the backup count matches the live count
SELECT (SELECT COUNT(*) FROM t_AD_Preference_bkp_20261214) AS backed_up,
       (SELECT COUNT(*) FROM AD_Preference) AS live;

-- 4. Reset: check the deleted count matches the step 1 total, then COMMIT (or ROLLBACK)
BEGIN;

DELETE FROM AD_Preference
WHERE Attribute = 'HelpCollapsed'
  AND AD_Window_ID IS NULL AND AD_Process_ID IS NULL
  AND PreferenceFor = 'W';

-- COMMIT;
-- ROLLBACK;

-- 5. Verify after logging out and back in: your own row should now be 'Y'
-- SELECT p.Value, p.Updated
-- FROM AD_Preference p
-- WHERE p.Attribute = 'HelpCollapsed' AND p.AD_Window_ID IS NULL AND p.AD_Process_ID IS NULL
--   AND p.AD_User_ID IN (SELECT AD_User_ID FROM AD_User WHERE EMail = '<your email>');

-- RESTORE (only if needed): clear rows re-created since the reset, put the originals back
-- BEGIN;
-- DELETE FROM AD_Preference
-- WHERE Attribute = 'HelpCollapsed'
--   AND AD_Window_ID IS NULL AND AD_Process_ID IS NULL
--   AND PreferenceFor = 'W';
-- INSERT INTO AD_Preference
-- SELECT * FROM t_AD_Preference_bkp_20261214
-- WHERE Attribute = 'HelpCollapsed'
--   AND AD_Window_ID IS NULL AND AD_Process_ID IS NULL
--   AND PreferenceFor = 'W';
-- COMMIT;

-- CLEANUP (once happy with the reset)
-- DROP TABLE t_AD_Preference_bkp_20261214;
