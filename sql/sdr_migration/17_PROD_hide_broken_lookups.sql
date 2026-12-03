-- 17_PROD_hide_broken_lookups.sql
-- Prod console: GridFieldVO.loadLookupInfo "No LookupInfo for <X>_ID" + NullPointerException
-- in MLookupFactory.getLookup_TableDir ("table" is null) when opening a window or zooming.
--
-- Cause: a Table Direct (19) / Search (30) column points at a table that is not on Prod
-- (no AD_Table, no DB table). Core derives the table from ColumnName minus _ID, MTable.get
-- returns null and the field fails to load. The targets are Learner / QCTO module tables
-- (ZZLearnership, ZZLkpOfoOccupation, ZZQctoSkillsProgramme, ZZQctoModule, ZZUnitStandard,
-- ZZLkpSchoolEmis) and the QA allocation tables (ZZ_QCTO_Alloc*, ZZ_NAMB_Alloc*), which were
-- never deployed to Prod. The columns that point at them came in with other packs (MQA-282
-- BP tabs, QA audit, assessor screens).
--
-- Found 2026-12-03 with the sweep in D0 (results: 48 rows). IDs below are Prod IDs.
-- Short-term fix: hide what cannot work. Long-term fix: deploy the Learner module
-- (LearnerAssessment.zip and follow-ups), then re-activate with R1.
--
-- Already done by hand 2026-12-03: BP (MQA) tabs "Learnership" and "QCTO Learnership"
-- (the tabs of fields 1022654 / 1022680, C_BP_Learnerships).
--
-- Not touched: core rows with no window (Line_ID, UserElement1/2_ID, M_Promotion_ID on
-- T_Fact_Acct_History, V_Bankstatement_Fact, RV_* views). Standard iDempiere, not used here.
--
-- Run D0 / D1 first, then U1 + U2, then C1. Afterwards Cache Reset + log out/in.

-- D0. Sweep: every active lookup column whose target table is missing from AD or DB
WITH cols AS (
  SELECT c.ad_column_id, c.columnname, t.tablename, c.ad_reference_id,
         CASE WHEN c.ad_reference_id = 19 OR (c.ad_reference_id = 30 AND c.ad_reference_value_id IS NULL)
              THEN left(c.columnname, length(c.columnname) - 3)
              ELSE rt.tablename END AS target
  FROM ad_column c
  JOIN ad_table t ON t.ad_table_id = c.ad_table_id
  LEFT JOIN ad_ref_table r ON r.ad_reference_id = c.ad_reference_value_id
  LEFT JOIN ad_table rt ON rt.ad_table_id = r.ad_table_id
  WHERE c.isactive = 'Y' AND t.isactive = 'Y' AND c.columnname ILIKE '%_ID'
    AND c.ad_reference_id IN (18, 19, 30)
), chk AS (
  SELECT cols.*,
         (SELECT count(*) FROM ad_table x
           WHERE lower(x.tablename) = lower(cols.target) AND x.isactive = 'Y') AS in_ad,
         to_regclass(lower(cols.target)) IS NOT NULL AS in_db
  FROM cols
  WHERE cols.target IS NOT NULL
)
SELECT chk.*, w.name AS window_name, tb.name AS tab_name, tb.ad_tab_id, f.ad_field_id
FROM chk
JOIN ad_field f ON f.ad_column_id = chk.ad_column_id AND f.isactive = 'Y'
JOIN ad_tab tb ON tb.ad_tab_id = f.ad_tab_id AND tb.isactive = 'Y'
JOIN ad_window w ON w.ad_window_id = tb.ad_window_id
WHERE chk.in_ad = 0 OR NOT chk.in_db
ORDER BY window_name, tab_name, chk.columnname;
-- After U1/U2 this should return 0 rows.

-- D1. For every tab touched below: does the tab's own table exist in the DB?
--     If tab_table_in_db = false the whole tab is broken anyway -> better to add it to U1.
SELECT w.name AS window_name, tb.ad_tab_id, tb.name AS tab_name, t.tablename,
       to_regclass(lower(t.tablename)) IS NOT NULL AS tab_table_in_db,
       m.name AS menu_name, m.isactive AS menu_active
FROM ad_tab tb
JOIN ad_table t ON t.ad_table_id = tb.ad_table_id
JOIN ad_window w ON w.ad_window_id = tb.ad_window_id
LEFT JOIN ad_menu m ON m.ad_window_id = w.ad_window_id
WHERE tb.ad_tab_id IN (
        1001253, 1001254, 1001255, 1001256, 1001257, 1001258, 1001259)   -- U1
   OR tb.ad_tab_id IN (SELECT ad_tab_id FROM ad_field WHERE ad_field_id IN (
        1010431, 1010423, 1010432, 1010433, 1010623, 1010213, 1010210, 1010211, 1010209,
        1010212, 1010208, 1010207, 1019952, 1015638, 1010265, 1010263, 1010262, 1010261,
        1010264, 1010259, 1010260, 1017457, 1017463, 1009943, 1010521, 1010485, 1010308))  -- U2
ORDER BY 1, 3;

-- U1. Business Partner (MQA) tabs from MQA-282. Every one of them is built on a Learner
--     lookup that is not on Prod, so the whole tab is unusable. Hide the tab. (expect UPDATE 7)
BEGIN;
UPDATE ad_tab SET isactive = 'N', updated = now(), updatedby = 100
WHERE ad_tab_id IN (
    1001254,  -- Accreditation Centre      (C_BP_AC, ZZLkpOfoOccupation_ID)
    1001257,  -- QCTO Artisans             (C_BP_Trades, ZZLkpOfoOccupation_ID)
    1001256,  -- QCTO Qualifications       (C_BP_OC, ZZLkpOfoOccupation_ID)
    1001253,  -- QCTO Skills Programmes    (C_BP_SkillsProgramme, ZZQctoSkillsProgramme_ID, ZZLkpOfoOccupation_ID)
    1001259,  -- Qualifications            (C_BP_OC)
    1001258,  -- Skills Programmes         (C_BP_SkillsProgramme)
    1001255)  -- Trade Test Centre         (C_BP_TTC, ZZLkpOfoOccupation_ID)
  AND isactive = 'Y';
COMMIT;

-- U2. Single broken fields on tabs that may otherwise work. Hide the field only. (expect UPDATE 27)
BEGIN;
UPDATE ad_field SET isactive = 'N', updated = now(), updatedby = 100
WHERE ad_field_id IN (
    -- Accreditation Audit Notifications / Lines: ZZ_QCTO_Alloc* (QA allocation tables missing)
    1010431, 1010423, 1010432, 1010433,
    -- Audit Schedule / Allocations: ZZ_NAMB_Alloc*, ZZ_QCTO_Alloc*
    1010213, 1010210, 1010211, 1010209, 1010212, 1010208, 1010207,
    -- QA Audit / Allocations: ZZ_NAMB_Alloc*, ZZ_QCTO_Alloc*
    1010265, 1010263, 1010262, 1010261, 1010264, 1010259, 1010260,
    -- ZZLkpSchoolEmis_ID: Assessor Registration, Person, SDP User, Users (MQA) / Assessor Person
    1010623, 1015638, 1009943, 1010308,
    -- ZZLkpOfoOccupation_ID: Occupational Certificates
    1019952,
    -- ZZQctoModule_ID: QCTO Learnership / Module, QCTO Learnership Module
    1017457, 1017463,
    -- ZZUnitStandard_ID: Skills Programme / Unit Standard, Skills Programme Unit Standard
    1010521, 1010485)
  AND isactive = 'Y';
COMMIT;

-- C1. Check: expect tabs_active = 0, fields_active = 0. Then re-run D0 (expect 0 rows).
SELECT (SELECT count(*) FROM ad_tab WHERE isactive = 'Y' AND ad_tab_id IN (
          1001253, 1001254, 1001255, 1001256, 1001257, 1001258, 1001259)) AS tabs_active,
       (SELECT count(*) FROM ad_field WHERE isactive = 'Y' AND ad_field_id IN (
          1010431, 1010423, 1010432, 1010433, 1010213, 1010210, 1010211, 1010209, 1010212,
          1010208, 1010207, 1010265, 1010263, 1010262, 1010261, 1010264, 1010259, 1010260,
          1010623, 1015638, 1009943, 1010308, 1019952, 1017457, 1017463, 1010521, 1010485)) AS fields_active;

-- R1. Rollback, once the Learner module / QA allocation tables are on Prod (do not run now).
-- UPDATE ad_tab   SET isactive = 'Y', updated = now(), updatedby = 100
--  WHERE ad_tab_id IN (1001253, 1001254, 1001255, 1001256, 1001257, 1001258, 1001259)
--     OR ad_tab_id IN (SELECT ad_tab_id FROM ad_field WHERE ad_field_id IN (1022654, 1022680));
-- UPDATE ad_field SET isactive = 'Y', updated = now(), updatedby = 100
--  WHERE ad_field_id IN (1010431, 1010423, 1010432, 1010433, 1010213, 1010210, 1010211, 1010209,
--        1010212, 1010208, 1010207, 1010265, 1010263, 1010262, 1010261, 1010264, 1010259, 1010260,
--        1010623, 1015638, 1009943, 1010308, 1019952, 1017457, 1017463, 1010521, 1010485);
