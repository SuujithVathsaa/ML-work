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
    meas.m_grad_gradient_pct,
    meas.m_vol_volume_m3,
    attr.a_kpa_known_problem_area,
    attr.a_kpa_known_problem_area_text,
    attr.a_oap_only_access_point,
    attr.a_oap_only_access_point_text,
    attr.a_ptre_persons_to_treat,
    attr.a_ptre_persons_to_treat_text,
    attr.a_pwa_dist_to_next_asset,
    attr.a_pwa_dist_to_next_asset_text,
    attr.a_slfb_suitable_location,
    attr.a_slfb_suitable_location_text,
    attr.a_spr_speed_road_assessed,
    attr.a_spr_speed_road_assessed_text,
    attr.a_sra_speed_road_joining,
    attr.a_sra_speed_road_joining_text,
    attr.a_tret_on_treated_network,
    attr.a_tret_on_treated_network_text,
    attr.a_wasl_strategic_level,
    attr.a_wasl_strategic_level_text,
    attr.a_wta_type_of_asset,
    attr.a_wta_type_of_asset_text
FROM feature
    JOIN feature_type          ON feature_type.feature_type_code = feature.feature_type_code
    LEFT JOIN site             ON site.site_code = feature.site_code
    LEFT JOIN central_site     ON central_site.site_code = feature.site_code
    LEFT JOIN area             ON area.area_code = feature.area_code
    LEFT JOIN ward             ON ward.ward_code = feature.ward_code
    LEFT JOIN (
        SELECT m.site_code, m.plot_number,
               MAX(CASE WHEN m.measurement_code = 'GRAD' THEN m.feature_quantity END) AS m_grad_gradient_pct,
               MAX(CASE WHEN m.measurement_code = 'VOL' THEN m.feature_quantity END) AS m_vol_volume_m3
        FROM feat_measurement m
        WHERE m.measurement_code IN ('GRAD', 'VOL')
        GROUP BY m.site_code, m.plot_number
    ) meas ON meas.site_code = feature.site_code AND meas.plot_number = feature.plot_number
    LEFT JOIN (
        SELECT a.site_code, a.plot_number,
               MAX(CASE WHEN a.attrib_type_code = 'KPA'  THEN av.attrib_value_name END) AS a_kpa_known_problem_area,
               MAX(CASE WHEN a.attrib_type_code = 'KPA'  THEN a.feat_attrib_notes END)  AS a_kpa_known_problem_area_text,
               MAX(CASE WHEN a.attrib_type_code = 'OAP'  THEN av.attrib_value_name END) AS a_oap_only_access_point,
               MAX(CASE WHEN a.attrib_type_code = 'OAP'  THEN a.feat_attrib_notes END)  AS a_oap_only_access_point_text,
               MAX(CASE WHEN a.attrib_type_code = 'PTRE' THEN av.attrib_value_name END) AS a_ptre_persons_to_treat,
               MAX(CASE WHEN a.attrib_type_code = 'PTRE' THEN a.feat_attrib_notes END)  AS a_ptre_persons_to_treat_text,
               MAX(CASE WHEN a.attrib_type_code = 'PWA'  THEN av.attrib_value_name END) AS a_pwa_dist_to_next_asset,
               MAX(CASE WHEN a.attrib_type_code = 'PWA'  THEN a.feat_attrib_notes END)  AS a_pwa_dist_to_next_asset_text,
               MAX(CASE WHEN a.attrib_type_code = 'SLFB' THEN av.attrib_value_name END) AS a_slfb_suitable_location,
               MAX(CASE WHEN a.attrib_type_code = 'SLFB' THEN a.feat_attrib_notes END)  AS a_slfb_suitable_location_text,
               MAX(CASE WHEN a.attrib_type_code = 'SPR'  THEN av.attrib_value_name END) AS a_spr_speed_road_assessed,
               MAX(CASE WHEN a.attrib_type_code = 'SPR'  THEN a.feat_attrib_notes END)  AS a_spr_speed_road_assessed_text,
               MAX(CASE WHEN a.attrib_type_code = 'SRA'  THEN av.attrib_value_name END) AS a_sra_speed_road_joining,
               MAX(CASE WHEN a.attrib_type_code = 'SRA'  THEN a.feat_attrib_notes END)  AS a_sra_speed_road_joining_text,
               MAX(CASE WHEN a.attrib_type_code = 'TRET' THEN av.attrib_value_name END) AS a_tret_on_treated_network,
               MAX(CASE WHEN a.attrib_type_code = 'TRET' THEN a.feat_attrib_notes END)  AS a_tret_on_treated_network_text,
               MAX(CASE WHEN a.attrib_type_code = 'WASL' THEN av.attrib_value_name END) AS a_wasl_strategic_level,
               MAX(CASE WHEN a.attrib_type_code = 'WASL' THEN a.feat_attrib_notes END)  AS a_wasl_strategic_level_text,
               MAX(CASE WHEN a.attrib_type_code = 'WTA'  THEN av.attrib_value_name END) AS a_wta_type_of_asset,
               MAX(CASE WHEN a.attrib_type_code = 'WTA'  THEN a.feat_attrib_notes END)  AS a_wta_type_of_asset_text
        FROM feat_attrib_type a
            LEFT JOIN attribute_value av ON av.attrib_type_code = a.attrib_type_code AND av.attrib_value_code = a.attrib_value_code
        WHERE a.attrib_type_code IN ('KPA', 'OAP', 'PTRE', 'PWA', 'SLFB', 'SPR', 'SRA', 'TRET', 'WASL', 'WTA')
        GROUP BY a.site_code, a.plot_number
    ) attr ON attr.site_code = feature.site_code AND attr.plot_number = feature.plot_number
WHERE feature_type.feature_group_code = 'WGBC'
  AND feature.feature_deadflag = 'N'
