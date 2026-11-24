-- Redshift Tuning - AAA Insurance (representative)
-- Table with DISTKEY on join column, SORTKEY on filter column
CREATE TABLE silver_policies (
  policy_id VARCHAR(20),
  customer_id VARCHAR(20),
  product VARCHAR(20),
  state VARCHAR(5),
  premium DECIMAL(10,2),
  start_date DATE,
  status VARCHAR(20)
)
DISTKEY(policy_id)
SORTKEY(start_date);

CREATE TABLE silver_claims (
  claim_id VARCHAR(20),
  policy_id VARCHAR(20),
  claim_amount DECIMAL(12,2),
  claim_date DATE,
  status VARCHAR(20),
  incident_type VARCHAR(30)
)
DISTKEY(policy_id)
SORTKEY(claim_date);

-- Load from S3 Parquet (Silver)
-- COPY silver_policies FROM 's3://<bucket>/silver/policies/' IAM_ROLE '<role>' FORMAT AS PARQUET;

-- Good query: filter on SORTKEY, join on DISTKEY
EXPLAIN
SELECT p.state, SUM(c.claim_amount) AS total_claims, COUNT(*) AS claim_count
FROM silver_claims c
JOIN silver_policies p ON c.policy_id = p.policy_id
WHERE c.claim_date >= DATE '2026-11-01'
GROUP BY p.state
ORDER BY total_claims DESC;

-- Check slow queries
-- SELECT query, elapsed, substring FROM SVL_QLOG ORDER BY elapsed DESC LIMIT 10;
