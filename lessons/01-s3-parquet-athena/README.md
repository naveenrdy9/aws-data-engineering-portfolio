# LESSON 1 - S3 + Parquet + Athena - Insurance Client
## Use sample data you already have: policies.csv (100 rows), claims.json (60 rows)

## Goal in 1 line
Put raw CSV data in S3 and query it in Athena, and you will see it is slow and costly. Convert the same data to Parquet and partition it, and it becomes fast and cheap. You will prove this yourself by comparing the two queries.

The SQL in this lesson is also saved as separate files in `sql/` — one file per
step, in run order (01 to 04). Copy one file at a time into the Athena editor.

## PART A - Setup in VS Code (5 min)
1. Open VS Code and open the folder `aws-data-engineering-portfolio`.
2. Check these files: data/raw/policies.csv, lessons/01-s3-parquet-athena/terraform/main.tf, lessons/01-s3-parquet-athena/sql/
3. In the terminal, check the tools:
```bash
aws --version
terraform --version
python3 --version
```
On Mac, use `python3`, not `python`. On Windows, use `python`, not `python3` — Windows does not have a `python3` command.
If you get an error, send a screenshot and I will tell you the fix.

## PART B - S3 Buckets - the Terraform way (this is how companies do it)
File: lessons/01-s3-parquet-athena/terraform/main.tf - the bucket name comes from `var.env`, so do NOT edit
the file to rename a bucket. There is no separate shared Terraform folder -
this one file creates everything: the 4 buckets, the Glue database and crawler,
the Athena workgroup, and the Glue IAM role. Run with `env=dev` first:
```bash
cd lessons/01-s3-parquet-athena/terraform
terraform init
terraform fmt; terraform validate
terraform plan -var env=dev
terraform apply -var env=dev
# Type yes when asked. The buckets will be created.
```
If `apply` says `BucketAlreadyExists` for `insurance-client-raw-dev` (bucket names
are global), use a unique suffix instead - `terraform apply -var env=dev-<your-name>-2026`
- and use that same suffix in the `aws s3 cp` commands below and in
`lessons/02-glue-bronze-silver/glue/bronze_to_silver.py` (it uses the `-dev` bucket names).
Console way (for learning): AWS Console > S3 > Create bucket > name > Block Public Access ON > Create.
With Terraform, the proof is in Git. With the Console, there is no proof - that is the difference.

## PART C - Upload Bronze
```bash
aws s3 cp data/raw/policies.csv s3://insurance-client-raw-dev/policies/year=2026/month=11/day=24/
aws s3 cp data/raw/claims.json s3://insurance-client-raw-dev/claims/year=2026/month=11/day=24/
# NOTE: run these from the repo root. If you are still in lessons/01-s3-parquet-athena/terraform, use ../../../data/raw/policies.csv instead, or cd ../../.. first - cd ../.. alone lands in lessons/01-s3-parquet-athena/, not the repo root.
aws s3 ls s3://insurance-client-raw-dev/policies/year=2026/month=11/day=24/ --recursive
```
Console way: S3 > bucket > Upload > select policies.csv > Upload.

## PART D - Athena - First query (the slow way - learn by seeing it)
Athena Console > Query Editor > create the database:
```sql
CREATE DATABASE IF NOT EXISTS insurance_client_dev;
```
External table on the raw CSV:
```sql
CREATE EXTERNAL TABLE IF NOT EXISTS insurance_client_dev.raw_policies_csv (
  policy_id string, customer_id string, product string, state string,
  premium double, start_date string, status string
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
LOCATION 's3://insurance-client-raw-dev/policies/year=2026/month=11/day=24/'
TBLPROPERTIES ('skip.header.line.count'='1');
```
Run:
```sql
SELECT state, COUNT(*) c, SUM(premium) total FROM insurance_client_dev.raw_policies_csv GROUP BY state;
```
Look under the Athena result for Data scanned. With small data it is in KB, but in real work it is GBs or TBs. Cost = $5 per TB scanned.

### Verified result - 2026-12-03, 19:53 CST
Slow query: run time 540 ms, **Data scanned 5.21 KB** (the whole 5,338-byte CSV file).
Athena read the entire file because a CSV has no partitioning and no column pruning.

| State | Count | Total premium |
|---|---|---|
| NY | 23 | 61894.55 |
| FL | 17 | 37836.61 |
| TX | 17 | 49597.96 |
| CA | 22 | 63649.77 |
| OH | 21 | 62347.10 |

100 rows, total premium 275325.99. This matches the sample file exactly. The tiny extra digits (for example 61894.55000000001) are normal floating-point display for the `double` type, not an error.

## PART E - Fast way - CTAS to Parquet
```sql
CREATE TABLE insurance_client_dev.silver_policies_parquet
WITH (format='PARQUET', external_location='s3://insurance-client-silver-dev/policies-ctas/', partitioned_by=ARRAY['state'])
AS SELECT policy_id, customer_id, product, premium, start_date, status, state FROM insurance_client_dev.raw_policies_csv;
-- WARNING: do NOT use `s3://insurance-client-silver-dev/policies/` - that is the Lesson 2 Glue job
-- (`lessons/02-glue-bronze-silver/glue/bronze_to_silver.py`) output location. Use `policies-ctas/` only for the CTAS,
-- or the Glue job will overwrite this CTAS data when it runs again.
-- NOTE: if this CTAS fails with "enforces a centralized output location", the
-- workgroup enforces its own output location (Terraform default). Set
-- enforce_workgroup_configuration = false in lessons/01-s3-parquet-athena/terraform/main.tf, apply, retry.
-- This fix was already applied on 2026-12-03 (terraform apply: 0 added, 1 changed, 0 destroyed).
```
Now run this query:
```sql
SELECT state, SUM(premium) FROM insurance_client_dev.silver_policies_parquet WHERE state='TX' GROUP BY state;
```
Expected: TX, 17 rows, 49597.96. This query reads only the TX partition. That is the point to explain in a job: Partition Pruning + Columnar format = lower cost.

### Slow vs fast - verified 2026-12-05

| Query | Data scanned | Run time | Result |
|---|---|---|---|
| Slow (CSV, all states) | 5.21 KB | 540 ms | 100 rows, total 275325.99 |
| Fast (Parquet, TX only) | 0.16 KB | 447 ms | TX, 17 rows, 49597.96 |

## Your homework - send me these 3 answers
1. Bucket name? Was the upload done - what did `aws s3 ls` show? (Done: buckets created 2026-11-25, upload done 2026-11-30.)
2. How much Data scanned in the Athena slow query? And in the fast query? (Slow: 5.21 KB - done 2026-12-03. Fast: 0.16 KB - done 2026-12-05.)
3. If you get any error, send the exact error message + screenshot. (CTAS error on 2026-12-03: workgroup enforced a central output location - fixed in Terraform, CTAS re-run succeeded 2026-12-05, Tables (2).)

Next Lesson: Glue Crawler + Glue Job Bronze -> Silver with the same data. Fast query done 2026-12-05 - Lesson 1 complete, start Lesson 2 with Step 1 (run the crawler).
