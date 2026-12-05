-- Lesson 1, step 3 - CTAS: convert the CSV to Parquet, partitioned by state.
-- CTAS creates the Parquet files AND the table in one statement.
-- Run this only after 01-create-raw-table.sql, and only once.
--
-- WARNING: do NOT use s3://insurance-client-silver-dev/policies/ here - that is
-- the Lesson 2 Glue job output location. Use policies-ctas/ only, or the Glue
-- job will overwrite this CTAS data when it runs again.
-- NOTE: if this fails with "enforces a centralized output location", the
-- workgroup enforces its own output location. Set
-- enforce_workgroup_configuration = false in
-- lessons/01-s3-parquet-athena/terraform/main.tf, apply, retry.
-- (Already fixed in this repo on 2026-12-03.)

CREATE TABLE insurance_client_dev.silver_policies_parquet
WITH (format='PARQUET', external_location='s3://insurance-client-silver-dev/policies-ctas/', partitioned_by=ARRAY['state'])
AS SELECT policy_id, customer_id, product, premium, start_date, status, state FROM insurance_client_dev.raw_policies_csv;
