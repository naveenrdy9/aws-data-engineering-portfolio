-- ============================================================================
-- LESSON 3 - Redshift Tuning (Performance Optimisation)
-- Insurance Client, representative scenario - NOT a real client's production data
-- Run this ONLY after Lesson 2: Silver Parquet must already be in S3.
--   s3://insurance-client-silver-dev/policies/   (partitioned by state)
--   s3://insurance-client-silver-dev/claims/    (partitioned by status)
-- Replace <iam-role-arn> with your own values.
-- A Redshift Serverless workgroup can run this - no cluster to manage.
-- Do not forget to pause/delete the workgroup after the lab - it costs money.
-- This file has no timings / numbers in it - you must measure the before/after
-- yourself and write them in the benchmark table in lessons/03-redshift-tuning/README.md.
-- ============================================================================

-- 0. SETUP - schema (dev only, not prod)
CREATE SCHEMA IF NOT EXISTS insurance_client_dev;

-- ============================================================================
-- 1. BAD vs GOOD - same data, same query, different table design
-- BAD: no DISTKEY, no SORTKEY - Redshift moves data to all nodes
-- GOOD: join column = DISTKEY, filter column = SORTKEY - no data movement,
--       unwanted blocks are skipped
-- ============================================================================

-- BAD tables (baseline - measure this first)
CREATE TABLE IF NOT EXISTS insurance_client_dev.policies_bad (
  policy_id   VARCHAR(20),
  customer_id VARCHAR(20),
  product     VARCHAR(20),
  state       VARCHAR(2),
  premium     DECIMAL(10,2),
  start_date  DATE,
  status      VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS insurance_client_dev.claims_bad (
  claim_id      VARCHAR(20),
  policy_id     VARCHAR(20),
  claim_amount  DECIMAL(12,2),
  claim_date    DATE,
  status        VARCHAR(20),
  incident_type VARCHAR(30),
  incident_city VARCHAR(50)
);

-- GOOD tables (tuned - same columns, different storage layout)
CREATE TABLE IF NOT EXISTS insurance_client_dev.policies_good (
  policy_id   VARCHAR(20),
  customer_id VARCHAR(20),
  product     VARCHAR(20),
  state       VARCHAR(2),
  premium     DECIMAL(10,2),
  start_date  DATE,
  status      VARCHAR(20)
)
DISTSTYLE KEY
DISTKEY (policy_id)
SORTKEY (start_date);

CREATE TABLE IF NOT EXISTS insurance_client_dev.claims_good (
  claim_id      VARCHAR(20),
  policy_id     VARCHAR(20),
  claim_amount  DECIMAL(12,2),
  claim_date    DATE,
  status        VARCHAR(20),
  incident_type VARCHAR(30),
  incident_city VARCHAR(50)
)
DISTSTYLE KEY
DISTKEY (policy_id)
SORTKEY (claim_date);

-- ============================================================================
-- 2. LOAD - COPY from Silver Parquet (S3 -> Redshift, no CSV re-scan)
-- IAM role needs S3 read permission - otherwise ask the Platform/IAM team.
-- Parquet column names must match the table columns.
--
-- WARNING - read this before you run any COPY below. The partition column is
-- NOT inside the Parquet files. Spark writes `state` only in the folder name
-- (state=TX/), and `status` only in the folder name (status=APPROVED/).
-- COPY reads only the file contents, so a plain COPY from the whole prefix
-- would load state/status as NULL (or fail with an unmatched-columns error).
-- AWS docs: COPY maps fields to columns in order by default; a column list
-- loads only the columns present in the file and fills the omitted column
-- with NULL. So: COPY one partition folder at a time, list only the columns
-- that are in the files, then UPDATE the partition value from the folder name.
-- Policies: 5 state folders (CA, FL, NY, OH, TX). Claims: 3 status folders
-- (APPROVED, PENDING, REJECTED). Run one folder first, check the QA query
-- in Section 3, then run the rest. Do NOT run the old whole-prefix COPY.
-- ============================================================================

-- 2a. POLICIES BAD - one state folder at a time (files have no `state` column)
COPY insurance_client_dev.policies_bad (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=CA/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_bad SET state = 'CA' WHERE state IS NULL;

COPY insurance_client_dev.policies_bad (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=FL/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_bad SET state = 'FL' WHERE state IS NULL;

COPY insurance_client_dev.policies_bad (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=NY/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_bad SET state = 'NY' WHERE state IS NULL;

COPY insurance_client_dev.policies_bad (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=OH/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_bad SET state = 'OH' WHERE state IS NULL;

COPY insurance_client_dev.policies_bad (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=TX/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_bad SET state = 'TX' WHERE state IS NULL;

-- 2b. POLICIES GOOD - same pattern, tuned table
COPY insurance_client_dev.policies_good (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=CA/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_good SET state = 'CA' WHERE state IS NULL;

COPY insurance_client_dev.policies_good (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=FL/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_good SET state = 'FL' WHERE state IS NULL;

COPY insurance_client_dev.policies_good (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=NY/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_good SET state = 'NY' WHERE state IS NULL;

COPY insurance_client_dev.policies_good (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=OH/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_good SET state = 'OH' WHERE state IS NULL;

COPY insurance_client_dev.policies_good (policy_id, customer_id, product, premium, start_date, status)
FROM 's3://insurance-client-silver-dev/policies/state=TX/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.policies_good SET state = 'TX' WHERE state IS NULL;

-- 2c. CLAIMS BAD - one status folder at a time (files have no `status` column)
COPY insurance_client_dev.claims_bad (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
FROM 's3://insurance-client-silver-dev/claims/status=APPROVED/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.claims_bad SET status = 'APPROVED' WHERE status IS NULL;

COPY insurance_client_dev.claims_bad (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
FROM 's3://insurance-client-silver-dev/claims/status=PENDING/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.claims_bad SET status = 'PENDING' WHERE status IS NULL;

COPY insurance_client_dev.claims_bad (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
FROM 's3://insurance-client-silver-dev/claims/status=REJECTED/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.claims_bad SET status = 'REJECTED' WHERE status IS NULL;

-- 2d. CLAIMS GOOD - same pattern, tuned table
COPY insurance_client_dev.claims_good (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
FROM 's3://insurance-client-silver-dev/claims/status=APPROVED/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.claims_good SET status = 'APPROVED' WHERE status IS NULL;

COPY insurance_client_dev.claims_good (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
FROM 's3://insurance-client-silver-dev/claims/status=PENDING/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.claims_good SET status = 'PENDING' WHERE status IS NULL;

COPY insurance_client_dev.claims_good (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
FROM 's3://insurance-client-silver-dev/claims/status=REJECTED/'
IAM_ROLE '<iam-role-arn>'
FORMAT AS PARQUET;
UPDATE insurance_client_dev.claims_good SET status = 'REJECTED' WHERE status IS NULL;

-- After COPY, update statistics - otherwise the planner picks a wrong plan
ANALYZE insurance_client_dev.policies_bad;
ANALYZE insurance_client_dev.claims_bad;
ANALYZE insurance_client_dev.policies_good;
ANALYZE insurance_client_dev.claims_good;

-- ============================================================================
-- 3. QA FIRST - bad vs good counts / sums must be SAME (numbers must not change)
-- If there is a mismatch, it is not tuning - it is a load mistake, fix that first.
-- ============================================================================

SELECT 'policies_bad'  AS tbl, COUNT(*) AS rows, SUM(premium) AS total_premium FROM insurance_client_dev.policies_bad
UNION ALL
SELECT 'policies_good', COUNT(*), SUM(premium) FROM insurance_client_dev.policies_good
UNION ALL
SELECT 'claims_bad',   COUNT(*), SUM(claim_amount) FROM insurance_client_dev.claims_bad
UNION ALL
SELECT 'claims_good',  COUNT(*), SUM(claim_amount) FROM insurance_client_dev.claims_good;

-- New checks - all must return 0. If state/status is NULL, Section 2 was run
-- the old way (whole-prefix COPY) and the load must be redone.
-- Expect: policies 100 rows, claims 60 rows, claim total 782151.26.
SELECT COUNT(*) AS null_state_policies_bad  FROM insurance_client_dev.policies_bad  WHERE state IS NULL
UNION ALL
SELECT COUNT(*) FROM insurance_client_dev.policies_good WHERE state IS NULL
UNION ALL
SELECT COUNT(*) FROM insurance_client_dev.claims_bad   WHERE status IS NULL
UNION ALL
SELECT COUNT(*) FROM insurance_client_dev.claims_good  WHERE status IS NULL
UNION ALL
SELECT COUNT(*) FROM insurance_client_dev.claims_good  WHERE claim_date IS NULL;

-- ============================================================================
-- 4. THE QUERY - Texas claims by state + incident type (DE-1245 pattern)
-- BAD version: no wasteful SELECT * here, it is slow because of the table design.
-- ============================================================================

-- 4a. BAD - run it, note the time (check SVL_QLOG in section 5)
SELECT p.state, c.incident_type,
       SUM(c.claim_amount) AS total_claim_amount,
       COUNT(*) AS claim_count
FROM insurance_client_dev.claims_bad c
JOIN insurance_client_dev.policies_bad p ON c.policy_id = p.policy_id
WHERE c.claim_date >= DATE '2026-11-01'
GROUP BY p.state, c.incident_type
ORDER BY total_claim_amount DESC;

-- 4b. EXPLAIN - look at the plan: DS_BCAST_INNER / DS_DIST_ALL_INNER means data is moving
EXPLAIN
SELECT p.state, c.incident_type,
       SUM(c.claim_amount) AS total_claim_amount,
       COUNT(*) AS claim_count
FROM insurance_client_dev.claims_bad c
JOIN insurance_client_dev.policies_bad p ON c.policy_id = p.policy_id
WHERE c.claim_date >= DATE '2026-11-01'
GROUP BY p.state, c.incident_type;

-- 4c. GOOD - same query, on the tuned tables
SELECT p.state, c.incident_type,
       SUM(c.claim_amount) AS total_claim_amount,
       COUNT(*) AS claim_count
FROM insurance_client_dev.claims_good c
JOIN insurance_client_dev.policies_good p ON c.policy_id = p.policy_id
WHERE c.claim_date >= DATE '2026-11-01'
GROUP BY p.state, c.incident_type
ORDER BY total_claim_amount DESC;

-- 4d. EXPLAIN good - DS_DIST_NONE means no data movement for the join
EXPLAIN
SELECT p.state, c.incident_type,
       SUM(c.claim_amount) AS total_claim_amount,
       COUNT(*) AS claim_count
FROM insurance_client_dev.claims_good c
JOIN insurance_client_dev.policies_good p ON c.policy_id = p.policy_id
WHERE c.claim_date >= DATE '2026-11-01'
GROUP BY p.state, c.incident_type;

-- ============================================================================
-- 5. MEASURE - do not guess, check the actual elapsed time in SVL_QLOG
-- elapsed is in microseconds - divide by 1000000.0 to get seconds.
-- Run the query 3 times and take the middle value (first run has a cold cache).
-- ============================================================================

SELECT query,
       elapsed / 1000000.0 AS seconds,
       starttime
FROM SVL_QLOG
WHERE starttime >= CURRENT_DATE
ORDER BY elapsed DESC
LIMIT 10;

-- ============================================================================
-- 6. GOLD - business-ready aggregate (for a dashboard to use directly)
-- DISTKEY(state): dashboard queries filter by state.
-- SORTKEY(total_claim_amount): top states come back fast.
-- ============================================================================

CREATE TABLE IF NOT EXISTS insurance_client_dev.gold_claims_by_state (
  state              VARCHAR(2),
  incident_type      VARCHAR(30),
  total_claim_amount DECIMAL(14,2),
  claim_count        BIGINT
)
DISTSTYLE KEY
DISTKEY (state)
SORTKEY (total_claim_amount);

-- Full refresh (ok for small lab data - in prod use the section 7 incremental pattern)
TRUNCATE insurance_client_dev.gold_claims_by_state;

INSERT INTO insurance_client_dev.gold_claims_by_state
SELECT p.state, c.incident_type,
       SUM(c.claim_amount), COUNT(*)
FROM insurance_client_dev.claims_good c
JOIN insurance_client_dev.policies_good p ON c.policy_id = p.policy_id
GROUP BY p.state, c.incident_type;

SELECT * FROM insurance_client_dev.gold_claims_by_state
ORDER BY total_claim_amount DESC LIMIT 10;

-- ============================================================================
-- 7. INCREMENTAL - in prod, do not do a full reload, load only the new date
-- Pattern: staging table with the new batch -> delete old rows for that date ->
-- insert new rows. COPY + DELETE + INSERT - do it in one transaction.
-- (You do not need to run this in the lab - learn the pattern only.)
-- Note: claims are partitioned by status, so the example loads one status
-- folder, not a claim_date folder - there is no claim_date= folder in S3.
-- ============================================================================

-- CREATE TABLE insurance_client_dev.claims_staging (LIKE insurance_client_dev.claims_good);
-- COPY insurance_client_dev.claims_staging (claim_id, policy_id, claim_amount, claim_date, incident_type, incident_city)
-- FROM 's3://insurance-client-silver-dev/claims/status=APPROVED/'
-- IAM_ROLE '<iam-role-arn>' FORMAT AS PARQUET;
-- BEGIN;
-- DELETE FROM insurance_client_dev.claims_good WHERE claim_date = DATE '2026-11-20';
-- INSERT INTO insurance_client_dev.claims_good SELECT * FROM insurance_client_dev.claims_staging;
-- COMMIT;
-- VACUUM DELETE ONLY insurance_client_dev.claims_good;  -- clean up space from deleted rows
-- ANALYZE insurance_client_dev.claims_good;

-- ============================================================================
-- 8. CLEANUP (after the lab) - to stop the cost
-- DROP TABLE insurance_client_dev.policies_bad;  DROP TABLE insurance_client_dev.claims_bad;
-- DROP TABLE insurance_client_dev.policies_good; DROP TABLE insurance_client_dev.claims_good;
-- DROP TABLE insurance_client_dev.gold_claims_by_state;
-- Pause/delete the Redshift Serverless workgroup.
-- ============================================================================
