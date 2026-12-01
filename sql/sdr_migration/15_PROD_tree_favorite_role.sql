-- 15_PROD_tree_favorite_role.sql
-- Run on PROD. Required by the "fav for role" customisation (idempiere fork commit e6e1714a2c)
-- and the "Convert Menu To Role Favorite" process (za.ntier.process.ConvertMenuToRoleFav).
--
-- Role-level favourites insert AD_Tree_Favorite rows with AD_Role_ID set and AD_User_ID NULL.
-- On UAT AD_User_ID was made optional by hand; PROD still had it NOT NULL / mandatory, giving:
--   ERROR: null value in column "ad_user_id" of relation "ad_tree_favorite" violates not-null constraint
--
-- Confirmed 2026-12-01:
--   UAT : ad_user_id is_nullable=YES, AD_Column.IsMandatory=N
--   PROD: ad_user_id is_nullable=NO,  AD_Column.IsMandatory=Y

BEGIN;

ALTER TABLE AD_Tree_Favorite ALTER COLUMN AD_User_ID DROP NOT NULL;

UPDATE AD_Column SET IsMandatory = 'N', Updated = now(), UpdatedBy = 100
WHERE ColumnName = 'AD_User_ID'
  AND AD_Table_ID = (SELECT AD_Table_ID FROM AD_Table WHERE TableName = 'AD_Tree_Favorite');

COMMIT;

-- Verify (expect ad_user_id = YES / N, matching UAT)
SELECT column_name, is_nullable
FROM information_schema.columns
WHERE table_name = 'ad_tree_favorite' AND column_name IN ('ad_user_id','ad_role_id');

SELECT c.ColumnName, c.IsMandatory
FROM AD_Column c JOIN AD_Table t ON t.AD_Table_ID = c.AD_Table_ID
WHERE t.TableName = 'AD_Tree_Favorite' AND c.ColumnName IN ('AD_User_ID','AD_Role_ID');

-- Afterwards: Cache Reset (or restart), then re-run "Convert Menu To Role Favorite".
