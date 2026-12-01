-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 3b (run on PROD)   |   System Configurator fixes
--
-- Result of 03 PROD (2026-11-30): 3 MISSING, 3 VALUE DIFFERS, 0 only in Prod.
--   LEARNER_REGISTRATION_LETTER_CC  INSERT (below). Read by ZZLearnerUtil, value is a live MQA address.
--   MQA_REPORT_JRXML_PATH           skipped: the code default is the same path.
--   SNR_MGR_SDR_ROLE_ID             skipped: UAT holds a role UUID but the code reads it with
--                                   getIntValue, so it never parses. The code then looks the role up
--                                   by name ('Snr Mgr - SDR'), which works the same in Prod.
--   APPLICATION_URL, BANK_STATEMENT_POST_WITH_DATE_FROM_LINE, CLIENT_ACCOUNTING
--                                   keep Prod's values (environment / finance settings, not SDR).
-- After COMMIT: Cache Reset (or restart).
-- =====================================================================================

BEGIN;

INSERT INTO AD_SysConfig (AD_SysConfig_ID, AD_Client_ID, AD_Org_ID, IsActive, Created, CreatedBy, Updated, UpdatedBy,
                          Name, Value, Description, EntityType, ConfigurationLevel, AD_SysConfig_UU)
SELECT nextval('ad_sysconfig_sq'), 0, 0, 'Y', now(), 100, now(), 100,
       'LEARNER_REGISTRATION_LETTER_CC', 'lpsubmissions@mqa.org.za', 'CC email for the Learner Registration Letter',
       'U', 'S', '04424e81-ff82-429a-b9c4-2e03815cc107'
WHERE NOT EXISTS (SELECT 1 FROM AD_SysConfig WHERE Name = 'LEARNER_REGISTRATION_LETTER_CC' AND AD_Client_ID = 0 AND AD_Org_ID = 0);

-- Check: expect 1 row
SELECT name, value, ad_sysconfig_uu FROM AD_SysConfig WHERE Name = 'LEARNER_REGISTRATION_LETTER_CC';

-- Check: the fallback role for the levy-import mail exists (expect 1 row)
SELECT ad_role_id, name, isactive FROM AD_Role WHERE Name = 'Snr Mgr - SDR';

COMMIT;
