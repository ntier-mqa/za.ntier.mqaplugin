-- =====================================================================================
-- SDR migration UAT -> Prod   |   STEP 5 (run on BOTH UAT and Prod)   |   PostgreSQL
--
-- Read-only. Run on both and compare the results side by side.
--   X1  Were the SDR one-off scripts in sql/ applied?
--   X2  Document number sequences for SDR / WSP-ATR documents (set Prod's next number if needed)
--   X3  Scheduled processes for SDR / WSP-ATR
--   X4  SDF / SDR / WSP roles (UUIDs must match for the role access pack-outs and RoleUUIDs.java)
--   X5  Custom entity types used by the SDR objects (SDR, MQA Learner, za.co.ntier.webform, ...)
-- =====================================================================================

-- X1 One-off scripts
SELECT '202609211400_ParentUploadsBackfill: DB column zzorganisationlinkage.zz_parent_uploads' AS check_item,
       CASE WHEN EXISTS (SELECT 1 FROM information_schema.columns
                         WHERE table_schema = current_schema() AND table_name = 'zzorganisationlinkage'
                           AND column_name = 'zz_parent_uploads')
            THEN 'present' ELSE 'MISSING (comes with the table pack-out; then run the script)' END AS result
UNION ALL
SELECT '202609211400_ParentUploadsBackfill: linkage rows with zz_parent_uploads still NULL',
       CASE WHEN EXISTS (SELECT 1 FROM information_schema.columns
                         WHERE table_schema = current_schema() AND table_name = 'zzorganisationlinkage'
                           AND column_name = 'zz_parent_uploads')
            THEN (xpath('/table/row/c/text()', query_to_xml(
                    'select count(*) as c from zzorganisationlinkage where zz_parent_uploads is null', true, false, '')))[1]::text
                 || ' (0 = backfill done)'
            ELSE 'n/a' END
UNION ALL
SELECT '202609221100_ParentUploadLabelElement: AD_Element ZZParentUpload',
       CASE WHEN EXISTS (SELECT 1 FROM ad_element WHERE upper(columnname) = 'ZZPARENTUPLOAD')
            THEN 'present' ELSE 'MISSING' END
UNION ALL
SELECT '202609221530_MaintainOrgMessages: AD_Message rows (expect 7)',
       (SELECT count(*)::text FROM ad_message
        WHERE value IN ('ZZOrgSavedSuccess', 'ZZMaintainOrgChildOrgNotFound', 'ZZMaintainOrgMissingOrg',
                        'ZZMaintainOrgChildLinked', 'ZZMaintainOrgDuplicateSdlNoOtherRow',
                        'ZZMaintainOrgAcceptChildOrgOnly', 'ZZOrgMaintainNotFoundOrg'))
UNION ALL
SELECT '202609301200_RebuildSubLevyOrgs: rows in zz_wsp_atr_sub_levy_orgs (data rebuild - rerun after WSP-ATR data is loaded)',
       CASE WHEN to_regclass('zz_wsp_atr_sub_levy_orgs') IS NOT NULL
            THEN (xpath('/table/row/c/text()', query_to_xml(
                    'select count(*) as c from zz_wsp_atr_sub_levy_orgs', true, false, '')))[1]::text
            ELSE 'table not in DB' END;

-- X2 Document number sequences
SELECT s.name, s.prefix, s.suffix, s.currentnext, s.incrementno, s.isautosequence, s.isactive,
       s.ad_client_id, s.ad_sequence_uu
FROM ad_sequence s
WHERE s.istableid = 'N'
  AND s.ad_client_id IN (0, 1000000)
  AND (s.name ILIKE '%WSP%' OR s.name ILIKE '%SDF%' OR s.name ILIKE '%SDR%' OR s.name ILIKE '%Extension%'
       OR s.name ILIKE '%Transfer%' OR s.name ILIKE '%Org%Link%' OR s.name ILIKE '%Linkage%')
ORDER BY s.name;

-- X3 Scheduled processes
SELECT sc.name AS scheduler, p.value AS process_value, p.name AS process_name, sc.isactive,
       sc.scheduletype, sc.frequencytype, sc.frequency, sc.cronpattern, sc.ad_scheduler_uu
FROM ad_scheduler sc
JOIN ad_process p ON p.ad_process_id = sc.ad_process_id
WHERE sc.ad_client_id IN (0, 1000000)
  AND (p.value ILIKE '%WSP%' OR p.name ILIKE '%WSP%' OR p.value ILIKE '%SDF%' OR p.name ILIKE '%SDF%'
       OR p.value ILIKE '%SDR%' OR p.name ILIKE '%SDR%' OR p.name ILIKE '%Extension%')
ORDER BY sc.name;

-- X4 Roles
SELECT r.name, r.ad_role_uu, r.isactive, r.ismasterrole, r.ad_role_id
FROM ad_role r
WHERE r.ad_client_id = 1000000
  AND (r.name ILIKE '%SDF%' OR r.name ILIKE '%SDR%' OR r.name ILIKE '%WSP%' OR r.name ILIKE '%Skills Dev%')
ORDER BY r.name;

-- X5 Entity types used by the SDR objects (must exist in Prod BEFORE packing in)
SELECT e.entitytype, e.name, e.isactive, e.ad_entitytype_uu
FROM ad_entitytype e
WHERE e.entitytype IN ('SDR', 'MQA Learner', 'za.co.ntier.webform', 'za.co.ntier', 'za.co.ntier.asset', 'EXT', 'U')
ORDER BY e.entitytype;
