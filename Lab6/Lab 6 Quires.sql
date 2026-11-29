USE TechnicalSupport_DW;

SELECT TOP (10) * FROM etl.ETL_BatchLog ORDER BY batch_log_id DESC;

SELECT name, DATA_TYPE = TYPE_NAME(user_type_id), max_length, is_nullable
FROM sys.columns
WHERE object_id = OBJECT_ID('etl.ETL_BatchLog')
ORDER BY column_id;

SELECT SERVERPROPERTY('Edition') AS edition, SERVERPROPERTY('ProductVersion') AS version;

UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';

SELECT TOP (3) * FROM etl.ETL_BatchLog ORDER BY batch_log_id DESC;
SELECT * FROM etl.ETL_Watermark;

USE TechnicalSupport_DW;

SELECT TOP (3) batch_log_id, batch_id, package_name, start_time, end_time, status,
       source_rows, rejected_rows, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT * FROM etl.ETL_Watermark;

UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';


USE TechnicalSupport_DW;

SELECT TOP (3) batch_log_id, batch_id, package_name, start_time, end_time, status,
       source_rows, rejected_rows, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT * FROM etl.ETL_Watermark;

USE TechnicalSupport_DW;

SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;


USE TechnicalSupport_DW;

SELECT s.name AS schema_name, t.name AS table_name
FROM sys.tables t
JOIN sys.schemas s ON s.schema_id = t.schema_id
WHERE t.name IN ('FactTicket','FactTicketStatusEvent','HistCustomerStability',
                 'HistAgentAssignment','FactTicketBreakdown')
ORDER BY t.name;





SELECT COUNT(*) AS total_rows, MAX(batch_log_id) AS last_id
FROM etl.ETL_BatchLog;

SELECT TOP (6) batch_log_id, batch_id, package_name, start_time, end_time,
       status, source_rows, rejected_rows, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


USE TechnicalSupport_DW;

SELECT OBJECT_NAME(object_id) AS name, type_desc
FROM sys.objects
WHERE type IN ('TR')
ORDER BY name;

INSERT INTO etl.ETL_BatchLog (batch_id, package_name, start_time, status)
VALUES (2, 'TEST_ROW', SYSDATETIME(), 'Running');

SELECT COUNT(*) AS rows_now FROM etl.ETL_BatchLog;


DELETE FROM etl.ETL_BatchLog WHERE package_name = 'TEST_ROW';

UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';


SELECT TOP (6) batch_log_id, batch_id, package_name, start_time, end_time,
       status, source_rows, rejected_rows, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT * FROM etl.ETL_Watermark;

DELETE FROM etl.ETL_BatchLog WHERE package_name = 'TEST_ROW';

UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';
UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';


SELECT TOP (6) batch_log_id, batch_id, package_name, start_time, end_time,
       status, source_rows, rejected_rows, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT * FROM etl.ETL_Watermark;


USE TechnicalSupport_DW;

SELECT batch_id, COUNT(*) AS n
FROM etl.ETL_Rejects
GROUP BY batch_id
ORDER BY batch_id;

SELECT
  (SELECT COUNT(*) FROM stg.customer_snapshot WHERE batch_id = 2) AS customer_snapshot,
  (SELECT COUNT(*) FROM stg.customer_stability_observations WHERE batch_id = 2) AS stability,
  (SELECT COUNT(*) FROM stg.support_agents WHERE batch_id = 2) AS agents,
  (SELECT COUNT(*) FROM stg.tickets WHERE batch_id = 2) AS tickets,
  (SELECT COUNT(*) FROM stg.ticket_status_history WHERE batch_id = 2) AS status_history,
  (SELECT COUNT(*) FROM stg.ticket_details WHERE batch_id = 2) AS details,
  (SELECT COUNT(*) FROM stg.ticket_breakdown WHERE batch_id = 2) AS breakdown,
  (SELECT COUNT(*) FROM stg.ticket_agent_assignments WHERE batch_id = 2) AS assignments;


  DELETE FROM etl.ETL_BatchLog WHERE batch_log_id = 1023;
  UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';



  SELECT TOP (4) batch_log_id, batch_id, status, start_time, end_time, source_rows, rejected_rows
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;



UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';



DELETE FROM etl.ETL_BatchLog
WHERE status = 'Running' AND package_name IN ('Lab05_LoadBatch','Lab06_LoadBatch');

SELECT TOP (4) batch_log_id, batch_id, package_name, status, start_time, end_time, source_rows, rejected_rows
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;



UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';


SELECT TOP (4) batch_log_id, batch_id, package_name, status, start_time, end_time, source_rows, rejected_rows
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';









SELECT TOP (3) batch_log_id, batch_id, package_name, status, start_time, end_time, source_rows, rejected_rows
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;

SELECT TOP (3) batch_log_id, batch_id, package_name, status, start_time, end_time
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;



USE TechnicalSupport_DW;

SELECT pipeline_name, last_batch_id, last_cutoff_ts, updated_at
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';


SELECT TOP (3) batch_log_id, batch_id, package_name, status, start_time, end_time
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


UPDATE etl.ETL_Watermark SET last_batch_id = 1 WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id FROM etl.ETL_Watermark WHERE pipeline_name = 'TechnicalSupport';


UPDATE etl.ETL_Watermark SET last_batch_id = 0 WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id FROM etl.ETL_Watermark WHERE pipeline_name = 'TechnicalSupport';



-- غيّر الرقم ده بس: رقم الـ batch اللي هتشغّله
-- لو لاب 5 اكتبها ب 1 و لو لاب 6 اكتبها ب 2
DECLARE @BatchToRun INT = 1;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';


DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';


SELECT TOP (3) batch_log_id, batch_id, package_name, status, end_time, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';


SELECT TOP (3) batch_log_id, batch_id, package_name, status, end_time, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';



SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;


DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';



DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';



-- Shows the latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, end_time, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Shows the current watermark
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';


-- Shows the latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, end_time, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Shows the current watermark
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

--============PHASE 5==================
-- Shows the current watermark
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Shows the latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;


-- Baseline: row counts of the five warehouse tables
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;



-- Set the watermark so batch 2 is pending (BatchId - 1)
DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';



--======================================================================================
--==============================  FAIL2 Test ===========================================
--======================================================================================
-- Latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Watermark must not have moved
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Counts after the failed run
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;

-- Current watermark
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';



-- Latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Watermark must be 2 again
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Counts must equal the baseline
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;



--======================================================================================
--==============================  FAIL 1 Test ===========================================
--======================================================================================

-- Set the watermark so batch 2 is pending (BatchId - 1)
DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';




-- Set the watermark so batch 99 is pending (BatchId - 1)
DECLARE @BatchToRun INT = 99;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';



-- Set the watermark so batch 2 is pending (BatchId - 1)
DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';


-- Latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Watermark must not have moved
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Counts after the failed run
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;




-- Latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Watermark must be 2 again
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Counts must equal the baseline
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;


--======================================================================================
--==============================  FAIL 3 Test ===========================================
--======================================================================================

-- Set the watermark so batch 2 is pending (BatchId - 1)
DECLARE @BatchToRun INT = 2;

UPDATE etl.ETL_Watermark
SET last_batch_id = @BatchToRun - 1
WHERE pipeline_name = 'TechnicalSupport';

SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';



-- Latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Watermark must not have moved
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Counts after the failed run
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;





-- Latest batch log rows
SELECT TOP (3) batch_log_id, batch_id, package_name, status, error_summary
FROM etl.ETL_BatchLog
ORDER BY batch_log_id DESC;

-- Watermark must be 2 again
SELECT pipeline_name, last_batch_id
FROM etl.ETL_Watermark
WHERE pipeline_name = 'TechnicalSupport';

-- Counts must equal the baseline
SELECT 'FactTicket' AS t, COUNT(*) AS n FROM fact.FactTicket
UNION ALL SELECT 'FactTicketStatusEvent', COUNT(*) FROM fact.FactTicketStatusEvent
UNION ALL SELECT 'HistCustomerStability', COUNT(*) FROM hist.HistCustomerStability
UNION ALL SELECT 'HistAgentAssignment', COUNT(*) FROM hist.HistAgentAssignment
UNION ALL SELECT 'FactTicketBreakdown', COUNT(*) FROM fact.FactTicketBreakdown;