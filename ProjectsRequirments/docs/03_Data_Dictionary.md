# 03 - Data Dictionary

Generated from the setup scripts (`sql_setup/02..04`). Column types are those of the tables you will load. The meaning column comes from the business description; the **transformation rules** are for you to discover (see the Student Mapping workbook).

## A. Target warehouse - TechnicalSupport_DW

### dim.DimDate

**Grain:** one row per calendar date.

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| date_key | INT | NO |  |  |
| full_date | DATE | NO |  |  |
| year | SMALLINT | NO |  |  |
| quarter | TINYINT | NO |  |  |
| month | TINYINT | NO |  |  |
| month_name | VARCHAR(12) | NO |  |  |
| day_of_month | TINYINT | NO |  |  |

### dim.DimCustomer

**Grain:** one row per customer VERSION (SCD).

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| customer_key | INT | NO | Surrogate key | Key used by the facts |
| customer_id | INT | NO | Business key | Identifies the customer across all versions |
| customer_name | NVARCHAR(100) | NO | Type 1 (overwrite) | A name correction is not a business change: history is not kept |
| customer_segment | VARCHAR(20) | NO | Type 2 (history) | Segment drives service levels: facts must keep the segment valid when they happened |
| region | VARCHAR(20) | NO | Type 2 (history) | Region drives staffing and reporting |
| onboarding_date | DATE | NO | Fixed attribute | The day the customer joined never changes |
| effective_from | DATE | NO | Type 2 control column | First day the version is valid (inclusive) |
| effective_to | DATE | NO | Type 2 control column | First day the version is NO LONGER valid (exclusive) |
| is_current | BIT | NO | Type 2 control column | Convenience flag for current-state reports |
| version_number | INT | NO | Type 2 control column | Order of the versions of one customer |

### dim.DimAgent

**Grain:** one row per support agent.

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| agent_key | INT | NO | Surrogate key | Key used by the facts |
| agent_id | INT | NO | Business key | Identifies the agent |
| agent_name | NVARCHAR(100) | NO |  |  |
| team | VARCHAR(30) | NO |  |  |
| region | VARCHAR(20) | NO |  |  |

### dim.DimTicketType

**Grain:** one row per ticket type (+ Unknown member key -1).

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| ticket_type_key | INT | NO | Surrogate key | Tickets with no ticket_details row must still load |
| ticket_type | VARCHAR(30) | NO | Type 1 / static | Reporting category of the ticket |

### fact.FactTicket

**Grain:** one row per ticket.

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| ticket_id | INT | NO | Degenerate / business key | Grain: one row per ticket |
| customer_key | INT | NO | Type 2 lookup | The customer as it was when the ticket was created |
| ticket_type_key | INT | NO | - | Type of the ticket |
| created_date_key | INT | NO | - | Date dimension key |
| created_at | DATETIME2(0) | NO | - | When the ticket was created |
| priority | VARCHAR(10) | NO | Type 1 (overwrite) | Current urgency of the ticket |
| channel | VARCHAR(10) | NO | Type 1 (overwrite) | Arrival channel |
| severity | VARCHAR(10) | NO | Type 1 (overwrite) | Technical severity |
| latest_status | VARCHAR(20) | NO | - | Where the ticket stands at the cutoff |
| first_resolution_at | DATETIME2(0) | YES | - | First time the customer problem was solved |
| last_resolution_at | DATETIME2(0) | YES | - | A reopened ticket can be resolved again |
| final_closed_at | DATETIME2(0) | YES | - | When the ticket was finally closed |
| resolution_minutes | DECIMAL(12,2) | YES | - | Time to first resolution (reopened time is not added) |
| reopen_count | INT | NO | - | How often the ticket was reopened |
| is_resolved | BIT | NO | - | Resolved right now (a reopened ticket is 0 again) |
| etl_batch_id | INT | NO | - | Audit |

### fact.FactTicketStatusEvent

**Grain:** one row per status event.

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| status_event_id | INT | NO |  |  |
| ticket_id | INT | NO |  |  |
| status | VARCHAR(20) | NO |  |  |
| status_at | DATETIME2(0) | NO |  |  |
| status_date_key | INT | NO | - | Date dimension key |
| changed_by_agent_key | INT | YES | - | Who made the change |
| status_reason | VARCHAR(100) | YES |  |  |
| etl_batch_id | INT | NO |  |  |

### fact.FactTicketBreakdown

**Grain:** one row per breakdown event.

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| breakdown_id | INT | NO | Business key | Grain: one row per breakdown event |
| ticket_id | INT | NO | - | Ticket the work was done for |
| customer_key | INT | NO | Type 2 lookup | Segment/region as they were when the work happened |
| agent_key | INT | YES | - | Who owned the ticket when the work was done |
| event_date_key | INT | NO | - | Date dimension key |
| occurred_at | DATETIME2(0) | NO |  |  |
| breakdown_category | VARCHAR(30) | NO |  |  |
| component_name | VARCHAR(60) | NO |  |  |
| effort_minutes | INT | NO | - | Work effort |
| cost_egp | DECIMAL(12,2) | NO | - | Cost of the work |
| ticket_status_at_event | VARCHAR(20) | YES | - | What the ticket's status was when the work happened |
| customer_stability_at_event | VARCHAR(20) | YES | - | How stable the customer was when the work happened |
| etl_batch_id | INT | NO |  |  |

### hist.HistCustomerStability

**Grain:** one row per customer observation (customer_id, snapshot_date).

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| customer_id | INT | NO |  |  |
| snapshot_date | DATE | NO |  |  |
| stability_status | VARCHAR(20) | NO |  |  |
| stability_rank | TINYINT | NO | - | Allows ordering and trend reports |
| etl_batch_id | INT | NO |  |  |

### hist.HistAgentAssignment

**Grain:** one row per ownership interval (assignment_id).

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| assignment_id | INT | NO |  |  |
| ticket_id | INT | NO |  |  |
| agent_key | INT | NO |  |  |
| started_at | DATETIME2(0) | NO |  |  |
| ended_at | DATETIME2(0) | YES |  |  |
| etl_batch_id | INT | NO |  |  |

### Reporting views (schema rpt)

| View | Grain | Purpose |
|---|---|---|
| rpt.vw_TicketOperations | one row per ticket | ticket attributes + customer version at creation + lifecycle measures, with breakdown effort/cost **pre-aggregated** (no fan-out) |
| rpt.vw_BreakdownAnalysis | one row per breakdown event | breakdown + customer version, ticket status, stability and owner at the event time |
| rpt.vw_CustomerMonthlyPerformance | customer (business key) x month | monthly tickets, resolved tickets, effort, cost per customer, across all versions |

## B. Staging and control tables (schemas stg, etl)

### stg.customer_snapshot

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| customer_id | INT | YES |  |  |
| customer_name | NVARCHAR(100) | YES |  |  |
| customer_segment | VARCHAR(20) | YES |  |  |
| region | VARCHAR(20) | YES |  |  |
| onboarding_date | DATE | YES |  |  |
| effective_date | DATE | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.support_agents

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| agent_id | INT | YES |  |  |
| agent_name | NVARCHAR(100) | YES |  |  |
| team | VARCHAR(30) | YES |  |  |
| region | VARCHAR(20) | YES |  |  |
| hire_date | DATE | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.tickets

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| ticket_id | INT | YES |  |  |
| customer_id | INT | YES |  |  |
| created_at | DATETIME2(0) | YES |  |  |
| priority | VARCHAR(10) | YES |  |  |
| channel | VARCHAR(10) | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.ticket_details

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| ticket_id | INT | YES |  |  |
| ticket_name | NVARCHAR(200) | YES |  |  |
| ticket_type | VARCHAR(30) | YES |  |  |
| severity | VARCHAR(10) | YES |  |  |
| description | NVARCHAR(500) | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.ticket_status_history

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| status_event_id | INT | YES |  |  |
| ticket_id | INT | YES |  |  |
| status | VARCHAR(20) | YES |  |  |
| status_at | DATETIME2(0) | YES |  |  |
| changed_by_agent_id | INT | YES |  |  |
| status_reason | VARCHAR(100) | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.ticket_breakdown

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| breakdown_id | INT | YES |  |  |
| ticket_id | INT | YES |  |  |
| occurred_at | DATETIME2(0) | YES |  |  |
| breakdown_category | VARCHAR(30) | YES |  |  |
| component_name | VARCHAR(60) | YES |  |  |
| effort_minutes | INT | YES |  |  |
| cost_egp | DECIMAL(12,2) | YES |  |  |
| breakdown_description | NVARCHAR(300) | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.customer_stability_observations

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| customer_id | INT | YES |  |  |
| snapshot_date | DATE | YES |  |  |
| stability_status | VARCHAR(20) | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### stg.ticket_agent_assignments

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| assignment_id | INT | YES |  |  |
| ticket_id | INT | YES |  |  |
| agent_id | INT | YES |  |  |
| started_at | DATETIME2(0) | YES |  |  |
| ended_at | DATETIME2(0) | YES |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| source_row_number | INT | NO |  |  |

### etl.ref_PriorityMap

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| label_key | VARCHAR(20) | NO |  |  |
| priority | VARCHAR(10) | NO |  |  |

### etl.ref_StabilityLevel

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| stability_status | VARCHAR(20) | NO |  |  |
| stability_rank | TINYINT | NO |  |  |

### etl.ETL_BatchManifest

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| batch_id | INT | NO |  |  |
| file_name | VARCHAR(100) | NO |  |  |
| source_row_count | INT | NO |  |  |
| processing_date | DATE | NO |  |  |
| window_start | DATETIME2(0) | NO |  |  |
| window_end_exclusive | DATETIME2(0) | NO |  |  |
| cutoff_ts | DATETIME2(0) | NO |  |  |

### etl.ETL_Watermark

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| pipeline_name | VARCHAR(50) | NO |  |  |
| last_batch_id | INT | NO |  |  |
| last_cutoff_ts | DATETIME2(0) | NO |  |  |
| updated_at | DATETIME2(0) | NO |  |  |

### etl.ETL_BatchLog

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| batch_log_id | INT | NO |  |  |
| batch_id | INT | NO |  |  |
| package_name | VARCHAR(100) | NO |  |  |
| start_time | DATETIME2(0) | NO |  |  |
| end_time | DATETIME2(0) | YES |  |  |
| status | VARCHAR(20) | NO |  |  |
| source_rows | INT | YES |  |  |
| inserted_rows | INT | YES |  |  |
| updated_rows | INT | YES |  |  |
| rejected_rows | INT | YES |  |  |
| error_summary | NVARCHAR(2000) | YES |  |  |

### etl.ETL_Rejects

| Column | Type | Null | SCD class | Meaning |
|---|---|---|---|---|
| reject_id | INT | NO |  |  |
| batch_id | INT | NO |  |  |
| source_file | VARCHAR(100) | NO |  |  |
| business_key | VARCHAR(100) | YES |  |  |
| reason_code | VARCHAR(30) | NO |  |  |
| raw_row | NVARCHAR(2000) | YES |  |  |
| rejected_at | DATETIME2(0) | NO |  |  |

## C. Operational source - TechnicalSupport_Source (dbo)

Same structure as the original SQL Case Study. Subset: about 60 customers and 500+ tickets (Batch 0).

| Table | Column | Type | Null | Key | Description |
|---|---|---|---|---|---|
| customers | customer_id | INT | NO | PK | Unique customer identifier (integer 1..200). |
| customers | customer_name | NVARCHAR(100) | NO |  | Fictional company name. |
| customers | customer_segment | VARCHAR(20) | NO |  | Enterprise, Large, Medium or Small. |
| customers | region | VARCHAR(20) | NO |  | Cairo, Giza, Alexandria, Delta or Upper Egypt. |
| customers | onboarding_date | DATE | NO |  | Date the customer was onboarded. Tickets are never created before this date. |
| tickets | ticket_id | INT | NO | PK | Unique ticket identifier. |
| tickets | customer_id | INT | NO | FK -> customers | Customer that raised the ticket. |
| tickets | created_at | DATETIME2(0) | NO |  | Creation timestamp (UTC). Equals the 'Created' status event. |
| tickets | priority | VARCHAR(10) | NO |  | Low, Medium, High or Critical. |
| tickets | channel | VARCHAR(10) | NO |  | Email, Portal, Phone or API. |
| ticket_details | ticket_id | INT | NO | PK, FK -> tickets | Ticket (0..1 details row per ticket; metadata is incomplete for some tickets). |
| ticket_details | ticket_name | NVARCHAR(200) | NO |  | Short title of the issue. |
| ticket_details | ticket_type | VARCHAR(30) | NO |  | Network, Software, Hardware, Database, Security, Access Management, Integration or Performance. |
| ticket_details | severity | VARCHAR(10) | NO |  | Sev1 (most severe) .. Sev4. Correlated with, but not identical to, priority. |
| ticket_details | description | NVARCHAR(500) | NO |  | Free-text description. |
| ticket_status_history | status_event_id | INT | NO | PK | Unique status event identifier (assigned in chronological feed order). |
| ticket_status_history | ticket_id | INT | NO | FK -> tickets | Ticket the event belongs to. |
| ticket_status_history | status | VARCHAR(20) | NO |  | Created, Assigned, In Progress, Pending Customer, Escalated, Resolved, Closed, Reopened or Cancelled. |
| ticket_status_history | status_at | DATETIME2(0) | NO |  | Moment the ticket entered this status (UTC). Strictly increasing per ticket. |
| ticket_status_history | changed_by_agent_id | INT | YES | FK -> support_agents | Agent who made the change; NULL for system / customer driven events. |
| ticket_status_history | status_reason | VARCHAR(100) | YES |  | Optional reason text. |
| ticket_breakdown | breakdown_id | INT | NO | PK | Unique breakdown (technical work) event. |
| ticket_breakdown | ticket_id | INT | NO | FK -> tickets | Ticket the work was performed for. |
| ticket_breakdown | occurred_at | DATETIME2(0) | NO |  | Exact moment of the work event (UTC). |
| ticket_breakdown | breakdown_category | VARCHAR(30) | NO |  | Investigation, Diagnosis, Configuration, Repair, Replacement, Testing, Customer Communication, Escalation Work or Monitoring. |
| ticket_breakdown | component_name | VARCHAR(60) | NO |  | Affected component. |
| ticket_breakdown | effort_minutes | INT | NO |  | Effort in minutes (> 0). |
| ticket_breakdown | cost_egp | DECIMAL(12,2) | NO |  | Synthetic cost in Egyptian pounds (>= 0). |
| ticket_breakdown | breakdown_description | NVARCHAR(300) | NO |  | Free-text description of the work. |
| stability_levels | stability_status | VARCHAR(20) | NO | PK | very stable, stable, natural, unstable, very unstable ('natural' is intentional). |
| stability_levels | stability_rank | TINYINT | NO |  | 1 (best) .. 5 (worst). Higher rank = worse stability. |
| customer_stability_observations | customer_id | INT | NO | PK (part), FK -> customers | Customer observed. |
| customer_stability_observations | snapshot_date | DATE | NO | PK (part) | Observation date; effective from 00:00:00 UTC of that date. Sparse: not every day has a row. |
| customer_stability_observations | stability_status | VARCHAR(20) | NO | FK -> stability_levels | Observed stability on that date. |
| support_agents | agent_id | INT | NO | PK | Unique agent identifier. |
| support_agents | agent_name | NVARCHAR(100) | NO |  | Fictional agent name. |
| support_agents | team | VARCHAR(30) | NO |  | L1 Support, L2 Support, Network Operations, Database Operations, Security Operations or Escalation Team. |
| support_agents | region | VARCHAR(20) | NO |  | Agent's home region. |
| support_agents | hire_date | DATE | NO |  | Hire date; no assignment starts before it. |
| ticket_agent_assignments | assignment_id | INT | NO | PK | Unique ownership interval. |
| ticket_agent_assignments | ticket_id | INT | NO | FK -> tickets | Ticket owned. |
| ticket_agent_assignments | agent_id | INT | NO | FK -> support_agents | Owning agent (primary owner). |
| ticket_agent_assignments | started_at | DATETIME2(0) | NO |  | Start of ownership (inclusive). |
| ticket_agent_assignments | ended_at | DATETIME2(0) | YES |  | End of ownership (exclusive). NULL = still active at the analytical cutoff. |

### Relationships

| Relationship | Cardinality | Explanation |
|---|---|---|
| customers -> tickets | 1 : N (0..N) | A customer can have zero, one or many tickets; every ticket has exactly one customer. |
| tickets -> ticket_details | 1 : 0..1 | A ticket has at most one details row. Some tickets have none (incomplete metadata ingestion). |
| tickets -> ticket_status_history | 1 : N (1..N) | Every ticket has at least the initial 'Created' event; statuses can repeat. |
| tickets -> ticket_breakdown | 1 : 0..N | A ticket can have many breakdown events; some have none. |
| tickets -> ticket_agent_assignments | 1 : 0..N | A ticket can have several ownership intervals over time; some tickets are never assigned. |
| support_agents -> ticket_agent_assignments | 1 : 0..N | An agent can own many tickets (also at the same time); some agents never receive tickets. |
| support_agents -> ticket_status_history (changed_by_agent_id) | 1 : 0..N (optional) | Status events may be performed by an agent or by the system (NULL). |
| customers -> customer_stability_observations | 1 : N | Sparse daily observations; at most one per customer per date. |
| stability_levels -> customer_stability_observations | 1 : N | Lookup of the five stability labels and their ranks. |

## D. Flat file layouts

Files of a batch folder have the same column names as the source tables of section C, in the order of their header row. `customer_snapshot.csv` (delta batches) adds `effective_date`; in Batch 0 the file is called `customers.csv` and has no `effective_date`. Every folder contains `batch_manifest.csv` (columns: batch_id, batch_name, batch_label, processing_date, window_start, window_end_exclusive, cutoff_ts, file_name, source_row_count).
