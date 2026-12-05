-- Lesson 2, step 3 - create the Gold claims-by-state table.
-- decimal(22,2): Spark SUM widens decimal(12,2) by 10 precision places.

CREATE EXTERNAL TABLE IF NOT EXISTS insurance_client_dev.gold_claims_by_state (
  state string, incident_type string,
  total_claim_amount decimal(22,2), claim_count bigint
)
STORED AS PARQUET
LOCATION 's3://insurance-client-gold-dev/claims_by_state/';
