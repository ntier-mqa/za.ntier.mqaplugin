# SDR migration UAT → Prod: progress

Plan: [SDR_UAT_to_Prod_Migration_Plan.md](SDR_UAT_to_Prod_Migration_Plan.md) ·
Scripts: [sql/sdr_migration/](../sql/sdr_migration/README.md)

Legend: ✅ done · 🔄 in progress · ⬜ not started · ⏸ blocked / waiting

## Status at a glance

| # | Step | Status | Date | Notes |
|---|---|---|---|---|
| 0.1 | Back up Prod DB | ✅ | 2026-11-30 | pg_dump -Fc taken on mqaprod-01 (PG 15.10) 20:44 SAST: `~/backups/mqa_prod_pre_sdr_20261130.dump` on the server and a copy in `/home/martin/MQA/SDR Prod Migration/Backups/` (2.4 GB, 15 287 TOC entries, sha256 matches, no errors in log) |
| 0.2 | Deploy current plugin jars to Prod | ✅ | 2026-12-01 | Deployed by user; mqaplugin, webform, webform.resource, api |
| 0.3 | Entity types exist in Prod (05 X5) | ✅ | 2026-11-30 | All 7 identical on both (EXT, MQA Learner, SDR, U, za.co.ntier, za.co.ntier.asset, za.co.ntier.webform), same UUIDs |
| 1.1 | UAT dictionary inventory (01 UAT) | ✅ | 2026-11-29 | All 14 menu items matched after the name fix |
| 1.2 | Prod dictionary check (01 PROD) | ✅ | 2026-11-30 | Almost everything already exists in Prod. Missing: 1 view table + 58 columns, 1 process, 12 list values, 34 messages (+5 under another UUID). See "Dictionary check result" |
| 1.2b | Same-or-changed check (07 UAT → 07 PROD) | ✅ | 2026-11-30 | 3 462 objects: 3 320 OK, 28 DIFFERS, 114 MISSING, 21 PROD ONLY. See "Dictionary pack-out plan" |
| 1.2c | View `zz_wsp_atr_infowindow_v` in Prod | ✅ | 2026-11-30 | Same definition on UAT and Prod (09 V1 md5 bac2a06b… on both). Step 08 not needed |
| 1.2d | Decide the 28 DIFFERS rows (09 on both) | ✅ | 2026-11-30 | All 28 take UAT (7 of them overwrite a newer Prod value). See "DIFFERS decisions" |
| 1.3 | Prod data check (01b PROD) | ✅ | 2026-11-29 | Results below |
| 1.4 | Build pack-outs (dictionary) | ✅ | 2026-11-30 | `SDR_Dictionary_20261130.zip` built (System): the 81 objects + AD_Table ZZ_WSP_ATR_INFOWINDOW_V, and what 2Pack pulled in with its columns (22 elements, 3 references, 1 ref table, 54 more list values). 197 records |
| 1.4b | Pack-in pre-check (11 PROD) | ✅ | 2026-11-30 | Final run on rebuilt zips: K1 0 CLASH (139 NEW / 103 UPDATE + Stats SA 22 108 NEW), K2 all 32 outside refs OK, K3 0 Stats SA rows in Prod. 3 mail templates (WPA CEO Approves, WPA Not Recommended, WPA Officer QA Recommend) match Prod by UUID but have a different name in Prod, so pack-in renames them to UAT's name (UAT wins, per 1.2d) |
| 1.5 | Test pack-in on a Prod copy | ➖ | 2026-11-30 | Skipped by decision (see 6.1); backup 0.1 was the fallback |
| 2.1 | Ref data row check (06a UAT → 06b PROD) | ✅ | 2026-11-29 | Only 13 real rows missing (+ WF question); see decisions |
| 2.2 | Ref data pack-out (06c UAT) | ✅ | 2026-11-30 | `SDR_RefData_20261130.zip` (12 + 1 + 8 rows) and `SDR_RefData_StatssaArea.zip` (22 108 rows), both built in client MQA, so pack them in as MQA. Drop `zz_sdr_mig_missing` on UAT if not done |
| 3.1 | Mail templates check (02) | ✅ | 2026-11-30 | 103 UAT templates: 78 SAME, 11 TEXT DIFFERS, 14 MISSING, 0 CLASH, 0 only in Prod |
| 3.2 | Mail templates pack-out / pack-in | ✅ | 2026-12-01 | Packed in on Prod.  `SDR_MailText_20261130.zip` built (System): 25 templates, each with en_ZA and es_CO translations, no outside references. Pack in as System |
| 4.1 | SysConfig compare (03) | ✅ | 2026-11-30 | Prod: 3 MISSING (LEARNER_REGISTRATION_LETTER_CC, MQA_REPORT_JRXML_PATH, SNR_MGR_SDR_ROLE_ID), 3 VALUE DIFFERS (APPLICATION_URL, BANK_STATEMENT_POST_WITH_DATE_FROM_LINE, CLIENT_ACCOUNTING), 0 only in Prod. S3 on Prod: all role IDs found (Finance / Line Manager / Mgr roles); UAT S3 identical (same role IDs, names and UUIDs on both) |
| 4.2 | SysConfig fixes applied in Prod | ✅ | 2026-11-30 | 03b run on Prod 2026-11-30. `filled/03b_PROD_sysconfig_fixes_20261130.sql`: insert LEARNER_REGISTRATION_LETTER_CC only. MQA_REPORT_JRXML_PATH not needed (code default is the same). SNR_MGR_SDR_ROLE_ID not added: UAT stores a UUID, which getIntValue can't parse, so the code always falls back to the role name 'Snr Mgr - SDR'. The 3 that differ keep Prod's values |
| 5.1 | Code UUID check (04) on UAT and Prod | ✅ | 2026-11-30 | Prod NOT FOUND 17 (UAT 2, both dead constants): 8 assessor/moderator mail templates come with the mail pack; 4 assessor/moderator forms + ZZLkpAlternateIDType/Intervention/SETA refs are QA/learner (not SDR, not used by SDR screens). Re-run after pack-in: expect the 8 templates found |
| 5.2 | Misc checks (05) on UAT and Prod | ✅ | 2026-12-01 | X3 no schedulers on either. X4 SDR role UUIDs match (IDs differ, fine). X1: 7 Maintain Org messages come with the Dictionary pack; ZZParentUpload element missing on both (run 202609221100 on both); zz_wsp_atr_sub_levy_orgs 0 in Prod, run 202609301200 after pack-in. X2: 5 DocumentNo sequences missing in Prod -> `13_PROD_doc_sequences.sql` (keeps T0/T9 prefixes) |
| 6.1 | Pack-in to Prod | ✅ | 2026-12-01 | All 4 packs in, no errors.  Decision: no test copy; pack in straight on Prod (backup 0.1 is the fallback), users test on Prod 2026-12-01. Order: ZZParentUpload script + 13, Dictionary (System), MailText (System), RefData + StatssaArea (MQA) |
| 6.2 | Role Access Update in Prod | ✅ | 2026-12-01 | UAT access rows were auto-generated (66–71 of 74 roles) |
| 6.3 | Re-run Prod checks (01, 02, 03, 04): no MISSING | ✅ | 2026-12-01 | 04, 11 and 05 clean after pack-in |
| 6.4 | Smoke test all 14 menu items | 🔄 | 2026-12-01 | Statement button: process MandatoryGrantStatementWeb missing in Prod (see log, script 14) |

## The 14 menu items (UAT names)

| Menu | Type | In UAT inventory | In Prod |
|---|---|---|---|
| SDF Details | Form (Web Form) | ✅ | ? |
| SDF Request Org Link | Form (Web Form) | ✅ | ? |
| SDF Linked Organisations | Form (Web Form) | ✅ | ? |
| WSP ATR Upload | Form | ✅ | ? |
| WSP ATR Submissions | Form | ✅ | ? |
| Request for Extension of WSP-ATR Submission | Form (Web Form) | ✅ | ? |
| WSP-ATR Info | Info window | ✅ | ? |
| WSP-ATR Recommended for Approval | Info window (no menu, dashboard Views only) | ✅ | ? |
| WSP-ATR Submission | Window | ✅ | ? |
| SDF Request Org Link ("SDR Request Org Link") | Window | ✅ | ? |
| Requests for Extensions (Batch) - WSP-ATR | Window | ✅ | ? |
| Inter SETA Transfer to MQA | Window | ✅ | ? |
| Inter SETA Transfer from MQA | Window | ✅ | ? |
| WSP ATR Submission Report | Report | ✅ | ? |

"In Prod" gets filled from the 01 PROD dictionary check.

## Dictionary check result (01 PROD, 2026-11-30)

All 14 menu items, 5 windows, 37 tabs, 3 forms, 2 info windows, 8 of 9 processes, 59 references,
37 reference table defs, 6 validation rules, the print format and 95 of 96 tables already exist in
Prod with the same UUIDs. So the dictionary move is an update, not a new install.

| Kind | OK | Missing | Notes |
|---|---|---|---|
| Table | 95 | 1 | `ZZ_WSP_ATR_INFOWINDOW_V`, a database view (34 columns). The pack-in won't create the view itself unless it has view components: SQL from 07 U3 |
| Table (lookup target) | 12 | 1 | `ZZLkpSchoolEmis` (12 columns). Learner table, also has no database table in Prod |
| Column | 2 051 | 58 | 34 view + 12 SchoolEmis + 12 others (below) |
| Process | 8 | 1 | `ZZ_UndoWspAtrSubmission` (Undo WSP-ATR Submission), button column `ZZ_WSP_ATR_Submitted.ZZ_UndoSubmission` |
| List value | 160 | 12 | All on ZZ_DocStatus / ZZ_DocAction. Mostly learner / QA statuses; harmless to add |
| Message | 12 | 34 + 5 clash | Missing: SDR (ExtReq, OrgLink, RequestOrgLink, MaintainOrg) plus Assessor/Learner/QA ones. 5 exist in Prod under another UUID |
| Access rows | – | – | Info only: Role Access Update handles these |

The 12 other missing columns:
- SDR: `ZZ_WSP_ATR_Submitted.ZZ_UndoSubmission`, `ZZ_WSP_ATR_Veri_Checklist.ZZ_ATRTotal` and `ZZ_WSPTotal`, `AD_User.Name_Surname` (used by the info view)
- Others: `C_BPartner.ZZ_Agent`, `C_Year.ZZMigrationCode` (MQA-401 legacy load), `ZZPerson.ZZ_IsDisability` (learner), `ZZAssessorPerson` ×4 (QA)

Messages in Prod under another UUID: ZZDGAEdpDuplicateID, ZZRequestOrgLinkSubmited, ZZValidateFormFail,
ZZValidateNotNull, ZZValidateRequiredCheck. The code looks messages up by value, so these work as they
are. If they're packed, the AD_Message unique key on Value would make the pack-in fail. Exclude them, or
align the Prod UUID first.

## Dictionary pack-out plan (draft, from 07 PROD 2026-11-30)

Pack only the specific missing objects, as **System**, using 2Pack Data details selected by UUID.
2Pack hands AD_Column / AD_Field / AD_Process_Para / AD_Ref_List / AD_Message rows from a Data
detail to their own handlers, so new columns get created in the database (IsSyncDatabase = Y).

**Don't pack whole windows or tables from UAT.** Prod has 21 objects UAT doesn't (PROD ONLY):
- ZZSdf: ZZFirstName, ZZSurname, ZZMiddleName, ZZLkpTitle, ZZ_Passport_No, ZZ_AlternateIDType_ID
- ZZSdfOrganisation: ZZSdfStatus, ZZSdfType, ZZ_Status
- ZZSdfOrganisation_v: 3 columns
- ZZDocumentUploadFile: 5 attachment columns (MQA-401 loader)
- SDF Request Org Link window: 4 fields (Replacing Primary SDF, Sdf Status, Secondary Sdf, Banking Details > Business Partner)

A pack-in doesn't delete these, but a full pack of those windows would overwrite Prod's newer settings.

| # | Pack | Objects | Why |
|---|---|---|---|
| 1 | AD_Table `ZZ_WSP_ATR_INFOWINDOW_V` (Table type, with its 34 columns) | 994f6691-… | Prod has the database view but not the AD_Table. Nothing in the code or the info windows refers to it (picked up by the ZZ\_WSP\_% pattern), so this is optional |
| 2 | AD_Process `ZZ_UndoWspAtrSubmission` | 39152c75-… | WSP-ATR undo (class WSPATRUndoSubmissionProcess) |
| 3 | AD_Column `ZZ_WSP_ATR_Submitted.ZZ_UndoSubmission` (button for #2) | 33f384f9-… | After #2 |
| 4 | AD_Field WSP-ATR Submission > Undo Submission | b9cbcf64-… | After #3 |
| 5 | AD_Column `ZZ_WSP_ATR_Veri_Checklist.ZZ_ATRTotal`, `ZZ_WSPTotal` | 49c225a4-…, 25f994df-… | Verification checklist totals |
| 6 | AD_Column `AD_User.Name_Surname` (virtual) | 627470cc-… | No database change |
| 7 | AD_Process_Para `ZZ_WF_RunProcess.ZZ_Reason` | f1540d11-… | Workflow run process |
| 8 | AD_Ref_List: 12 values on ZZ_DocStatus / ZZ_DocAction | see 07 Q2 | Shared lists; mostly learner/QA statuses, harmless to add |
| 9 | AD_Message: 34 missing | see 07 Q2 | The deployed plugin jar uses them (SDR + learner/QA screens) |
| 10 | DIFFERS rows | 28 | All take the UAT value (see "DIFFERS decisions") |

**Not packed:**
- **The 5 messages Prod has under another UUID.** The pack-in would hit the unique key on Value. Prod's texts are newer or more specific (e.g. ZZValidateRequiredCheck: Prod "Checkbox needs to be clicked", UAT "This Field is Required"), so keep Prod's.
- **Learner/QA columns** (entity type MQA Learner): ZZAssessorPerson ×4, ZZPerson.ZZ_IsDisability, C_BPartner.ZZ_Agent, C_Year.ZZMigrationCode. Also the ZZLkpSchoolEmis table (no database table in Prod). These go with their own modules.

## DIFFERS decisions (09, 2026-11-30)

**Decision: all 28 take UAT's value.** For 7 rows Prod was changed more recently; Prod's value is noted below and will be overwritten by the pack-in.

| Object | UAT | Prod | Decision |
|---|---|---|---|
| ZZ_WF_RunProcess / _WSP_Submission: Approve, Recommend, Verify (6) | no default (Oct 2026) | default N (Jun 2026) | **UAT** |
| ZZ_WF_RunProcess: 6 "missing signature" params, display logic | limited to ZZ_WSP_ATR_Submitted (27 Oct 2026) | any table (Apr 2026) | **UAT** |
| Inter SETA Transfer to MQA: Search Key, Document Status, Document Action | hidden (Sep 2026) | shown (Jun 2026) | **UAT** |
| Inter SETA Transfer to MQA: Date Requested, From SETA | column 1 (Sep 2026) | column 4 (Jun 2026) | **UAT** |
| WSP-ATR Submission > Validate And Import Wsp Atr Data From Template | hidden (Sep 2026) | shown (Jun 2026) | **UAT** |
| ZZ_WF_Header.AD_Org_ID | updateable (Oct 2026) | not updateable (Jun 2026) | **UAT** |
| ZZPerson.ZZMiddleName | updateable (Oct 2026) | not updateable (Jun 2026) | **UAT** (learner, harmless) |
| ZZLkpSdfFunction = Single | "Single Organisation" (Nov 2026) | "Single establishment" (Dec 2025) | **UAT** |
| SDF Request Org Link fields 6d167cd8 / 9083e2de | "Rejected By" / "WF Run Process" (Mar 2026) | "Rejected ID" / "Document Action" (30 Jun 2026) | **UAT** (Prod newer: Prod value overwritten) |
| ZZ_Occupations_Ref.Value, ZZ_WSP_Employees.Value | "Search Key" (Feb 2026) | "OFO Occupation Code" / "ID / Passport No / Employee Number" (Jun 2026) | **UAT** (Prod newer: Prod value overwritten) |
| ZZ_WF_Next_Node.ZZ_WF_Next_Node_ID | "Next Nodes" (May 2026) | "Next Node" (Jun 2026) | **UAT** (Prod newer: Prod value overwritten) |
| ZZ_Application_Form.OrgName | "Organization Name" | "Organisation Name" | **UAT** (Prod's spelling "Organisation" overwritten) |
| ZZ_DocStatus = SC | "Submitted to Manager Admin Finance" (Sep 2026) | "…Finance Consumables" (2025) | **UAT** (consumables status) |

## Reference data decisions (from 01b PROD, 2026-11-29)

Rule: **move only what is missing in Prod; note the rest.**

### Move

Row-level check done (06a UAT → 06b Prod, 2026-11-29).

| Table | UAT | Prod | Missing in Prod | Move |
|---|---|---|---|---|
| ZZ_LI_Disability | 12 | 0 | 12 | ✔ whole table |
| ZZ_LI_HighestEducation | 22 | 21 | 1 (value 22) | ✔ that row |
| ZZLkpStatssaAreaCode | 22 108 | 0 | all | ✔ whole table, in its own package. Not used by the SDR screens (used by the learner person migration, MigrateMsPersonToZZPerson); moved because Prod's table is empty so nothing can clash |
| ZZ_WF_Line_Role | 163 | 74 | 8 SDR rows | ✔ the **SDR Admin** role on existing SDR workflow lines: Organization Transfer Out, Request Extension, SDF Org Link Request, SDR Temp Branch, SDR Temp Org, WSP ATR Evaluation Workflow (×3). The SDR Admin role must exist in Prod |

### Not moved: import by-products

The WSP-ATR import (`AbstractMappingSheetImporter`) creates a new reference row whenever an
uploaded value doesn't match. Those rows are side effects of UAT test imports, not reference data.
Prod creates its own when it imports.

| Table | Missing in Prod | What they are |
|---|---|---|
| ZZ_Qualification_Type_Details_Ref | 17 205 (+37 same value, other UUID) | all `ADDED_00001`…`ADDED_17242` placeholders |
| ZZ_Year_Ref | 120 | duplicate `2025` ×91, `2026` ×28, `1016` ×1 |
| ZZ_Occupations_Ref, ZZ_Specializations_Ref | 0 | every UAT row is in Prod (Prod just has more) |

### Not moved: other modules' workflows (found by 06d)

| Workflow | Missing in Prod | Belongs to |
|---|---|---|
| Learner, Learner Registration Approval ×7, Learner Termination | 9 headers, 35 lines, 72 line roles | Learner module (MQA-420). Move with the learner work |
| WPA Application | 2 lines, 14 line roles | QA / workplace approval |

### Note only (not moved)

| Table | UAT | Prod | Why |
|---|---|---|---|
| 43 tables (ZZ_*_Ref, ZZ_LI_*, WSP-ATR checklist / lookup mapping / column check / OFO, ZZ_SETA_Master, ZZ_Nationality, ZZ_AlternateIDType, ZZ_WSPlearningProgramme, ZZ_WF_Next_Node) | | | **SAME** in Prod already |
| ZZ_SDR_Configuration | 1 | 1 | different row (other UUID). Compare the values by hand; don't move |
| ZZLkpSchoolEmis | 34 795 | no DB table | belongs to the learner module, only a lookup from person data. Not part of SDR; raise separately if needed |
| ZZ_Levy_Paying | 4 991 | 3 580 | levy import data; Prod is the source of truth |
| V_ZZ_Program_Master_Data | 52 | 47 | view (DG programme master data), not copied |
| ZZ_Application_Form, ZZAssessorPerson, ZZPerson, ZZPersonAddress, ZZBankingDetails, ZZDocumentUpload(+File) | | | other modules / transactional |
| ZZSdf, ZZSdfOrganisation, ZZOrganisationLinkage, ZZOrgTrainingCommittee, ZZ_Org_Transfer, ZZ_SDR_Temp_*, ZZ_WSP_ATR_* (submissions, uploads, approvals, extensions, detail and report tables), ZZ_WSP_Employees | | | transactional. UAT test data is not moved |

## Findings / decisions log

| Date | Finding / decision |
|---|---|
| 2026-11-29 | Plan and scripts written. Everything is identified by UUID, so all copying goes through 2Pack or UUID-keyed SQL. |
| 2026-11-29 | UAT and Prod share tenant 1000000. The MQA-401 legacy SDR data load is part of the move but handled separately. |
| 2026-11-29 | Six menu names in the original list differed from UAT. Corrected; all 14 now match. "WSP-ATR Recommended for Approval" has no menu entry and is found as an info window. |
| 2026-11-29 | The three SDF menus and the extension request menu all open the generic Web Form, which picks the screen by **menu UUID**. Menus must keep their UUIDs (2Pack does this). |
| 2026-11-29 | Objects use custom entity types (SDR, MQA Learner, za.co.ntier.webform, …). They must exist in Prod before the pack-in. |
| 2026-11-29 | Role access on UAT was generated by Role Access Update (66–71 of 74 roles). Don't pack access rows; run Role Access Update in Prod instead. |
| 2026-11-29 | **Prod already runs WSP-ATR and SDF**: Prod has 1 083 WSP-ATR submissions (UAT 124) and 907 SDFs (UAT 127). The 01 PROD dictionary check will show which objects are actually missing. Expect mainly the newer pieces (extension batch, inter-SETA transfer, org link changes). |
| 2026-11-29 | Reference data: move only rows missing in Prod (06a/b/c); everything else is noted above. |
| 2026-11-30 | 06c run on UAT. C0 confirmed exactly 8 line roles, all SDR Admin (Organization Transfer Out, Request Extension, SDF Org Link Request, SDR Temp Branch, SDR Temp Org, WSP ATR Evaluation ×3). Helper table `zz_sdr_mig_missing` must stay until the pack-out zip is exported. |
| 2026-11-30 | 12 run on both: the 3 elements (ZZ_ATRTotal, ZZ_UndoSubmission, ZZ_WSPTotal, entity U) don't clash with anything in Prod. Prod's own SDR Admin rows on the 4 clashing lines match UAT exactly, so the ref data pack carries only the 4 new line roles. |
| 2026-11-30 | 11 re-run on Prod with the rebuilt Dictionary/RefData zips: 0 CLASH, all outside refs OK, Stats SA table empty. 3 WPA mail templates keep their UUID but get UAT's name. Packs ready for a test pack-in. |
| 2026-11-30 | 03 done (only LEARNER_REGISTRATION_LETTER_CC added). 04/05 run on both: no blockers for pack-in; Prod needs 5 DocumentNo sequences (13), the ZZParentUpload element script on both, and the sub-levy-orgs rebuild after pack-in. |
| 2026-11-30 | Prod backed up (0.1). Decided to skip the test pack-in on a Prod copy: pack in directly on Prod tonight, roll back from the backup if needed, users test on Prod tomorrow. |
| 2026-11-30 | Created local branch `prodnov30` (from the GitHub tip) in mqaplugin (ef9c6ab), webform (7673f4b), payment (a3ac111), fa (c63b427), api (d316ba3), idempiere (22002e0235) for Prod fixes. webform.resource excluded (not changed). User pushes them. |
| 2026-12-01 | Plugins deployed to Prod (0.2). 13 run on Prod: the 5 DocumentNo sequences were created (Q2 = 5 rows, T0/T9 prefixes kept, CurrentNext 1000000). Q1: all 5 tables exist with 0 rows; zz_org_transfer, zz_sdr_temp_branch and zz_sdr_temp_org have no documentno column by design: they number Value (search key), which iDempiere fills from the same DocumentNo_<Table> sequence. Q1 fixed so it no longer fails on a missing column. |
| 2026-12-01 | Dictionary pack-in (SDR_Dictionary_20261130, as System) done on Prod, no errors. |
| 2026-12-01 | MailText (System), RefData and RefData_StatssaArea (MQA) pack-ins done on Prod, no errors. 202609301200_RebuildSubLevyOrgs run: the DO block always runs; 'already applied' only means the AD_MigrationScript row already existed. Sanity check returned 0 rows. |
| 2026-12-01 | Cache Reset + Role Access Update done. 04 re-run on Prod: 107 found, 10 NOT FOUND. All 8 missing mail templates (Assessor/Moderator) now found. Of the 10: SDFOrgLinkOptions and WspAtrExtensionFormVM.SYSCONFIG_DEFAULT_CC_UU are NOT FOUND on UAT too, so Prod behaves the same as UAT (the extension e-mail gets no default CC on either). The 4 Assessor/Moderator forms and the lookups AlternateID, InterventionList, SETA and SetaAlt are QA/learner or unused code, not SDR (as found before the pack-in). |
| 2026-12-01 | 11 re-run on Prod after pack-in: all 242 records UPDATE (Dictionary 200, MailText 25, RefData 17), 0 NEW, 0 CLASH, so every packed record is now in Prod under UAT's UUID. K2: all 32 outside references OK. K3: ZZLkpStatssaAreaCode has 22 108 rows (= UAT). |
| 2026-12-01 | 05 re-run on Prod: ZZParentUpload element present, 7 Maintain Org messages, parent-uploads backfill done, all 5 new DocumentNo sequences present, roles/entity types unchanged, no schedulers. zz_wsp_atr_sub_levy_orgs still 0: no Draft/Imported submissions to rebuild; the code fills it when a submission is created. Database side of the migration complete. Still to do: run 202609221100_ParentUploadLabelElement on UAT (missing there too); smoke test. |
| 2026-12-01 | Prod test: SDF Linked Organisations > Statement says "Process not found". ListSdrOrgLinkVM looks up AD_Process by Value 'MandatoryGrantStatementWeb' (class za.co.ntier.wsp_atr.process.GenerateMandatoryGrantStatement, MQA-405); it is not in Prod and was not in the pack because 04 only checks UUIDs. Added `14_BOTH_value_lookup_check.sql` (processes, sysconfig, messages the code finds by name) to run on both; missing items to be packed out from UAT as System. Report template ships in the mqaplugin jar. |
| 2026-12-01 | 14 run on both. Only real gap: AD_Process MandatoryGrantStatementWeb (UU 16e7ec9e-3b9a-4546-b5d1-22c6e028ac67, no params, no menu) found on UAT, missing on Prod -> pack out from UAT as System (Process detail) and pack in on Prod. Not moved: GenerateSORProcess (learner SOR, UAT only, not SDR); PrintLearnerRegistrationLetter (missing on both, MQA-451 not set up yet). SysConfig: MQA_REPORT_JRXML_PATH and SNR_MGR_SDR_ROLE_ID missing on Prod, both have working code fallbacks (same path as UAT; role by name). Messages: 9 missing on both (same behaviour); ZZValidateFormFail/NotNull/RequiredCheck exist on both under different UUIDs with different text, Prod text kept. |
| 2026-12-01 | Prod test: Organisation Details > General Details shows 2 blank labels (registration number and PAYE/SARS number). MaintainOrganisationVM reads them with Msg.getElement("ZZOrgReferenceNo") and Msg.getElement("ZZPayeNumber"): AD_Elements found by ColumnName, not tied to a packed column, so neither 04 nor the pack covered them. Added V5 to script 14 (all element names the forms read) to run on both. |
| 2026-12-01 | MandatoryGrantStatementWeb now in Prod (14 V1, same UUID as UAT). 14 V5: 4 AD_Elements on UAT but missing on Prod: ZZOrgReferenceNo (61a4ccc1-23ab-469d-ace6-66f33f404c0e), ZZPayeNumber (b9601286-b92b-41d5-86bf-c3c488877d31), ZZLastSchoolEmis (a8cba642-6164-45c0-895c-a764550e20c1), ZZInterventionList (760d09fb-f8b2-4c88-8fdd-ecdb8e52312c, learner). Pack out from UAT as System (Data detail on AD_Element) and pack in on Prod. Quantity missing on both, ignored. |
| 2026-12-01 | Element pack-in done on Prod: 14 V5 re-run shows ZZOrgReferenceNo, ZZPayeNumber, ZZLastSchoolEmis and ZZInterventionList found with UAT's UUIDs; only Quantity missing (same as UAT). |
| 2026-12-01 | Prod test, 2 WSP-ATR issues (worked on UAT): (A) Verify = No does not show the query reasons (ZZ_Missing_* / ZZ_Sign_Pages_Not_Clear process parameters, display logic only, no code); (B) WSP-ATR Submissions form: parent/child button rules look wrong for CHAMOTTE HOLDINGS L010711986. The rules (WspAtrUploadsADForm / WspAtrUploadsRepository, MQA-406, latest e0a82f5 is in prodnov30) depend only on data: ZZOrganisationLinkage.ZZ_Parent_Uploads and both orgs' ZZ_DocStatus = 'AP'. Added `15_BOTH_wsp_submission_checks.sql` to compare process params and that org's link data on both. |
| 2026-12-01 | 15 on Prod. (A) The 8 reason parameters are present with the packed display logic; it is an @SQL that needs a ZZ_WF_Lines row on the submission workflow with AllowedFromStatus = current status (SU in the test) and NextStatusOnReject = 'QR'. Likely a workflow-line value changed on UAT that 06b/06d did not catch (they only looked for missing rows): added A3 to compare the lines. (B) CHAMOTTE L010711986 (submission 1001089, IM, 0 sub-levy rows) is parent of L010714139 (ZZ_Parent_Uploads N = separate WSP-ATR) and L010717595 (Y = parent uploads), but neither child has a ZZSdfOrganisation status on Prod, and the code only treats an org as a parent when both orgs have SDF organisation status AP. So on Prod CHAMOTTE behaves as a standalone org. Added B3 to check the children's SDF org records. Waiting for UAT results. |
| 2026-12-01 | 15 A3/B3 on Prod. (A) The submission workflow has an active line SU -> reject QR, so the reason parameters' display logic should pass on Prod: the data looks right. Added A4 (the display-logic SQL with values filled in). Next suspects: a stale session/cache, or a UAT difference still to be seen. (B) Confirmed: STEMMET ESTATE LATE (L010714139) and ANGLOVAAL GROUP MINES (L010717595) have no ZZSdfOrganisation on Prod, so CHAMOTTE is not treated as a parent. |
| 2026-12-01 | Code review of WspAtrUploadsADForm parent/child rules. Every parent test inner-joins the CHILD's ZZSdfOrganisation (status AP): isParentOrganisation (Submit rules), anyChildHasImportedStatus, isParentOrganisationTypeForSubmitted (Independent/Consolidated print prompt, also needs C_BPartner.ZZOrganisationType = PARENT), rebuildSubLevyOrgLinks (consolidation set, so the 'children must submit first' block in isEligibleToSubmit). Child side: isChildWithParentUploads disables a child's uploads/submit when its link has ZZ_Parent_Uploads = Y. Applied to Prod: CHAMOTTE's children STEMMET (N) and ANGLOVAAL (Y) have no ZZSdfOrganisation, so CHAMOTTE is treated as standalone: uploads and Submit enabled, no child block, no print prompt, 0 sub-levy rows. The code is doing what it is written to do; the MQA-454 report sections were changed to include such children, the form logic was not. Needs a decision on what a parent should get when its children have no SDF organisation. |
| 2026-12-01 | 15 B1-B4 on UAT + B4 on Prod. On UAT CHAMOTTE is not a parent at all: it is a child (flag N) of L580760645, and has no links to STEMMET/ANGLOVAAL; those links exist only on Prod. So CHAMOTTE was never tested as a parent on UAT; the same code gives the same result on both. UAT tests used parents whose children are SDF orgs (ERAMET, AMALGUM, SIVANA, Rustenburg etc.), all with ZZOrganisationType = Parent. Prod B4: 19 parents pass the form's parent test, but only BUHLEBENKOSI and CHAMOTTE have ZZOrganisationType = Parent; the other 17 (PPC, ASSMANG, Rustenburg, Trans Hex, Atlantic Sands ...) have it blank, so Print will not offer them Consolidated (isParentOrganisationTypeForSubmitted needs PARENT) although their Submit waits for their children. CHAMOTTE: type Parent but its 2 children have no SDF org, so the form treats it as standalone. A4 on UAT = 1 (Prod A4 still to run). |
| 2026-12-01 | Query reasons (A): traced in core. GridField.isDisplayed -> Evaluator.parseSQLLogic -> Env.parseContext(..., ignoreUnparsable=false): if ANY @var@ in the SQL is empty, the whole SQL becomes "" and the field is hidden. The SQL uses '@Approve@' and '@Recommend@', which are hidden parameters (display logic needs ZZ_DocAction AP / RE) with no default on Prod, so in a Verify dialog they are empty and the reasons can never show. The pack had UAT's 2026-11-30 values (no defaults either), so UAT must have changed since, or holds a value another way. Asked for 15 A1 on UAT now. Likely fix: '@Approve:N@' / '@Recommend:N@' / '@Verify:N@' in the display logic (default-value syntax), or match whatever UAT has now. |
| 2026-12-01 | Query reasons (A): UAT A1 is identical to Prod (no defaults on Approve/Recommend/Verify, same display logic). So the dictionary is not the difference; the dialog shares the window context, so it only works when an earlier Approve/Recommend dialog in the same window left a value there (likely how UAT testing passed). Fix for both: `16_BOTH_query_reason_displaylogic_fix.sql` (7 params, @Var:N@ default syntax, confirmed supported by DefaultEvaluatee in parseContext). Run P1/U1/C1 on Prod and UAT, Cache Reset, re-login, retest Verify = No. |
| 2026-12-01 | Query reasons (A) fixed on Prod with 16 (user confirmed reasons now show). UAT still to run 16. Parent/child (B): user rule = childhood comes from ZZOrganisationLinkage only, never from the child's SDF org (may be created later). Proposal with current vs new SQL for the 6 checks in `docs/WSP_ATR_Child_Without_SdfOrg_Proposal.md`; key change is findChildOrgsNotSubmitted reading the linkage instead of ZZ_WSP_ATR_Sub_Levy_Orgs. Not implemented. |
| 2026-12-01 | Parent/child (B) implemented on main, uncommitted: WspAtrUploadsADForm (isParentOrganisation, anyChildHasImportedStatus), WspAtrUploadsRepository (isParentOrganisationTypeForSubmitted, isChildWithParentUploads, findChildOrgsNotSubmitted now reads ZZOrganisationLinkage), WspAtrSubmittedADForm (rebuildSubLevyOrgLinks NULL-status fix), plus a comment fix in WspAtrUploadsService. No Java errors in Eclipse. Still to do: commit, cherry-pick to prodnov30, build/deploy, run the impact query on Prod, retest CHAMOTTE. |
| 2026-12-01 | Parent/child (B) committed: main 9ad19a3, cherry-picked to prodnov30 595e5a1 (clean, wsp_atr sources identical on both). Not pushed. Next: build/deploy prodnov30 to Prod, run impact query, retest CHAMOTTE. |
| 2026-12-03 | Prod console: `No LookupInfo for <X>_ID` + NPE in MLookupFactory.getLookup_TableDir. Table Direct / Search columns point at tables never deployed to Prod: Learner module (ZZLearnership, ZZLkpOfoOccupation, ZZQctoSkillsProgramme, ZZQctoModule, ZZUnitStandard, ZZLkpSchoolEmis; defined in webform `LearnerAssessment.zip`) and QA allocation tables (ZZ_QCTO_Alloc*, ZZ_NAMB_Alloc*). Came in with MQA-282 BP tabs (`202609011414_SYSTEM_Add-Learnership-Tabs-Quals_MQA-282.zip`) and QA/assessor packs. BP (MQA) Learnership + QCTO Learnership tabs deactivated by hand. Added `17_PROD_hide_broken_lookups.sql` (7 more BP tabs, 27 fields; R1 to undo once the Learner module is deployed). Not run yet. Also: `AccessSqlParser: Could not remove ON` comes from a FROM clause with mixed-case `Left Outer Join ZZ_Monthly_Levy_Files_Hdr` (core only matches uppercase JOIN keywords); not fixed yet. |
| 2026-11-30 | 11 PROD run: 243 records. Dictionary: 101 NEW, 108 UPDATE, no clash. Mail: 14 NEW, 11 UPDATE. Ref data: 17 NEW, **4 CLASH**: Prod already has SDR Admin on 4 of the 8 lines (SDF Org Link Request Approve, WSP ATR Evaluation ×3) under other UUIDs, so only 4 line roles are really new. Ref data pack to be rebuilt with those 4. K2: 36 outside references OK; **3 AD_Element missing**, used by the new columns ZZ_WSPTotal, ZZ_ATRTotal and ZZ_UndoSubmission (the Data detail packs a column without its element). Add an AD_Element detail to the dictionary pack. K3: Stats SA codes 0 in Prod. |
| 2026-11-30 | 02 PROD run: 78 SAME, 11 TEXT DIFFERS, 14 MISSING, no clashes, nothing only in Prod. Pack = the 25 missing/differing, UAT text wins. Differs: Assessor Registration Confirmation / final Approval, Moderator Registration final Approval, Consumable ×3, WPA Application ×4, WSP ATR Submission Acknowledgement of Receipt Letter. Missing: Assessor/Moderator scope extension and non-recommended ×7, Assessor/Moderator Expiry, Learner ×3, WPA CRO / Snr Mgr QA Recommends. Only the WSP-ATR letter is SDR; the rest are copied because all UAT templates go across. |
| 2026-11-30 | 02 UAT run: 103 mail templates, all client 0 (so the mail template pack is built and packed in as System). No UAT or localhost URLs; only https://mqaoneview.org.za/ (SDP User Login Credentials) and the addresses info@, submissions@, qaaudit@mqa.org.za. |
| 2026-11-30 | Pack-outs checked (zips in `MQA/SDR Prod Migration/Packouts`). Dictionary: all 81 selected objects present. The optional AD_Table ZZ_WSP_ATR_INFOWINDOW_V brought its 35 columns plus, through them, 22 AD_Elements, references ZZ_DocStatus (all 57 values), ZZLkpSubSector (9) and C_FiscalYear_ID (+ ref table). These will be updated in Prod to UAT's version. 2Pack matches elements by UUID only, so an element whose ColumnName exists in Prod under another UUID would fail: step 11 checks this. Ref data packs were built as MQA (no AD_Client_ID in the XML, taken from the login). |
| 2026-11-30 | 09 V1: view `zz_wsp_atr_infowindow_v` is identical on UAT and Prod (md5 bac2a06b13ea747742eb8803c34c41dd). Script 08 is not needed; kept only for reference. |
| 2026-11-30 | Decision changed: all 28 DIFFERS rows take UAT's value, including the 7 where Prod was newer (SDF Request Org Link "Rejected ID"/"Document Action" → "Rejected By"/"WF Run Process", OFO Occupation Code / ID-Passport labels → "Search Key", "Next Node" → "Next Nodes", "Organisation Name" → "Organization Name", ZZ_DocStatus SC → "Submitted to Manager Admin Finance"). Pack-out now 81 objects. |
| 2026-11-30 | 09 run on both: 21 of the 28 DIFFERS rows take UAT, 7 keep Prod. Final dictionary pack-out written (10): process + 6 columns + 7 fields + 13 process params + 13 list values + 34 messages = 74 objects. Pack-out must be built as System with no From Date, because isPackOutElement skips records older than it. |
| 2026-11-30 | 07 PROD run: 28 DIFFERS (6 column names/updateable, 8 Inter SETA / Org Link / WSP-ATR fields, 2 list names, 12 ZZ_WF_RunProcess parameter defaults/display logic), 114 MISSING (58 columns, 1 field, 1 process, 1 process para, 12 list values, 39 messages, 2 tables), 21 PROD ONLY (newer SDF work on Prod). View already exists in Prod DB; Q5 dependency test passed. The 5 clashing messages: Prod text kept. |
| 2026-11-30 | 07 UAT run. U3: the view has no view components, and 2Pack skips database sync for view columns, so `08_PROD_create_wsp_atr_infowindow_v.sql` (DDL taken from UAT) creates it. It depends on `zz_bpl_priority_v` and the WSP-ATR detail tables; 07 Q5 tests this read-only. U4: all 57 non-virtual missing columns have IsSyncDatabase = Y, so the pack-in creates the database columns itself (AD_User.Name_Surname is virtual). U5: UAT text of the 5 clashing messages saved for comparison with Prod Q4. |
| 2026-11-30 | 01 PROD run: nearly the whole SDR dictionary already exists in Prod. Missing pieces are small (see "Dictionary check result"). Because 01 only checks existence, added step 07 to fingerprint the existing objects (incl. fields, process params, info columns) and list what differs, before deciding what to pack. |
| 2026-11-30 | R5 from UAT: 3 896 objects (13 menus + 2 parent folders, 5 windows, 3 forms, 2 info windows, 9 processes, 1 print format, 37 tabs, 96 + 13 tables, 2 109 columns, 59 references, 37 ref tables, 6 val rules, 172 list values, 51 messages, 1 281 access rows). Access rows are for info only: Role Access Update handles them. |
| 2026-11-30 | ZZLkpStatssaAreaCode: move the whole table (22 108 rows) in a separate pack-out. Code check: only the learner migration (MigrateMsPersonToZZPerson) uses it; SDR legacy data uses its own SDR_STATSSAAreaCode table. Prod has the table with 0 rows, so no duplicates are possible. |
| 2026-11-29 | 06d: of the 141 missing WF rows only 8 are SDR (the SDR Admin role on 6 existing SDR workflows). The rest belong to the Learner workflows (MQA-420) and WPA Application; noted, not moved. |
| 2026-11-29 | 06b: of 33 635 UAT reference rows, almost all "missing" ones are WSP-ATR import placeholders (ADDED_*, duplicate years) and are not moved. The missing WF headers are Learner workflows (MQA-420). |

## Open questions

- [x] 06d: which workflows do the missing WF rows belong to? Only 8 line roles are SDR (SDR Admin); the rest are Learner and WPA.
- [ ] Does the role "SDR Admin" exist in Prod with the same UUID? (05 X4 on both)
- [ ] Should the Learner workflows (MQA-420) and WPA Application workflow changes be moved separately?

- [x] ZZLkpStatssaAreaCode: not used by SDR screens, but moved anyway (Prod table empty, no clash risk). Decided 2026-11-30.
- [ ] ZZ_SDR_Configuration: which values should Prod have?
- [ ] Do "SDF Link Requests" (info window), "SDR SETA" and "SETA Master" (windows) belong in the move?
