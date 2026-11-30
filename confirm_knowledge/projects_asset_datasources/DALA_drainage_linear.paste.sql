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
    meas.m_no_number_of,
    attr.a_dafd_direction_of_flow,
    attr.a_dafd_direction_of_flow_text,
    attr.a_daot_outfall_location,
    attr.a_daot_outfall_location_text,
    attr.a_dlat_linear_asset_type,
    attr.a_dlat_linear_asset_type_text,
    attr.a_down_likely_ownership,
    attr.a_down_likely_ownership_text,
    attr.a_dpis_pipe_size_in,
    attr.a_dpis_pipe_size_in_text
FROM feature
    JOIN feature_type          ON feature_type.feature_type_code = feature.feature_type_code
    LEFT JOIN site             ON site.site_code = feature.site_code
    LEFT JOIN central_site     ON central_site.site_code = feature.site_code
    LEFT JOIN area             ON area.area_code = feature.area_code
    LEFT JOIN ward             ON ward.ward_code = feature.ward_code
    LEFT JOIN (
        SELECT m.site_code, m.plot_number,
               MAX(CASE WHEN m.measurement_code = 'NO'   THEN m.feature_quantity END) AS m_no_number_of
        FROM feat_measurement m
        WHERE m.measurement_code IN ('NO')
        GROUP BY m.site_code, m.plot_number
    ) meas ON meas.site_code = feature.site_code AND meas.plot_number = feature.plot_number
    LEFT JOIN (
        SELECT a.site_code, a.plot_number,
               MAX(CASE WHEN a.attrib_type_code = 'DAFD' THEN av.attrib_value_name END) AS a_dafd_direction_of_flow,
               MAX(CASE WHEN a.attrib_type_code = 'DAFD' THEN a.feat_attrib_notes END)  AS a_dafd_direction_of_flow_text,
               MAX(CASE WHEN a.attrib_type_code = 'DAOT' THEN av.attrib_value_name END) AS a_daot_outfall_location,
               MAX(CASE WHEN a.attrib_type_code = 'DAOT' THEN a.feat_attrib_notes END)  AS a_daot_outfall_location_text,
               MAX(CASE WHEN a.attrib_type_code = 'DLAT' THEN av.attrib_value_name END) AS a_dlat_linear_asset_type,
               MAX(CASE WHEN a.attrib_type_code = 'DLAT' THEN a.feat_attrib_notes END)  AS a_dlat_linear_asset_type_text,
               MAX(CASE WHEN a.attrib_type_code = 'DOWN' THEN av.attrib_value_name END) AS a_down_likely_ownership,
               MAX(CASE WHEN a.attrib_type_code = 'DOWN' THEN a.feat_attrib_notes END)  AS a_down_likely_ownership_text,
               MAX(CASE WHEN a.attrib_type_code = 'DPIS' THEN av.attrib_value_name END) AS a_dpis_pipe_size_in,
               MAX(CASE WHEN a.attrib_type_code = 'DPIS' THEN a.feat_attrib_notes END)  AS a_dpis_pipe_size_in_text
        FROM feat_attrib_type a
            LEFT JOIN attribute_value av ON av.attrib_type_code = a.attrib_type_code AND av.attrib_value_code = a.attrib_value_code
        WHERE a.attrib_type_code IN ('DAFD', 'DAOT', 'DLAT', 'DOWN', 'DPIS')
        GROUP BY a.site_code, a.plot_number
    ) attr ON attr.site_code = feature.site_code AND attr.plot_number = feature.plot_number
WHERE feature_type.feature_group_code = 'DALA'
  AND feature.feature_deadflag = 'N'
