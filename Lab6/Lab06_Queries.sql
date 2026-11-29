/* =====================================================================
   Lab 6 - Scheduling, Logging and Production Readiness
   Database: TechnicalSupport_DW
   Queries organised by lab phase. Each query has one comment above it.
   ===================================================================== */

USE TechnicalSupport_DW;
GO

/* =====================================================================
   PHASE 0 - Inspect the current state
   ===================================================================== */

-- Shows the SQL Server edition, version and server name
SELECT SERVERPROPERTY('Edition')        AS edition,
       SERVERPROPERTY('ProductVersion') AS product_version,
       SERVERPROPERTY('ServerName')     AS server_name;

-- Shows the latest rows of the batch log
SELECT TOP (10) *
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Shows the column types of the batch log
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'etl' AND TABLE_NAME = 'ETL_BatchLog'
ORDER BY ORDINAL_POSITION;

/* =====================================================================
   PHASE 1 - Logging (statements used inside the package)
   ===================================================================== */

-- Task "Log Start (Running)": inserts the Running row and returns its id (parameter 0 = BatchId)
SET NOCOUNT ON;
INSERT INTO etl.ETL_BatchLog (batch_id, package_name, start_time, status)
VALUES (?, 'Lab06_LoadBatch', SYSDATETIME(), 'Running');
SELECT CAST(SCOPE_IDENTITY() AS INT) AS log_id;

-- Task "Log skipped batch": marks the row of this run as Skipped (parameter 0 = LogId)
UPDATE etl.ETL_BatchLog
SET status = 'Skipped',
    end_time = SYSDATETIME()
WHERE batch_log_id = ?;

/* =====================================================================
   PHASE 2 - Failure handling (statement used in the OnError handler)
   ===================================================================== */

-- Task "Log Failed Batch": marks the row as Failed with the error text; repeating it does nothing
-- (parameter 0 = System::ErrorDescription, parameter 1 = LogId)
UPDATE etl.ETL_BatchLog
SET status = 'Failed',
    end_time = SYSDATETIME(),
    error_summary = LEFT(?, 2000)
WHERE batch_log_id = ?
  AND status = 'Running';

/* =====================================================================
   PHASE 3 - Command line run: verification after dtexec
   ===================================================================== */

-- Shows the latest runs of the batch log
SELECT TOP (3) batch_log_id, batch_id, package_name, status, end_time, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Shows the current watermark
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Shows the row counts of the five warehouse tables (the baseline)
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;

/* =====================================================================
   PHASE 4 - Scheduling: verification after the Agent job
   ===================================================================== */

-- Shows the Agent job and its enabled state
SELECT j.name, j.enabled
FROM msdb.dbo.sysjobs AS j
WHERE j.name = 'Lab06_TechSupport_Nightly';

-- Shows the history of the Agent job, newest first (step 0 is the job outcome)
SELECT h.step_id, h.step_name, h.run_status, h.run_date, h.run_time, h.message
FROM msdb.dbo.sysjobhistory AS h
JOIN msdb.dbo.sysjobs AS j ON j.job_id = h.job_id
WHERE j.name = 'Lab06_TechSupport_Nightly'
ORDER BY h.instance_id DESC;

/* =====================================================================
   PHASE 5 - Failure and recovery tests
   ===================================================================== */

-- Makes batch 2 pending by setting the watermark to BatchId minus 1
DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Shows the test runs with their error text (FAIL-1 = 1057, FAIL-2 = 1048, FAIL-3 = 1059, recoveries 1058, 1049, 1060)
SELECT batch_log_id, batch_id, package_name, status, start_time, end_time, error_summary
FROM etl.ETL_BatchLog
WHERE batch_log_id >= 1045
ORDER BY batch_log_id;

-- Shows the rows rejected for a batch, by file and reason (rejects are not failures)
SELECT source_file, reason_code, COUNT(*) AS rows_rejected
FROM etl.ETL_Rejects
WHERE batch_id = 2
GROUP BY source_file, reason_code
ORDER BY source_file, reason_code;

/* =====================================================================
   PHASE 6 - Runbook helpers
   ===================================================================== */

-- Shows the failed runs only, with the full error text
SELECT batch_log_id, batch_id, start_time, error_summary
FROM etl.ETL_BatchLog
WHERE status = 'Failed'
ORDER BY batch_log_id DESC;

-- Shows runs that are still marked Running (a stuck or dead run)
SELECT batch_log_id, batch_id, package_name, start_time
FROM etl.ETL_BatchLog
WHERE status = 'Running'
ORDER BY batch_log_id DESC;
