-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 6c (run on UAT)   |   Reference data: build the pack-out
--
-- !! This script WRITES to UAT: it creates a small helper table zz_sdr_mig_missing (two text
--    columns) holding the UUIDs of the rows Prod is missing. 2Pack "Data" pack-out lines can
--    then select just those rows. Drop the table once the pack-out zip is created (last line).
--
-- Paste result B3 of 06b_PROD_refdata_rows_check.sql where it says PASTE HERE.
--   C1  Pack-out lines: create one Pack Out with these as "Data" details, in this order.
--       2Pack writes foreign keys by UUID, so WF lines link to the right WF header / role in Prod.
-- =====================================================================================

CREATE TABLE IF NOT EXISTS zz_sdr_mig_missing (tbl text NOT NULL, uu text NOT NULL);
DELETE FROM zz_sdr_mig_missing;

INSERT INTO zz_sdr_mig_missing (tbl, uu) VALUES
-- ===== PASTE HERE (result B3 from Prod) =====

-- ============================================
;

-- C1 Pack-out "Data" lines (Table + SQL Statement), in pack order
WITH t(sort, tbl, whole_table) AS (VALUES
    (1, 'ZZ_LI_Disability',                  true),   -- Prod has 0 rows: copy whole table
    (2, 'ZZLkpStatssaAreaCode',              true),   -- Prod has 0 rows: copy whole table
    (3, 'ZZ_LI_HighestEducation',            false),
    (4, 'ZZ_Year_Ref',                       false),
    (5, 'ZZ_Occupations_Ref',                false),
    (6, 'ZZ_Specializations_Ref',            false),
    (7, 'ZZ_Qualification_Type_Details_Ref', false),
    (8, 'ZZ_WF_Header',                      false),
    (9, 'ZZ_WF_Lines',                       false),
    (10, 'ZZ_WF_Line_Role',                  false)
)
SELECT t.sort, t.tbl AS packout_table,
       CASE WHEN t.whole_table THEN NULL ELSE (SELECT count(*) FROM zz_sdr_mig_missing m WHERE m.tbl = t.tbl) END AS rows_to_move,
       CASE WHEN t.whole_table
            THEN format('SELECT * FROM %s WHERE AD_Client_ID IN (0, 1000000)', t.tbl)
            ELSE format('SELECT * FROM %s WHERE %s_UU IN (SELECT uu FROM zz_sdr_mig_missing WHERE tbl = ''%s'')', t.tbl, t.tbl, t.tbl)
       END AS sql_statement
FROM t
WHERE t.whole_table OR EXISTS (SELECT 1 FROM zz_sdr_mig_missing m WHERE m.tbl = t.tbl)
ORDER BY t.sort;

-- After the pack-out zip has been created:
-- DROP TABLE zz_sdr_mig_missing;
