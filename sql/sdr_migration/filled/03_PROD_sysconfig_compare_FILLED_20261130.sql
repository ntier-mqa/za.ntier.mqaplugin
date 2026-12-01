-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 3, Prod side   |   System Configurator   |   FILLED 2026-11-30 (218 UAT rows)
--
-- Paste result of 03_UAT_sysconfig.sql where it says PASTE HERE. Read-only: it only SHOWS
-- fix statements in the fix_sql column. Nothing is changed until you copy and run them yourself.
--
-- Compared on Name + Tenant + Organisation.
--   S1  Rows that differ (status <> SAME), with a suggested fix_sql per row
--   S2  Rows that exist only in Prod (for information)
--
-- status:
--   MISSING IN PROD     fix_sql = INSERT with the UAT UUID
--   VALUE DIFFERS       fix_sql = UPDATE to the UAT value
--   UUID DIFFERS        same value, different UUID. Only matters when the code looks the row up by
--                       UUID (the WSP-ATR extension default CC, 84fc2f79-...). fix_sql sets the UAT UUID.
--   VALUE+UUID DIFFER   both of the above
--   SAME                not shown
--
-- check_first = 'YES' marks values that are usually environment-specific: URLs, hosts, paths,
-- email addresses / CC lists, IDs, credentials. Do NOT run fix_sql for those blindly - decide the
-- Prod value. For *_USER_ID / *_ROLE_ID keys the UAT ID is translated to the Prod record with the
-- same UUID (column prod_value_suggested); if that's empty, the user/role doesn't exist in Prod.
--
-- The INSERTs use nextval('ad_sysconfig_sq'), the native sequence, same as the other scripts in sql/.
-- Run the fix statements you keep inside BEGIN; ... COMMIT; and clear the cache afterwards
-- (Cache Reset, or restart) so the server picks up the new values.
-- =====================================================================================

DROP TABLE IF EXISTS sdr_sc;
CREATE TEMP TABLE sdr_sc AS
SELECT * FROM (VALUES
-- ===== PASTED (result of 03_UAT_sysconfig.sql) =====
  ('2PACK_COMMIT_DDL', 'N', 'If set to Y 2Pack tries to behave in PostgreSQL same as with Oracle - committing before and after DDL statements', 'S', 0, 0, '112f7659-c30f-45df-a505-ba85c4b6f83a', 'Y', NULL, NULL)
, ('2PACK_HANDLE_TRANSLATIONS', 'Y', 'Define if 2pack handle translations or not', 'S', 0, 0, '6353ef79-9421-484d-abae-0b5a1e284b1e', 'Y', NULL, NULL)
, ('AD_CHANGELOG_SAVE_UUID', 'B', 'Save the AD_ChangeLog.Record_UU ->  B | Just for UUID based tables , A | Always , U | just UUID not ID', 'S', 0, 0, '32161230-22c9-43eb-a327-f3b4841eeace', 'Y', NULL, NULL)
, ('ADDRESS_SAVE_REQUEST_RESPONSE_LOG', 'N', NULL, 'S', 0, 0, '070c9a65-7c15-4ed5-9239-d47902a78ca4', 'Y', NULL, NULL)
, ('ADDRESS_VALIDATION', ' ', 'Enable address validation by country codes  - separated by semicolons', 'C', 0, 0, '1177c897-f05f-422e-9799-a1bf3394bc63', 'Y', NULL, NULL)
, ('ALERT_SEND_ATTACHMENT_AS_XLS', 'Y', 'Send alert results as Excel attachments', 'C', 0, 0, '70678d80-170c-4bbd-af3d-f76e1a49ee20', 'Y', NULL, NULL)
, ('ALLOCATION_DESCRIPTION', '@#AD_User_Name@', 'Description of allocation generated through the Allocation (manual) form', 'C', 0, 0, '3a12099d-4449-43ee-b8b2-5738a7c96d94', 'Y', NULL, NULL)
, ('ALLOW_APPLY_PAYMENT_TO_CREDITMEMO', 'N', 'Allow applying payment to a credit memo', 'C', 0, 0, '4731096e-6ed8-4bc8-85d1-43d9caf8a2f8', 'Y', NULL, NULL)
, ('ALLOW_OVER_APPLIED_PAYMENT', 'N', 'Allow a payment to be over applied to an invoice', 'C', 0, 0, '52933d5d-d70d-432a-9d4b-037a2d940b85', 'Y', NULL, NULL)
, ('ALLOW_REVERSAL_OF_RECONCILED_PAYMENT', 'Y', 'Y/N - Define if user is allow to reverse a payment that have been reconciled', 'C', 0, 0, '3c4b2107-ee12-44f4-9adb-1a4acbdac692', 'Y', NULL, NULL)
, ('ALogin_ShowDate', 'N', 'Defaulted to Y. If value changed to N, date field is not displayed on role window.', 'S', 0, 0, '54085add-8245-4bfe-a978-3583bbe2cc2a', 'Y', NULL, NULL)
, ('ALogin_ShowOneRole', 'N', 'Show Role List Box when there is just one role to select', 'S', 0, 0, '6e3f09c2-5a4b-45b3-a8f8-bbedb039b753', 'Y', NULL, NULL)
, ('APPLICATION_URL', 'https://mqauat.thruhere.net/webui/index.zul', 'Server URL to generate zoom for a record. When empty, or using the value USE_HARDCODED, the system generates an URL with current protocol, server name, port, context', 'C', 0, 0, 'a69f35d6-3bbf-4eb6-81b6-d38be345f89c', 'Y', NULL, NULL)
, ('ATTACH_NOTIFY_2PACK', 'N', 'Attach result of the Pack In process', 'C', 0, 0, '93fc36ae-5df0-4cd1-aff0-1f299d856d88', 'Y', NULL, NULL)
, ('AUTO_ASSIGN_ROLE_TO_CREATOR_USER', 'N', 'Defines if a role is assigned to the creator user when creating a new role ', 'C', 0, 0, 'dc4be8d1-a164-4e6d-8e02-be6c498d1669', 'Y', NULL, NULL)
, ('AUTOMATIC_PACKIN_FOLDERS', 'migration;', 'List of folders separated by semicolon (;) - allowed is .zip file or folder containing .zip files (recursive) - filename notation yyyymmddHHMM_ClientValue_InformationalDescription.zip', 'S', 0, 0, '5468245a-0bb1-4357-b293-2ffb81c7cf2d', 'Y', NULL, NULL)
, ('AUTOMATIC_PACKIN_INITIAL_DELAY', '120', 'Delay in seconds to start applying the external automatic packin - see AUTOMATIC_PACKIN_FOLDERS', 'S', 0, 0, '7db52ef2-ce9e-4989-b583-b64429fca5c8', 'Y', NULL, NULL)
, ('AUTOMATIC_PACKIN_PROCESSING', 'AUTOMATIC_PACKIN_PROCESSING', NULL, 'S', 0, 0, 'cba425fc-4e0e-4a45-bc14-281a98a52c81', 'Y', NULL, NULL)
, ('AUTOMATIC_PACKIN_RETRIES', '5', NULL, 'S', 0, 0, '49244d58-3306-4a38-9458-7fa8616214c2', 'Y', NULL, NULL)
, ('AUTOMATIC_PACKIN_TIMEOUT', '120', NULL, 'S', 0, 0, '2dd1b89a-936e-47aa-b7e6-3b66649ed224', 'Y', NULL, NULL)
, ('BACKGROUND_JOB_ALLOWED', 'Y', NULL, 'C', 0, 0, 'feb88039-2fe8-47e5-a7be-c3a634674f0b', 'Y', NULL, NULL)
, ('BACKGROUND_JOB_BY_DEFAULT', 'N', NULL, 'C', 0, 0, 'f2fd6f9b-d8bb-4ade-9857-78ba68951776', 'Y', NULL, NULL)
, ('BACKGROUND_JOB_MAX_IN_SYSTEM', '20', NULL, 'S', 0, 0, '0a24332e-a83a-465a-903f-6f3d7caea306', 'Y', NULL, NULL)
, ('BACKGROUND_JOB_MAX_PER_CLIENT', '10', NULL, 'C', 0, 0, 'd2d149e8-e642-4691-8ed3-8a875ee9b1ed', 'Y', NULL, NULL)
, ('BACKGROUND_JOB_MAX_PER_USER', '5', NULL, 'C', 0, 0, 'b0697150-68d7-4cfe-b103-f626db07793a', 'Y', NULL, NULL)
, ('BANK_STATEMENT_POST_WITH_DATE_FROM_LINE', 'Y', 'Setting it to Y can lead to potential issues if a bank statement cover several periods (see https://idempiere.atlassian.net/browse/IDEMPIERE-480 and https://idempiere.atlassian.net/browse/IDEMPIERE-1104)', 'C', 0, 0, '2c5f249e-2e08-4e02-a390-f7573443e0fe', 'Y', NULL, NULL)
, ('BPARTNER_QUICK_ENTRY_OPTIONAL_LOCATION_TABLES', 'C_Payment', 'Comma separated list of tables where business partner location is optional for quick entry of business partner record', 'C', 0, 0, '17facb7e-bab8-4c92-a6c6-e7db0ae427a1', 'Y', NULL, NULL)
, ('CALENDAR_ALTERNATE_TIMEZONE', 'Pacific Time=PST', 'Alternate time zone to show in Calendar window. It can be defined as one zone or several zones separated by comma. A zone is defined by a title =timezone, title is shown in the calendar, and the timezone must conform to timezone standard. If set empty (a ', 'C', 0, 0, '25fad374-325e-4f62-a00b-84f76e81d3a9', 'Y', NULL, NULL)
, ('CASH_AS_PAYMENT', 'Y', 'Record Cash as a Payment (True) or Cash Journal (False)', 'C', 0, 0, 'f8bfa95e-acff-4dbc-ae05-2a2198a95011', 'Y', NULL, NULL)
, ('CHANGE_PASSWORD_MUST_DIFFER', 'Y', 'New password must differs from the old password', 'S', 0, 0, '13b5a576-7b91-471b-8b40-05589dd585f7', 'Y', NULL, NULL)
, ('CHART_MIN_WIDTH_3_PERIOD', '230', NULL, 'C', 0, 0, '7476f049-f648-4e25-8ab6-f975e5d0a875', 'Y', NULL, NULL)
, ('CHART_MIN_WIDTH_6_PERIOD', '320', NULL, 'C', 0, 0, '16da07e3-5862-4cbd-9dd5-78f4e3095905', 'Y', NULL, NULL)
, ('CHECK_CREDIT_ON_CASH_POS_ORDER', 'Y', 'Check credit on Cash POS Order', 'O', 0, 0, 'e330d24b-896a-4556-b7e0-1749bcbc0a69', 'Y', NULL, NULL)
, ('CHECK_CREDIT_ON_PREPAY_ORDER', 'Y', 'Check credit on Prepay Order', 'O', 0, 0, '692041cf-05c0-49ef-b340-be24bf7acf57', 'Y', NULL, NULL)
, ('CLIENT_ACCOUNTING', 'Q', 'Enable client Accounting -> D - Disabled (default) / Q - Queue (enabled to post by hand - queue documents for posterior processing) / I - Immediate (immediate post)', 'C', 0, 0, '956505a7-01cf-411b-aca7-b6fbbd19fe06', 'Y', NULL, NULL)
, ('DASHBOARD_LAYOUT_ORIENTATION', 'R', 'C - columns (vertical layout) / R - rows (horizontal layout)', 'C', 0, 0, '4de26350-c352-4552-87be-44abe331f821', 'Y', NULL, NULL)
, ('DEFAULT_ENTITYTYPE', 'U', 'Set the default for EntityType columns and parameters - useful when working on a plugin with a different EntityType than U', 'S', 0, 0, '5dd403ad-a926-4e38-a058-b9b6b1ea052e', 'Y', NULL, NULL)
, ('DICTIONARY_ID_COMMENTS', 'I forgot to set the DICTIONARY_ID_COMMENTS System Configurator', 'Comment to reserve the system sequences (MSequence)', 'S', 0, 0, 'ad6cedc0-1e2a-4b16-8fd3-7dd6e38f9e01', 'N', NULL, NULL)
, ('DICTIONARY_ID_PASSWORD', '9Rabab8c', 'Password to get the system sequences (MSequence)', 'S', 0, 0, '6bce22f8-43ef-41a6-ae75-97e678f220eb', 'Y', NULL, NULL)
, ('DICTIONARY_ID_USE_CENTRALIZED_ID', 'Y', 'Flag to indicate if we use centralized ID approach or not', 'S', 0, 0, 'f146ee48-5c02-4c8c-a3dd-05409eb069f7', 'Y', NULL, NULL)
, ('DICTIONARY_ID_USER', 'globalqss', 'User (sourceforge developer) to get the system sequences (MSequence)', 'S', 0, 0, '04683166-6a90-4a4d-b6d9-62acf326698e', 'Y', NULL, NULL)
, ('DICTIONARY_ID_WEBSITE', 'http://developer.idempiere.com/cgi-bin/get_ID', 'Website where the system sequences are found (MSequence)', 'S', 0, 0, 'e7bb2274-cfbe-41d2-97ab-72bd90141e5e', 'Y', NULL, NULL)
, ('DOCACTIONBUTTON_SHOWACTIONNAME', 'N', 'Show Action Name on DocAction button', 'C', 0, 0, 'ee66f3e4-8fed-4591-97dd-ae1ba1219fdc', 'Y', NULL, NULL)
, ('DPViews_ShowInfoAccount', 'Y', 'If role allow it, you can access to Info Account from DP Views dashboard', 'C', 0, 0, '3fca6e48-6809-4ede-8d73-16de172a9e1f', 'Y', NULL, NULL)
, ('DPViews_ShowInfoSchedule', 'Y', 'If role allow it, you can access to Info Schedule from DP Views dashboard', 'C', 0, 0, 'ee06e3d0-b424-4bbb-a34b-654563da6c72', 'Y', NULL, NULL)
, ('EMAIL_NOTIFY_2PACK', ' ', 'EMail to get 2Pack Notifications', 'C', 0, 0, '12ab33a5-4129-4d5b-9066-dbdbc20df816', 'Y', NULL, NULL)
, ('EMAIL_SERVER_START_ENABLED', 'Y', 'Enabled the "Send Email" feature upon server startup', 'S', 0, 0, '79350426-5d2c-4b95-b9f0-ec9de2363a2d', 'Y', NULL, NULL)
, ('EMAIL_TEST_MAILTEXT_ID', '0', 'Mail template used by EMailTest process (see https://idempiere.atlassian.net/browse/IDEMPIERE-4359) ; if 0, content of email is hardcoded', 'C', 0, 0, '44d88d3b-d74a-43ca-b9b7-1ba8c0255dda', 'Y', NULL, NULL)
, ('ENABLE_PAYMENTBOX_BUTTON', 'Y', 'Defines if the payment button besides the payment rule is shown or not', 'C', 0, 0, 'e367e204-35ca-4838-ad2a-cc096023add4', 'Y', NULL, NULL)
, ('ENABLE_SSO', 'N', 'Enable SSO Authentication Login', 'S', 0, 0, '51cf2755-a4cb-49bf-b08e-c1ef54c1e0f8', 'Y', NULL, NULL)
, ('ENABLE_SSO_IDEMPIERE_MONITOR', 'N', 'Enable SSO Authentication Login for iDempiere Monitor', 'S', 0, 0, 'b9ab5ead-5743-4b62-aaab-6c3ae9d969ac', 'Y', NULL, NULL)
, ('ENABLE_SSO_OSGI_CONSOLE', 'N', 'Enable SSO Authentication Login for Felix Web Console', 'S', 0, 0, '063c3226-5c7f-40af-ba8d-d594a4ca469c', 'Y', NULL, NULL)
, ('EXPORT_BLOB_COLUMN_FOR_INSERT', 'Y', 'include blob column when export record using sql insert script option', 'C', 0, 0, 'c63dc8f1-c098-4f93-b84a-0897c0cf9c6a', 'Y', NULL, NULL)
, ('FEEDBACK_EMAIL_TO', 'support@ntier.co.za', NULL, 'S', 0, 0, '52a69230-e466-49de-9aa4-c088059e887c', 'Y', NULL, NULL)
, ('FINACE_ROLES', '1000003,1000002', NULL, 'C', 0, 0, 'ec52ce0b-98f7-42e5-b5ab-7df2a3172f6b', 'Y', NULL, NULL)
, ('FINANCE_ROLES_FOR_CREATE', '1000003,1000002,1000007', NULL, 'C', 0, 0, '3f25b915-1b7e-47c9-874a-b43c0f511c72', 'Y', NULL, NULL)
, ('FORCE_POSTING_PRIOR_TO_PERIOD_CLOSE', 'Y', 'Force posting prior to period close', 'C', 0, 0, '53851066-a2fa-401e-8655-dc86c91d3241', 'Y', NULL, NULL)
, ('FORM_SQL_PROCESS_ALLOWED_KEYWORDS', 'ALTER,ANALYZE,COMMENT,CREATE,DELETE,DROP,GRANT,INSERT,REINDEX,REVOKE,SET,UPDATE,TRUNCATE,VACUUM', 'Comma separated list of commands allowed in the SQL Process form', 'S', 0, 0, '52f9e30d-4a15-4a63-890c-c338e9f20f61', 'Y', NULL, NULL)
, ('FORM_SQL_QUERY_ALLOWED_KEYWORDS', 'SELECT,WITH,SHOW', 'Comma separated list of commands allowed in the SQL Query form', 'S', 0, 0, 'acf9acf7-5cf5-4820-b4ec-57c7c6f205db', 'Y', NULL, NULL)
, ('FORM_SQL_QUERY_LOG_ISSUE', 'Y', 'Defines if the queries executed in SQL Query form are logged in System Issue', 'S', 0, 0, '22f9e2e0-c70b-4412-b7d0-57ba0eac3dcc', 'Y', NULL, NULL)
, ('FORM_SQL_QUERY_MAX_RECORDS', '500', 'Maximum number of records to be queried in the SQL Query form', 'S', 0, 0, '24ec1a60-1032-4d35-afcb-693835d6405b', 'Y', NULL, NULL)
, ('FORM_SQL_QUERY_TIMEOUT_IN_SECONDS', '120', 'Timeout in seconds to execute queries in the SQL Query form', 'S', 0, 0, 'd6dad71b-f369-47f4-8fbb-c66a87131073', 'Y', NULL, NULL)
, ('FROM_EMAIL_USER_ID', '1000011', 'From Email User ID For MQA', 'S', 0, 0, '9448001a-ad0d-4abf-9a03-dea22eecd8f2', 'N', '11e72e68-6aee-441b-be2f-a56f95aff33b', 'ERP')
, ('GLOBAL_MAX_QUERY_RECORDS', '100000', 'Maximum number of records allowed to search in a window, can be overriden per Role or  Tab', 'C', 0, 0, '840fb67c-4609-41f2-9e20-e0ea9d839065', 'Y', NULL, NULL)
, ('GLOBAL_MAX_REPORT_RECORDS', '100000', 'Max number of records allowed in a report', 'C', 0, 0, '7030640a-1aa7-4ac7-a894-b4fe0dfde530', 'Y', NULL, NULL)
, ('GRIDTABLE_INITIAL_COUNT_TIMEOUT_IN_SECONDS', '1', 'Timeout for the initial count on windows', 'C', 0, 0, '5fae1af7-74ca-41d8-bbd3-d506c6c23b6a', 'Y', NULL, NULL)
, ('GRIDTABLE_LOAD_TIMEOUT_IN_SECONDS', '30', 'Load timeout for GridTable', 'C', 0, 0, '0a5a3606-f25d-4ab2-9e50-a75e50dc931a', 'Y', NULL, NULL)
, ('HTML_REPORT_MINIFY', 'Y', 'Enable/disable minification on HTML Reports', 'C', 0, 0, '9f3e162c-653e-4f45-9b1c-8151caf0945e', 'Y', NULL, NULL)
, ('HTML_REPORT_THEME', '/', 'Name of optional theme for HTML reports on webui', 'C', 0, 0, '638bd8a9-e72c-45f3-877c-f6f2ffa8453e', 'Y', NULL, NULL)
, ('IBAN_VALIDATION', 'Y', 'Enables the validation of IBAN fields', 'C', 0, 0, '1b324142-ae32-4cff-9ea9-792df3e4d142', 'Y', NULL, NULL)
, ('IDENTIFIER_SEPARATOR', '_', 'Separator for the fields that compose an identifier on lookup boxes', 'C', 0, 0, '3139dada-425f-42ea-8840-3080e88aa5e2', 'Y', NULL, NULL)
, ('INFO_DEFAULTSELECTED', 'N', 'Info windows - Specify if the records should be checked(selected) by default (multi selection mode only)', 'C', 0, 0, 'f1c83e1e-cd75-470d-a058-0b596557e8e2', 'Y', NULL, NULL)
, ('INFO_DOUBLECLICKTOGGLESSELECTION', 'N', 'Info Window - True if double click on a row toggles if row is selected (multi selection mode only)', 'C', 0, 0, '56e2fe32-5615-4d46-ba3d-89334f93c1f1', 'Y', NULL, NULL)
, ('INFO_PRODUCT_SHOW_PRODUCTS_WITHOUT_PRICE', 'N', 'Show products without price in Info Product window', 'C', 0, 0, '23e1f806-a084-4379-83ea-182dab696126', 'Y', NULL, NULL)
, ('INTER_SETA_TRANSFER_FROM_MQA_DEFAULT_CC', 'submissions@mqa.org.za,Phoku.L@dhet.gov.za', 'Default CC for the mails sent on complete of Inter SETA Transfer from MQA', 'S', 0, 0, 'faea58a4-be6b-493b-82cb-529313ee9460', 'Y', NULL, NULL)
, ('INTER_SETA_TRANSFER_TO_MQA_DEFAULT_CC', 'submissions@mqa.org.za', 'Default CC for the mails sent on complete of Inter SETA Transfer to MQA', 'S', 0, 0, '6d07a6fb-1243-4a70-897d-f2c7d3862a7e', 'Y', NULL, NULL)
, ('Invoice_ReverseUseNewNumber', 'Y', 'Allows you to choose to use a new number for the reversed invoice.', 'C', 0, 0, 'ad970e0a-320f-4a37-9430-d1f2c02e0c46', 'Y', NULL, NULL)
, ('JASPER_SWAP_MAX_PAGES', '100', 'Max number of pages to keep in memory when rendering a jasper report', 'S', 0, 0, '2f885a17-b05f-4744-a617-20e8449c22df', 'Y', NULL, NULL)
, ('LABEL_AUTOMATIC_COLOR', 'Y', 'Y/N - Define if the application will automatically colorize labels, even if not assigned to a CSS style', 'C', 0, 0, '10c6845f-9ce8-4ad7-8588-cda60416a2a5', 'Y', NULL, NULL)
, ('LASTRUN_RECORD_COUNT', '5', NULL, 'C', 0, 0, '9b2426cb-b513-4199-b835-016cbc34a24f', 'Y', NULL, NULL)
, ('LDAP_TYPE', 'NON-OpenLdap', NULL, 'S', 0, 0, '2e182872-5ed1-4c70-b52c-fb5ded478619', 'Y', NULL, NULL)
, ('LEARNER_REGISTRATION_LETTER_CC', 'lpsubmissions@mqa.org.za', 'CC email for the Learner Registration Letter', 'S', 0, 0, '04424e81-ff82-429a-b9c4-2e03815cc107', 'Y', NULL, NULL)
, ('LINEMANAGER', '1000006', NULL, 'S', 0, 0, '04b04523-c45e-423a-a64f-38a0a07f4101', 'Y', NULL, NULL)
, ('LINEMANAGERROLE', '1000006', NULL, 'S', 0, 0, '17c2816e-44b1-4c7f-aa63-83c55a5abc87', 'Y', NULL, NULL)
, ('LOCATION_MAPS_DESTINATION_ADDRESS', '&daddr=', 'Prefix for destination address used by the preferred maps routing service', 'S', 0, 0, '6cfbdc59-f831-45c7-9d5f-80af8b47e2a2', 'Y', NULL, NULL)
, ('LOCATION_MAPS_ROUTE_PREFIX', 'http://maps.google.com/maps?f=d&geocode=', 'URL to indicate the preferred maps routing service', 'S', 0, 0, 'eb976f77-2c66-4035-9bc9-97d02cf9b057', 'Y', NULL, NULL)
, ('LOCATION_MAPS_SOURCE_ADDRESS', '&saddr=', 'Prefix for source address used by the preferred maps routing service', 'S', 0, 0, 'c95d4f1c-2b29-4a26-9f00-e7a0166df853', 'Y', NULL, NULL)
, ('LOCATION_MAPS_URL_PREFIX', 'http://local.google.com/maps?q=', 'URL to indicate the preferred maps service', 'S', 0, 0, 'dfbbf030-bd19-40f3-8150-90acb4cafefd', 'Y', NULL, NULL)
, ('LOCATION_MAX_CITY_ROWS', '7', 'Number of rows to show on city autocomplete feature on Location window', 'S', 0, 0, '827f5591-816a-436f-be15-7c19a39b5734', 'Y', NULL, NULL)
, ('LOGIN_PREFIX_SEPARATOR', '/', 'Define the separator between tenant and user when using login prefix', 'S', 0, 0, '401baee7-ed2b-4c46-89f9-93ba324411b7', 'Y', NULL, NULL)
, ('LOGIN_SHOW_RESETPASSWORD', 'Y', 'Show reset password button on login panel', 'S', 0, 0, '9b0ac996-a542-44e5-9777-a284402a9788', 'Y', NULL, NULL)
, ('LOGIN_WITH_TENANT_PREFIX', 'N', 'Accepted values are (N)o | (A)llow | (F)orce.  WARNING: Before setting Force you must fill properly the login prefixes on all tenants.', 'S', 0, 0, '9e5af823-d8c6-4019-8f0e-a6d894f3a9cb', 'Y', NULL, NULL)
, ('MAIL_DONT_SEND_TO_ADDRESS', 'N', 'For test systems you can set up this key to avoid sending unwanted messages. If combined with MAIL_SEND_BCC_TO_ADDRESS, then it will send messages just to the configured address', 'C', 0, 0, '678852cf-bf78-4644-8cb5-79498785b961', 'Y', NULL, NULL)
, ('MAIL_SEND_BCC_TO_ADDRESS', ' ', 'You can register an e-mail address and all the outgoing mails from the system will be sent BCC there', 'C', 0, 0, 'ebdef833-b08b-4cd6-a250-e1ed7969b636', 'Y', NULL, NULL)
, ('MAIL_SEND_BCC_TO_FROM', 'N', 'When enabled the outgoing mails from Adempiere will be sent BCC to the originating user', 'C', 0, 0, 'fdb25f05-89b2-4621-88e0-a6bff580b8b2', 'Y', NULL, NULL)
, ('MAIL_SEND_CREDENTIALS', 'C', 'From where to get the outgoing credentials for email (U : User / C : Client  / S : System)', 'C', 0, 0, '8a4f70c3-b361-431a-9357-809b9f01abc4', 'Y', NULL, NULL)
, ('MAIL_SMTP_CONNECTIONTIMEOUT', '-1', 'Timeout in milliseconds to wait for SMTP connection, -1 leaves the java default', 'C', 0, 0, '36be68b7-7b4b-4725-9a51-aeb11bb7b699', 'Y', NULL, NULL)
, ('MAIL_SMTP_TIMEOUT', '20000', 'Timeout in milliseconds to send an email', 'C', 0, 0, '66c84808-15eb-4f26-ad23-25d9ea0d96fc', 'Y', NULL, NULL)
, ('MAIL_SMTP_WRITETIMEOUT', '-1', 'Timeout in milliseconds to wait for writing on SMTP connection, -1 leaves the java default', 'C', 0, 0, 'e11d83c4-8500-400a-b9d2-358c30c910fb', 'Y', NULL, NULL)
, ('MANAGER_OPS_SDL_ROLES', '1000004,1000005', NULL, 'C', 0, 0, 'a9eff971-e562-49c1-8385-5f3f4a92ee1d', 'Y', NULL, NULL)
, ('MAX_ACTIVITIES_IN_LIST', '200', 'Max number of activities in list', 'C', 0, 0, '40688467-44aa-4189-b8f6-cf897d61d984', 'Y', NULL, NULL)
, ('MAX_RESULTS_PER_SEARCH_IN_DOCUMENT_CONTROLLER', '3', 'Max results in document controller search (IDEMPIERE-2050)', 'C', 0, 0, '2342e731-5157-42c3-986b-28ed24862694', 'Y', NULL, NULL)
, ('MAX_ROWS_IN_TABLE_COMBOLIST', '10000', 'Maximum number of records in lists (records in Table/TableDirect). WARNING: increasing this value affects heavily performance and memory, use it wisely. Max possible value is 50,000', 'C', 0, 0, '051dafef-b66e-40ec-8a88-215aeb6c0355', 'Y', NULL, NULL)
, ('MAX_TEXT_LENGTH_ON_GRID_VIEW', '60', 'Max length of a text in grid view after wihich it is cut off (IDEMPIERE-3073)', 'C', 0, 0, '092aeedc-22d9-4a70-9c90-d27aa68d47e7', 'Y', NULL, NULL)
, ('MENU_INFOUPDATER_SLEEP_MS', '60000', 'Milliseconds of wait to run the infoupdater class on the menu window', 'C', 0, 0, 'e147b3ea-b27f-4ee7-9151-cd96793877d9', 'Y', NULL, NULL)
, ('MESSAGES_AT_TENANT_LEVEL', 'N', 'Turn it to Y to allow loading of tenant level messages (see IDEMPIERE-5136)', 'C', 0, 0, '6e180e21-59a8-45c0-83c1-35582ae631c5', 'Y', NULL, NULL)
, ('MFA_REGISTERED_DEVICE_EXPIRATION_DAYS', '30', 'Days of expiration for a registered device - if zero then registering device is not allowed', 'C', 0, 0, 'a93e2d8c-c09f-4b99-b0ff-d57420d922a0', 'Y', NULL, NULL)
, ('MFG_ValidateCostsDifferenceOnCreate', 'N', NULL, 'C', 0, 0, '5432f856-85e2-46b8-9095-8c8a73d874e3', 'Y', NULL, NULL)
, ('MFG_ValidateCostsOnCreate', 'N', NULL, 'C', 0, 0, '2bb77e84-41da-48ec-985e-f03223204b1d', 'Y', NULL, NULL)
, ('MQA_REPORT_JRXML_PATH', '/za/co/ntier/wsp_atr/report/jrxmls/', 'Path for the jasper reports', 'C', 0, 0, 'e55e7999-23a4-4c1a-83d4-b9ccccc72f31', 'Y', NULL, NULL)
, ('MROLE_GETDEFAULT_RETURNS_NULL_WHEN_NO_CONTEXT', 'N', 'Martin added the value here for Login registrations', 'S', 0, 0, '87b593b7-8c65-43b5-af54-c7639fcb6154', 'Y', NULL, NULL)
, ('MSEQUENCE_GETNEXT_TIMEOUT', '30', 'Timeout in seconds for getting the next sequence from AD_Sequence table', 'C', 0, 0, '77ad6242-4a80-448b-8385-42453cd831ba', 'Y', NULL, NULL)
, ('ORDER_COLUMNS_TO_COPY_TO_NOT_COMPLETED_INVOICES', 'Description,POReference,PaymentRule,C_PaymentTerm_ID,DateAcct', 'Comma separated list of columns to be copied when changing an order to not completed invoices', 'O', 0, 0, 'afb62005-a8e6-446a-99d1-d268e59ec255', 'Y', NULL, NULL)
, ('PAYMENT_OVERWRITE_DOCUMENTNO_WITH_CHECK_ON_PAYMENT', 'Y', 'Y/N - Define if the payment document number must be overwritten with the check number', 'C', 0, 0, 'cf0ec608-02b5-4ceb-8788-8c8000b2f80c', 'Y', NULL, NULL)
, ('PAYMENT_OVERWRITE_DOCUMENTNO_WITH_CHECK_ON_RECEIPT', 'Y', 'Y/N - Define if the payment (receipt) document number must be overwritten with the check number', 'C', 0, 0, '2da4b736-069b-429d-8d2f-b60835b2c6d7', 'Y', NULL, NULL)
, ('PAYMENT_OVERWRITE_DOCUMENTNO_WITH_CREDIT_CARD', 'Y', 'Y/N - Define if the payment document number must be overwritten with the credit card', 'C', 0, 0, '62c917ce-5263-403c-998d-fcd1995cd9cb', 'Y', NULL, NULL)
, ('PAYMENT_SELECTION_MANUAL_ASK_INVOKE_GENERATE', 'Y', 'Define if the payment selection manual process ask the user to invoke generate payments at the end', 'O', 0, 0, 'f7aa5604-3835-40ef-a9fd-4d7b92b323e5', 'Y', NULL, NULL)
, ('PROCEDURECHECKLISTMUSTBETICKED', ' Choose a policy procedure before the status is changed to ‘in progress’', 'One of the policy procedure checklist must be ticked before the status is changed to ‘in progress’', 'S', 0, 0, '5ad65ffd-1a91-4efd-b1ee-a37587ff1fe8', 'Y', NULL, NULL)
, ('ProductUOMConversionRateValidate', 'Y', 'Enable/disable validation -> The Product UoM needs to be the smallest UoM - Multiplier must be > 0', 'C', 0, 0, 'bdd5d171-c96f-4211-af7d-5d1602513ec3', 'Y', NULL, NULL)
, ('ProductUOMConversionUOMValidate', 'Y', 'Enable/disable validation -> Select the Product UoM as the From Unit of Measure', 'C', 0, 0, '8e2c6d70-749a-45bd-844d-32f30c4db8c0', 'Y', NULL, NULL)
, ('PROJECT_ID_COMMENTS', 'Default comment for updating dictionary', 'Comment to reserve the system sequences (MSequence)', 'S', 0, 0, 'dc11dc70-2b37-4c5c-a805-6bad836d902d', 'N', NULL, NULL)
, ('PROJECT_ID_PASSWORD', 'password_inseguro', 'Password to get the system sequences (MSequence)', 'S', 0, 0, '00827514-e10b-4644-8b3b-61622abf0c76', 'Y', NULL, NULL)
, ('PROJECT_ID_PROJECT', 'TestProject', 'Name of the project you are working on for development', 'S', 0, 0, 'ae4dad94-f87f-4773-8cfd-d0ecf2e8de4f', 'Y', NULL, NULL)
, ('PROJECT_ID_USE_CENTRALIZED_ID', 'N', 'Flag to indicate if we use centralized ID approach or not', 'S', 0, 0, 'a6be0cb3-42a5-4692-ad22-1f476367e4ea', 'Y', NULL, NULL)
, ('PROJECT_ID_USER', 'globalqss', 'User (sourceforge developer) to get the system sequences (MSequence)', 'S', 0, 0, '6cd146af-2736-4cc2-a0df-8203a0627400', 'Y', NULL, NULL)
, ('PROJECT_ID_WEBSITE', 'http://developer.idempiere.com/cgi-bin/get_ID', 'Website where the system sequences are found (MSequence)', 'S', 0, 0, '5d4aaa37-fea1-481a-b5be-7dd3a26adb53', 'Y', NULL, NULL)
, ('QTY_TO_SHOW_FOR_SERVICES', '99999', 'Quantity to show for services in InfoProduct window', 'C', 0, 0, '7cee0a50-6018-4460-9a38-474958c7911f', 'Y', NULL, NULL)
, ('QUICKFORM_PAGE_SIZE', '25', 'Default paging size for Quick Form in zk webui', 'C', 0, 0, '2ae2e737-285e-4cda-82a6-bbe7efce2cb8', 'Y', NULL, NULL)
, ('REAL_TIME_POS', 'N', 'Enable Overwrite of Date on POS generated Invoice. When a POS Order is not completed immediately then on Completion ADempiere generated Invoice (Customer) with Date from the POS Order. In some cases this is not desired.', 'C', 0, 0, '0b04eca7-4a99-4e78-a2a7-13517dd127ec', 'Y', NULL, NULL)
, ('RecentItems_MaxSaved', '50', 'Max number of records to save on recent items table per user/client', 'C', 0, 0, 'a1667887-2010-4b30-a061-60527e19107b', 'Y', NULL, NULL)
, ('RecentItems_MaxShown', '10', 'Max number of records to show on recent items dashboard', 'C', 0, 0, '6f9a8316-b16c-4526-8456-ed1b2eb8777e', 'Y', NULL, NULL)
, ('REPORT_LOAD_TIMEOUT_IN_SECONDS', '120', 'Timeout in seconds when loading a report', 'C', 0, 0, '14e838b1-c25c-400e-b39c-61da9bf92099', 'Y', NULL, NULL)
, ('REPORT_SWAP_MAX_ROWS', '2000', 'Use swap file when report data exceed the number of rows define here. Enter a value of zero or less if you don''t want to use swap file for all reports regarding the number of rows involved', 'S', 0, 0, '794a49c8-c127-4e9c-bb3f-7be83f42aa48', 'Y', NULL, NULL)
, ('SHIPPING_DEFAULT_WEIGHT_PER_PACKAGE', '30', NULL, 'S', 0, 0, '7304ec06-2ad2-4f05-996c-8e764e07a450', 'Y', NULL, NULL)
, ('SHIPPING_SAVE_REQUEST_RESPONSE_LOG', 'N', NULL, 'S', 0, 0, 'c5e0092f-2ead-486e-b8e5-39cf2cacba92', 'Y', NULL, NULL)
, ('SNR_MGR_SDR_ROLE_ID', '092f5ce6-1c9f-4990-a470-a3a07525aa98', NULL, 'C', 0, 0, '6be87ea9-91cb-49b9-863d-ec4081679fb3', 'Y', NULL, NULL)
, ('SSO_SELECT_ROLE', 'Y', 'Show Role Panel When Login With SSO', 'S', 0, 0, '0e1cc248-9f7b-4572-96fd-0270c6a9934b', 'Y', NULL, NULL)
, ('STANDARD_REPORT_FOOTER_TRADEMARK_TEXT', ' ', 'Define the system information to show on report footer', 'C', 0, 0, '79d83d91-f4d8-4118-a22b-7d336deccaea', 'Y', NULL, NULL)
, ('START_VALUE_BPLOCATION_NAME', '0', 'Define the start value for C_BPartner_Location.Name (possible values 0 to 4) - complete definition here http://wiki.idempiere.org/en/System_Configurator_(Window_ID-50006)#START_VALUE_BPLOCATION_NAME', 'O', 0, 0, 'b2616a0f-1438-436c-9b4a-e4032e04ac26', 'Y', NULL, NULL)
, ('SWING_LOGIN_ALLOW_REMEMBER_ME', 'P', 'Allow remember me on swing - allowed values [U]ser / [P]assword / [N]one', 'S', 0, 0, 'b0763992-546d-4299-b394-1b2872989f26', 'Y', NULL, NULL)
, ('SWING_OVERRIDE_TEXT_AREA_BEHAVIOUR', 'N', 'Override Text Area behaviour, ENTER to change value, TAB to focus next, Shift-ENTER for new line', 'C', 0, 0, 'b8634904-e4d1-48da-8b86-cc46d12cb52d', 'Y', NULL, NULL)
, ('SYSTEM_IN_MAINTENANCE_MODE', 'N', 'Define if the system is in manteinance mode.  Y = just advanced roles can log in    /   N = normal operation mode', 'C', 0, 0, '636b9278-5633-4f92-9180-a2eb4f0674b1', 'Y', NULL, NULL)
, ('SYSTEM_INSERT_CHANGELOG', 'N', 'Keep change log for inserts: Y - Yes, N - No, K - just the key _ID', 'C', 0, 0, '0112b04e-a183-4939-91c3-f9cf8f8cdb55', 'Y', NULL, NULL)
, ('SYSTEM_NATIVE_SEQUENCE', 'Y', 'Please use Enable Native Sequence process to enable. Y - Yes Use Native Sequence , N - No Use iDempiere Sequence (AD_Sequence)', 'S', 0, 0, '319d149f-539f-42d6-be54-2bd522913033', 'Y', NULL, NULL)
, ('TAX_LOOKUP_SERVICE', 'org.adempiere.base.DefaultTaxLookup', 'OSGi component name of tax lookup service', 'C', 0, 0, '1161c587-6449-448a-9cb9-2fb600cf2b35', 'Y', NULL, NULL)
, ('TAX_SAVE_REQUEST_RESPONSE_LOG', 'N', NULL, 'S', 0, 0, '0fd186f4-07c7-4c9f-9f61-bdc5b8785b39', 'Y', NULL, NULL)
, ('UPLOAD_TEMP_FILENAME_PREFIX', 'idempiere_', 'Prefix temporary filename for uploaded media', 'C', 0, 0, 'ecc709a7-8c32-4637-861f-9606a9de9751', 'Y', NULL, NULL)
, ('USE_EMAIL_FOR_LOGIN', 'Y', 'Use email for login multitenant, WARNING! Before enabling this please check all your users have email filled', 'S', 0, 0, '70cb7f9b-9993-4f38-a8df-4ce9840af9cf', 'Y', NULL, NULL)
, ('USE_ESC_FOR_TAB_CLOSING', 'N', 'Y - use ESC for closing tabs; N - use Alt+X for closing tabs', 'C', 0, 0, 'a33cec55-070b-41bf-9448-26b797237ee6', 'Y', NULL, NULL)
, ('USER_LOCKING_MAX_ACCOUNT_LOCK_MINUTES', '0', 'Maximum account locking in minutes', 'S', 0, 0, 'd42a65e6-5b90-429f-b8cd-1fb004a890f2', 'Y', NULL, NULL)
, ('USER_LOCKING_MAX_INACTIVE_PERIOD_DAY', '0', 'Maximum inactive period in days', 'S', 0, 0, '04227b57-47e8-4b0c-a401-2cf6b280443d', 'Y', NULL, NULL)
, ('USER_LOCKING_MAX_LOGIN_ATTEMPT', '0', 'Maximum number of login attempts', 'S', 0, 0, 'bbde394f-2529-49ba-b69f-1625627f0027', 'Y', NULL, NULL)
, ('USER_LOCKING_MAX_PASSWORD_AGE_DAY', '30', 'Maximum password age in days', 'S', 0, 0, '320e810f-b63d-4109-9321-917ff9572efb', 'Y', NULL, NULL)
, ('USER_LOCKING_PASSWORD_NOTIFY_DAY', '0', 'Define a period (before password is expired) where a popup will appears to encourage user to change its password', 'S', 0, 0, '92d15407-ddc2-4100-b2ae-bdccca3098d6', 'Y', NULL, NULL)
, ('USER_PASSWORD_HASH', 'N', 'Enable hash passwords, please use Hash Password process to enable', 'S', 0, 0, '569577c3-3bfa-4d0f-a2e3-d98752164667', 'Y', NULL, NULL)
, ('VALIDATE_MATCHING_PRODUCT_ON_SHIPMENT', 'Y', 'Validate if the product on shipment line must match the same product on order line  (Y/N)', 'C', 0, 0, 'f8eb3b4b-a267-409a-ab83-fccdb11c8c88', 'Y', NULL, NULL)
, ('VALIDATE_MATCHING_TO_ORDERED_QTY', 'Y', 'Set this to false (N) to allow material receipt and invoice with quantity more than purchase order quantity.', 'C', 0, 0, 'f473c472-1285-4936-8bb8-2f36f68de12e', 'Y', NULL, NULL)
, ('WEBUI_LOGOURL', '/images/AD10030.png', 'url for the logo in zkwebui', 'S', 0, 0, '32f31f2f-41fc-424c-9c0e-c821192ba1ff', 'N', NULL, NULL)
, ('XLSX_EXPORT_USE_FAST_METHOD', 'Y', 'Defines if exporting to XLSX uses the streaming method (less memory intensive)', 'S', 0, 0, '2d1b3c19-aee1-44d2-8d7e-a3ae7d92086c', 'Y', NULL, NULL)
, ('ZK_ADVANCE_FIND_FILTER_COLUMN_LIST', 'N', 'Y/N - Define if the advance find column list is filter by user input', 'C', 0, 0, 'cc532902-6f11-40e5-962a-e8af896544e0', 'Y', NULL, NULL)
, ('ZK_AUTO_SAVE_CHANGES', 'N', 'Y/N - Define if the application will auto save changes of current tab', 'C', 0, 0, 'f7d6a7ee-7af4-465c-a9c5-21094250c736', 'Y', NULL, NULL)
, ('ZK_AUTO_SAVE_TABS_EXCLUDED', '344,402', 'Comma separated list of tabs (ID or UUID) excluded from the auto save feature', 'C', 0, 0, '7c2fe8a9-c627-465e-a639-d6b051916410', 'Y', NULL, NULL)
, ('ZK_BROWSER_TITLE', 'MQA', NULL, 'S', 0, 0, 'bc1fd78b-f986-4af4-ab36-501a504502f3', 'Y', NULL, NULL)
, ('ZK_BUTTON_STYLE', 'I', 'T-Text, I-Image, IT-Image and Text', 'S', 0, 0, 'c86d55be-3ae7-425e-a828-8f6cb1a6977c', 'Y', NULL, NULL)
, ('ZK_DASHBOARD_CALENDAR_REQUEST_DISPLAY_MODE', 'CSU', 'C - Created by of the request is the logged in user; S - Sales Rep of the request is the logged in user; U - User/Contact of the request is the logged in user', 'C', 0, 0, 'f134d1ed-4101-4582-a3b3-0d2bf5c3577c', 'Y', NULL, NULL)
, ('ZK_DASHBOARD_PERFORMANCE_REFRESH_INTERVAL', '1800000', 'Configuration time interval to update dashboard performance. Count on millisecond and can set at client level. default is 30 minute.  ref:IDEMPIERE-3191', 'C', 0, 0, '32b0db21-6b5c-4483-873a-6c38fd743ab1', 'Y', NULL, NULL)
, ('ZK_DASHBOARD_PERFORMANCE_TIMEOUT', '500', NULL, 'C', 0, 0, '70b3fe79-cbe4-40d5-89b4-a4c5c9c5a845', 'Y', NULL, NULL)
, ('ZK_DASHBOARD_REFRESH_INTERVAL', '60000', 'Milliseconds of wait to run the dashboard refresh on zk webui client', 'S', 0, 0, 'e5485180-6ba8-4ae2-852e-4c2f4adc7d58', 'Y', NULL, NULL)
, ('ZK_DECIMALBOX_PROCESS_DOTKEYPAD', 'Y', 'Defines if numeric entry must treat the dot keypad as decimal separator on language', 'C', 0, 0, 'a6cc348b-d7c9-4af6-a5ae-416b23d9c220', 'Y', NULL, NULL)
, ('ZK_DESKTOP_CLASS', 'org.adempiere.webui.desktop.DefaultDesktop', 'package+classname of zk desktop class', 'S', 0, 0, 'e3395ffa-c0d5-437f-9e9d-aeefc872f5ee', 'Y', NULL, NULL)
, ('ZK_DESKTOP_SHOW_HOME_BUTTON', 'Y', 'Y/N - Define if the Home toolbar button is visible in desktop browser', 'C', 0, 0, '2ff5aab3-79bf-41b7-bbf2-929f9ef3b3d2', 'Y', NULL, NULL)
, ('ZK_DESKTOP_SHOW_TAB_LIST_BUTTON', 'Y', 'Y/N - Define if the Dropdown menu for open tabs is visible in desktop browser', 'C', 0, 0, '7a37f592-1aae-4d13-8648-d8e3e8e88fc0', 'Y', NULL, NULL)
, ('ZK_DESKTOP_TAB_AUTO_SHRINK_TO_FIT', 'N', 'Y/N - Define if each desktop tab will auto shrink in size to fit more tabs on screen. When Y, the dropdown menu for open tabs is visible regardless of the setting for ZK_DESKTOP_SHOW_TAB_LIST_BUTTON', 'C', 0, 0, '0fe51a4e-aa01-4787-8361-94c411c5e74d', 'Y', NULL, NULL)
, ('ZK_DESKTOP_TAB_MAX_TITLE_LENGTH', '30', 'Define the maximum length of desktop tab title.', 'C', 0, 0, 'd658c5ed-c215-4e3d-ba99-cb9e0c005a0f', 'Y', NULL, NULL)
, ('ZK_ERROR_MSG_LIFETIME_MILLISECONDS', '3500', 'Lifetime for the popup error message on windows.  Setting to zero will make the popup stay open and requires manual closing', 'C', 0, 0, '634c3da3-bb6c-4476-8d3f-a158ef36efd1', 'Y', NULL, NULL)
, ('ZK_FIELD_LABEL_ABOVE_INPUT', 'N', 'Y/N - Define that label of AD window field is positioned above the input field instead of to the left.', 'C', 0, 0, '6c4513dc-1ce3-459c-83e1-ef37d5b712b8', 'Y', NULL, NULL)
, ('ZK_FIELD_MOBILE_LABEL_ABOVE_INPUT', 'N', 'Mobile setting for AD window form view. Y/N - Define that label of AD window field is positioned above the input field instead of to the left.', 'C', 0, 0, '2fdfcd6e-6bbd-4c9d-aa6f-fc3fcf232a60', 'Y', NULL, NULL)
, ('ZK_FIELD_MOBILE_SMALL_WIDTH_LABEL_ABOVE_INPUT', 'Y', 'Mobile setting for AD window form view (For width < 500px). Y/N - Define that label of AD window field is positioned above the input field instead of to the left.', 'C', 0, 0, 'b8b48288-1105-4606-8afd-900aca9a729f', 'Y', NULL, NULL)
, ('ZK_FLAT_VIEW_MENU_TREE', 'N', 'Y/N - Define if the application menu tree default to a single level only, flat structure', 'C', 0, 0, '359e0313-663a-4b3a-9a80-d20eea8c3b54', 'Y', NULL, NULL)
, ('ZK_FOOTER_SERVER_DATETIME_FORMAT', ' ', 'This key can change the format that is used on the dates on footer of reports', 'C', 0, 0, '0cefeb0f-2c5c-4d71-87c5-85a23731a6ac', 'Y', NULL, NULL)
, ('ZK_FOOTER_SERVER_MSG', ' ', 'This key allows to change the message that is shown on report footers', 'C', 0, 0, 'a18d519b-eeb6-4ec6-a080-1495ad829dba', 'Y', NULL, NULL)
, ('ZK_GRID_AFTER_FIND', 'N', 'The display mode can swith automatically on grid when the find panel closes', 'C', 0, 0, 'd3d69e9a-47d8-4fe8-80e6-564af031f9e5', 'Y', NULL, NULL)
, ('ZK_GRID_AUTO_HIDE_EMPTY_COLUMNS', 'N', 'Y/N - Auto hide column with empty content', 'C', 0, 0, 'b1bcee77-fbb7-413a-a22b-f250929b3e65', 'Y', NULL, NULL)
, ('ZK_GRID_EDIT_MODELESS', 'Y', 'Grid view will enter in edit mode', 'S', 0, 0, '0c85d139-abd3-4f64-91bf-b14741568a66', 'Y', NULL, NULL)
, ('ZK_GRID_MOBILE_AUTO_HIDE_EMPTY_COLUMNS', 'Y', 'Mobile setting for AD Window Grid View. Y/N - Auto hide column with empty content', 'C', 0, 0, '48242fa8-248e-473b-823d-a6286c44cf2e', 'Y', NULL, NULL)
, ('ZK_GRID_MOBILE_EDITABLE', 'N', 'Mobile setting for AD Window Grid View. Y - Grid is editable. N - Grid is read only, must use form view to make changes.', 'S', 0, 0, 'f70a852c-84df-4de3-82c0-bdc7efda12ef', 'Y', NULL, NULL)
, ('ZK_GRID_MOBILE_LINE_BREAK_AS_IDENTIFIER_SEPARATOR', 'Y', 'Mobile setting for AD Window Grid View. Y - Replace identifier separator with line break. N - Use the configured identifier separator', 'S', 0, 0, '31b780c9-4789-4feb-9f1a-35a87be34c73', 'Y', NULL, NULL)
, ('ZK_GRID_MOBILE_MAX_COLUMNS', '10', 'The max number of columns to show in grid view on mobile screens', 'C', 0, 0, '88547d79-3b61-4648-9a16-1f4e1a14f426', 'Y', NULL, NULL)
, ('ZK_GRID_MOBILE_SHOW_CURRENT_ROW_INDICATOR', 'N', 'Mobile setting for AD Window Grid View. Y - add a column to display the current row indicator. N - no column created for current row indicator', 'S', 0, 0, 'aacc9992-7296-4d0d-b74b-c38f8e0f5a4d', 'Y', NULL, NULL)
, ('ZK_GRID_VIEW_USE_DEFER_RENDERING', 'N', 'Defer row rendering for grid view', 'C', 0, 0, '6a107269-96ba-45f9-9cda-6df7d04c3d3e', 'Y', NULL, NULL)
, ('ZK_INFO_AUTO_COLLAPSED_PARAMETER_PANEL', 'N', 'Y/N. When Set to Y,  Info Window will auto collaped parameter panel after query execution return one or more records.', 'C', 0, 0, '2dd62df4-feac-4f93-8299-a0798a4aed8d', 'Y', NULL, NULL)
, ('ZK_INFO_AUTO_HIDE_EMPTY_COLUMNS', 'N', 'Y/N - Define if info window will auto hide columns with empty content', 'C', 0, 0, '99ba73cd-f64a-418d-bb55-82f4192b1055', 'Y', NULL, NULL)
, ('ZK_INFO_MOBILE_AUTO_COLLAPSED_PARAMETER_PANEL', 'Y', 'Mobile setting for info window. Y/N. When Set to Y,  Info Window will auto collaped parameter panel after query execution return one or more records.', 'C', 0, 0, 'cf80607f-59e7-4fe6-ba9c-77b119cbc4bc', 'Y', NULL, NULL)
, ('ZK_INFO_MOBILE_AUTO_HIDE_EMPTY_COLUMNS', 'Y', 'Mobile setting for info window. Y/N - Define if info window will auto hide columns with empty content', 'C', 0, 0, '0779818b-7672-498c-adca-888fa1731baf', 'Y', NULL, NULL)
, ('ZK_INFO_NUM_PAGE_PRELOAD', '4', 'Default of pages preloaded on Info Windows', 'S', 0, 0, 'f8fee03f-5922-4cf3-bf5a-ce7c5548dcb7', 'Y', NULL, NULL)
, ('ZK_INFO_QUERY_TIME_OUT', '120', 'Query timeout in seconds for info window. 0 means no timeout.', 'C', 0, 0, 'f5953385-1c8a-4df2-92dd-ad46aaeefb8e', 'Y', NULL, NULL)
, ('ZK_LOGIN_ALLOW_REMEMBER_ME', 'N', 'Allow remember me on zkwebui - allowed values [U]ser / [P]assword / [N]one', 'S', 0, 0, 'a1b75300-c1a8-4713-b742-8b090ec52104', 'Y', NULL, NULL)
, ('ZK_MAX_ATTACHMENT_PREVIEW_SIZE', '20000000', 'Max size in bytes for a file to be previewed in attachment window', 'C', 0, 0, 'c1eb659c-2e44-4717-8407-d9075f2436ed', 'Y', NULL, NULL)
, ('ZK_MAX_UPLOAD_SIZE', '50120', 'It specifies the maximum allowed size, in kilobytes, to upload a file from the client. A zero or negative value indicates that there is no limit.', 'S', 0, 0, '6f5a2d67-123a-411e-a218-1c328e963cc4', 'Y', NULL, NULL)
, ('ZK_MOBILE_PAGING_SIZE', '20', 'Default paging size for grid view in mobile screens', 'C', 0, 0, 'b535d0cb-8921-4f84-a1b5-01fb9620779e', 'Y', NULL, NULL)
, ('ZK_PAGING_DETAIL_SIZE', '10', 'Default paging size for detail grid view in zk webui. It can be a single integer, or a list of components separated by semicolon (;). First component is the default, further components are exceptions as pair of [AD_Tab_ID|AD_Tab_UU|AD_TableName]:[size]', 'C', 0, 0, 'e4555557-68a2-4b87-a605-4da79de87644', 'Y', NULL, NULL)
, ('ZK_PAGING_SIZE', '25', 'Default paging size for grid view in zk webui', 'C', 0, 0, '03665f90-1ff0-465c-804a-b08a04f5c2a5', 'Y', NULL, NULL)
, ('ZK_REPORT_FORM_OUTPUT_TYPE', 'PDF', 'Type of output in zkwebui for reports of type form, possible values are PDF, HTML, XLS, CSV, XLSX', 'O', 0, 0, '8c6dc729-6f24-4657-ac35-79a4ac514760', 'Y', NULL, NULL)
, ('ZK_REPORT_FORM_OUTPUT_TYPE', 'PDF', NULL, 'O', 1000000, 0, 'fce49bc0-89bb-46e4-a15c-cf70f4dd2da8', 'Y', NULL, NULL)
, ('ZK_REPORT_JASPER_OUTPUT_TYPE', 'PDF', 'Type of output in zkwebui for jasper reports, possible values are PDF, HTML, XLS, CSV, SSV, XLSX', 'O', 0, 0, '7dbe0a07-d566-419e-9f81-003cf0be6b52', 'Y', NULL, NULL)
, ('ZK_REPORT_ONLY_PRINTFORMAT_LINKEDTO_REPORTVIEW', 'N', 'If set to Yes, print formats will be filtered according to the current report view', 'C', 0, 0, '18e6758b-db72-480e-b832-72080c8f2268', 'Y', NULL, NULL)
, ('ZK_REPORT_TABLE_OPEN_IN_NEW_TAB', 'N', 'If set to ''N'', the report opens in the same tab, if ''Y'', it opens a new tab', 'C', 0, 0, '7d2126fa-f45a-4aeb-ad0f-21c6e096a2c3', 'Y', NULL, NULL)
, ('ZK_REPORT_TABLE_OUTPUT_TYPE', 'HTML', 'Type of output in zkwebui for reports of type table, possible values are PDF, HTML, XLS, CSV, XLSX', 'O', 0, 0, 'd30d1d52-3780-4890-b03a-9e1d7feb5bdd', 'Y', NULL, NULL)
, ('ZK_SEARCH_AUTO_COMPLETE_MAX_ROWS', '500', 'Maximum number of rows to retrieve and display for search field''s autocomplete list', 'C', 0, 0, 'a54d5000-57db-42f7-a910-06ea1e1fd245', 'Y', NULL, NULL)
, ('ZK_SEQ_DEFAULT_VALUE_PANEL', '623', 'Define the order to apply defaults on Info Windows - please check wiki for detailed explanation', 'C', 0, 0, 'bc05e8e6-1a56-4f06-a019-24f42e48d02a', 'Y', NULL, NULL)
, ('ZK_SESSION_TIMEOUT_IN_SECONDS', '-2', 'ZK session timeout.  -2 meaning not set', 'O', 0, 0, '0599feeb-845f-4ccb-a740-94ad04c85d64', 'Y', NULL, NULL)
, ('ZK_THEME', 'iceblue_c', NULL, 'S', 0, 0, '054399ad-3705-411d-b79e-7ec7111888c5', 'Y', NULL, NULL)
, ('ZK_THEME_USE_FONT_ICON_FOR_IMAGE', 'Y', 'Y - Use css font icon instead of image for button, toolbar button and menu, N - Use image', 'S', 0, 0, '29a0d95d-af05-477a-a047-241c350dc8e3', 'Y', NULL, NULL)
, ('ZK_THUMBNAIL_IMAGE_HEIGHT', '100', 'Height of thumbnail image for info window and grid view', 'C', 0, 0, '9ecbe9aa-25e0-4933-ba33-50da6f66875a', 'Y', NULL, NULL)
, ('ZK_THUMBNAIL_IMAGE_WIDTH', '100', 'Width of thumbnail image for info window and grid view', 'C', 0, 0, '27ad8a0d-7ffa-4058-9cae-187ffdfc6dfa', 'Y', NULL, NULL)
, ('ZK_TOOLBAR_SHOW_MORE_VERTICAL', 'Y', 'The extended toolbar for the "Show More" buttons is shown vertical (Y) - or as horizontal extension (N)', 'C', 0, 0, '24aeedc0-24c7-4794-9062-0d0d1631d025', 'Y', NULL, NULL)
, ('ZK_USE_PDF_JS_VIEWER', 'Y', 'Y - Use pdf.js viewer for pdf, N - use browser default viewer for pdf.', 'C', 0, 0, 'b5677027-dde6-4a9d-922b-827849ccd9d4', 'Y', NULL, NULL)
, ('ZOOM_ACROSS_QUERY_TIMEOUT', '5', 'Timeout in seconds for the count queries ran when pushing the button Zoom Across', 'C', 0, 0, 'a1f85478-e2d8-4c78-98ab-283f74e090ec', 'Y', NULL, NULL)

-- =======================================================
) AS v(name, value, description, configurationlevel, ad_client_id, ad_org_id, uu, isactive, ref_uu, ref_name);

DROP TABLE IF EXISTS sdr_sc_cmp;
CREATE TEMP TABLE sdr_sc_cmp AS
SELECT v.*,
       p.ad_sysconfig_id AS prod_id,
       p.value           AS prod_value,
       p.ad_sysconfig_uu AS prod_uu,
       coalesce(pu.ad_user_id, pr.ad_role_id)::text AS mapped_id,
       CASE
         WHEN p.ad_sysconfig_id IS NULL THEN 'MISSING IN PROD'
         WHEN p.value IS DISTINCT FROM v.value AND p.ad_sysconfig_uu IS DISTINCT FROM v.uu THEN 'VALUE+UUID DIFFER'
         WHEN p.value IS DISTINCT FROM v.value THEN 'VALUE DIFFERS'
         WHEN p.ad_sysconfig_uu IS DISTINCT FROM v.uu THEN 'UUID DIFFERS'
         ELSE 'SAME'
       END AS status,
       CASE WHEN v.name ~* '(URL|HOST|SERVER|PATH|DIR|FOLDER|MAIL|SMTP|_CC|_TO$|_ID$|PASSWORD|PWD|TOKEN|SECRET|KEY|DOMAIN|PORT)'
              OR coalesce(v.value, '') ~* '(https?://|@|/opt/|/home/|[a-z]:\\)'
            THEN 'YES' ELSE '' END AS check_first
FROM sdr_sc v
LEFT JOIN ad_sysconfig p ON p.name = v.name
                        AND p.ad_client_id = v.ad_client_id::numeric
                        AND p.ad_org_id = v.ad_org_id::numeric
LEFT JOIN ad_user pu ON v.ref_uu IS NOT NULL AND pu.ad_user_uu = v.ref_uu
LEFT JOIN ad_role pr ON v.ref_uu IS NOT NULL AND pr.ad_role_uu = v.ref_uu;

-- S1 Differences with suggested fixes
SELECT c.status, c.check_first, c.name, c.ad_client_id, c.ad_org_id,
       c.value AS uat_value, c.prod_value,
       CASE WHEN c.ref_uu IS NOT NULL
            THEN coalesce(c.mapped_id, '(no Prod record with UUID ' || c.ref_uu || ' - ' || coalesce(c.ref_name, '') || ')')
       END AS prod_value_suggested,
       c.ref_name AS id_points_to,
       CASE c.status
         WHEN 'MISSING IN PROD' THEN
           format('INSERT INTO AD_SysConfig (AD_SysConfig_ID, AD_Client_ID, AD_Org_ID, IsActive, Created, CreatedBy, Updated, UpdatedBy,'
                  || ' Name, Value, Description, EntityType, ConfigurationLevel, AD_SysConfig_UU)'
                  || ' VALUES (nextval(''ad_sysconfig_sq''), %s, %s, %L, now(), 100, now(), 100, %L, %L, %L, ''U'', %L, %L);',
                  c.ad_client_id, c.ad_org_id, c.isactive, c.name,
                  CASE WHEN c.ref_uu IS NOT NULL THEN coalesce(c.mapped_id, c.value) ELSE c.value END,
                  c.description, c.configurationlevel, c.uu)
         WHEN 'VALUE DIFFERS' THEN
           format('UPDATE AD_SysConfig SET Value = %L, Updated = now(), UpdatedBy = 100 WHERE AD_SysConfig_ID = %s;',
                  CASE WHEN c.ref_uu IS NOT NULL THEN coalesce(c.mapped_id, c.value) ELSE c.value END, c.prod_id)
         WHEN 'UUID DIFFERS' THEN
           format('UPDATE AD_SysConfig SET AD_SysConfig_UU = %L WHERE AD_SysConfig_ID = %s;', c.uu, c.prod_id)
         WHEN 'VALUE+UUID DIFFER' THEN
           format('UPDATE AD_SysConfig SET Value = %L, AD_SysConfig_UU = %L, Updated = now(), UpdatedBy = 100 WHERE AD_SysConfig_ID = %s;',
                  CASE WHEN c.ref_uu IS NOT NULL THEN coalesce(c.mapped_id, c.value) ELSE c.value END, c.uu, c.prod_id)
       END AS fix_sql,
       c.uu AS uat_uu, c.prod_uu
FROM sdr_sc_cmp c
WHERE c.status <> 'SAME'
ORDER BY CASE WHEN c.uu = '84fc2f79-d8a6-4a7e-a167-8c1190d05bf3' THEN 0 ELSE 1 END,
         c.status, c.check_first DESC, c.name;

-- S2 Only in Prod
SELECT p.name, p.value, p.ad_client_id, p.ad_org_id, p.isactive
FROM ad_sysconfig p
WHERE p.ad_client_id IN (0, 1000000)
  AND NOT EXISTS (SELECT 1 FROM sdr_sc v
                  WHERE v.name = p.name AND v.ad_client_id::numeric = p.ad_client_id AND v.ad_org_id::numeric = p.ad_org_id)
ORDER BY p.name;


-- S3 Role references inside values (runs on either DB - run it on UAT too and compare by role name).
--    SNR_MGR_SDR_ROLE_ID holds a role UUID; the others hold comma lists of AD_Role_IDs, which can
--    differ between UAT and Prod.
SELECT s.name, s.value, s.ad_client_id, x.ref, r.ad_role_id, r.name AS role_name, r.ad_role_uu,
       CASE WHEN r.ad_role_id IS NULL THEN 'NOT FOUND' ELSE 'OK' END AS status
FROM ad_sysconfig s
CROSS JOIN LATERAL unnest(string_to_array(replace(s.value, ' ', ''), ',')) AS x(ref)
LEFT JOIN ad_role r ON (x.ref ~ '^[0-9]+$' AND r.ad_role_id = x.ref::numeric)
                    OR (x.ref ~ '^[0-9a-f-]{36}$' AND r.ad_role_uu = x.ref)
WHERE s.ad_client_id IN (0, 1000000)
  AND s.name IN ('SNR_MGR_SDR_ROLE_ID', 'FINACE_ROLES', 'FINANCE_ROLES_FOR_CREATE', 'MANAGER_OPS_SDL_ROLES',
                 'LINEMANAGER', 'LINEMANAGERROLE')
ORDER BY s.name, x.ref;
