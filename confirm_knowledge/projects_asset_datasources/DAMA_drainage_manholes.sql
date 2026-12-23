/* =====================================================================
   Information Team – Drainage Asset - Manholes   (feature group DAMA)
   ---------------------------------------------------------------------
   Platform : Oracle (Confirm data source - paste from SELECT onwards;
              the editor rejects anything that does not start with SELECT,
              so remove this comment block before pasting).
   Grain    : one row per live feature (feature PK = site_code, plot_number).

   Why no duplicate rows:
     Measurements and attributes are each pre-aggregated in an
     inline view GROUPed BY site_code, plot_number, so each view returns at
     most one row per feature whatever the child tables hold. The remaining
     joins (feature_type, site, central_site, area, ward) are on primary keys.
     The earlier version joined observe_type ON observe_type_code = 'XX'; if a
     code exists on more than one observe_type row, that join repeated every
     feature, so observe_type is now joined on its key inside the view.
     If a feature really has two values for one code, MAX keeps one of them.
     Missing values come back NULL; the feature is never dropped.

   Assumptions to check on the first run:
     A1 'DAMA' is a feature GROUP code (feature_type.feature_group_code).
        If the query returns 0 rows, change the last-but-one line to
        feature.feature_type_code = 'DAMA'.
     A2 Resolved: central_site.display_address does not exist (ORA-00904),
        so the query uses central_site.site_address.
     A4 No observations: every DAMA observation is marked NO in the workbook.
   ===================================================================== */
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
    meas.m_dmdi_depth_to_invert,
    attr.a_daci_asset_condition,
    attr.a_daci_asset_condition_text,
    attr.a_dafd_direction_of_flow,
    attr.a_dafd_direction_of_flow_text,
    attr.a_dmkr_keys_required,
    attr.a_dmkr_keys_required_text,
    attr.a_dmty_manhole_type,
    attr.a_dmty_manhole_type_text,
    attr.a_down_likely_ownership,
    attr.a_down_likely_ownership_text,
    attr.a_dpis_pipe_size_in,
    attr.a_dpis_pipe_size_in_text,
    attr.a_dpos_pipe_size_out,
    attr.a_dpos_pipe_size_out_text,
    attr.a_tmr_traffic_management,
    attr.a_tmr_traffic_management_text
FROM feature
    JOIN feature_type          ON feature_type.feature_type_code = feature.feature_type_code
    LEFT JOIN site             ON site.site_code = feature.site_code
    LEFT JOIN central_site     ON central_site.site_code = feature.site_code
    LEFT JOIN area             ON area.area_code = feature.area_code
    LEFT JOIN ward             ON ward.ward_code = feature.ward_code
    LEFT JOIN (
        SELECT m.site_code, m.plot_number,
               MAX(CASE WHEN m.measurement_code = 'DMDI' THEN m.feature_quantity END) AS m_dmdi_depth_to_invert
        FROM feat_measurement m
        WHERE m.measurement_code IN ('DMDI')
        GROUP BY m.site_code, m.plot_number
    ) meas ON meas.site_code = feature.site_code AND meas.plot_number = feature.plot_number
    LEFT JOIN (
        SELECT a.site_code, a.plot_number,
               MAX(CASE WHEN a.attrib_type_code = 'DACI' THEN av.attrib_value_name END) AS a_daci_asset_condition,
               MAX(CASE WHEN a.attrib_type_code = 'DACI' THEN a.feat_attrib_notes END)  AS a_daci_asset_condition_text,
               MAX(CASE WHEN a.attrib_type_code = 'DAFD' THEN av.attrib_value_name END) AS a_dafd_direction_of_flow,
               MAX(CASE WHEN a.attrib_type_code = 'DAFD' THEN a.feat_attrib_notes END)  AS a_dafd_direction_of_flow_text,
               MAX(CASE WHEN a.attrib_type_code = 'DMKR' THEN av.attrib_value_name END) AS a_dmkr_keys_required,
               MAX(CASE WHEN a.attrib_type_code = 'DMKR' THEN a.feat_attrib_notes END)  AS a_dmkr_keys_required_text,
               MAX(CASE WHEN a.attrib_type_code = 'DMTY' THEN av.attrib_value_name END) AS a_dmty_manhole_type,
               MAX(CASE WHEN a.attrib_type_code = 'DMTY' THEN a.feat_attrib_notes END)  AS a_dmty_manhole_type_text,
               MAX(CASE WHEN a.attrib_type_code = 'DOWN' THEN av.attrib_value_name END) AS a_down_likely_ownership,
               MAX(CASE WHEN a.attrib_type_code = 'DOWN' THEN a.feat_attrib_notes END)  AS a_down_likely_ownership_text,
               MAX(CASE WHEN a.attrib_type_code = 'DPIS' THEN av.attrib_value_name END) AS a_dpis_pipe_size_in,
               MAX(CASE WHEN a.attrib_type_code = 'DPIS' THEN a.feat_attrib_notes END)  AS a_dpis_pipe_size_in_text,
               MAX(CASE WHEN a.attrib_type_code = 'DPOS' THEN av.attrib_value_name END) AS a_dpos_pipe_size_out,
               MAX(CASE WHEN a.attrib_type_code = 'DPOS' THEN a.feat_attrib_notes END)  AS a_dpos_pipe_size_out_text,
               MAX(CASE WHEN a.attrib_type_code = 'TMR'  THEN av.attrib_value_name END) AS a_tmr_traffic_management,
               MAX(CASE WHEN a.attrib_type_code = 'TMR'  THEN a.feat_attrib_notes END)  AS a_tmr_traffic_management_text
        FROM feat_attrib_type a
            LEFT JOIN attribute_value av ON av.attrib_type_code = a.attrib_type_code AND av.attrib_value_code = a.attrib_value_code
        WHERE a.attrib_type_code IN ('DACI', 'DAFD', 'DMKR', 'DMTY', 'DOWN', 'DPIS', 'DPOS', 'TMR')
        GROUP BY a.site_code, a.plot_number
    ) attr ON attr.site_code = feature.site_code AND attr.plot_number = feature.plot_number
WHERE feature_type.feature_group_code = 'DAMA'
  AND feature.feature_deadflag = 'N'
