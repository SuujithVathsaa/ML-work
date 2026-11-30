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
    meas.m_s008_span_no,
    meas.m_s009_construction_length,
    meas.m_s011_square_span,
    meas.m_s012_width,
    meas.m_s013_span_area
FROM feature
    JOIN feature_type          ON feature_type.feature_type_code = feature.feature_type_code
    LEFT JOIN site             ON site.site_code = feature.site_code
    LEFT JOIN central_site     ON central_site.site_code = feature.site_code
    LEFT JOIN area             ON area.area_code = feature.area_code
    LEFT JOIN ward             ON ward.ward_code = feature.ward_code
    LEFT JOIN (
        SELECT m.site_code, m.plot_number,
               MAX(CASE WHEN m.measurement_code = 'S008' THEN m.feature_quantity END) AS m_s008_span_no,
               MAX(CASE WHEN m.measurement_code = 'S009' THEN m.feature_quantity END) AS m_s009_construction_length,
               MAX(CASE WHEN m.measurement_code = 'S011' THEN m.feature_quantity END) AS m_s011_square_span,
               MAX(CASE WHEN m.measurement_code = 'S012' THEN m.feature_quantity END) AS m_s012_width,
               MAX(CASE WHEN m.measurement_code = 'S013' THEN m.feature_quantity END) AS m_s013_span_area
        FROM feat_measurement m
        WHERE m.measurement_code IN ('S008', 'S009', 'S011', 'S012', 'S013')
        GROUP BY m.site_code, m.plot_number
    ) meas ON meas.site_code = feature.site_code AND meas.plot_number = feature.plot_number
WHERE feature_type.feature_group_code = 'SPAN'
  AND feature.feature_deadflag = 'N'
