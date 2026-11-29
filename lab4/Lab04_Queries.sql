/*
===============================================================================
LAB 04 - SCD CUSTOMER: COMBINED SQL REFERENCE
===============================================================================

This file combines the contents of these three scripts:
  1. Lab04_Phase5_PartA_Create_SCD_Scratch.sql
  2. Lab04_Phase5_PartA_Wizard_Observations.sql
  3. Lab04_Phase4_Prove_Invariants_and_Evidence.sql

HOW TO USE THIS FILE
--------------------
SECTION 1 - Prepare/reset the scratch table before testing the SCD Wizard.
SECTION 2 - Inspect the scratch table before and after Wizard runs.
SECTION 3 - Validate the final DimCustomer and collect Phase 4 evidence.
SECTION 4 - Check fact-table key preservation and validity.

IMPORTANT
---------
- Section 1 deletes and reloads ONLY dim.DimCustomer_SCD_Scratch.
- It does not modify dim.DimCustomer.
- Run the reset section only when you intentionally want to restore the scratch
  table to the backup state.
- Queries described as invariant checks return rows when the stated rule is
  violated. No returned rows means that particular check found no violation.
- Query comments describe what each result is intended to show.

===============================================================================
SECTION 1 - CREATE / RESET / PREPARE THE SCD WIZARD SCRATCH TABLE
===============================================================================
Source state: dim.DimCustomer_backup_lab04
Purpose: Restore the scratch table from the pre-batch backup while preserving
         the original customer_key values.
===============================================================================
*/

-- 1.1 RESET: Delete the existing rows from the scratch table.
DELETE FROM dim.DimCustomer_SCD_Scratch;

-- 1.2 RESTORE: Temporarily allow explicit identity values so original customer_key
--     values can be inserted into the scratch table.
SET IDENTITY_INSERT dim.DimCustomer_SCD_Scratch ON;

INSERT INTO dim.DimCustomer_SCD_Scratch
       (customer_key, customer_id, customer_name, customer_segment, region,
        onboarding_date, effective_from, effective_to, is_current)
SELECT customer_key, customer_id, customer_name, customer_segment, region,
       onboarding_date, effective_from, effective_to, is_current
FROM dim.DimCustomer_backup_lab04;

SET IDENTITY_INSERT dim.DimCustomer_SCD_Scratch OFF;

-- 1.3 INSPECT DEFAULTS: Show the default constraints currently defined
--     on the scratch table, including their column names.
SELECT dc.name AS constraint_name, c.name AS column_name
FROM sys.default_constraints dc
JOIN sys.columns c
  ON c.object_id = dc.parent_object_id
 AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID('dim.DimCustomer_SCD_Scratch');

-- 1.4 ADD DEFAULT IF MISSING: Give effective_from a default date so a Wizard
--     insert that omits this NOT NULL column can succeed.
IF NOT EXISTS (SELECT 1 FROM sys.default_constraints WHERE name = 'DF_Scratch_effective_from')
    ALTER TABLE dim.DimCustomer_SCD_Scratch
      ADD CONSTRAINT DF_Scratch_effective_from DEFAULT ('2025-07-09') FOR effective_from;

-- 1.5 ADD DEFAULT IF MISSING: Give effective_to the open-ended date used
--     for current SCD versions.
IF NOT EXISTS (SELECT 1 FROM sys.default_constraints WHERE name = 'DF_Scratch_effective_to')
    ALTER TABLE dim.DimCustomer_SCD_Scratch
      ADD CONSTRAINT DF_Scratch_effective_to DEFAULT ('9999-12-31') FOR effective_to;

-- 1.6 ROW COUNT: Confirm how many rows are present after restoring the scratch table.
SELECT COUNT(*) AS total_rows
FROM dim.DimCustomer_SCD_Scratch;

-- 1.7 BASELINE SUMMARY: Show total/current rows, NULL effective_to values,
--     and the minimum/maximum effective_to before running the Wizard.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       SUM(CASE WHEN effective_to IS NULL THEN 1 ELSE 0 END) AS null_effective_to,
       MIN(effective_to) AS min_effective_to,
       MAX(effective_to) AS max_effective_to
FROM dim.DimCustomer_SCD_Scratch;


/*
===============================================================================
SECTION 2 - OBSERVE THE SCD WIZARD ON THE SCRATCH TABLE
===============================================================================
Scenario customers: 15, 96, 112, 124, 173 (existing), 201, 202, 203 (new batch 1)

Run the queries in the stage matching the point in your Wizard experiment.
===============================================================================
*/

-- 2.1 BEFORE FIRST RUN - Summary of scratch table size and current/expired rows,
--     NULL end dates, and effective_to range.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       SUM(CASE WHEN is_current = 0 THEN 1 ELSE 0 END) AS expired_rows,
       SUM(CASE WHEN effective_to IS NULL THEN 1 ELSE 0 END) AS null_effective_to,
       MIN(effective_to) AS min_effective_to,
       MAX(effective_to) AS max_effective_to
FROM dim.DimCustomer_SCD_Scratch;

-- 2.2 BEFORE FIRST RUN - Show the selected existing customers and the new
--     customers (201, 202, 203), which are expected not to exist yet.
SELECT customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current
FROM dim.DimCustomer_SCD_Scratch
WHERE customer_id IN (15, 96, 112, 124, 173, 201, 202, 203)
ORDER BY customer_id, effective_from;

-- 2.3 AFTER A WIZARD RUN / AFTER A FAILED RUN - Compare total rows with
--     current and expired rows to observe any partial changes.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       SUM(CASE WHEN is_current = 0 THEN 1 ELSE 0 END) AS expired_rows
FROM dim.DimCustomer_SCD_Scratch;

-- 2.4 AFTER FIRST SUCCESSFUL RUN - Summary of row counts and effective_to range.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       SUM(CASE WHEN is_current = 0 THEN 1 ELSE 0 END) AS expired_rows,
       MIN(effective_to) AS min_effective_to,
       MAX(effective_to) AS max_effective_to
FROM dim.DimCustomer_SCD_Scratch;

-- 2.5 AFTER FIRST SUCCESSFUL RUN - Show the scenario customers so you can
--     compare their versions with the pre-run result in query 2.2.
SELECT customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current
FROM dim.DimCustomer_SCD_Scratch
WHERE customer_id IN (15, 96, 112, 124, 173, 201, 202, 203)
ORDER BY customer_id, effective_from;

-- 2.6 AFTER FIRST SUCCESSFUL RUN - Find customers with more than one
--     current version (a possible SCD invariant violation).
SELECT customer_id, COUNT(*) AS current_versions
FROM dim.DimCustomer_SCD_Scratch
WHERE is_current = 1
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 2.7 AFTER FIRST SUCCESSFUL RUN - Find customers that have no current version.
SELECT customer_id
FROM dim.DimCustomer_SCD_Scratch
GROUP BY customer_id
HAVING SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) = 0;

-- 2.8 AFTER SECOND / RERUN - Compare row totals with query 2.4 to see
--     whether rerunning the Wizard changed the scratch table.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       SUM(CASE WHEN is_current = 0 THEN 1 ELSE 0 END) AS expired_rows
FROM dim.DimCustomer_SCD_Scratch;

-- 2.9 AFTER SECOND / RERUN - Check whether any customer now has multiple
--     current versions.
SELECT customer_id, COUNT(*) AS current_versions
FROM dim.DimCustomer_SCD_Scratch
WHERE is_current = 1
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 2.10 AFTER SECOND / RERUN - Count all historical/current versions
--      for each scenario customer.
SELECT customer_id, COUNT(*) AS versions
FROM dim.DimCustomer_SCD_Scratch
WHERE customer_id IN (15, 96, 112, 124, 173, 201, 202, 203)
GROUP BY customer_id
ORDER BY customer_id;


/*
===============================================================================
SECTION 3 - PHASE 4: PROVE DIMENSION INVARIANTS AND BATCH EVIDENCE
===============================================================================
Target: dim.DimCustomer, batch 1

Scenario groups:
  A = 201, 202, 203 | B = 196, 120, 200 | C = 15, 112
  D = 96, 124       | F = 173
Scenario E (segment only) has no row in batch 1.

The invariant queries below are exception checks: rows returned indicate
records that do not meet the rule being tested.
===============================================================================
*/

-- 3.1 INVARIANT - Each customer must have exactly one current/open version.
SELECT customer_id, SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS open_versions
FROM dim.DimCustomer
GROUP BY customer_id
HAVING SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) <> 1;

-- 3.2 INVARIANT - Current versions must end on 9999-12-31; closed versions
--     must not use that open-ended date.
SELECT customer_id, version_number, effective_from, effective_to, is_current
FROM dim.DimCustomer
WHERE (is_current = 1 AND effective_to <> '9999-12-31')
   OR (is_current = 0 AND effective_to = '9999-12-31');

-- 3.3 INVARIANT - Adjacent versions must meet exactly: the previous effective_to
--     must equal the next version's effective_from (no gap or mismatch).
SELECT a.customer_id, a.version_number, a.effective_to,
       b.version_number AS next_version, b.effective_from
FROM dim.DimCustomer a
JOIN dim.DimCustomer b
  ON b.customer_id = a.customer_id
 AND b.version_number = a.version_number + 1
WHERE a.effective_to <> b.effective_from;

-- 3.4 INVARIANT - Version numbers for each customer must be consecutive,
--     starting at 1 and ending at the total number of versions.
SELECT customer_id, COUNT(*) AS versions, MIN(version_number) AS min_v, MAX(version_number) AS max_v
FROM dim.DimCustomer
GROUP BY customer_id
HAVING MIN(version_number) <> 1 OR MAX(version_number) <> COUNT(*);

-- 3.5 INVARIANT - onboarding_date should remain the same across versions.
SELECT customer_id, COUNT(DISTINCT onboarding_date) AS distinct_dates
FROM dim.DimCustomer
GROUP BY customer_id
HAVING COUNT(DISTINCT onboarding_date) > 1;

-- 3.6 INVARIANT - customer_name is Type 1; all versions should show the
--     same latest name.
SELECT customer_id, COUNT(DISTINCT customer_name) AS distinct_names
FROM dim.DimCustomer
GROUP BY customer_id
HAVING COUNT(DISTINCT customer_name) > 1;

-- 3.7 INVARIANT - The first version must begin on the customer's onboarding_date.
SELECT customer_id, onboarding_date, effective_from
FROM dim.DimCustomer
WHERE version_number = 1
  AND effective_from <> onboarding_date;

-- 3.8 INVARIANT - Detect overlapping validity periods between versions
--     belonging to the same customer.
SELECT a.customer_id, a.version_number AS v1, b.version_number AS v2
FROM dim.DimCustomer a
JOIN dim.DimCustomer b
  ON b.customer_id = a.customer_id
 AND b.version_number > a.version_number
WHERE a.effective_from < b.effective_to
  AND b.effective_from < a.effective_to;

-- 3.9 INVARIANT - A closed version must end after its own start date.
SELECT customer_id, version_number, effective_from, effective_to
FROM dim.DimCustomer
WHERE is_current = 0
  AND effective_to <= effective_from;

-- 3.10 SCENARIO A - Show new customers 201, 202, 203 and their version-1
--      attributes, validity dates, current flag, and version number.
SELECT customer_key, customer_id, customer_name, customer_segment, region,
       onboarding_date, effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer
WHERE customer_id IN (201, 202, 203)
ORDER BY customer_id;

-- 3.11 SCENARIO B - Count versions and show the highest version number
--      for unchanged customers 196, 120, 200.
SELECT customer_id, COUNT(*) AS versions, MAX(version_number) AS max_version
FROM dim.DimCustomer
WHERE customer_id IN (196, 120, 200)
GROUP BY customer_id;

-- 3.12 SCENARIO C - Compare backup (BEFORE) and dimension (AFTER)
--      for name-only changes to customers 15 and 112.
SELECT 'BEFORE' AS state, customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer_backup_lab04
WHERE customer_id IN (15, 112)
UNION ALL
SELECT 'AFTER', customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer
WHERE customer_id IN (15, 112)
ORDER BY customer_id, state DESC, version_number;

-- 3.13 SCENARIO D - Compare backup (BEFORE) and dimension (AFTER)
--      for region-only changes to customers 96 and 124.
SELECT 'BEFORE' AS state, customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer_backup_lab04
WHERE customer_id IN (96, 124)
UNION ALL
SELECT 'AFTER', customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer
WHERE customer_id IN (96, 124)
ORDER BY customer_id, state DESC, version_number;

-- 3.14 SCENARIO F - Compare backup (BEFORE) and dimension (AFTER)
--      for the combined name-and-region change to customer 173.
SELECT 'BEFORE' AS state, customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer_backup_lab04
WHERE customer_id = 173
UNION ALL
SELECT 'AFTER', customer_key, customer_id, customer_name, customer_segment, region,
       effective_from, effective_to, is_current, version_number
FROM dim.DimCustomer
WHERE customer_id = 173
ORDER BY state DESC, version_number;

-- 3.15 BATCH EVIDENCE - List customers whose dimension rows differ from
--      the backup by a missing backup key, name, current flag, or end date.
SELECT d.customer_id
FROM dim.DimCustomer d
LEFT JOIN dim.DimCustomer_backup_lab04 b
  ON b.customer_key = d.customer_key
WHERE b.customer_key IS NULL
   OR b.customer_name <> d.customer_name
   OR b.is_current <> d.is_current
   OR b.effective_to <> d.effective_to
GROUP BY d.customer_id
ORDER BY d.customer_id;

-- 3.16 RERUN EVIDENCE - Dimension row count, current rows, distinct customers,
--      and highest surrogate key after rerunning the batch.
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN is_current = 1 THEN 1 ELSE 0 END) AS current_rows,
       COUNT(DISTINCT customer_id) AS distinct_customers,
       MAX(customer_key) AS max_key
FROM dim.DimCustomer;

-- 3.17 RERUN EVIDENCE - Number of ETL BatchLog records for batch 1.
SELECT COUNT(*) AS log_rows
FROM etl.ETL_BatchLog
WHERE batch_id = 1;

-- 3.18 RERUN EVIDENCE - Batch 1 log details: status and source/insert/update/reject counts.
SELECT batch_id, package_name, status, source_rows, inserted_rows, updated_rows, rejected_rows
FROM etl.ETL_BatchLog
WHERE batch_id = 1;

-- 3.19 RERUN EVIDENCE - Rejected records grouped by their rejection reason.
SELECT reason_code, COUNT(*) AS rejects
FROM etl.ETL_Rejects
WHERE batch_id = 1
GROUP BY reason_code;

-- 3.20 RERUN EVIDENCE - Count remaining work-table records for batch 1.
SELECT COUNT(*) AS rows_in_work
FROM stg.customer_change_work
WHERE batch_id = 1;


/*
===============================================================================
SECTION 4 - FACT TABLE: KEY PRESERVATION AND DIMENSION VALIDITY
===============================================================================
Purpose: Confirm existing facts still resolve to dimension keys and that the
         dimension version referenced by a fact is valid for the fact's date.
===============================================================================
*/

-- 4.1 REFERENTIAL CHECK - Count facts whose customer_key no longer exists
--     in the customer dimension. Expected result: 0 orphan facts.
SELECT COUNT(*) AS orphan_facts
FROM fact.FactTicket f
LEFT JOIN dim.DimCustomer d ON d.customer_key = f.customer_key
WHERE d.customer_key IS NULL;

-- 4.2 KEY PRESERVATION - Find backup customer keys that are missing from
--     the dimension or no longer map to the same customer_id.
SELECT b.customer_key, b.customer_id
FROM dim.DimCustomer_backup_lab04 b
LEFT JOIN dim.DimCustomer d
  ON d.customer_key = b.customer_key
 AND d.customer_id = b.customer_id
WHERE d.customer_key IS NULL;

-- 4.3 FACT ROW COUNT - Count FactTicket rows; compare with the Lab 3 count (514).
SELECT COUNT(*) AS fact_ticket_rows
FROM fact.FactTicket;

-- 4.4 METADATA - List FactTicket column names and data types to identify
--     or verify the ticket date column.
SELECT c.name AS column_name, t.name AS data_type
FROM sys.columns c
JOIN sys.types t ON t.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('fact.FactTicket')
ORDER BY c.column_id;

-- 4.5 TEMPORAL CHECK - Find facts whose created_at is outside the validity
--     interval of the dimension version referenced by customer_key.
SELECT f.ticket_id, f.customer_key, d.customer_id, d.version_number,
       d.effective_from, d.effective_to, f.created_at
FROM fact.FactTicket f
JOIN dim.DimCustomer d ON d.customer_key = f.customer_key
WHERE f.created_at < d.effective_from
   OR f.created_at >= d.effective_to;

-- 4.6 FACTS PER VERSION - Count FactTicket rows attached to each version
--     for customers 96, 124, and 173. Existing facts should retain old keys.
SELECT d.customer_id, d.version_number, d.is_current, COUNT(*) AS facts
FROM fact.FactTicket f
JOIN dim.DimCustomer d ON d.customer_key = f.customer_key
WHERE d.customer_id IN (96, 124, 173)
GROUP BY d.customer_id, d.version_number, d.is_current
ORDER BY d.customer_id, d.version_number;
