-- Lesson 1, step 1 - create the database and the table on the raw CSV.
-- This file has TWO statements - run them as two separate runs in the Athena
-- Query Editor (workgroup insurance-analytics-dev). First the CREATE DATABASE,
-- then the CREATE EXTERNAL TABLE. The editor runs only one statement per run.
-- EXTERNAL means Athena only stores the table definition - the data stays in S3.
-- skip.header.line.count = '1' tells Athena the first line of the CSV is a header, not data.

CREATE DATABASE IF NOT EXISTS insurance_client_dev;

CREATE EXTERNAL TABLE IF NOT EXISTS insurance_client_dev.raw_policies_csv (
  policy_id string, customer_id string, product string, state string,
  premium double, start_date string, status string
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
LOCATION 's3://insurance-client-raw-dev/policies/year=2026/month=11/day=24/'
TBLPROPERTIES ('skip.header.line.count'='1');
