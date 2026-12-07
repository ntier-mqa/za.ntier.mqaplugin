-- Point 1: how BP locations look today (names/flags decide physical vs postal).
-- 1) RPM's locations
SELECT bl.c_bpartner_location_id, bl.name, bl.isactive,
       bl.isbillto, bl.isshipto, bl.ispayfrom, bl.isremitto,
       l.c_location_id, l.address1, l.address2, l.address3, l.address4,
       l.c_city_id, l.city, l.postal, l.c_region_id, l.c_country_id,
       bl.created, bl.updated
FROM adempiere.c_bpartner_location bl
JOIN adempiere.c_location l ON l.c_location_id = bl.c_location_id
WHERE bl.c_bpartner_id = 1053294
ORDER BY bl.isactive DESC, bl.updated DESC;

-- 2) Naming conventions across organisations (are "Business"/"Postal" names consistent?)
SELECT bl.name, COUNT(*) AS cnt
FROM adempiere.c_bpartner_location bl
JOIN adempiere.c_bpartner bp ON bp.c_bpartner_id = bl.c_bpartner_id
WHERE bl.isactive = 'Y' AND bp.zzorganisationtype IS NOT NULL
GROUP BY bl.name
ORDER BY cnt DESC
LIMIT 30;
