-- Lesson 2, validation 3 - Gold table, biggest claim groups first.
-- Expect 5 rows (see expected-results.md). The Gold query scans almost
-- nothing (0.41 KB) because the Gold table is tiny Parquet.

SELECT * FROM insurance_client_dev.gold_claims_by_state ORDER BY total_claim_amount DESC LIMIT 5;
