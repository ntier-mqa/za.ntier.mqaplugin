-- =====================================================================================
-- SDR migration   |   Run on UAT   |   Find the exact menu names for the items that
-- 01_UAT_dictionary_inventory.sql did not match.
--
-- The first run of 01 matched only 8 of the 14 names. Not found:
--   Request for Extension for WSP-ATR Submission   (form)
--   WSP-ATR Recommended for Approval               (info window)
--   SDR Request Org Link                           (window)
--   Requests for Extension (Batch) - WSP-ATR       (window)
--   Interseta transfer to MQA                      (window)
--   Interseta transfer from MQA                    (window)
--
-- Shows candidate menus (name in AD_Menu, and the translated name you may see on screen),
-- with what each one opens. Copy the right "menu_name" values into sdr_menu_names in
-- 01_UAT_dictionary_inventory.sql and run 01 again.
-- =====================================================================================

SELECT m.name                    AS menu_name,
       string_agg(DISTINCT t.name, ' / ') FILTER (WHERE t.name <> m.name) AS translated_name,
       m.action,
       coalesce(w.name, f.name || ' [' || coalesce(f.classname, '') || ']', iw.name, p.value) AS opens,
       m.isactive, m.entitytype, m.ad_menu_id, m.ad_menu_uu
FROM ad_menu m
LEFT JOIN ad_menu_trl t     ON t.ad_menu_id = m.ad_menu_id
LEFT JOIN ad_window w       ON w.ad_window_id = m.ad_window_id
LEFT JOIN ad_form f         ON f.ad_form_id = m.ad_form_id
LEFT JOIN ad_infowindow iw  ON iw.ad_infowindow_id = m.ad_infowindow_id
LEFT JOIN ad_process p      ON p.ad_process_id = m.ad_process_id
WHERE EXISTS (
        SELECT 1
        FROM unnest(ARRAY['%extension%', '%recommend%', '%interseta%', '%inter-seta%', '%inter seta%',
                          '%transfer%mqa%', '%org%link%', '%link%org%']) pat
        WHERE m.name ILIKE pat OR t.name ILIKE pat OR w.name ILIKE pat OR iw.name ILIKE pat
      )
GROUP BY m.ad_menu_id, m.name, m.action, w.name, f.name, f.classname, iw.name, p.value,
         m.isactive, m.entitytype, m.ad_menu_uu
ORDER BY m.name;
