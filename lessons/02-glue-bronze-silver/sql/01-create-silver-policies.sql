-- Lesson 2, step 1 - create the Silver policies table.
-- The Glue script only writes Parquet files to S3, it does NOT create this
-- table, so the validation queries would fail with "table does not exist"
-- if you skip this DDL. Run one statement at a time in Athena - the editor
-- rejects a pasted block with "Only one sql statement is allowed".
-- `state` is the partition column, so it is listed separately, not as a
-- file column (Spark writes `state` only in the folder name, state=TX/).

CREATE EXTERNAL TABLE IF NOT EXISTS insurance_client_dev.silver_policies (
  policy_id string, customer_id string, product string,
  premium decimal(10,2), start_date date, status string
)
PARTITIONED BY (state string)
STORED AS PARQUET
LOCATION 's3://insurance-client-silver-dev/policies/';
