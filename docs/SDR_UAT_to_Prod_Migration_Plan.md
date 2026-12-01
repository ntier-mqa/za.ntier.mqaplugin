# SDR functionality: UAT → Prod migration plan

## Rule that drives everything: keep the UUIDs

The plugin code finds most records **by UUID**, not by ID or name: mail templates, processes,
windows/tabs, reference lists, and even one SysConfig row. Anything copied without its `*_UU`
value will show up in Prod but the code won't find it ("MailText not found for UUID=…").
2Pack keeps UUIDs. Hand-written SQL copies must carry the `_UU` column and resolve foreign keys
by UUID, never by numeric ID, because IDs differ between UAT and Prod.

---

## Phase 0: Before you start

- [ ] Back up the Prod DB (this is the rollback point).
- [ ] Freeze dictionary changes on UAT until the pack-outs are cut.
- [ ] Confirm Prod runs the same iDempiere version/patch level as UAT.
- [ ] Deploy the current plugin jars to Prod **first** (`za.ntier.mqaplugin`, `za.co.ntier.webform`,
      `za.co.ntier.webform.resource`, `za.co.ntier.api`). The forms, processes and model classes are
      code. If the jars aren't there, packed-in AD_Form/AD_Process rows point at classes that don't exist.
- [ ] Do a dry run: pack everything in on a fresh copy of Prod (or a dev DB restored from Prod)
      before touching Prod itself.

## Phase 1: Pack-outs (dictionary)

Create them on UAT with Pack Out, one pack per menu item or functional group, in this order.
Save them as `YYYYMMDDHHMM_SYSTEM_SDR-<what>_MQA-xxx.zip` in `za.ntier.mqaplugin/2pack/`.

1. **References & validation rules.** These are list/table refs the code looks up by UUID:
   - ZZDocStatus `98479fb5-df5d-440d-86aa-92d77a320857`, Sub-sector `bc9bef41-…`, Employee ref table `47ecb061-…`
   - The webform lookups in `MasterUtil` (Gender, Title, Equity, Org Type, SIC, Chamber, NQF, SETA,
     SDFOrgLinkOptions `31d55f13-…`, SdfRoleType `b484436e-…`, etc.: about 25 UUIDs)
2. **Tables + columns** (2Pack creates/syncs the physical tables): `ZZ_WSP_ATR_*`, the ~30
   `ZZ_*_Ref` tables, SDF org/link tables, `ZZ_SDR_Temp_Org`, `ZZ_SDR_Temp_Branch`, `ZZ_Org_Transfer`,
   `ZZ_WSP_ATR_Extension_Batch`, `ZZOrganisationLinkage` (incl. `ZZ_Parent_Uploads`).
3. **Processes / reports**, including the ones referenced by UUID:
   validate import `09da67a2-…`, generate report `2760c2cf-…`, print report `0875c375-…`,
   WSP ATR Submission Report, and the Jasper processes (SOR, grant statement, certificates).
4. **Windows** (with tabs/fields): WSP-ATR Submission (window `406eaf0a-…`, tab `b3369b7f-…`),
   SDR Request Org Link, Requests for Extension (Batch), Interseta transfer to/from MQA.
5. **Forms** (6) and **Info windows** (2) from the menu list.
6. **Menu** entries and their place in the tree.
7. **AD_Message**: the `ZZExtReq*`, `ZZMaintainOrg*`, `ZZOrgLink*`, `ZZRequestOrgLink*`,
   `ZZValidateOrgLink*`, `ZZOrgSavedSuccess`… keys. If one is missing, the user sees the raw key
   instead of the text.
8. **Role access**: window/form/process/info-window access for the SDF role(s) and the MQA staff roles.
   Pack these separately per role so the access changes are easy to see.
9. **AD_Image** `bfdc53c3-bb63-4047-874f-ff8802d629c2` (the logo used on approval/extension letters).

Check each zip before using it: open `PackOut.xml` and confirm it contains what you expect and
nothing UAT-only (test menus, debug processes).

## Phase 2: Reference data (rows)

Use a 2Pack **Data** pack-out (SQL statement per table). It upserts by UUID and maps foreign keys.
Plain SQL is only for very large tables.

- [ ] All `ZZ_*_Ref` tables (Achievement Status, AET, Appointment, Bursary, … Unknown Qualifications)
- [ ] `ZZ_WSP_ATR_Lookup_Mapping` + `_Detail`, `ZZ_WSP_ATR_Col_Check`, `ZZ_WSP_ATR_Checklist_Ref`,
      `ZZ_WSP_ATR_OFO_Major_Group_Ref`
- [ ] Webform lookup tables that aren't plain ref lists (SIC codes, chambers, sub-sectors, SETAs…)
- [ ] Workflow config (`ZZ_WF_Header` / lines) for SDF/WSP approvals, if they use it
- [ ] Before each table: compare UAT and Prod row counts by UUID. Some rows may already be in Prod
      from earlier migrations, and you don't want duplicates by name.

### Data table classification (from the UAT run of 01, 2026-11-29)

> **Superseded by the Prod check:** the move / note decisions are now in
> [SDR_Migration_Progress.md](SDR_Migration_Progress.md). Only rows missing in Prod are moved.

Row counts are UAT, tenant + System. **A = copy**, **B = probably already in Prod (confirm with 01b)**,
**C = do not copy** (UAT test/transaction data; real data comes from the MQA-401 legacy load or users).

**A. Reference / configuration data: copy to Prod**

| Table | Rows | Note |
|---|---|---|
| ZZ_Achievement_Status_Ref, ZZ_Adult_Education_and_Training_Ref, ZZ_Appointment_Ref, ZZ_Bursary_Ref, ZZ_Certificate_Ref, ZZ_Contractors_Learning_Programme_Ref, ZZ_Definition_Ref, ZZ_Drop_out_Ref, ZZ_Equity_Ref, ZZ_Gender_Ref, ZZ_Impact_Ref, ZZ_Internship_Ref, ZZ_Learning_Programme_Ref, ZZ_Management_Equity_Ref, ZZ_Not_Achieved_Ref, ZZ_No_Yes_Ref, ZZ_NQF_Level_Ref, ZZ_Province_Ref, ZZ_Qualification_Type_Ref, ZZ_Scarce_Reason_Ref, ZZ_Short_Course_Ref, ZZ_Target_Beneficiary_Ref, ZZ_Topup_Skills_Ref, ZZ_Unknown_Qualifications_Ref, ZZ_WSP_Non_Employee_Status_Ref | 2–31 each | small WSP-ATR lookups: 2Pack Data |
| ZZ_Municipality_Ref (286), ZZ_Recognition_of_Prior_Learning_Ref (256), ZZ_Trade_Ref (124), ZZ_Year_Ref (225), ZZ_Field_of_Study_Specify_Ref (518) | 124–518 | 2Pack Data |
| ZZ_Occupations_Ref (6 047), ZZ_Specializations_Ref (7 710), ZZ_Qualification_Type_Details_Ref (19 372) | big | 2Pack Data works but is slow; check 01b first, they may already be in Prod |
| ZZ_WSP_ATR_Checklist_Ref (15), ZZ_WSP_ATR_Col_Check (9), ZZ_WSP_ATR_Lookup_Mapping (16) + _Detail (274), ZZ_WSP_ATR_OFO_Major_Group_Ref (38) | | WSP-ATR import/validation config; the upload doesn't work without it |
| ZZ_SDR_Configuration (1) | 1 | SDR settings row: review values after copying |
| ZZ_WF_Header (21), ZZ_WF_Lines (75), ZZ_WF_Line_Role (163), ZZ_WF_Next_Node (1) | | approval workflow config (SDF approval, inter-SETA transfer, WSP submission). Copy all; the line roles must point at roles that exist in Prod |
| ZZ_SETA_Master (21) | 21 | needed by the inter-SETA transfer screens |

**B. Shared with other modules: probably in Prod already. Only copy if 01b says DIFFERENT and it's a lookup**

ZZ_AlternateIDType, ZZ_Nationality, ZZ_LI_* (5 tables), ZZLkpSchoolEmis (34 795), ZZLkpStatssaAreaCode (22 108),
ZZ_Levy_Paying (4 991), V_ZZ_Program_Master_Data (view), ZZ_Application_Form, ZZAssessorPerson, ZZPerson,
ZZPersonAddress, ZZBankingDetails, ZZDocumentUpload, ZZDocumentUploadFile.
Views (`*_v`, `*_V`, `V_*`) are never copied as data. They come with the dictionary/DB.

**C. Transactional: do not copy**

ZZSdf, ZZSdfOrganisation, ZZOrganisationLinkage, ZZOrgTrainingCommittee, ZZ_Org_Transfer, ZZ_SDR_Temp_Org,
ZZ_SDR_Temp_Branch, ZZ_WSP_ATR_Submitted, ZZ_WSP_ATR_Uploads, ZZ_WSP_ATR_Approvals, ZZ_WSP_ATR_EXTENSION,
ZZ_WSP_ATR_EXTENSION_BATCH, ZZ_WSP_ATR_Report, ZZ_WSP_ATR_Sub_Levy_Orgs, ZZ_WSP_ATR_Veri_Checklist,
ZZ_WSP_Employees, ZZ_WSPlearningProgramme, ZZ_WSP_ATR_WSP, ZZ_WSP_ATR_ATR_Detail (1.6 M), ZZ_WSP_ATR_Biodata_Detail,
ZZ_WSP_ATR_Finance, ZZ_WSP_ATR_Contractors, ZZ_WSP_ATR_HTVF, ZZ_WSP_ATR_TopUp_Skills,
ZZ_WSP_ATR_Non_Employees_Training and all `ZZ_WSP_ATR_*_Rep` tables.

### Role access

The UAT access rows cover 66–71 of the 74 roles for every SDR object, so they were generated by
**Role Access Update**, not granted by hand. Don't pack the access rows. After the pack-in, run
**Role Access Update** in Prod. Then check the few manual roles (that should or shouldn't see SDR) by hand.

## Phase 3: Mail templates

Copy **all** `R_MailText` (+ `R_MailText_Trl`) from UAT, keeping the UUIDs, via a 2Pack Data pack.
The SDR code needs at least these:

| Used by | UUID |
|---|---|
| WSP-ATR query | `c981b4f2-a103-4e62-a79f-f7401620bebe` |
| WSP-ATR successful submission | `8763dcdc-4b83-44e5-b84a-c54e6a5beafe` |
| WSP-ATR submission letter | `1d732262-1ade-41b1-bf4f-20d4b5609c35` |
| WSP-ATR final approval | `6a3d10f8-8f15-4106-a491-e365dff4a7b2` |
| Extension request (webform) | `ef831f37-8cd4-497d-b989-cd4de35df525` |
| Extension batch final approval | `e936277c-81d9-49cf-8fcf-29096e734719` |
| Extension approval letter | `1051b149-f2fa-4758-87f0-b3ac516ef17b` |
| SDF approval letter | `6be8b4db-3ce0-44b4-850b-4138deabfcfe` |
| SDF not-approved letter / email | `1eade0de-…a48`, `0fda3062-…89df` |
| SDR org link email | `96dc984d-af82-4dd3-9b10-a59386a5a03b` |
| Temp org (transfer to MQA) | `4ace9d73-8349-44a6-8d2d-5a0838c79362` |
| Temp branch | `05011c3b-c1db-4241-8f11-a595598bb742` |
| Transfer from MQA | `0a9d567f-…475e`, `cc606c26-…aae9c` |

- [ ] Search the template bodies for UAT URLs, test email addresses or "UAT" wording before packing in.

## Phase 4: System configurator

Run a diff query (UAT vs Prod on Name + client + org). Then write a **reviewed** SQL script.
Don't copy every row: some values are environment-specific.

| Key | Note |
|---|---|
| `FROM_EMAIL_USER_ID` | **An AD_User_ID** (default 1000011). Set it to the Prod user's ID. |
| `SNR_MGR_SDR_ROLE_ID` | **An AD_Role_ID**. Look up the matching Prod role's ID. |
| WSP-ATR extension default CC | Found **by UUID** `84fc2f79-d8a6-4a7e-a167-8c1190d05bf3`. Insert it with that UUID. |
| `INTER_SETA_TRANSFER_TO_MQA_DEFAULT_CC` / `_FROM_MQA_DEFAULT_CC` | Use Prod email addresses |
| `<WF Header>_<WF Step>` CC keys | Built dynamically by `ZZ_WF_RunProcess`. Copy one per workflow step. |
| `ZZ_WSP_ATR_ENFORCE_UPLOAD_WINDOW` | Decide the Prod value (gates the submission window) |
| `MQA_REPORT_JRXML_PATH` | Check the path is right on the Prod server |
| `LEARNER_REGISTRATION_LETTER_CC` | Only if it's in scope |
| `APPLICATION_URL` | **Never copy from UAT**. It builds the zoom links inside emails. |

## Phase 5: Other data / one-off scripts

- [ ] Check whether these `sql/` scripts have run in Prod. They are SDR-related:
      `202609211400_ParentUploadsBackfill`, `202609221100_ParentUploadLabelElement`,
      `202609221530_MaintainOrgMessages`, `202609301200_RebuildSubLevyOrgs`
      (`202610060800_FreeDGUserEmailsForSDF` was a roadshow workaround, so probably skip it).
- [ ] Document sequences for the new doc types (start numbers in Prod).
- [ ] Scheduler entries tied to WSP/SDF (if any).
- [ ] SDF self-registration role and its default setup.
- [ ] **Separate decision:** is the legacy SDR data load (MQA-401 `za.co.ntier.sdr.process`
      Add*/Migrate* processes, attachments) part of this move, or a separate cut-over?

## Phase 6: Verify in Prod

- [ ] Open all 14 menu items as an SDF user and as an MQA staff user.
- [ ] Walk one record end to end: SDF registration → org link → WSP-ATR upload → submit →
      recommend → approve → letter/email. Also do one extension request and one inter-SETA transfer.
- [ ] Read the server log for `NOT found:` (missing AD_Message) and `MailText not found` (missing template).
- [ ] Check that emails go to Prod addresses and their links point at the Prod URL.
