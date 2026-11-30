SELECT
    site.site_code,
    site.site_class_code,
    central_site.site_name,
    central_site.site_address,
    feature.feature_location,
    feature.feature_type_code,
    feature_type.feature_type_name,
    feature_type.feature_group_code,
    feature.plot_number,
    feature.feature_id,
    feature.area_code,
    area.area_name,
    feature.ward_code,
    ward.ward_name,
    feature.central_asset_id,
    feature.feat_cent_east                 AS easting,
    feature.feat_cent_north                AS northing,
    meas.m_s015_cw_width_above_wall,
    meas.m_s016_wall_length,
    meas.m_s017_max_retained_height,
    meas.m_s018_no_of_sections
FROM feature
    JOIN feature_type          ON feature_type.feature_type_code = feature.feature_type_code
    LEFT JOIN site             ON site.site_code = feature.site_code
    LEFT JOIN central_site     ON central_site.site_code = feature.site_code
    LEFT JOIN area             ON area.area_code = feature.area_code
    LEFT JOIN ward             ON ward.ward_code = feature.ward_code
    LEFT JOIN (
        SELECT m.site_code, m.plot_number,
               MAX(CASE WHEN m.measurement_code = 'S015' THEN m.feature_quantity END) AS m_s015_cw_width_above_wall,
               MAX(CASE WHEN m.measurement_code = 'S016' THEN m.feature_quantity END) AS m_s016_wall_length,
               MAX(CASE WHEN m.measurement_code = 'S017' THEN m.feature_quantity END) AS m_s017_max_retained_height,
               MAX(CASE WHEN m.measurement_code = 'S018' THEN m.feature_quantity END) AS m_s018_no_of_sections
        FROM feat_measurement m
        WHERE m.measurement_code IN ('S015', 'S016', 'S017', 'S018')
        GROUP BY m.site_code, m.plot_number
    ) meas ON meas.site_code = feature.site_code AND meas.plot_number = feature.plot_number
WHERE feature_type.feature_group_code = 'STRW'
  AND feature.feature_deadflag = 'N'
