-- Lesson 1, step 4 - the FAST query.
-- This reads only the TX partition of the Parquet table, so it scans far less
-- data than the slow query in 02-slow-query.sql - same answer, lower cost.
-- Compare the "Data scanned" number with the slow query.

SELECT state, SUM(premium)
FROM insurance_client_dev.silver_policies_parquet
WHERE state='TX'
GROUP BY state;
