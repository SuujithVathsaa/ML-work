/* =====================================================================
   Confirm schema snapshot: Oracle export queries
   ---------------------------------------------------------------------
   Run each statement ONCE in SQL Developer / Toad while connected as the
   Confirm schema user (or as a user that can see the Confirm tables), and
   export each result to CSV with the file name shown in the header.
   Keep the column headers. Put the CSV files in one folder, then run
       python3 build_snapshot.py <that folder>
   (see README.md). Nothing here changes data; every statement is a SELECT,
   so each one can also be pasted into a throw-away Confirm Data Source.

   OWNER: the statements use the connected user's own schema. If the Confirm
   tables belong to another schema, replace
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
   with the schema name in quotes, for example 'CONFIRM'.

   PRIVACY: the snapshot holds table structure and lookup (code/name) data
   only. Do not add person tables (users, action officers, enquiries,
   customers) to section L.
   ===================================================================== */


/* ---- 1. tables.csv : every table and view -------------------------- */
SELECT t.table_name,
       'TABLE'          AS object_type,
       t.num_rows,
       c.comments
FROM   all_tables t,
       all_tab_comments c
WHERE  t.owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND  c.owner (+) = t.owner
  AND  c.table_name (+) = t.table_name
UNION ALL
SELECT v.view_name,
       'VIEW',
       NULL,
       c.comments
FROM   all_views v,
       all_tab_comments c
WHERE  v.owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND  c.owner (+) = v.owner
  AND  c.table_name (+) = v.view_name
ORDER  BY 1;


/* ---- 2. columns.csv : every column of every table and view --------- */
SELECT tc.table_name,
       tc.column_id,
       tc.column_name,
       tc.data_type,
       tc.data_length,
       tc.data_precision,
       tc.data_scale,
       tc.nullable,
       cc.comments
FROM   all_tab_columns tc,
       all_col_comments cc
WHERE  tc.owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND  cc.owner (+) = tc.owner
  AND  cc.table_name (+) = tc.table_name
  AND  cc.column_name (+) = tc.column_name
ORDER  BY tc.table_name, tc.column_id;


/* ---- 3. constraints.csv : primary keys, unique keys, foreign keys --
   Confirm may declare few foreign keys; an empty or short result is
   still useful, because build_snapshot.py infers joins from shared
   key column names.                                                   */
SELECT cc.table_name,
       c.constraint_name,
       c.constraint_type,
       cc.position,
       cc.column_name,
       rc.table_name   AS r_table_name,
       rcc.column_name AS r_column_name
FROM   all_constraints c,
       all_cons_columns cc,
       all_constraints rc,
       all_cons_columns rcc
WHERE  c.owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND  c.constraint_type IN ('P', 'U', 'R')
  AND  cc.owner = c.owner
  AND  cc.constraint_name = c.constraint_name
  AND  rc.owner (+) = c.r_owner
  AND  rc.constraint_name (+) = c.r_constraint_name
  AND  rcc.owner (+) = rc.owner
  AND  rcc.constraint_name (+) = rc.constraint_name
  AND  rcc.position (+) = cc.position
ORDER  BY cc.table_name, c.constraint_type, c.constraint_name, cc.position;


/* ---- 4. indexes.csv : indexes (unique indexes reveal real keys when
        no primary key is declared)                                    */
SELECT i.table_name,
       i.index_name,
       i.uniqueness,
       ic.column_position,
       ic.column_name
FROM   all_indexes i,
       all_ind_columns ic
WHERE  i.owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND  ic.index_owner = i.owner
  AND  ic.index_name = i.index_name
ORDER  BY i.table_name, i.index_name, ic.column_position;


/* ---- 5. The most important lookup tables (section L) ---------------
   Export each result as lookup_<table>.csv, for example
   lookup_feature_group.csv. These give the agent the REAL codes and
   names (which asset codes are feature groups, which observation types
   exist, which job statuses and their flags, and so on).
   Run only the ones that exist in your version; skip any that fail.   */

-- L1  lookup_feature_group.csv
SELECT * FROM feature_group;
-- L2  lookup_feature_type.csv
SELECT * FROM feature_type;
-- L3  lookup_measurement_type.csv
SELECT * FROM measurement_type;
-- L4  lookup_attribute_type.csv
SELECT * FROM attribute_type;
-- L5  lookup_observe_type.csv
SELECT * FROM observe_type;
-- L6  lookup_observe_parameter.csv
SELECT * FROM observe_parameter;
-- L7  lookup_group_measure_type.csv
SELECT * FROM group_measure_type;
-- L8  lookup_group_attribute.csv
SELECT * FROM group_attribute;
-- L9  lookup_observe_type_feat.csv
SELECT * FROM observe_type_feat;
-- L10 lookup_site_class.csv
SELECT * FROM site_class;
-- L11 lookup_inspection_type.csv
SELECT * FROM inspection_type;
-- L12 lookup_defect_type.csv
SELECT * FROM defect_type;
-- L13 lookup_job_status.csv   (shows the flags: commit, outstanding, in progress ...)
SELECT * FROM job_status;
-- L14 lookup_job_type.csv
SELECT * FROM job_type;


/* ---- G. Gang discovery (run, then export as gang_tables.csv) -------
   Gang tables are named in the Confirm manuals (gang_job, allocated_task)
   but their columns are not. This lists every gang / booking / shift /
   contractor / route table with its columns, so the agent can write
   verified gang SQL. (Section 2 already contains these columns; this
   short list is just a quick check you can paste into a chat.)       */
SELECT table_name, column_id, column_name, data_type, nullable
FROM   all_tab_columns
WHERE  owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND  (   table_name IN ('GANG_JOB', 'ALLOCATED_TASK')
        OR table_name LIKE '%GANG%'
        OR table_name LIKE 'BOOKING%'
        OR table_name LIKE '%SHIFT%'
        OR table_name LIKE '%CONTRACTOR%'
        OR table_name LIKE '%ROUTE%')
ORDER  BY table_name, column_id;
