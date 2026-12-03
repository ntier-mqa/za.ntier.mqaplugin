-- WSP-ATR Use case 06: why an empty RACE / removed OFO description passes upload validation.
-- ColumnModeSheetValidator only reports a blank cell when the mapping detail has IsMandatory='Y'.
-- ZZ_Is_For_Bulk='N' rows are the template mappings that PopulateLookupMappingFromTemplate copies from.
-- Read-only.

SELECT m.ZZ_Tab_Name,
       m.ZZ_Is_For_Bulk,
       m.IsActive                AS map_active,
       d.ZZ_Column_Letter,
       d.ZZ_Header_Name,
       t.TableName               AS target_table,
       c.ColumnName              AS target_column,
       c.AD_Reference_ID,         -- 18=Table 19=TableDir 30=Search
       d.IsMandatory,
       d.Ignore_If_Blank,
       d.ZZ_Is_Formula,
       d.ZZ_Use_Value,
       d.ZZ_Create_If_Not_Exists,
       d.ZZ_Value_Column_Letter,
       d.ZZ_Name_Column_Letter,
       d.IsActive                AS detail_active
FROM   ZZ_WSP_ATR_Lookup_Mapping_Detail d
JOIN   ZZ_WSP_ATR_Lookup_Mapping m ON m.ZZ_WSP_ATR_Lookup_Mapping_ID = d.ZZ_WSP_ATR_Lookup_Mapping_ID
LEFT JOIN AD_Column c ON c.AD_Column_ID = d.AD_Column_ID
LEFT JOIN AD_Table  t ON t.AD_Table_ID  = c.AD_Table_ID
WHERE  d.ZZ_Header_Name ILIKE '%race%'
   OR  d.ZZ_Header_Name ILIKE '%ofo%'
   OR  d.ZZ_Header_Name ILIKE '%occupation%'
   OR  c.ColumnName     ILIKE '%race%'
   OR  c.ColumnName     ILIKE '%ofo%'
ORDER  BY m.ZZ_Is_For_Bulk, m.ZZ_Tab_Name, d.ZZ_Column_Letter;

-- OFO description column might not be mapped at all. List every mapped column per tab
-- so you can see whether a description column (letter) is missing between the OFO code and the next field.
-- SELECT m.ZZ_Tab_Name, m.ZZ_Is_For_Bulk, d.ZZ_Column_Letter, d.ZZ_Header_Name, d.IsMandatory
-- FROM   ZZ_WSP_ATR_Lookup_Mapping_Detail d
-- JOIN   ZZ_WSP_ATR_Lookup_Mapping m ON m.ZZ_WSP_ATR_Lookup_Mapping_ID = d.ZZ_WSP_ATR_Lookup_Mapping_ID
-- WHERE  m.ZZ_Tab_Name IN ('Biodata', 'ATR', 'WSP')
-- ORDER  BY m.ZZ_Tab_Name, m.ZZ_Is_For_Bulk, length(d.ZZ_Column_Letter), d.ZZ_Column_Letter;

-- Fix (review the SELECT above first; run inside a transaction):
-- BEGIN;
-- UPDATE ZZ_WSP_ATR_Lookup_Mapping_Detail d
-- SET    IsMandatory = 'Y', Updated = now()
-- FROM   AD_Column c
-- WHERE  c.AD_Column_ID = d.AD_Column_ID
--   AND  (d.ZZ_Header_Name ILIKE '%race%' OR c.ColumnName ILIKE '%race%')
--   AND  d.IsMandatory = 'N';
-- -- check row count, then COMMIT; or ROLLBACK;
