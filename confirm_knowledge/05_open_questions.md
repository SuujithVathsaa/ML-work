# Open questions

These are unverified facts and how to check each one. Update this file as each one is resolved.

| # | Question | Why it matters | How to check |
|---|---|---|---|
| Q1 | Are the workbook asset codes (AA, DAGA …) **feature group** codes rather than feature type codes? | Decides the filter in every asset data source | `SELECT feature_group_code, COUNT(*) FROM feature_type WHERE feature_group_code IN ('AA','DAGA') GROUP BY feature_group_code`. Compare with the same query on `feature.feature_type_code`. |
| Q2 | ~~Does `central_site.display_address` exist?~~ **Resolved [live]: no.** Confirm returns ORA-00904, so use `central_site.site_address`. | Core column | Done |
| Q3 | Is `observe_type.observe_type_code` unique? | The per-code join would duplicate rows if not. The AA query no longer depends on it (pivoted inline views). | `SELECT observe_type_code, COUNT(*) FROM observe_type GROUP BY observe_type_code HAVING COUNT(*) > 1` |
| Q4 | Is `feat_cond_grade` kept up to date by inspections? | Decides between "current condition" and "latest inspection" for observations | Compare `feat_cond_grade` with the latest `insp_condition` for a few gullies |
| Q5 | Which `attribute_type.attrib_type_flag` values mean pick list, text and number, and where are numeric attribute values stored? | Picking the right attribute value column | `SELECT attrib_type_code, attrib_type_flag FROM attribute_type WHERE attrib_type_code IN ('TALO','TAT','PWA')`, then inspect `feat_attrib_notes` |
| Q6 | What coordinate system is set in Map System Settings? Presumably British National Grid. | Labelling the Easting and Northing columns | The Confirm Map System Settings screen |
| Q7 | Does the Data Source editor accept `--` comments inside the SQL? | Whether paste-ready SQL can keep its comments | Try it once |
| Q8 | Does `site.site_class_code` differ from `feature.site_class_code`? | Which one the "site class" column should use | Compare the two values for the same features |
| Q9 | What are the columns of `gang_job` and `allocated_task`, and what are the gang, route, allocation-rule, booking and shift-pattern tables called in this version? | Every gang SQL template in `06_gangs_and_work_allocation.md` has `<placeholder>` columns until this is known | Run section G of `schema_snapshot/extract_schema.sql`, or build the full snapshot |
| Q10 | Does this council's UI say "Gang" or "Team"? | Wording in answers | Look at the Gang Allocation folder |
| Q11 | Is the "Allocated to Team/Gang" job status configured, with Commit, Outstanding and Send Jobs to Device for Gang ticked? | Allocation events and the `gang_job` / `allocated_task` tables depend on it | Contract Management System Settings |
| Q12 | Is the council scheduling with ConfirmWorkzone, the desktop Scheduling screen, or only allocation rules? | They must not be mixed; decides which table to report from | Ask the scheduler; check ConfirmWorkzone security rights |
| Q13 | Which Confirm version is the council on? | The manuals are v21 to v26; screens differ | Help > About |
