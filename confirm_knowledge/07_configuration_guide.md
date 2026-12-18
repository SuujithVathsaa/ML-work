# Configuring Confirm: what to set up, in what order, and where

Use this file for "how do I configure …" and "why doesn't … work" questions. Detail is in the manuals under
`sources/text/siemens_manuals/` (search with Grep). Tags: **[SA]** System Administration v26.30, **[CS]** Customer Services v26.30,
**[CSV]** Condition Survey v26.30, **[WM]** Works Management v21.20, **[WZ]** ConfirmWorkzone v26.30, **[TP]** Task Processor v22.00,
**[WEB]** Confirm Web v23.20, **[REP]** Reporting v22.00 (`sources/text/reporting-user-manual.txt`), **[data]** the asset workbook,
**[assumed]** not stated by a source.

**Not covered by any fetched manual yet:** Asset Register, Maintenance Management (SOR items, regimes, job statuses in depth),
Contract Preparation, Site Register, Performance Monitoring, Finance. For those, answers below come from cross-references inside the
other manuals and are marked accordingly. Add those PDFs to `sources/text/siemens_manuals/` to extend the agent (see its README).

## 1. Module map (folders in the Confirm client)

| Folder / module | What it holds | Key lookups |
|---|---|---|
| **Site Register** | sites (streets, parks, places), areas, wards, routes | Site, Site Class, Area, Ward, **Site Routes** (Site Lookups > Operational Lookups) |
| **Asset Register** | features (assets) on sites; their types, groups, attributes, measurements, observations | Feature Group, Feature Type, Attribute Types/Values, Measurement Types, **Observation Types / Parameters / Impact**, SOR Items and SOR Groups |
| **Asset Maintenance** | maintenance regimes, jobs, orders, job statuses, defect and inspection lookups | Maintenance Lookups: Defect Type/Category/Default Priorities, Inspection Type **[CSV]**; Job Status and Priorities live here or nearby **[assumed]** |
| **Contract Preparation** | contracts, contractors, contract areas, contractor officers | Contract, Contractor (has the **Default Gang**), Contract Area |
| **Gang Allocation & Scheduling** (module 0850) | gangs, routes, allocation rules, scheduling, bookings | Gang Lookups, Booking Resources/Types/System Settings **[WM]** |
| **Works Management** | work tickets, works costing (SMVs, labour/plant/material) | Cost Details **[WM]** |
| **Customer Services** | enquiries, bookings, fixed penalty notices, letters | Enquiry Subject, Enquiry Status, Type of Service, Customer Services System Settings **[CS]** |
| **Condition Survey** | inspection batches and routes, defects, condition grades | Inspection Type, Inspection Route, Condition Survey System Settings **[CSV]** |
| **Performance Monitoring** | failures, monitoring inspections | Failure Types |
| **ConfirmConnect / ConfirmWorkzone** | field device app / web scheduler | their own settings screens and user security |
| **Reporting** | Data Sources, reports, dashboards | see `02_data_source_rules.md` |
| **System Administration** | users, security, system settings, seed numbers, scheduled tasks, import | **[SA]** |

## 2. Recommended order to configure a new area (cross-referenced from the manuals)

1. **System Administration**: users and groups, Data Security Keys, System Settings, Seed Numbers (every "unique number" item such as
   jobs needs a seed). **[SA]**
2. **Site Register**: Area, Ward, Site Class, Sites, Site Routes. Sites must be linked to Wards for councillor links on enquiries. **[CS]**
3. **Asset Register lookups**: Measurement Types, Attribute Types and Values, Observation Parameters, Observation Types and Impact. Then
   **Feature Groups and Feature Types**; assign to each Feature Group the measurement types, attributes, observation types (with
   weighting) it uses (tables `group_measure_type`, `group_attribute`, `observe_type_feat`, see `01_schema_reference.md`). **[CSV] [data]**
4. **SOR Items and SOR Groups** (needed to raise jobs from enquiries and to correct defects). **[CS] [CSV]**
5. **Contract Preparation**: Contractors (set the Default Gang), Contracts, Contract Areas.
6. **Maintenance lookups**: Defect Types/Categories/Default Priorities and Inspection Types **[CSV]**; Job Statuses with the right flags (section 5) and Priorities.
7. **Gang lookups**: Gangs, routes, allocation rules (see `06_gangs_and_work_allocation.md`).
8. **Customer Services lookups**, **Condition Survey routes**, then **ConfirmConnect / ConfirmWorkzone** settings and security.
9. **Scheduled tasks** (Task Processor agents) so automation runs. **[SA] [TP]**

## 3. Feature (asset) configuration

- A **Feature Group** is the asset class (AA = Arboricultural Asset, DAGA = Drainage Gully …). A **Feature Type** belongs to one group.
  The workbook codes are feature group codes **[assumed; Q1 in `05_open_questions.md`]**.
- Which measurements, attributes and observations a group offers is set on the group (`group_measure_type`, `group_attribute` with a
  mandatory flag `group_attrib_mand`, `observe_type_feat`). **[REP p.94-100]** An item only appears on an asset if it is attached to the
  asset's feature group.
- **Observation types must be assigned to the feature group** (with weighting) before inspections can record them, and the group's
  **"Select for Ad Hoc Inspections"** box must be ticked for ad hoc inspections. **[CSV]**
- Observation prerequisites: Observation Types, Observation Parameters and Observation Impact lookups complete. **[CSV]**
- Asset query rules: see `02_data_source_rules.md`, `03_query_patterns.md` and `projects_asset_datasources/`.

## 4. Inspections and defects (Condition Survey) **[CSV]**

- Workflow: prepare an **Inspection Batch** (description, **Route**, **Officer**) > print > inspect > enter results as **Defects**
  (Defect tab, with a Job if needed) and/or **Condition Grades** (Condition tab) > **Comp** button or set Completion Date to close >
  **Reset** the Route for the next cycle.
- Needs: Inspection Type (follow-up, earliest follow-up, sign-off required, ConfirmConnect options), Inspection Route (visual or machine
  survey), Defect Type + Category + **Default Priorities**, SOR Groups for corrective jobs.
- Condition Survey System Settings include: duplicate-defect checks, severe defect rating, restrict device SORs by contract, set
  estimated completion date, calculate defect chainage, monitoring inspection type, priority-change justification on device.
- Data: batch > `inspection_batch`; features in a batch > `inspection_feature`; observations > `insp_condition`; defects > `defect`. The
  feature's **current** condition is `feat_cond_grade`. Always join `insp_condition` to `inspection_feature` on batch, site and plot.

## 5. Jobs, job statuses and orders

- A **Job Status** carries flags that drive behaviour. Confirmed flags: **Commit**, **Outstanding**, **In Progress**, **Complete**,
  **Can be Scheduled**, **Send Jobs to Device for Officer**, **Send Jobs to Device for Gang**. **[WM] [WZ]**
- The status used when a job is scheduled to a gang is set in **Contract Management System Settings > Allocated to Team/Gang**; it
  needs Commit + Outstanding + Send Jobs to Device for Gang, and not In Progress. **[WM] [WZ]**
- A status without Complete / Send to Device flags acts as **suspended** (the ConfirmConnect *Remove* button uses these). **[WZ]**
- Job dates: **Target Completion** (due date), **Estimated Start** (set when scheduled), **Actual Completion** (marks it done). **[WZ]**
- Jobs from Customer Services: raise from an Enquiry using SOR Groups. **[CS]**
- Re-opening a closed job: delete the actual completion date and set a status that is available for scheduling. **[WM]**
- Repeating jobs: Maintenance Regime of type "Repeating Jobs" + regime allocated to features + Officer (+ Contract if the Priority
  creates orders) + at least one SOR item with a Measurement Type + a Gang to auto-schedule. The task makes up to 1000 jobs a run. **[TP]**

## 6. Customer Services (enquiries) **[CS]**

- Largely self-contained: needs only a Site Register to log enquiries in **Fast Entry Enquiries**.
- Optional prerequisites: Sites linked to Wards (councillor); **SOR Groups** (raise Job/Order from an enquiry); **Non Work Related
  Failure Types** (raise a Failure); **Defect Types** (raise a Defect).
- Enquiry lookups: Type of Service, **Enquiry Subject** (can set a Default Duration used by ConfirmWorkzone), Operational Attribute
  Types/Category, Enquiry Subject Site, Action Officer, **Enquiry Status** (flags such as Can be Scheduled, In Progress), Follow Up,
  Non Working Days, Enquiry Classification, Subject Category, Contacts, Enquiry Alert Type, External System.
- Enquiry system settings: Customer Services System Settings, Seed Numbers, Contact Lookup Adaptor, CRM Agent, Device settings.
- Bookings (resource bookings for customers, e.g. bulky uplift): Booking Resources, Booking Types, Bookings System Settings. A Booking
  Resource can be a Gang, Action Officer, Feature or "Not Linked". **[CS] [WM]**

## 7. Security and access **[SA]**

- **User Security** (per user), **Group Security** (per group), **Program Rights** (View / Update / Add / Delete per program, for
  example "ConfirmWorkzone" and "ConfirmWorkzone User Access (Security)"), **Read Only** profiles, optional **Active Directory** user
  management, API key per user.
- **Work Groups** are a *security* concept (they limit a user to certain **Contract Areas**, order pads, organisations and map
  workspace). They are **not** gangs.
- **Data Security Keys / Groups** restrict which data (for example Bookings Data Key, booking types) a user sees.
- Logs: User Logs, Connector Logs. Password policy in Security Settings.

## 8. System settings, seed numbers, scheduled tasks **[SA]**

- **All System Settings** and **All Seed Numbers** folders collect every settings and seed screen in one place; the same screens also
  appear in their module folders.
- **System Configuration**: Database Settings, Confirm client / Connector / Task Processor / ConfirmConnect / ConfirmWorkzone / Confirm Web
  settings, Web Map symbol and layer settings (projections), Full Text Search (SQL Server or Oracle), Stock Management, Street
  Manager, device photo watermarking, Relicense, Mail Merge Manager, Import Transformations, **Database Schema Check**.
- **Scheduled Tasks** screen shows Agent tasks and lets you Run, Suspend, Enable, Cancel and set the schedule. Named agents seen:
  Alerts & Notifications, Contractor Access XML, CRM, Dashboard, Financial Interface XML, **Import Anything**, Photo Upload,
  **Referential Integrity**, **Scheduled Reporting**, Street Manager Notification, Street Works Transfer, Repeating Jobs **[TP]**.
  A task with status Failed re-runs at its next scheduled time; the reason is in Comment. If automation "does nothing", check the task
  is **Enabled**, not **Suspended**, and the Task Processor service is running.
- **Import Data** / **Import Anything**: bulk loading of data. **[SA]**
- Entity History: audit history of changes per entity. **[SA]**

## 9. Reporting setup (Data Sources)

See `02_data_source_rules.md` (rules), `03_query_patterns.md` (patterns), `04_web_api.md` (API writes, not reports). Scheduled reports
run through the Scheduled Reporting Agent.

## 10. Where to look when you don't know

| Topic | Search (Grep) in | Terms |
|---|---|---|
| gangs, routes, rules, booking resources | `sources/text/siemens_manuals/works-management-v21.20.md` | `Gang`, `Booking Resource`, `allocation` |
| scheduling on the web | `confirmworkzone-v26.30.md` | `Team/Gang`, `Can be Scheduled` |
| automatic jobs | `task-processor-v22.00.md` | `Repeating Jobs`, agent name |
| users, security, settings, seeds | `system-administration-v26.30.md` | `Program Rights`, `Seed`, `Scheduled Tasks` |
| enquiries, subjects, statuses | `customer-services-v26.30.md` | `Enquiry Status`, `Enquiry Subject` |
| inspections, defects | `condition-survey-v26.30.md` | `Inspection Batch`, `Defect Type` |
| shift patterns, web lookups | `confirm-web-v23.20.md` | `Lookup Manager` |
| tables and joins | `01_schema_reference.md`, `schema_snapshot/` | table or column name |
| Data Source rules | `02_data_source_rules.md`, `sources/text/reporting-user-manual.txt` | `Data Source` |
