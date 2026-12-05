-- Lesson 1, step 2 - the SLOW query (baseline).
-- This reads the whole raw CSV file, because a CSV has no partitioning
-- and no column pruning. Note the "Data scanned" number under the result -
-- that is what Athena charges for ($5 per TB scanned).

SELECT state, COUNT(*) c, SUM(premium) total
FROM insurance_client_dev.raw_policies_csv
GROUP BY state;
