<div align="center">

# Technical Support Data Warehouse and ETL Pipeline

### From scattered support files to a reliable, reloadable analytics warehouse, built with SQL Server and SSIS

![SQL Server](https://img.shields.io/badge/SQL%20Server-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![SSIS](https://img.shields.io/badge/SSIS-0078D4?style=for-the-badge&logo=microsoft&logoColor=white)
![Visual Studio](https://img.shields.io/badge/Visual%20Studio-5C2D91?style=for-the-badge&logo=visualstudio&logoColor=white)
![T-SQL](https://img.shields.io/badge/T--SQL-336791?style=for-the-badge)
![Dimensional Modeling](https://img.shields.io/badge/Dimensional%20Modeling-Kimball-2E7D32?style=for-the-badge)

*A six-lab, end-to-end Data Integration Engineering project: dimensional modeling, initial load, slowly changing dimensions, incremental batch loading, and production readiness.*

</div>

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Business Case and Problem Statement](#2-business-case-and-problem-statement)
3. [Project Objectives](#3-project-objectives)
4. [Solution Architecture](#4-solution-architecture)
5. [Data Warehouse Design](#5-data-warehouse-design)
6. [ETL Pipeline and Data Integration Workflow](#6-etl-pipeline-and-data-integration-workflow)
7. [Incremental Loading and Historical Data Management](#7-incremental-loading-and-historical-data-management)
8. [Logging and Recovery](#8-logging-and-recovery)
9. [Repository Structure](#9-repository-structure)
10. [Project Implementation: Labs 1 to 6](#10-project-implementation-labs-1-to-6)
11. [How to Run the Project](#11-how-to-run-the-project)
12. [Validation, Testing, and Failure Recovery](#12-validation-testing-and-failure-recovery)
13. [Documentation and Project Evidence](#13-documentation-and-project-evidence)
14. [Limitations and Future Improvements](#14-limitations-and-future-improvements)
15. [Skills Demonstrated](#15-skills-demonstrated)
16. [Conclusion](#16-conclusion)

---

## 1. Project Overview

This project builds a data warehouse and an automated ETL (Extract, Transform, Load) pipeline for a technical support company in Egypt. Support tickets, customers, agents and ticket history arrive as batches of flat files and as a source database. The pipeline cleans that data, loads it into a star-schema warehouse, keeps the history of how things changed, and can be rerun safely when something goes wrong.

**What the final solution provides**

- A star-schema warehouse (`TechnicalSupport_DW`) designed for reporting on ticket volume, cost, effort, resolution and agent workload.
- SSIS packages that load the data in stages: files into staging tables, then staging into dimensions and facts.
- Correct history handling: names are fixed in place (SCD Type 1), while meaningful customer changes keep the old version and add a new one (SCD Type 2).
- Batch-based incremental loading controlled by a watermark, so each daily batch is processed once and in order.
- Operational readiness: a batch log, error capture, a command-line run, tested failure and recovery scenarios, and a runbook.

**Why it matters for Data Integration Engineering.** The project covers the full life cycle of a real integration job: modeling, first load, change handling, incremental loads, and the unglamorous part that decides whether a pipeline survives in production: logging, failure handling and recovery.

---

## 2. Business Case and Problem Statement

### The business

The company provides technical support to its customers. Customers open tickets, tickets are assigned to agents, move through statuses (opened, assigned, resolved, sometimes reopened), and carry details such as ticket type, severity, cost and effort.

Managers want answers such as:

- How many tickets are opened and resolved, and how fast?
- Which ticket types and severities cost the most effort?
- How does agent workload change over time?
- Which customers become more or less stable, and what did they look like at the time of each ticket?

### Why the operational data cannot answer these directly

| Challenge | Why it hurts reporting |
|---|---|
| Data lives in several places (a database plus daily flat files) | No single consistent view |
| Operational tables keep only the **current** state | A customer's old segment or an agent's previous assignment is lost |
| Raw files contain dirty or incomplete rows | Reports get wrong numbers or fail |
| Files arrive in daily batches | Loading twice duplicates data; skipping a day silently loses it |
| Nobody can tell from the outside whether last night's load worked | Failures stay hidden until someone notices a wrong report |

### The engineering answer

A structured warehouse that stores facts and descriptive dimensions separately, plus a reliable ETL process that loads in order, remembers history, rejects bad rows visibly, and records exactly what happened on every run.

---

## 3. Project Objectives

**Business objectives**

- Provide one trusted place for ticket, customer, agent and cost analysis.
- Preserve history so a ticket is analyzed against the customer and agent state valid at that time.

**Technical objectives**

- Design a dimensional model with a clearly defined grain.
- Build the pipeline in SSIS with parameterized, non-hard-coded connections.
- Support both an initial load and repeatable incremental batch loads.
- Handle slowly changing dimensions (Type 1 and Type 2).

**Data quality and reliability objectives**

- Reconcile source and target after every load.
- Make reruns safe: running a batch again must not duplicate data.
- Never advance the watermark unless the whole batch succeeded.
- Log every run, with a readable error message when it fails.
- Prove recovery with documented failure tests.

---

## 4. Solution Architecture

Data moves through four layers: source, staging, warehouse, and operations.

```mermaid
flowchart LR
    subgraph SRC["Sources"]
        A["CSV batches<br/>(daily delta folders)"]
        B["TechnicalSupport_Source<br/>(SQL Server database)"]
    end

    subgraph STG["Staging (stg)"]
        C["Raw staging tables<br/>tagged with batch id"]
    end

    subgraph DW["TechnicalSupport_DW"]
        D["Dimensions<br/>(Customer SCD2, Agent, Ticket Type, Date)"]
        E["Facts<br/>(Ticket, Status Event, Breakdown)"]
        F["History tables<br/>(Customer Stability, Agent Assignment)"]
    end

    subgraph OPS["Operations (etl)"]
        G["Batch definition"]
        H["Watermark"]
        I["Batch log"]
        J["Rejected rows"]
    end

    A --> C
    B --> D
    C --> D
    C --> E
    C --> F
    D --> E
    G --> C
    H -. "decides RUN / SKIP / FAIL" .-> C
    C -. "bad rows" .-> J
    E -. "run status" .-> I
```

**How a batch run is orchestrated**

```mermaid
flowchart TD
    M["Lab06_Master"] --> L["Foreach loop over pending batches"]
    L --> P["Lab06_LoadBatch (BatchId)"]
    P --> S1["Read batch definition"]
    S1 --> S2["Log Start (Running)"]
    S2 --> S3{"Check watermark"}
    S3 -- "already loaded" --> K["Log skipped batch"]
    S3 -- "a previous batch is missing" --> X["Fail: previous batch not done"]
    S3 -- "next in order" --> S4["Delete old rows of this batch"]
    S4 --> S5["Stage files"]
    S5 --> S6["Load dimensions and apply SCD"]
    S6 --> S7["Load facts, lifecycle and history"]
    S7 --> S8["Update watermark"]
    S8 --> S9["Log successful batch"]
    P -. "any error" .-> OE["OnError: mark batch Failed with error text"]
```

---

## 5. Data Warehouse Design

### Approach

The warehouse follows Kimball-style dimensional modeling: a central **fact** (what happened and how much) surrounded by **dimensions** (who, what, when). Every dimension uses a **surrogate key** (a warehouse-generated integer) instead of the source system key, which is what makes history versions possible.

### Schemas and tables

| Schema | Table | Role |
|---|---|---|
| `dim` | `DimDate` | Calendar dimension |
| `dim` | `DimCustomer` | Customer versions (SCD Type 2 and Type 1 attributes) |
| `dim` | `DimAgent` | Support agents |
| `dim` | `DimTicketType` | Ticket types, with an "Unknown" member (key -1) |
| `fact` | `FactTicket` | One row per ticket, with lifecycle columns |
| `fact` | `FactTicketStatusEvent` | One row per ticket status change |
| `fact` | `FactTicketBreakdown` | Ticket-level breakdown measured against the customer and agent state at that moment |
| `hist` | `HistCustomerStability` | Customer stability observations over time |
| `hist` | `HistAgentAssignment` | Which agent handled a ticket and for how long |
| `etl` | `ETL_BatchLog`, `ETL_Watermark`, `ETL_Rejects` | Operational tracking |

> The exact column lists are in the SQL scripts and the data dictionary. The diagram below shows the main relationships only.

### Grain

- **FactTicket:** one row per support ticket.
- **FactTicketStatusEvent:** one row per status change of a ticket.
- **FactTicketBreakdown:** one row per breakdown item of a ticket.

### Entity relationships

```mermaid
erDiagram
    DimCustomer ||--o{ FactTicket : "customer_key"
    DimTicketType ||--o{ FactTicket : "ticket_type_key"
    DimDate ||--o{ FactTicket : "created date key"
    FactTicket ||--o{ FactTicketStatusEvent : "ticket"
    FactTicket ||--o{ FactTicketBreakdown : "ticket"
    DimAgent ||--o{ HistAgentAssignment : "agent"
    FactTicket ||--o{ HistAgentAssignment : "ticket"
    DimCustomer ||--o{ HistCustomerStability : "customer"
```

### Historical data management

- **DimCustomer** keeps several versions of a customer. A ticket points to the version that was valid on its creation date, so reports describe the customer as they were at that time.
- **HistCustomerStability** and **HistAgentAssignment** keep time-based observations, so breakdown rows can look up the stability and the assigned agent *at the moment of the event*.
- Tickets without a details row get the "Unknown" ticket type member instead of being dropped.

---

## 6. ETL Pipeline and Data Integration Workflow

| Stage | What happens |
|---|---|
| **Extract** | Flat Files from a batch folder are read; the source database is read through OLE DB. Folder paths and server name come from project parameters, not hard-coded values. |
| **Stage** | Each file is loaded into a matching staging table, tagged with the batch id. Rows that cannot be converted are redirected to a reject table instead of stopping the whole load. |
| **Transform and cleanse** | Data conversion, derived columns (dates, date keys, batch id), lookups to resolve surrogate keys, conditional splits (for example choosing the customer version valid at ticket creation), and aggregation to compute ticket lifecycle values. |
| **Load** | Dimensions first, then facts, then history tables, so every foreign key can be resolved. |
| **Reconcile** | Counts and totals (such as cost and effort) are compared between source and target. |

**SSIS components actually used across the project**: OLE DB Source and Destination, Flat File Source, Data Conversion, Derived Column, Lookup, Conditional Split, Aggregate, Sort, Merge Join, Union All, Row Count, Execute SQL Task, Foreach Loop, Execute Package, precedence constraints with expressions, and event handlers.

**Parameters versus variables.** Server name and data root are *project parameters* (they differ per machine). Batch folder, batch id, log id and row counters are *variables* (they change during a run). A reference note explaining the choice is included in the documentation.

---

## 7. Incremental Loading and Historical Data Management

### Batch loading

Data arrives in numbered batches. The first is an initial load; the following ones are daily delta folders. One package, `LoadBatch`, processes **one** batch given its `BatchId`, and a master package loops over the batches that are still pending.

### The watermark

A single row in `etl.ETL_Watermark` stores the last batch that finished successfully. Before loading, the package compares it with the requested batch:

| Situation | Decision |
|---|---|
| The batch was already loaded | **Skip** it and log it as Skipped |
| A batch in between is missing | **Fail** with a clear "previous batch not done" error |
| The batch is the next one in order | **Run** it |

The watermark is updated as the **last** step. A failure anywhere earlier leaves it untouched, which is what makes a rerun safe.

### Reprocessing

Before loading a batch, the package deletes any rows previously written for that same batch id. Running the same batch twice therefore does not duplicate data.

### Slowly changing dimensions

| Type | Applied to | Behavior |
|---|---|---|
| **SCD Type 1** | Corrections such as fixed names | Overwritten in all versions of the customer |
| **SCD Type 2** | Meaningful changes to customer attributes | The old version is closed and a new version is inserted |

Customer snapshots are first classified (new, name-only change, tracked change) and then applied in three steps: fix names in all versions, close the old version, insert the new version.

---

## 8. Logging and Recovery

### Logging

Every execution of the batch package writes to `etl.ETL_BatchLog`:

1. **Log Start** inserts a row with status `Running` and keeps its id in a variable.
2. On success, **Log successful batch** updates the same row to `Succeeded` with row counts.
3. If the batch is already loaded, **Log skipped batch** sets `Skipped`.
4. On any error, an **OnError event handler** sets `Failed` and stores the SSIS error description, so the cause is readable from SQL without opening Visual Studio.

The log accumulates history across reruns, so a failed attempt and the later successful rerun both remain visible.

### Command-line execution

The project can be run outside Visual Studio with `dtexec` against the built project file (`.ispac`). The exit code (0 for success) is what any external runner uses to know whether the run worked.

### Recovery

Because the watermark moves only after the last step, a failed batch is recovered by fixing the cause and running the same batch again. The log keeps both the failed attempt and the successful rerun.

---

## 9. Repository Structure

> The tree below is the **recommended layout** for this repository. Rename or move items so the paths match what you commit; every link in this README uses these paths.

```text
.
├── README.md
├── docs/
│   ├── design/
│   │   ├── Business_Case_Study.md
│   │   ├── Target_Model_and_Rules.md
│   │   ├── Incremental_Loading_Design.md
│   │   └── Scheduling_and_Operations.md
│   ├── reference/
│   │   └── SSIS_Reference_Parameters_vs_Variables.md
│   └── submissions/
│       ├── Lab04_Submission.docx
│       ├── Lab05_Submission.docx
│       └── Lab06_Submission.docx
├── sql/
│   ├── Lab05_Queries.sql
│   └── Lab06_Queries.sql
├── ssis/
│   └── TechSupport_SSIS/              (the Visual Studio SSIS project)
│       ├── Project.params
│       ├── Lab03_Initial_Load.dtsx
│       ├── Lab05_LoadBatch.dtsx
│       ├── Lab05_Master.dtsx
│       ├── Lab06_LoadBatch.dtsx
│       └── Lab06_Master.dtsx
└── data/                              (batch folders, if you choose to include sample data)
```

| Path | Purpose |
|---|---|
| `docs/design/` | Business case, target model, incremental design and operations guidelines |
| `docs/reference/` | Notes explaining design decisions (parameters versus variables) |
| `docs/submissions/` | The written deliverable for each lab, with an index and numbered sections |
| `sql/` | Phase-organized SQL scripts with a comment above each query |
| `ssis/` | The SSIS project: one set of packages per lab, kept separate |

**Packages are separate per lab.** `Lab05_*` packages are untouched by Lab 6 work, which uses its own `Lab06_*` copies.

---

## 10. Project Implementation: Labs 1 to 6

### Lab 1: Flat files to SQL Server

Loads raw CSV files into staging tables with a first batch, establishing connections, parameters and the basic extract-and-load pattern.

### Lab 2: Transformation and cleansing

Adds data conversion, derived columns and cleansing rules, and routes rows that cannot be converted to a reject table instead of failing the load.

### Lab 3: Database migration and warehouse load (initial load)

Builds the first full load into the warehouse in one package (`Lab03_Initial_Load`): dimensions, `FactTicket`, status events, history tables, lifecycle columns and `FactTicketBreakdown`. Verified by source-to-target reconciliation and by running the package twice with unchanged results.

### Lab 4: SCD Type 1 and Type 2

Adds customer snapshot classification and the three-step change handling (fix names, close old version, insert new version). Submission: [`docs/submissions/Lab04_Submission.docx`](docs/submissions/Lab04_Submission.docx).

### Lab 5: Incremental loading and reprocessing

Introduces the batch definition, the watermark, the skip/fail/run decision, safe reprocessing by deleting a batch's old rows, and a master package that loops over pending batches. Files: [`docs/submissions/Lab05_Submission.docx`](docs/submissions/Lab05_Submission.docx), [`sql/Lab05_Queries.sql`](sql/Lab05_Queries.sql).

### Lab 6: Logging and production readiness

Adds the batch log, the OnError handler, command-line execution with `dtexec`, three failure-and-recovery tests, and a runbook. Files: [`docs/submissions/Lab06_Submission.docx`](docs/submissions/Lab06_Submission.docx), [`sql/Lab06_Queries.sql`](sql/Lab06_Queries.sql).

---

## 11. How to Run the Project

### Prerequisites

- SQL Server (Developer or Standard)
- SQL Server Management Studio
- Visual Studio with SQL Server Integration Services Projects
- The source database `TechnicalSupport_Source` and the data folders from the course material

### Steps

1. **Create the databases.** Create `TechnicalSupport_DW` and restore or create `TechnicalSupport_Source`.
2. **Create the schemas and tables.** Run the SQL scripts in lab order: warehouse structure first, then the operational (`etl`) tables, then the staging tables.
3. **Open the SSIS project** in Visual Studio.
4. **Set the project parameters** in `Project.params`:
   - `ServerName`: your SQL Server instance
   - `DataRoot`: the folder that contains the batch folders, ending with a backslash
5. **Check the connection managers.** The warehouse connection (`cm_DW`) takes its server from `ServerName`; each Flat File connection builds its path from `DataRoot`, the current batch folder and the file name. A small *fx* icon on a connection means the expression is active.
6. **Run the initial load** package first.
7. **Run a batch.** Open `Lab06_LoadBatch`, set `BatchId` to the batch you want, and press F5. Batches must be loaded in order.
8. **Run everything in order** by executing `Lab06_Master`, which loops over the pending batches.
9. **Run from the command line** after building the project:

   ```text
   dtexec /Project "<path>\TechSupport_SSIS.ispac" /Package "Lab06_Master.dtsx" /Reporting EW
   ```

### Environment notes

- Paths and the server name differ per machine; that is why they are parameters.
- To force a batch to run again, reset the watermark to the batch number minus one (see the SQL scripts).
- The project's protection level can produce "failed to decrypt" warnings when the package runs under another account; they are warnings only, since no password is stored (Windows Authentication).

---

## 12. Validation, Testing, and Failure Recovery

### Validation approach

- Source-to-target counts and key totals are compared after the initial load.
- Every customer must have exactly one current version, and tickets must point to a customer version valid at their creation date.
- Lifecycle values are checked for consistency (for example, first resolution never after last resolution).
- Running a package twice must leave all counts unchanged.

### Failure and recovery tests (Lab 6)

Three controlled failures were run, each followed by a rerun of the same batch. In all three, the failure was logged with a readable message, the watermark did not move, the data counts stayed at their baseline, and the rerun succeeded and advanced the watermark.

| Test | Failure introduced | Where it stopped | Recovery |
|---|---|---|---|
| FAIL-1 | Corrupted values in the first data row of a details file (id, date and time format) | Staging of the details file (data conversion error) | Restored the original file and reran the batch |
| FAIL-2 | A deliberate `SELECT 1/0` task placed before the watermark update | That test task | Removed the task and reran the batch |
| FAIL-3 | Renamed the batch data folder so files were not found | First staging task (cannot open the data file) | Restored the folder name and reran the batch |

**An observation worth noting.** Changing a column name in a file header, or putting text in a numeric value, did *not* fail the package: the Flat File source does not validate header names, and unconvertible rows are routed to the reject table by design. FAIL-1 was therefore produced by corrupting several fields so that the data flow could not convert them.

The full evidence table, with run ids and before/after checks, is in [`docs/submissions/Lab06_Submission.docx`](docs/submissions/Lab06_Submission.docx).

---

## 13. Documentation and Project Evidence

| Document | Path |
|---|---|
| Business case | [`docs/design/Business_Case_Study.md`](docs/design/Business_Case_Study.md) |
| Target model and rules | [`docs/design/Target_Model_and_Rules.md`](docs/design/Target_Model_and_Rules.md) |
| Incremental loading design | [`docs/design/Incremental_Loading_Design.md`](docs/design/Incremental_Loading_Design.md) |
| Scheduling and operations guidelines | [`docs/design/Scheduling_and_Operations.md`](docs/design/Scheduling_and_Operations.md) |
| SSIS parameters versus variables | [`docs/reference/SSIS_Reference_Parameters_vs_Variables.md`](docs/reference/SSIS_Reference_Parameters_vs_Variables.md) |
| Lab 4 submission | [`docs/submissions/Lab04_Submission.docx`](docs/submissions/Lab04_Submission.docx) |
| Lab 5 submission | [`docs/submissions/Lab05_Submission.docx`](docs/submissions/Lab05_Submission.docx) |
| Lab 6 submission (includes the runbook and the failure evidence table) | [`docs/submissions/Lab06_Submission.docx`](docs/submissions/Lab06_Submission.docx) |
| Lab 5 SQL | [`sql/Lab05_Queries.sql`](sql/Lab05_Queries.sql) |
| Lab 6 SQL | [`sql/Lab06_Queries.sql`](sql/Lab06_Queries.sql) |

---

## 14. Limitations and Future Improvements

### Limitations (what was not demonstrated)

- No alerting or notification is configured; failures are visible in the batch log only.
- The SSIS Catalog (SSISDB) is not used; the project is run from the `.ispac` file.
- The batch log accumulates history without a cleanup policy.
- The project uses a user-key protection level, so a different machine or account may need the package settings adjusted.

### Future improvements (ideas, not implemented)

- Automatic scheduling of the nightly run.
- Email or chat alerts when a batch is marked `Failed`.
- Deploying to the SSIS Catalog for built-in execution reports and environment-based configuration.
- Automated build and deployment of the `.ispac`.
- A retention policy for the batch log and reject table.
- Data quality dashboards on top of the reject table.

---

## 15. Skills Demonstrated

| Area | Demonstrated through |
|---|---|
| SQL Server and T-SQL | Schemas, constraints, reconciliation and diagnostic queries |
| SSIS | Data flows, control flow, parameters, variables, expressions, event handlers, Foreach Loop, package-to-package execution |
| Dimensional modeling | Star schema, grain definition, surrogate keys, an Unknown member |
| Data warehouse design | Separate `dim`, `fact`, `hist`, `etl` layers |
| ETL development | Extract, stage, transform, load, reconcile |
| Data cleansing | Conversion, defaults, reject handling |
| SCD Type 1 and Type 2 | Three-step version handling for customers |
| Incremental loading | Batch definitions and a watermark |
| Batch processing | Ordered batches, skip and fail rules, safe reruns |
| Logging and recovery | Batch log, OnError capture, tested failure and recovery |
| Operations | `dtexec` command-line execution, runbook |
| Documentation | Indexed, numbered submission documents and an evidence table |

---

## 16. Conclusion

This repository is a complete Data Integration Engineering exercise: a business problem, a dimensional model, a first load, change handling, ordered incremental batches, and the operational layer that makes the pipeline trustworthy: logging, failure capture and recovery. Each claim in this README is backed by a script, a package or a documented test, and the parts that were not tested are listed openly.
