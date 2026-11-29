/*
    Lab 5 - Incremental Loading and Reprocessing
    Database : TechnicalSupport_DW
    All queries used in the lab, grouped by phase.
    Queries marked TEST ONLY change data on purpose.
*/

USE TechnicalSupport_DW;
GO


/* ==========================================================
   PHASE 1 - SETUP (watermark and manifest)
   ========================================================== */

-- Insert the starting watermark row (batch 0 = the initial load of Lab 3).
INSERT INTO etl.ETL_Watermark (pipeline_name, last_batch_id, last_cutoff_ts, updated_at)
SELECT 'TechnicalSupport',
       0,
       MAX(cutoff_ts),
       SYSDATETIME()
FROM etl.ETL_BatchManifest
WHERE batch_id = 0;

-- Show the current watermark row.
SELECT * FROM etl.ETL_Watermark;

-- Count the manifest rows (files) of every batch.
SELECT batch_id, COUNT(*) AS manifest_rows
FROM etl.ETL_BatchManifest
GROUP BY batch_id
ORDER BY batch_id;

-- Show a few manifest rows of batch 1 to see the manifest columns.
SELECT TOP (3) *
FROM etl.ETL_BatchManifest
WHERE batch_id = 1;

-- Read the processing date and the cutoff of one batch (same value in every file row).
SELECT MAX(processing_date) AS processing_date,
       MAX(cutoff_ts)       AS cutoff_ts
FROM etl.ETL_BatchManifest
WHERE batch_id = 0;

-- Show the column list of the manifest table (name, type, length, nullability, default).
SELECT c.column_id,
       c.name AS column_name,
       t.name AS data_type,
       c.max_length,
       c.precision,
       c.scale,
       c.is_nullable,
       c.is_identity,
       dc.definition AS default_value
FROM sys.columns c
JOIN sys.types t ON c.user_type_id = t.user_type_id
LEFT JOIN sys.default_constraints dc
       ON dc.parent_object_id = c.object_id
      AND dc.parent_column_id = c.column_id
WHERE c.object_id = OBJECT_ID('etl.ETL_BatchManifest')
ORDER BY c.column_id;

-- Show the watermark and the log rows together.
SELECT * FROM etl.ETL_Watermark;
SELECT batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id;

-- TEST ONLY: move the watermark to batch 1.
UPDATE etl.ETL_Watermark
SET last_batch_id = 1
WHERE pipeline_name = 'TechnicalSupport';

-- TEST ONLY: move the watermark back to batch 0.
UPDATE etl.ETL_Watermark
SET last_batch_id = 0
WHERE pipeline_name = 'TechnicalSupport';


/* ==========================================================
   PHASE 3 - STAGING (Lab05_LoadBatch, stage step)
   ========================================================== */

-- List every staging table with its columns.
SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- List every table in the warehouse that has a batch_id column.
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME = 'batch_id'
ORDER BY TABLE_SCHEMA, TABLE_NAME;

-- Check that every table touched by the Delete step has a batch_id column.
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME = 'batch_id'
  AND (TABLE_SCHEMA = 'stg'
       OR (TABLE_SCHEMA = 'etl' AND TABLE_NAME IN ('ETL_Rejects', 'ETL_BatchLog')))
ORDER BY TABLE_SCHEMA, TABLE_NAME;

-- Read the declared row count of each file in batch 1 (the numbers we compare against).
SELECT file_name, source_row_count
FROM etl.ETL_BatchManifest
WHERE batch_id = 1
ORDER BY file_name;

-- Count the rows loaded into each staging table for batch 1.
SELECT 'customer_snapshot' AS table_name, COUNT(*) AS rows_loaded FROM stg.customer_snapshot WHERE batch_id = 1
UNION ALL SELECT 'support_agents',            COUNT(*) FROM stg.support_agents            WHERE batch_id = 1
UNION ALL SELECT 'tickets',                   COUNT(*) FROM stg.tickets                   WHERE batch_id = 1
UNION ALL SELECT 'ticket_status_history',     COUNT(*) FROM stg.ticket_status_history     WHERE batch_id = 1
UNION ALL SELECT 'ticket_details',            COUNT(*) FROM stg.ticket_details            WHERE batch_id = 1
UNION ALL SELECT 'ticket_breakdown',          COUNT(*) FROM stg.ticket_breakdown          WHERE batch_id = 1
UNION ALL SELECT 'ticket_agent_assignments',  COUNT(*) FROM stg.ticket_agent_assignments  WHERE batch_id = 1;

-- Count the rejected rows of batch 1 for each source file.
SELECT source_file, COUNT(*) AS rejected_rows
FROM etl.ETL_Rejects
WHERE batch_id = 1
GROUP BY source_file
ORDER BY source_file;

-- Count the rejected rows of batch 1 for each source file and reason.
SELECT source_file, reason_code, COUNT(*) AS rows_rejected
FROM etl.ETL_Rejects
WHERE batch_id = 1
GROUP BY source_file, reason_code
ORDER BY source_file, rows_rejected DESC;

-- Show which source_file values were stored in the staging tables of batch 1.
SELECT 'tickets' AS table_name, source_file, COUNT(*) AS n FROM stg.tickets WHERE batch_id = 1 GROUP BY source_file
UNION ALL SELECT 'ticket_status_history',    source_file, COUNT(*) FROM stg.ticket_status_history    WHERE batch_id = 1 GROUP BY source_file
UNION ALL SELECT 'ticket_breakdown',         source_file, COUNT(*) FROM stg.ticket_breakdown         WHERE batch_id = 1 GROUP BY source_file
UNION ALL SELECT 'ticket_details',           source_file, COUNT(*) FROM stg.ticket_details           WHERE batch_id = 1 GROUP BY source_file
UNION ALL SELECT 'support_agents',           source_file, COUNT(*) FROM stg.support_agents           WHERE batch_id = 1 GROUP BY source_file
UNION ALL SELECT 'customer_snapshot',        source_file, COUNT(*) FROM stg.customer_snapshot        WHERE batch_id = 1 GROUP BY source_file
UNION ALL SELECT 'ticket_agent_assignments', source_file, COUNT(*) FROM stg.ticket_agent_assignments WHERE batch_id = 1 GROUP BY source_file;

-- Show the whole manifest of batch 1.
SELECT *
FROM etl.ETL_BatchManifest
WHERE batch_id = 1;

-- Count the staging rows of batch 1 for every staging table, including the change work table.
SELECT 'customer_snapshot' AS stg_table, COUNT(*) AS rows_batch1 FROM stg.customer_snapshot WHERE batch_id = 1
UNION ALL SELECT 'customer_change_work',             COUNT(*) FROM stg.customer_change_work             WHERE batch_id = 1
UNION ALL SELECT 'customer_stability_observations',  COUNT(*) FROM stg.customer_stability_observations  WHERE batch_id = 1
UNION ALL SELECT 'support_agents',                   COUNT(*) FROM stg.support_agents                   WHERE batch_id = 1
UNION ALL SELECT 'tickets',                          COUNT(*) FROM stg.tickets                          WHERE batch_id = 1
UNION ALL SELECT 'ticket_details',                   COUNT(*) FROM stg.ticket_details                   WHERE batch_id = 1
UNION ALL SELECT 'ticket_status_history',            COUNT(*) FROM stg.ticket_status_history            WHERE batch_id = 1
UNION ALL SELECT 'ticket_agent_assignments',         COUNT(*) FROM stg.ticket_agent_assignments         WHERE batch_id = 1
UNION ALL SELECT 'ticket_breakdown',                 COUNT(*) FROM stg.ticket_breakdown                 WHERE batch_id = 1;

-- The watermark must still be 0 after this phase.
SELECT * FROM etl.ETL_Watermark;

-- The log must have no rows for batch 1 yet.
SELECT *
FROM etl.ETL_BatchLog
WHERE batch_id = 1;


/* ==========================================================
   PHASE 4 - LOAD THE WAREHOUSE
   4.0 Work tables
   ========================================================== */

-- Create the work table used to update FactTicket (priority and channel).
IF OBJECT_ID('stg.work_ticket_update') IS NULL
    CREATE TABLE stg.work_ticket_update (
        batch_id  INT         NOT NULL,
        ticket_id INT         NOT NULL,
        priority  VARCHAR(10) NOT NULL,
        channel   VARCHAR(10) NOT NULL
    );

-- Create the work table used to close HistAgentAssignment rows (ended_at).
IF OBJECT_ID('stg.work_assignment_update') IS NULL
    CREATE TABLE stg.work_assignment_update (
        batch_id      INT          NOT NULL,
        assignment_id INT          NOT NULL,
        ended_at      DATETIME2(6) NOT NULL
    );

-- Check that both work tables exist.
SELECT OBJECT_ID('stg.work_ticket_update')     AS work_ticket_update_id,
       OBJECT_ID('stg.work_assignment_update') AS work_assignment_update_id;

-- Show the columns of any table (change the table name inside OBJECT_ID).
SELECT c.column_id,
       c.name AS column_name,
       t.name AS data_type,
       c.max_length,
       c.precision,
       c.scale,
       c.is_nullable,
       c.is_identity,
       dc.definition AS default_value
FROM sys.columns c
JOIN sys.types t ON c.user_type_id = t.user_type_id
LEFT JOIN sys.default_constraints dc
       ON dc.parent_object_id = c.object_id
      AND dc.parent_column_id = c.column_id
WHERE c.object_id = OBJECT_ID('dim.DimCustomer')
ORDER BY c.column_id;


/* ==========================================================
   PHASE 4.1 - DimCustomer (Type 1 and Type 2)
   ========================================================== */

-- Count the customer_snapshot rows of batch 1.
SELECT COUNT(*) AS n
FROM stg.customer_snapshot
WHERE batch_id = 1;

-- Show the columns of the customer_change_work table.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg' AND TABLE_NAME = 'customer_change_work'
ORDER BY ORDINAL_POSITION;

-- Show the columns of stg.customer_snapshot.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg' AND TABLE_NAME = 'customer_snapshot'
ORDER BY ORDINAL_POSITION;

-- Show the columns of dim.DimCustomer.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dim' AND TABLE_NAME = 'DimCustomer'
ORDER BY ORDINAL_POSITION;

-- Count the effective_from / effective_to NULLs in DimCustomer.
SELECT SUM(CASE WHEN effective_from IS NULL THEN 1 ELSE 0 END) AS from_nulls,
       SUM(CASE WHEN effective_to   IS NULL THEN 1 ELSE 0 END) AS to_nulls,
       COUNT(*) AS total
FROM dim.DimCustomer;

-- Count how many rows of the change work table are Type 1 and Type 2 for batch 1.
SELECT change_type, COUNT(*) AS rows_in_work
FROM stg.customer_change_work
WHERE batch_id = 1
GROUP BY change_type;

-- Count all customer versions and how many of them are current.
SELECT COUNT(*) AS versions_total,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_versions
FROM dim.DimCustomer;

-- Check that every customer has exactly one current version.
SELECT customer_id, COUNT(*) AS current_versions
FROM dim.DimCustomer
WHERE is_current = 1
GROUP BY customer_id
HAVING COUNT(*) <> 1;


/* ==========================================================
   PHASE 4.2 - DimAgent and DimTicketType
   ========================================================== */

-- Show the columns of dim.DimAgent.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dim' AND TABLE_NAME = 'DimAgent'
ORDER BY ORDINAL_POSITION;

-- Show the columns of stg.ticket_details.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg' AND TABLE_NAME = 'ticket_details'
ORDER BY ORDINAL_POSITION;

-- Show the columns of dim.DimTicketType.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dim' AND TABLE_NAME = 'DimTicketType'
ORDER BY ORDINAL_POSITION;

-- Show the "unknown" ticket type row (key -1).
SELECT *
FROM dim.DimTicketType
WHERE ticket_type_key = -1;

-- Count the rows in DimTicketType.
SELECT COUNT(*) AS rows_in_dim
FROM dim.DimTicketType;

-- Check that no ticket type appears twice in DimTicketType.
SELECT ticket_type, COUNT(*) AS c
FROM dim.DimTicketType
GROUP BY ticket_type
HAVING COUNT(*) > 1;

-- Show the agent_id and agent_key pairs of DimAgent.
SELECT agent_id, agent_key
FROM dim.DimAgent;


/* ==========================================================
   PHASE 4.3 - FactTicket (load and updates)
   ========================================================== */

-- Count the batch 1 tickets whose customer is missing from DimCustomer.
SELECT COUNT(*) AS tickets_without_customer
FROM stg.tickets AS t
WHERE t.batch_id = 1
  AND NOT EXISTS (SELECT 1
                  FROM dim.DimCustomer AS c
                  WHERE c.customer_id = t.customer_id);

-- Count the batch 1 tickets and the NULLs in created_at and customer_id.
SELECT COUNT(*) AS total,
       SUM(CASE WHEN created_at  IS NULL THEN 1 ELSE 0 END) AS created_nulls,
       SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS customer_nulls
FROM stg.tickets
WHERE batch_id = 1;

-- Find tickets where the fact severity or type differs from staging (should return nothing).
SELECT f.ticket_id,
       f.severity     AS fact_severity,
       d.severity     AS stg_severity,
       t.ticket_type  AS fact_type,
       s.ticket_type  AS stg_type
FROM stg.ticket_details s
JOIN fact.FactTicket f ON f.ticket_id = s.ticket_id
LEFT JOIN dim.DimTicketType t ON t.ticket_type_key = f.ticket_type_key
JOIN stg.ticket_details d ON d.ticket_id = s.ticket_id AND d.batch_id = s.batch_id
WHERE s.batch_id = 1
  AND (ISNULL(f.severity, '')    <> ISNULL(s.severity, '')
    OR ISNULL(t.ticket_type, '') <> ISNULL(s.ticket_type, ''));

-- Spot check three tickets that got a new type and severity.
SELECT ticket_id, ticket_type_key, severity
FROM fact.FactTicket
WHERE ticket_id IN (4505, 4507, 4513);


/* ==========================================================
   PHASE 4.4 - FactTicketStatusEvent
   ========================================================== */

-- Compare the columns of the fact table and its staging table.
SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE,
       COLUMNPROPERTY(OBJECT_ID(TABLE_SCHEMA + '.' + TABLE_NAME), COLUMN_NAME, 'IsIdentity') AS is_identity
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_SCHEMA = 'fact' AND TABLE_NAME = 'FactTicketStatusEvent')
   OR (TABLE_SCHEMA = 'stg'  AND TABLE_NAME = 'ticket_status_history')
ORDER BY TABLE_SCHEMA, ORDINAL_POSITION;

-- Look at a few rows of the staging table and of the fact table.
SELECT TOP 5 * FROM stg.ticket_status_history WHERE batch_id = 1;
SELECT TOP 5 * FROM fact.FactTicketStatusEvent ORDER BY 1 DESC;

-- Count the staging rows of batch 1 and the rows in the fact table.
SELECT COUNT(*) AS stg_rows_batch1
FROM stg.ticket_status_history
WHERE batch_id = 1;

SELECT COUNT(*) AS dw_rows
FROM fact.FactTicketStatusEvent;

-- After a rerun: count the fact rows again.
SELECT COUNT(*) AS dw_rows_after_rerun
FROM fact.FactTicketStatusEvent;

-- Check that no status_event_id appears twice.
SELECT status_event_id, COUNT(*) AS c
FROM fact.FactTicketStatusEvent
GROUP BY status_event_id
HAVING COUNT(*) > 1;


/* ==========================================================
   PHASE 4.5 - HistCustomerStability
   ========================================================== */

-- Compare the columns of the history table and its staging table.
SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE,
       COLUMNPROPERTY(OBJECT_ID(TABLE_SCHEMA + '.' + TABLE_NAME), COLUMN_NAME, 'IsIdentity') AS is_identity
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_SCHEMA = 'hist' AND TABLE_NAME = 'HistCustomerStability')
   OR (TABLE_SCHEMA = 'stg'  AND TABLE_NAME = 'customer_stability_observations')
ORDER BY TABLE_SCHEMA, TABLE_NAME, ORDINAL_POSITION;

-- Look at a few rows of the staging table and of the history table.
SELECT TOP 5 * FROM stg.customer_stability_observations WHERE batch_id = 1;
SELECT TOP 5 * FROM hist.HistCustomerStability ORDER BY 1 DESC;

-- Count the staging rows of batch 1 and the rows in the history table.
SELECT COUNT(*) AS stg_rows_batch1
FROM stg.customer_stability_observations
WHERE batch_id = 1;

SELECT COUNT(*) AS dw_rows
FROM hist.HistCustomerStability;

-- Show the stability levels and their ranks.
SELECT stability_status, stability_rank
FROM etl.ref_StabilityLevel
ORDER BY stability_rank;

-- Find stability statuses in batch 1 that have no rank in the reference table.
SELECT s.stability_status, COUNT(*) AS rows_in_batch1
FROM stg.customer_stability_observations s
LEFT JOIN etl.ref_StabilityLevel r
       ON r.stability_status = s.stability_status
WHERE s.batch_id = 1
  AND r.stability_status IS NULL
GROUP BY s.stability_status;

-- After the load: total rows, rows of batch 1, and any duplicated key.
SELECT COUNT(*) AS dw_rows_after
FROM hist.HistCustomerStability;

SELECT COUNT(*) AS batch1_rows
FROM hist.HistCustomerStability
WHERE etl_batch_id = 1;

SELECT customer_id, snapshot_date, COUNT(*) AS c
FROM hist.HistCustomerStability
GROUP BY customer_id, snapshot_date
HAVING COUNT(*) > 1;


/* ==========================================================
   PHASE 4.6 - HistAgentAssignment
   ========================================================== */

-- Compare the columns of the history table and its staging table.
SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE,
       COLUMNPROPERTY(OBJECT_ID(TABLE_SCHEMA + '.' + TABLE_NAME), COLUMN_NAME, 'IsIdentity') AS is_identity
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_SCHEMA = 'hist' AND TABLE_NAME = 'HistAgentAssignment')
   OR (TABLE_SCHEMA = 'stg'  AND TABLE_NAME = 'ticket_agent_assignments')
ORDER BY TABLE_SCHEMA, TABLE_NAME, ORDINAL_POSITION;

-- Count the staging rows of batch 1 and the rows in the history table.
SELECT COUNT(*) AS stg_rows_batch1
FROM stg.ticket_agent_assignments
WHERE batch_id = 1;

SELECT COUNT(*) AS hist_rows
FROM hist.HistAgentAssignment;

-- After the load: total rows, rows of batch 1, and any duplicated assignment_id.
SELECT COUNT(*) AS dw_rows_after
FROM hist.HistAgentAssignment;

SELECT COUNT(*) AS batch1_rows
FROM hist.HistAgentAssignment
WHERE etl_batch_id = 1;

SELECT assignment_id, COUNT(*) AS c
FROM hist.HistAgentAssignment
GROUP BY assignment_id
HAVING COUNT(*) > 1;

-- Count the assignments whose agent is missing from DimAgent.
SELECT COUNT(*) AS rows_no_agent
FROM stg.ticket_agent_assignments s
LEFT JOIN dim.DimAgent a ON a.agent_id = s.agent_id
WHERE s.batch_id = 1
  AND a.agent_id IS NULL;

-- Count the staging assignments of batch 1 that already have an end time.
SELECT COUNT(*) AS stg_with_ended
FROM stg.ticket_agent_assignments
WHERE batch_id = 1
  AND ended_at IS NOT NULL;

-- Count the assignments that already exist in the warehouse and now arrive with an end time.
SELECT COUNT(*) AS existing_with_ended_in_stg
FROM stg.ticket_agent_assignments s
JOIN hist.HistAgentAssignment h ON h.assignment_id = s.assignment_id
WHERE s.batch_id = 1
  AND h.etl_batch_id <> 1
  AND s.ended_at IS NOT NULL;

-- Show the text of the check constraint on HistAgentAssignment.
SELECT cc.name, cc.definition
FROM sys.check_constraints cc
WHERE cc.parent_object_id = OBJECT_ID('hist.HistAgentAssignment');

-- Find the work rows whose new end time is not after the start time (they break the constraint).
SELECT h.assignment_id,
       h.ticket_id,
       h.started_at AS hist_started_at,
       h.ended_at   AS hist_ended_at,
       w.ended_at   AS new_ended_at
FROM hist.HistAgentAssignment h
JOIN stg.work_assignment_update w ON w.assignment_id = h.assignment_id
WHERE w.batch_id = 1
  AND w.ended_at <= h.started_at;

-- Count the rows in the assignment work table for batch 1.
SELECT COUNT(*) AS work_rows
FROM stg.work_assignment_update
WHERE batch_id = 1;


/* ==========================================================
   PHASE 4.7 - FactTicketBreakdown
   ========================================================== */

-- Show the columns of the breakdown fact table.
SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'fact' AND TABLE_NAME = 'FactTicketBreakdown'
ORDER BY ORDINAL_POSITION;

-- Count the staging breakdown rows of batch 1.
SELECT COUNT(*) AS stg_rows_batch1
FROM stg.ticket_breakdown
WHERE batch_id = 1;

-- Count the staging breakdown rows whose ticket already exists in FactTicket.
SELECT COUNT(*) AS stg_with_ticket_in_fact
FROM stg.ticket_breakdown b
JOIN fact.FactTicket f ON f.ticket_id = b.ticket_id
WHERE b.batch_id = 1;

-- Count the rows in the breakdown fact table before the load.
SELECT COUNT(*) AS dw_rows_before
FROM fact.FactTicketBreakdown;

-- After the load: total rows, rows of batch 1, and any duplicated breakdown_id.
SELECT COUNT(*) AS dw_rows_after
FROM fact.FactTicketBreakdown;

SELECT COUNT(*) AS batch1_rows
FROM fact.FactTicketBreakdown
WHERE etl_batch_id = 1;

SELECT breakdown_id, COUNT(*) AS c
FROM fact.FactTicketBreakdown
GROUP BY breakdown_id
HAVING COUNT(*) > 1;

-- Compare the cost and effort totals of the fact table with staging for batch 1.
SELECT SUM(cost_egp) AS fact_cost, SUM(effort_minutes) AS fact_effort
FROM fact.FactTicketBreakdown
WHERE etl_batch_id = 1;

SELECT SUM(cost_egp) AS stg_cost, SUM(effort_minutes) AS stg_effort
FROM stg.ticket_breakdown
WHERE batch_id = 1;


/* ==========================================================
   PHASE 4.8 - TICKET LIFECYCLE
   ========================================================== */

-- Show the columns of FactTicket in order.
SELECT ORDINAL_POSITION, COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'fact' AND TABLE_NAME = 'FactTicket'
ORDER BY ORDINAL_POSITION;

-- Find the lifecycle stage table by name.
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME LIKE '%Lifecycle%';

-- Before the lifecycle: ticket count, resolved count, and tickets that have events.
SELECT COUNT(*) AS tickets_total
FROM fact.FactTicket;

SELECT COUNT(*) AS resolved_now
FROM fact.FactTicket
WHERE is_resolved = 1;

SELECT COUNT(*) AS tickets_with_events
FROM (SELECT DISTINCT ticket_id FROM fact.FactTicketStatusEvent) x;

-- Count the rows in the lifecycle stage table.
SELECT COUNT(*) AS stage_rows
FROM etl.stg_TicketLifecycle;

-- Check that the lifecycle stage table has one row per ticket.
SELECT COUNT(*) AS dup_tickets
FROM (SELECT ticket_id
      FROM etl.stg_TicketLifecycle
      GROUP BY ticket_id
      HAVING COUNT(*) > 1) x;

-- After the lifecycle: ticket count and resolved count.
SELECT COUNT(*) AS tickets_total
FROM fact.FactTicket;

SELECT COUNT(*) AS resolved_now
FROM fact.FactTicket
WHERE is_resolved = 1;

-- Check that the first resolution is never after the last resolution.
SELECT COUNT(*) AS bad_order
FROM fact.FactTicket
WHERE first_resolution_at > last_resolution_at;

-- Check the resolved flag against the first resolution date.
SELECT COUNT(*) AS bad_flag
FROM fact.FactTicket
WHERE (is_resolved = 1 AND first_resolution_at IS NULL)
   OR (is_resolved = 0 AND first_resolution_at IS NOT NULL);

-- Compare reopen_count with the number of Reopened events (should return nothing).
SELECT ticket_id,
       reopen_count,
       (SELECT COUNT(*)
        FROM fact.FactTicketStatusEvent e
        WHERE e.ticket_id = f.ticket_id AND e.status = 'Reopened') AS reopened_events
FROM fact.FactTicket f
WHERE reopen_count <> (SELECT COUNT(*)
                       FROM fact.FactTicketStatusEvent e
                       WHERE e.ticket_id = f.ticket_id AND e.status = 'Reopened');

-- Show the tickets that fail the resolved flag check.
SELECT f.ticket_id, f.latest_status, f.is_resolved,
       f.first_resolution_at, f.last_resolution_at,
       f.final_closed_at, f.reopen_count
FROM fact.FactTicket f
WHERE (f.is_resolved = 1 AND f.first_resolution_at IS NULL)
   OR (f.is_resolved = 0 AND f.first_resolution_at IS NOT NULL);

-- Show the status events of those tickets in time order.
SELECT e.ticket_id, e.status_event_id, e.status, e.status_at
FROM fact.FactTicketStatusEvent e
WHERE e.ticket_id IN (SELECT ticket_id
                      FROM fact.FactTicket
                      WHERE (is_resolved = 1 AND first_resolution_at IS NULL)
                         OR (is_resolved = 0 AND first_resolution_at IS NOT NULL))
ORDER BY e.ticket_id, e.status_at, e.status_event_id;

-- Resolved tickets with no resolution date.
SELECT COUNT(*) AS bad_resolved_no_date
FROM fact.FactTicket
WHERE is_resolved = 1 AND first_resolution_at IS NULL;

-- Unresolved tickets with a resolution date that were never reopened.
SELECT COUNT(*) AS bad_unresolved_with_date
FROM fact.FactTicket
WHERE is_resolved = 0
  AND first_resolution_at IS NOT NULL
  AND reopen_count = 0;


/* ==========================================================
   PHASE 4.9 - BASELINE AFTER BATCH 1
   ========================================================== */

-- Row count of every warehouse table.
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment',   COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown',   COUNT(*) FROM fact.FactTicketBreakdown
UNION ALL SELECT 'DimCustomer',           COUNT(*) FROM dim.DimCustomer
UNION ALL SELECT 'DimAgent',              COUNT(*) FROM dim.DimAgent
UNION ALL SELECT 'DimTicketType',         COUNT(*) FROM dim.DimTicketType;

-- Total cost and effort before the next batch.
SELECT SUM(cost_egp) AS cost_before, SUM(effort_minutes) AS effort_before
FROM fact.FactTicketBreakdown;

-- Current watermark.
SELECT * FROM etl.ETL_Watermark;

-- Last rows of the batch log.
SELECT *
FROM etl.ETL_BatchLog
ORDER BY 1 DESC;

-- Show the columns of the batch log table.
SELECT c.name AS column_name,
       t.name AS data_type,
       c.max_length,
       c.is_nullable,
       c.is_identity
FROM sys.columns c
JOIN sys.types t ON t.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('etl.ETL_BatchLog')
ORDER BY c.column_id;

-- Show the five newest batch log rows.
SELECT TOP 5 *
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


/* ==========================================================
   PHASE 5 - MASTER AND WATERMARK
   ========================================================== */

-- Show the watermark and the newest log rows after a Master run.
SELECT * FROM etl.ETL_Watermark;

SELECT TOP 5 *
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


/* ==========================================================
   PHASE 6 - TESTS
   6.1 Rerun (watermark already at the last batch)
   ========================================================== */

-- Row counts after the rerun.
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment',   COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown',   COUNT(*) FROM fact.FactTicketBreakdown
UNION ALL SELECT 'DimCustomer',           COUNT(*) FROM dim.DimCustomer
UNION ALL SELECT 'DimAgent',              COUNT(*) FROM dim.DimAgent
UNION ALL SELECT 'DimTicketType',         COUNT(*) FROM dim.DimTicketType;

-- Total cost and effort after the rerun.
SELECT SUM(cost_egp) AS total_cost, SUM(effort_minutes) AS total_effort
FROM fact.FactTicketBreakdown;

-- Watermark after the rerun.
SELECT * FROM etl.ETL_Watermark;


/* ==========================================================
   PHASE 6.2 - FORCED REPROCESS (watermark moved back on purpose)
   ========================================================== */

-- TEST ONLY: move the watermark back to batch 1 so batch 2 is processed again.
UPDATE etl.ETL_Watermark
SET last_batch_id  = 1,
    last_cutoff_ts = (SELECT MAX(cutoff_ts)
                      FROM etl.ETL_BatchManifest
                      WHERE batch_id = 1)
WHERE pipeline_name = 'TechnicalSupport';

-- Check the watermark after the update.
SELECT * FROM etl.ETL_Watermark;

-- Run Lab05_Master, then check the same numbers again.
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment',   COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown',   COUNT(*) FROM fact.FactTicketBreakdown
UNION ALL SELECT 'DimCustomer',           COUNT(*) FROM dim.DimCustomer
UNION ALL SELECT 'DimAgent',              COUNT(*) FROM dim.DimAgent
UNION ALL SELECT 'DimTicketType',         COUNT(*) FROM dim.DimTicketType;

SELECT SUM(cost_egp) AS total_cost, SUM(effort_minutes) AS total_effort
FROM fact.FactTicketBreakdown;

SELECT * FROM etl.ETL_Watermark;

SELECT TOP 5 *
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


/* ==========================================================
   PHASE 6.3 - INVESTIGATION: one extra row in HistCustomerStability
   ========================================================== */

-- Look at the whole history table.
SELECT * FROM hist.HistCustomerStability;

-- Check for a duplicated key (customer_id, snapshot_date).
SELECT customer_id, snapshot_date, COUNT(*) AS c
FROM hist.HistCustomerStability
GROUP BY customer_id, snapshot_date
HAVING COUNT(*) > 1;

-- Show the last five rows added.
SELECT TOP 5 *
FROM hist.HistCustomerStability
ORDER BY 1 DESC;

-- Compare the warehouse rows of batch 2 with the staging rows of batch 2.
SELECT 'DW' AS src, customer_id, snapshot_date, stability_status
FROM hist.HistCustomerStability
WHERE etl_batch_id = 2
UNION ALL
SELECT 'STG', customer_id, snapshot_date, stability_status
FROM stg.customer_stability_observations
WHERE batch_id = 2
ORDER BY customer_id, snapshot_date, src;

-- Count the history rows of every batch.
SELECT etl_batch_id, COUNT(*) AS n
FROM hist.HistCustomerStability
GROUP BY etl_batch_id
ORDER BY etl_batch_id;

-- Show the history rows of two sample customers.
SELECT customer_id, snapshot_date, stability_status, etl_batch_id
FROM hist.HistCustomerStability
WHERE customer_id IN (3, 11)
ORDER BY customer_id, snapshot_date;

-- Final count and watermark after the investigation.
SELECT COUNT(*) AS n
FROM hist.HistCustomerStability;

SELECT * FROM etl.ETL_Watermark;


/* ==========================================================
   PHASE 6.4 - BATCH SUMMARIES (manifest = staging + rejects)
   ========================================================== */

-- For batch 2: compare each file's manifest count with its staging rows and rejected rows.
WITH m AS (
    SELECT file_name, source_row_count AS manifest_rows
    FROM etl.ETL_BatchManifest
    WHERE batch_id = 2
),
s AS (
    SELECT 'customer_snapshot.csv' AS file_name, COUNT(*) AS stg_rows FROM stg.customer_snapshot WHERE batch_id = 2
    UNION ALL SELECT 'customer_stability_observations.csv', COUNT(*) FROM stg.customer_stability_observations WHERE batch_id = 2
    UNION ALL SELECT 'support_agents.csv',                  COUNT(*) FROM stg.support_agents                  WHERE batch_id = 2
    UNION ALL SELECT 'tickets.csv',                         COUNT(*) FROM stg.tickets                         WHERE batch_id = 2
    UNION ALL SELECT 'ticket_details.csv',                  COUNT(*) FROM stg.ticket_details                  WHERE batch_id = 2
    UNION ALL SELECT 'ticket_status_history.csv',           COUNT(*) FROM stg.ticket_status_history           WHERE batch_id = 2
    UNION ALL SELECT 'ticket_agent_assignments.csv',        COUNT(*) FROM stg.ticket_agent_assignments        WHERE batch_id = 2
    UNION ALL SELECT 'ticket_breakdown.csv',                COUNT(*) FROM stg.ticket_breakdown                WHERE batch_id = 2
),
r AS (
    SELECT REPLACE(source_file, '_dirty', '') AS file_name, COUNT(*) AS reject_rows
    FROM etl.ETL_Rejects
    WHERE batch_id = 2
    GROUP BY REPLACE(source_file, '_dirty', '')
)
SELECT m.file_name,
       m.manifest_rows,
       ISNULL(s.stg_rows, 0)    AS stg_rows,
       ISNULL(r.reject_rows, 0) AS reject_rows,
       m.manifest_rows - ISNULL(s.stg_rows, 0) - ISNULL(r.reject_rows, 0) AS diff
FROM m
LEFT JOIN s ON s.file_name = m.file_name
LEFT JOIN r ON r.file_name = m.file_name
ORDER BY m.file_name;

-- Count the rejected rows of batch 2 for each source file and reason.
SELECT source_file, reason_code, COUNT(*) AS n
FROM etl.ETL_Rejects
WHERE batch_id = 2
GROUP BY source_file, reason_code
ORDER BY source_file, reason_code;

-- Show the rejected customer_snapshot rows of batch 2.
SELECT reject_id, business_key, reason_code, raw_row
FROM etl.ETL_Rejects
WHERE batch_id = 2
  AND source_file = 'customer_snapshot.csv'
ORDER BY reject_id;

-- Show the staging customer_snapshot rows of batch 2.
SELECT customer_id, customer_name, effective_date, source_row_number
FROM stg.customer_snapshot
WHERE batch_id = 2
ORDER BY customer_id, source_row_number;

-- Find the customers that are counted both in staging and in the rejects.
SELECT r.business_key, r.reason_code, s.source_row_number, s.effective_date
FROM etl.ETL_Rejects r
JOIN stg.customer_snapshot s
  ON s.batch_id = r.batch_id
 AND CAST(s.customer_id AS VARCHAR(100)) = r.business_key
WHERE r.batch_id = 2
  AND r.source_file = 'customer_snapshot.csv';


/* ==========================================================
   PHASE 6.5 - CUSTOMER CHANGES OF BATCH 2 (New / Changed / Unchanged)
   ========================================================== */

-- Show every staging customer of batch 2 next to its versions in DimCustomer.
SELECT s.customer_id,
       s.customer_name    AS stg_name,
       s.customer_segment AS stg_segment,
       s.region           AS stg_region,
       s.effective_date,
       d.customer_key,
       d.customer_name    AS dw_name,
       d.customer_segment AS dw_segment,
       d.region           AS dw_region,
       d.effective_from,
       d.effective_to,
       d.is_current,
       d.version_number
FROM stg.customer_snapshot s
LEFT JOIN dim.DimCustomer d
       ON d.customer_id = s.customer_id
WHERE s.batch_id = 2
ORDER BY s.customer_id, d.version_number;

-- Count the batch 2 customers as New, Changed Type 2, Changed Type 1 or Unchanged.
WITH s AS (
    SELECT customer_id, customer_name, customer_segment, region, effective_date
    FROM stg.customer_snapshot
    WHERE batch_id = 2
      AND customer_id NOT IN (SELECT CAST(business_key AS INT)
                              FROM etl.ETL_Rejects
                              WHERE batch_id = 2
                                AND source_file = 'customer_snapshot.csv'
                                AND reason_code = 'STALE_SNAPSHOT'
                                AND ISNUMERIC(business_key) = 1)
),
cur AS (
    SELECT customer_id, customer_name, customer_segment, region,
           effective_from, version_number
    FROM dim.DimCustomer
    WHERE is_current = 1
),
x AS (
    SELECT s.customer_id,
           CASE
               WHEN c.customer_id IS NULL                                          THEN 'New'
               WHEN c.effective_from = s.effective_date AND c.version_number > 1   THEN 'Changed Type 2'
               WHEN c.customer_name <> s.customer_name                             THEN 'Changed Type 1'
               ELSE 'Unchanged'
           END AS status
    FROM s
    LEFT JOIN cur c ON c.customer_id = s.customer_id
)
SELECT status, COUNT(*) AS n
FROM x
GROUP BY status
ORDER BY status;

-- Count the change work rows per batch and change type (the table is emptied after each run).
SELECT batch_id, change_type, COUNT(*) AS n
FROM stg.customer_change_work
WHERE batch_id IN (1, 2)
GROUP BY batch_id, change_type
ORDER BY batch_id, change_type;
