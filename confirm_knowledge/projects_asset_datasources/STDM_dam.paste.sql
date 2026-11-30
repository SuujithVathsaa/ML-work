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
    meas.m_otwl_overflow_top_water,
    meas.m_s009_construction_length,
    meas.m_s017_max_retained_height,
    meas.m_scap_storage_capacity,
    attr.a_dcon_date_constructed,
    attr.a_dcon_date_constructed_text
FROM feature
    JOIN feature_type          ON feature_type.feature_type_code = feature.feature_type_code
    LEFT JOIN site             ON site.site_code = feature.site_code
    LEFT JOIN central_site     ON central_site.site_code = feature.site_code
    LEFT JOIN area             ON area.area_code = feature.area_code
    LEFT JOIN ward             ON ward.ward_code = feature.ward_code
    LEFT JOIN (
        SELECT m.site_code, m.plot_number,
               MAX(CASE WHEN m.measurement_code = 'OTWL' THEN m.feature_quantity END) AS m_otwl_overflow_top_water,
               MAX(CASE WHEN m.measurement_code = 'S009' THEN m.feature_quantity END) AS m_s009_construction_length,
               MAX(CASE WHEN m.measurement_code = 'S017' THEN m.feature_quantity END) AS m_s017_max_retained_height,
               MAX(CASE WHEN m.measurement_code = 'SCAP' THEN m.feature_quantity END) AS m_scap_storage_capacity
        FROM feat_measurement m
        WHERE m.measurement_code IN ('OTWL', 'S009', 'S017', 'SCAP')
        GROUP BY m.site_code, m.plot_number
    ) meas ON meas.site_code = feature.site_code AND meas.plot_number = feature.plot_number
    LEFT JOIN (
        SELECT a.site_code, a.plot_number,
               MAX(CASE WHEN a.attrib_type_code = 'DCON' THEN av.attrib_value_name END) AS a_dcon_date_constructed,
               MAX(CASE WHEN a.attrib_type_code = 'DCON' THEN a.feat_attrib_notes END)  AS a_dcon_date_constructed_text
        FROM feat_attrib_type a
            LEFT JOIN attribute_value av ON av.attrib_type_code = a.attrib_type_code AND av.attrib_value_code = a.attrib_value_code
        WHERE a.attrib_type_code IN ('DCON')
        GROUP BY a.site_code, a.plot_number
    ) attr ON attr.site_code = feature.site_code AND attr.plot_number = feature.plot_number
WHERE feature_type.feature_group_code = 'STDM'
  AND feature.feature_deadflag = 'N'
