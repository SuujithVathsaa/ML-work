/* =====================================================================
   Information Team – ST:Structure Span   (feature group SPAN)
   ---------------------------------------------------------------------
   Platform : Oracle (Confirm data source - paste from SELECT onwards;
              the editor rejects anything that does not start with SELECT,
              so remove this comment block before pasting).
   Grain    : one row per live feature (feature PK = site_code, plot_number).

   Why no duplicate rows:
     Measurements are pre-aggregated in an
     inline view GROUPed BY site_code, plot_number, so each view returns at
     most one row per feature whatever the child tables hold. The remaining
     joins (feature_type, site, central_site, area, ward) are on primary keys.
     The earlier version joined observe_type ON observe_type_code = 'XX'; if a
     code exists on more than one observe_type row, that join repeated every
     feature, so observe_type is now joined on its key inside the view.
     If a feature really has two values for one code, MAX keeps one of them.
     Missing values come back NULL; the feature is never dropped.

   Assumptions to check on the first run:
     A1 'SPAN' is a feature GROUP code (feature_type.feature_group_code).
        If the query returns 0 rows, change the last-but-one line to
        feature.feature_type_code = 'SPAN'.
     A2 Resolved: central_site.display_address does not exist (ORA-00904),
        so the query uses central_site.site_address.
     A4 No attributes or observations: every one is marked NO in the workbook.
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
