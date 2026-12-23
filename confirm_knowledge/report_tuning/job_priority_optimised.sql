SELECT b.job_number,
job_status.status_name,
central_site.site_name,
town.town_name,
job.job_notes,
b.overall,
case when job_type.job_type_code IN ('DRDC','DROT','DRCG','DDCL','DNAI', 'CWDD', 'FWDD', 'VDDI') then 'Drainage Crew' else 'Reactive Crew' end as Gangtype,
job_type.job_type_name,
'X' as  param_value_code,
       b.overall,
       b.rank,
case when    b.rank <= 20 then '1-Top 20 Jobs'
when    b.rank <= 50 then '2-Top 21-50 Jobs'
when    b.rank <= 100 then '3-Top 51-100 Jobs'
when    b.rank <= 500 then '4-Top 101-500 Jobs'
else '5-Top 501+' end as Grouping,
parameter_value.param_value_name as TMRequirment,
case
when central_site.area_code in ('CCBR','CCCT','CCC','CCEH','CCHG','CCHN','CCNC','SSB','SSCH','SSC','SSGW','SSK','SSP','SSPE','SSWO') then 'MK'
when central_site.area_code in ('LBN','LBS','LCN','LCS','LRE','LRN','LRS','LRW','SSE','SSW','TMP','TMTH','TMTC','TMW','TMWI') then 'GH'
when central_site.area_code in ('NAC','NBP','NK','NMB','NNR','NNS','NSK','NTR','NWT','SMBN','SMBS','SMC','SMCC','SMCV','SMLR','SMLS') then 'DG'
when central_site.area_code in ('ESBS','ESBT','ESBW','ESBR','ESD','ESNF','ESS','ESUR','ESUT','SEG','SC','SN','STV','SWR','SSR','SSU') then 'RR'
Else 'Error'
End as CHEO,
central_site.ward_code
FROM  (SELECT a.job_number,
              a.overall,
              Rank()
                over(PARTITION BY a.gangtype
                  ORDER BY a.overall DESC) as rank
       FROM   (SELECT f.job_number,
                      SUM(f.priorityscore) + SUM(f.whatscore)
                      + SUM(f.whoscore) + SUM(f.locscore)
                      + SUM(f.speedscore) + SUM(f.repscore)
                      + SUM(f.classscore) + SUM(f.custscore)
                      + SUM(f.ctypescore) + SUM(f.zonescore) as overall,
f.gangtype
               FROM   (
SELECT DISTINCT
       jz.job_number,
       case when jz.job_type_code IN ('DRDC','DROT','DRCG','DDCL','DNAI', 'CWDD', 'FWDD', 'VDDI') then 'Drainage Crew' else 'Reactive Crew' end as Gangtype,
       CASE WHEN jz.priority_code IN ( 'C1', 'EMER', 'OHEM' ) THEN 2000 ELSE 0 END AS PRIORITYScore,
       jz.site_code,
       CASE WHEN job_attribute_3.param_value_code = '3PL' THEN 2.5
            WHEN job_attribute_3.param_value_code = 'GAR' THEN 5
            WHEN job_attribute_3.param_value_code = 'PRO' THEN 50
            WHEN job_attribute_3.param_value_code = 'OUT' THEN 7.5
            WHEN job_attribute_3.param_value_code = 'SPLA' THEN 1
            ELSE 0 END as WHATScore,
       CASE WHEN job_attribute_4.param_value_code = 'PL' THEN 2.5
            WHEN job_attribute_4.param_value_code = 'VCW' THEN 5
            WHEN job_attribute_4.param_value_code = 'VRC' THEN 10
            WHEN job_attribute_4.param_value_code = 'PH' THEN 7.5
            ELSE 0 END as WHOScore,
       CASE WHEN job_attribute.param_value_code = 'MJR' THEN 5
            WHEN job_attribute.param_value_code = 'HIGH' THEN 10
            WHEN job_attribute.param_value_code = 'ACS' THEN 7.5
            ELSE 0 END as LOCScore,
       CASE WHEN job_attribute_2.param_value_code IN ('40','401','50','60','70') THEN 10
            ELSE 0 END as SPEEDScore,
       x.cust_type_code,
       CASE WHEN job_attribute_5.param_value_code IN ( 'RI', 'SF' ) THEN 500
            WHEN job_attribute_5.param_value_code = '3RD' THEN 200
            ELSE 0 END as REPScore,
       CASE WHEN x.customers >= 5 THEN 10
            WHEN x.customers >= 2 THEN 5
            ELSE 0 END as CUSTScore,
       CASE WHEN x.cust_type_code IN ( 'COUN', 'EMER' ) THEN 10
            WHEN x.cust_type_code = 'BORO' THEN 5
            ELSE 0 END as CTYPEScore,
       /* road class: looked up only for the sites of the jobs found */
       DECODE(SUBSTR((SELECT MIN(ce2.site_name)
                      FROM   central_site ce1, street_cross_ref, central_site ce2
                      WHERE  ce1.site_code = jz.site_code
                        AND  street_cross_ref.site_code = ce1.site_code
                        AND  ce2.site_code = street_cross_ref.other_cross_ref
                        AND  ce2.site_code LIKE '8%'), 1, 1),
              'A', 10, 'B', 7.5, 'C', 2.5, 0) as CLASSScore,
       jz.job_type_code,
       insp_route_feat.insp_route_code,
       CASE WHEN jz.central_asset_id = 'RISK' THEN 10 ELSE 0 END as ZONEScore
FROM   /* step 2: spatial check, once per job found in step 1 */
       (SELECT /*+ NO_MERGE LEADING(j feature feature_type) USE_NL(feature) INDEX(feature FEATURE_SX1_SP_GEOGRAPHY) */
               DISTINCT
               j.job_number, j.site_code, j.plot_number, j.priority_code, j.job_type_code,
               feature.central_asset_id
        FROM   /* step 1: only the open jobs this report needs */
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
                  AND  job_attribute_6.param_value_code = 'YES') j,
               feature,
               feature_type
        WHERE  Sdo_contains(feature.sp_geography, Sdo_geometry(2001, 27700, Sdo_point_type(j.job_easting, j.job_northing, NULL), NULL, NULL)) = 'TRUE'
          AND  feature.central_asset_id IN ( 'RISK', 'AREA' )
          AND  feature_type.feature_type_code = feature.feature_type_code
          AND  feature_type.feature_group_code = 'AMYA') jz
       join feature feature2 ON feature2.site_code = jz.site_code AND feature2.plot_number = jz.plot_number
       left join insp_route_feat ON feature2.site_code = insp_route_feat.site_code AND feature2.plot_number = insp_route_feat.plot_number
       left join job_attribute ON jz.job_number = job_attribute.job_number AND job_attribute.param_type_code = 'IMP'
       left join job_attribute job_attribute_2 ON jz.job_number = job_attribute_2.job_number AND job_attribute_2.param_type_code = 'SP'
       left join job_attribute job_attribute_5 ON jz.job_number = job_attribute_5.job_number AND job_attribute_5.param_type_code = 'ESCA'
       left join job_attribute job_attribute_3 ON jz.job_number = job_attribute_3.job_number AND job_attribute_3.param_type_code = 'FRN'
       left join job_attribute job_attribute_4 ON jz.job_number = job_attribute_4.job_number AND job_attribute_4.param_type_code = 'FRN2'
       /* customers: counted only for open 'WR = YES' jobs, not the whole enquiry history */
       left join (SELECT enquiry.job_number, enquiry_customer.cust_type_code,
                         Count(enquiry_customer.customer_number) AS customers
                  FROM   enquiry, enquiry_cust_link, enquiry_customer
                  WHERE  enquiry_cust_link.enquiry_number = enquiry.enquiry_number
                    AND  enquiry_customer.customer_number = enquiry_cust_link.customer_number
                    AND  enquiry.job_number IN (SELECT jo.job_number
                                                FROM   job jo, job_attribute wr
                                                WHERE  jo.actual_comp_date IS NULL
                                                  AND  wr.job_number = jo.job_number
                                                  AND  wr.param_type_code = 'WR'
                                                  AND  wr.param_value_code = 'YES')
                  GROUP  BY enquiry.job_number, enquiry_customer.cust_type_code) x ON x.job_number = jz.job_number
 )f
      GROUP  BY f.gangtype, f.job_number)a)b,
job
  left join job_attribute job_attribute_3
         ON job.job_number = job_attribute_3.job_number
        AND job_attribute_3.param_type_code = 'TMR'
join parameter_value on
parameter_value.param_value_code =job_attribute_3.param_value_code
       AND parameter_value.param_type_code = 'TMR',
job_status_log,
job_status,
job_type,
central_site,
town,
locality
Where
job.job_number = job_status_log.job_number and job.job_log_number = job_status_log.job_log_number and job.job_number = b.job_number and job.site_code = central_site.site_code and job_status.status_code = job_status_log.status_code and job_type.job_type_key =job.job_type_key and central_site.locality_id = locality.locality_id and town.town_id = locality.town_id
