# SDR UAT → Prod migration scripts

See `docs/SDR_UAT_to_Prod_Migration_Plan.md` for the overall plan and `docs/SDR_Migration_Progress.md` for where things stand. These scripts are **read-only** except 06c
(they only create session TEMP tables). Run them in DBeaver with **Execute script (Alt+X)**.

| # | Run on | Script | What you get |
|---|---|---|---|
| 1 | UAT | `01_UAT_dictionary_inventory.sql` | R1 menu-name check · R2 what goes into the pack-outs · R3 role access · R4 data tables + row counts · R5/R6 paste lines |
| 1 | Prod | `01_PROD_dictionary_check.sql` ← paste R5 | Each object: OK / MISSING / CLASH (same name, other UUID) |
| 1b | Prod | `01b_PROD_data_check.sql` ← paste R6 | Each table: SAME / DIFFERENT / NO TABLE IN PROD DB (decides which reference data to copy) |
| 2 | UAT | `02_UAT_mailtext.sql` | M1 templates with their URLs/emails · M2 paste lines · M3 2Pack Data statements |
| 2 | Prod | `02_PROD_mailtext_check.sql` ← paste M2 | SAME / TEXT DIFFERS / MISSING / CLASH, plus templates only in Prod |
| 2c | UAT | `filled/02c_UAT_mailtext_packout_FILLED_20261130.sql` | The mail template pack-out: 1 Data line, the 25 templates that are missing in Prod or differ (System) |
| 3 | UAT | `03_UAT_sysconfig.sql` | Paste lines (all AD_SysConfig rows for System + tenant) |
| 3 | Prod | `03_PROD_sysconfig_compare.sql` ← paste | Differences with a suggested `fix_sql` per row. Review rows marked `check_first` before running anything |
| 4 | both | `04_BOTH_code_uuid_check.sql` | Every UUID hard-coded in the SDR code: found / NOT FOUND |
| 5 | both | `05_BOTH_misc_checks.sql` | One-off scripts applied? Doc sequences, schedulers, roles, entity types |
| 6a | UAT | `06a_UAT_refdata_rows.sql` | Every row (UUID + Value/Name) of the reference tables that differ partly |
| 6b | Prod | `06b_PROD_refdata_rows_check.sql` ← paste A2 | Per row: IN PROD / MISSING / SAME KEY, OTHER UUID |
| 6d | UAT | `06d_UAT_wf_missing_rows.sql` (UUIDs already filled in) | Which workflow header each missing ZZ_WF_* row belongs to |
| 6c | UAT | `06c_UAT_missing_rows_packout.sql` ← paste B3 | **Writes** a helper table on UAT; gives the 2Pack Data lines that select only the missing rows |
| 7 | UAT | `filled/07_UAT_fingerprints_FILLED_20261130.sql` (UUIDs from the 01 PROD result filled in) | U2 paste lines: a fingerprint of every SDR dictionary object incl. fields, process params, info columns · U3 view SQL · U4/U5 details of missing columns and clashing messages |
| 7 | Prod | `07_PROD_fingerprint_compare.sql` ← paste U2 | Each object: OK / DIFFERS (which attributes) / MISSING / PROD ONLY · physical check of missing columns |
| 8 | Prod | `08_PROD_create_wsp_atr_infowindow_v.sql` | **Not needed** (09 V1: the view is identical on both). Kept for reference: writes (DDL) and creates the `zz_wsp_atr_infowindow_v` view |
| 9 | both | `09_BOTH_differs_values.sql` | Actual values + last changed by/when for the 28 objects 07 marked DIFFERS · view definition md5 |
| 10 | UAT | `filled/10_UAT_dictionary_packout_FILLED_20261130.sql` | The dictionary pack-out: 6 Data detail lines (74 objects by UUID) to enter in Pack Out as System |
| 11 | Prod | `filled/11_PROD_packin_precheck_FILLED_20261130.sql` (generated from the 3 zips) | Every record in the packs: UPDATE / NEW / CLASH; every UUID the packs point to outside themselves: OK / MISSING. Run before any pack-in |
| 12 | UAT + Prod | `filled/12_BOTH_precheck_fixes_FILLED_20261130.sql` | Fixes for 11: extra AD_Element detail for the dictionary pack, a 4-row line-role SQL for the ref data pack, and checks |
| 13 | Prod | `13_PROD_doc_sequences.sql` | Creates the 5 DocumentNo sequences Prod lacks (Org Transfer, Temp Branch T9, Temp Org T0, WSP-ATR Extension, Extension Batch) |
| 14 | Both | `14_BOTH_value_lookup_check.sql` | Processes, SysConfig and messages the code finds by name instead of UUID (04 does not cover these) |
| 15 | Both | `15_BOTH_wsp_submission_checks.sql` | Verify query reasons (process parameters) and the parent/child data behind the WSP-ATR Submissions buttons |
| 16 | Both | `16_BOTH_query_reason_displaylogic_fix.sql` | Fix: query-reason params use `@Approve:N@` / `@Recommend:N@` / `@Verify:N@` so they show on Verify = No (then Cache Reset + re-login) |
| 17 | Prod | `17_PROD_hide_broken_lookups.sql` | **Writes.** Hides BP (MQA) tabs and single fields whose lookup table (Learner / QA allocation module) is not on Prod, so windows stop throwing the `getLookup_TableDir` NPE. R1 re-activates them |

**Pasting:** in the UAT result, click the `paste_line` column header, press Ctrl+C, then paste between the
`PASTE HERE` markers in the Prod script. If the result shows "200 rows (more…)", press **Fetch all rows** first.

**After the migration:** run 01 (Prod side), 02 (Prod side), 03 (Prod side) and 04 again. You should see
no MISSING rows, and 04 on Prod should match 04 on UAT.

Tenant ID 1000000 is hard-coded (same on UAT and Prod).
