SELECT COUNT(*) AS job_zone_matches
FROM  (SELECT /*+ NO_MERGE LEADING(p zone) USE_NL(zone) */
               p.job_number, zone.central_asset_id
        FROM   (SELECT /*+ NO_MERGE LEADING(z j) USE_MERGE(j) */
                       j.*, z.zone_site, z.zone_plot
                FROM   /* the RISK / AREA zones, each with its bounding box */
               (SELECT /*+ NO_MERGE */
                       feature.site_code AS zone_site, feature.plot_number AS zone_plot,
                       sdo_geom.sdo_min_mbr_ordinate(feature.sp_geography, 1) AS min_e,
                       sdo_geom.sdo_max_mbr_ordinate(feature.sp_geography, 1) AS max_e,
                       sdo_geom.sdo_min_mbr_ordinate(feature.sp_geography, 2) AS min_n,
                       sdo_geom.sdo_max_mbr_ordinate(feature.sp_geography, 2) AS max_n
                FROM   feature_type, feature
                WHERE  feature_type.feature_group_code = 'AMYA'
                  AND  feature.feature_type_code = feature_type.feature_type_code
                  AND  feature.central_asset_id IN ( 'RISK', 'AREA' )) z,
               /* only the open jobs this report needs */
               (SELECT /*+ NO_MERGE */
                       job.job_number, job.site_code, job.plot_number, job.priority_code,
                       job.job_easting, job.job_northing, job_type.job_type_code
                FROM   job, job_type, job_status_log, job_attribute job_attribute_6
                WHERE  job.job_type_key = job_type.job_type_key
                  AND  job_type.job_type_code IN ('DRDC','DROT','DRCG','DDCL','DNAI', 'CWDD', 'FWDD', 'VDDI', 'CWIR','CWIA','FWIA','FWIR' )
                  AND  job.actual_comp_date IS NULL
                  AND  job.job_easting IS NOT NULL
                  AND  job.job_northing IS NOT NULL
                  AND  job.priority_code <> 'APW'
                  AND  job_status_log.job_number = job.job_number
                  AND  job_status_log.job_log_number = job.job_log_number
                  AND  job_status_log.status_code NOT IN ('0350', '0360', '0370', '0750', '0760', '0800' )
                  AND  job_attribute_6.job_number = job.job_number
                  AND  job_attribute_6.param_type_code = 'WR'
                  AND  job_attribute_6.param_value_code = 'YES') j
                WHERE  j.job_easting  >= z.min_e AND j.job_easting  <= z.max_e
                  AND  j.job_northing >= z.min_n AND j.job_northing <= z.max_n) p,
               feature zone
        WHERE  zone.site_code = p.zone_site
          AND  zone.plot_number = p.zone_plot
          AND  sdo_geom.relate(zone.sp_geography, 'CONTAINS', Sdo_geometry(2001, zone.sp_geography.sdo_srid, Sdo_point_type(p.job_easting, p.job_northing, NULL), NULL, NULL), 0.005) = 'CONTAINS') m
