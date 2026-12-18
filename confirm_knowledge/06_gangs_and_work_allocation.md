# Gangs (teams) and work allocation in Confirm

Read this file for any question about gangs, teams, crews, scheduling, bookings, work tickets or "who is doing this job".

**Evidence tags** (same as `README.md`): **[WM]** Works Management manual v21.20, **[WZ]** ConfirmWorkzone manual v26.30,
**[TP]** Task Processor guide v22.00, **[WEB]** Confirm Web manual v23.20, **[CS]** Customer Services manual v26.30,
**[assumed]** not stated by any source; verify before relying on it. The manuals are in
`sources/text/siemens_manuals/`; search them with Grep for details.

## 1. What a gang is

- A **Gang** is a schedulable crew or resource that does work. A Gang is *not* a person: people are **Action Officers**
  (`action_officer`). Inspection officers such as `SGC0`–`SGC9` are Action Officers, not gangs. **[live]** (README)
- **Terminology:** the word "Gang" can be renamed in Confirm's terminology settings, so a screen may say **Team**
  (or something else). The ConfirmWorkzone manual writes "Team/Gang" for this reason. **[WZ]** When a user says "team", "crew" or
  "gang", they usually mean the same lookup.
- A Gang can be a **Beat Gang** (few SOR items, many sites, for example litter picking) or a **non-beat Gang** (many SOR items, few
  sites). Beat Gangs need a Gang Route, because Sites that are not on the route do not appear on the Beat ticket. **[WM]**
- A Gang can also be used for **enquiries**: Action Officers who are to be scheduled enquiries are set up as a Gang. **[WZ]**

## 2. The Gang lookup (the one place gangs are created)

Screen: **Gang Allocation > Gang Lookups > Gang** (desktop client). **[WM]** In the web interface: Lookup Manager. **[WEB]**

| Field | Rule | Why it matters |
|---|---|---|
| Code | up to **4** alphanumeric characters | the identifier used everywhere |
| Name | up to 30 characters | |
| Beat | tick for a Beat Gang; can be changed later | enables route groups and Beat tickets |
| Contractor | optional link to the Contractor lookup | restricts who can see and schedule the gang (see 6) |
| Device Action Officer | the Action Officer who receives the gang's jobs on the device | jobs allocated to the gang go to this officer's ConfirmConnect device, not the officer on the job **[WM]** (module 0735 Jobs in the Field) |
| Scheduler requires Job Site to be on the Team route | tick to only offer booking slots when the job's Site is on the gang's route | |
| Home Location (easting/northing) | where the gang starts the day | ConfirmWorkzone route planning |
| Route button | opens the Gang Route form | |
| Alloc button | opens the Gang Allocation (rules) form for that gang | |
| Shift Pattern | assigned in the web **Lookup Manager** | working hours shown in ConfirmWorkzone **[WEB]** |

**Shift Pattern** **[WEB]**: a repeating pattern of **Shift Slots**, one per consecutive day from a Start Date (date of the first
working day). Each slot has a start time, end time, duration or "Non-Working Day". A pattern cannot start with a non-working day,
and a pattern in use cannot be deleted.

## 3. Gang Routes

A Gang Route is an ordered list of Sites for a gang. **[WM]**
- Fields: Gang, Site, Route Order (auto-numbered in steps of 10), Area (from the Site), Totals Required (print an SOR summary at that
  site), Group (group the sites since the last group).
- **Batch** button copies a **Site Route** (Site Register > Site Lookups > Operational Lookups) into a gang's route. This is the easy
  way to give several gangs the same route.
- Routes are optional for non-beat gangs (tickets list sites alphabetically) and **mandatory for Beat gangs**.
- Reports to run when routes change: **Un-Routed Sites** and **Un-Routed Beat Sites** (sites with an allocation rule but missing from
  the route).

## 4. Allocation: how a job or routine task gets a gang

Allocation says which gang does which **SOR item** (Schedule of Rates item) at which **Site**. A gang's work is the combination of
Site + SOR item(s). **[WM]**

There are **two ways**:

1. **By rules (mostly routine work).** Rules live in the Gang Allocation form (an allocation item = Gang + Site + SOR Item + optional
   Reference). When Routine Work is **committed**, Confirm allocates it automatically from the rules. **[WM]**
2. **Ad hoc (mostly non-routine work).** Work is assigned as it is committed. There is **no automatic allocation of non-routine work on
   commit**, whether or not rules exist; rules can be *used* by the Allocate utility. **[WM]**

Work is allocated with these utilities (all in the Gang Allocation folder) **[WM]**:

| Utility | Purpose |
|---|---|
| Allocate Gangs to Routine | allocate committed routine work that was not auto-allocated; uses rules, otherwise the Default Gang |
| Allocate Gangs to Non Routine | allocate committed non-routine jobs; "Ignore Rules" tick sends everything to the Default Gang |
| Re-Allocate Routine Maintenance | move already-allocated routine work to another gang (filter by period, week, day, gang, site range) |
| Re-Allocate Non Routine Maintenance (+ Detail) | move a whole job, or individual SOR items, to a different gang |
| Batch Routine Allocation | find all routine work in the inventory (SOR items on regimes on features) and assign "new" work to a gang (normally the dummy gang) |
| Batch Gang Allocation | create rules in bulk: filter site/category/classification/customer/area/ward/contract area/SOR range/schedule/team, then "Allocate To" (blank = unallocate) |
| Batch Update Reference | stamp a reference on a set of rules |
| Job screen > Other > **Allocate** | allocate one job directly |
| ConfirmWorkzone or the **Scheduling** screen | drag and drop (see 5) |

**Step-by-step rule setup** **[WM]**:
1. Create all gangs, including one **dummy gang** such as `NGA` "No Gang Allocated", that catches work with no rule.
2. Set the dummy gang as the **Default Gang** on the Contractor (Contract Preparation > Contractor).
3. Create a Gang Route for each real gang (the dummy needs none).
4. For routine work, run **Batch Routine Allocation** for each Contract and assign everything to the dummy gang.
5. Run **Batch Gang Allocation** to move work from the dummy gang to the right gangs. When done, the dummy gang should hold nothing.
6. Fine tune with the **Gang Allocation** form; check with the Un-Routed Sites reports.
7. Changing rules does **not** change work that is already committed. Use *Re-Allocate Routine Maintenance* for that.
8. Use **References** (for example `RM-0201-GM01-WMD`) to label batches, so obsolete rules can be found and removed later.

If rules put one job on **more than one gang**, the job is **not** sent to ConfirmConnect (splitting is valid only for work tickets). **[WM]**

## 5. Scheduling (Bookings) and ConfirmWorkzone

There are **two separate scheduling tools**. Do not use both at the same time; ConfirmWorkzone wins if both are used. **[WM]**

**A. Scheduling screen (desktop, Gang Allocation & Scheduling module 0850)** **[WM]**
- Drag a committed job onto a gang's **Booking slot**. A **Booking** record (status `Confirmed`) is created per job and slot.
- Duration comes from **SMVs** (Standard Minute Values) set in Works Costing > Cost Details; capacity is checked per slot.
- **Labour Types** on SOR items act as required skills: only gangs whose **Booking Resource** has those Labour Types are offered.
- A Booking ends as `Completed`, `Cancelled` or `Failed`, manually, when the job status gets a Complete flag, or when a cancelling payment is committed.
- Needs lookups: **Booking Resources** (Type = `Gang`, templates of slots/capacity; a gang can belong to **only one** Booking Resource),
  **Booking Types**, and **Bookings System Settings**. These lookups are shared with Customer Services Bookings. **[WM] [CS]**
- Scheduling writes a Job Status Log note but does not change the job status.

**B. ConfirmWorkzone (web, newer)** **[WZ]**
- Drag a job or enquiry onto a team/gang on a timeline; **Save** writes back to Confirm.
- Needed in Confirm: user security for ConfirmWorkzone, ConfirmWorkzone Settings (cut-off dates, logging), the Team/Gang lookup, and
  job status flags:
  - Jobs are schedulable only at a status with **Can be Scheduled** ticked.
  - **System setting "Allocated to Team/Gang"** (Contract Management System Settings) names the job status a job moves to when
    scheduled. That status must have **Commit, Outstanding** and **Send Jobs to Device for Gang** ticked (and **In Progress** unticked). **[WM] [WZ]**
  - A status with the **In Progress** flag marks started work (shown purple, cannot be moved).
  - A *suspended* status is one without Complete, Send to Device for Officer or Send to Device for Gang.
- On Save the job gets: the allocated status, **Estimated Start Date** = the slot, the gang (see Other > Allocate), and a status-log record.
- Enquiries: scheduled when at an Enquiry Status with **Can be Scheduled**; the enquiry's officer becomes the gang's Device Action Officer. **[WZ]**
- **Shift Patterns** (see 2) drive the working hours displayed. Task colours: dark blue scheduled, purple in progress, light blue suspended, green completed today.

**Automatic allocation by scheduled task** **[TP]**: the **Repeating Jobs** task creates jobs from allocated regimes (type "Repeating
Jobs", max 1000 jobs per run). If the **Allocated Regime has a Gang** set, the job is auto-allocated and scheduled for the Next Due
Date. Without a Gang, no automatic scheduling happens.

## 6. Contractors and access

- A **Contractor User** is a Confirm user linked to an Action Officer who is assigned to a Contractor. **[WM]**
- In ConfirmWorkzone a Contractor User sees and schedules only the gangs of their own contractor. On the Scheduling screen, booking
  slots are limited to gangs of their contractor (no restriction when the gang has no contractor). **[WM]**
- A gang with no Contractor is invisible to contractor action officers using Contractor Access Direct. **[WM]**

## 7. Where allocation data is stored (for reports and SQL)

Both tables are real names in the manual **[WM]**. **Column names are not given**; see 8.

| Table | One row per | Meaning |
|---|---|---|
| `gang_job` | allocation of (items of) a job to a gang | **Who the job is allocated to now** or, for completed jobs, the **last gang to work on it**. Several rows per job exist when items go to different gangs or slots (desktop Scheduling / Re-Allocate Non-Routine). Allocate (Other button) and ConfirmWorkzone create one row. Deleted when a job is suspended/rejected (Remove in ConfirmConnect). Not changed by pause or complete. Mainly used by the desktop client. |
| `allocated_task` | a period of scheduled/worked time on a job by a gang | **At most one *current* row per job**: `end_date` is blank. **Closed rows** have an `end_date` and record completed portions of work (a job paused several times has several). Suspending before work deletes the current row; suspending after work closes it; pause closes it and opens a new one; complete closes it. Used mainly by ConfirmWorkzone. |

- Both tables are kept in sync, so either can be reported on. Use **`allocated_task` for history** (who did which piece of work, when)
  and **`gang_job` for current allocation**. **[WM]**
- If a job has several `gang_job` rows, only the first is synced to `allocated_task` and shown in ConfirmWorkzone. **[WM]**
- Events that update these tables are triggered by **Job Status changes**, so the "Allocated To Gang" job status must be configured. **[WM]**
- Other tables a gang report will probably touch (all **[assumed]** names except those in `01_schema_reference.md`):
  `gang`, `gang_route` / route site table, gang allocation rule table, `contractor`, `booking`, `booking_resource`, `booking_type`,
  shift pattern tables, `job`, `job_item`, `job_status`, `job_status_log`, `action_officer`, `sor_item`.

## 8. Verify the tables before writing SQL

Run the gang discovery queries in `schema_snapshot/extract_schema.sql` (section G) or this one, and give the result to the agent:

```sql
SELECT table_name, column_id, column_name, data_type, nullable
FROM   all_tab_columns
WHERE  table_name IN ('GANG_JOB', 'ALLOCATED_TASK')
   OR  table_name LIKE '%GANG%'
   OR  table_name LIKE 'BOOKING%'
   OR  table_name LIKE '%SHIFT%'
   OR  table_name LIKE '%CONTRACTOR%'
ORDER  BY table_name, column_id
```

Until then, any gang SQL below is a **template**, with `<…>` placeholders for the unverified column names.

### Template: current gang for each live job (uses `gang_job`)

```sql
SELECT job.job_number,
       job.site_code,
       gj.<gang_code_column>        AS gang_code,
       gang.<gang_name_column>      AS gang_name
FROM   job
    JOIN gang_job gj ON gj.job_number = job.job_number              -- [WM: gang_job holds the allocation]
    LEFT JOIN gang   ON gang.<gang_code_column> = gj.<gang_code_column>
WHERE  job.<actual_completion_date_column> IS NULL
```

### Template: gang workload and history (uses `allocated_task`)

```sql
-- current scheduled work: end_date is blank   [WM]
SELECT at.<gang_code_column>, COUNT(DISTINCT at.job_number) AS scheduled_jobs
FROM   allocated_task at
WHERE  at.end_date IS NULL
GROUP  BY at.<gang_code_column>
```

## 9. Common configuration questions, answered

| Question | Answer |
|---|---|
| How do I create a gang? | Gang Allocation > Gang Lookups > Gang: code (4), name, beat flag, contractor, device action officer, home location. Then add a route. |
| Why doesn't a job appear in ConfirmWorkzone? | Its status needs **Can be Scheduled**; the user needs ConfirmWorkzone security; cut-off dates in ConfirmWorkzone Settings; contractor users only see their own gangs; jobs with an Estimated Start and In Progress status show on the grid rather than the list. **[WZ]** |
| Why didn't the job go to the device? | The gang needs a **Device Action Officer**; the job status needs **Send Jobs to Device for Gang**; a job split over several gangs is never downloaded. **[WM]** |
| Why didn't routine work get a gang? | No rule existed at commit time. Run Allocate Gangs to Routine, or re-run Batch Routine Allocation, then Batch Gang Allocation. **[WM]** |
| Why did the repeating job not schedule? | The Allocated Regime has no **Gang** (needed for automatic scheduling); also check the regime type is "Repeating Jobs", an Officer is set (and a Contract if the Priority creates orders) and an SOR item has a Measurement Type. **[TP]** |
| Why is a booking slot greyed out? | The gang lacks the Labour Type (skill) the SOR items need; the slot is full (SMV hours); the job's dates exclude the slot; or the Site is off the gang's route when "requires Job Site on the Team route" is ticked. **[WM]** |
| Can one gang be in two booking resources? | No. **[WM]** |
| How do I change a gang's working hours? | Create a Shift Pattern and assign it to the gang in the web Lookup Manager. **[WEB]** |
