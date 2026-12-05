# LESSON 2 - Glue: Bronze -> Silver -> Gold (ready after Lesson 1)
## Do this only after Lesson 1 upload is done and Athena raw query works.

## What Glue does
Glue is the ETL service. You give it a Python/PySpark script, it runs Spark for you, no cluster to manage.
Your script is already in lessons/02-glue-bronze-silver/glue/bronze_to_silver.py

## Step 1 - Glue Crawler (Catalog)
Crawler already exists - Terraform created it in Lesson 1, so do NOT create a new one.
Glue Console > Crawlers > insurance-policies-crawler-dev > Run.
- Data source: S3 path s3://insurance-client-raw-dev/policies/
- Database: insurance_client_dev
- Run crawler. Check Tables: a table named `policies` appears — the crawler
  names the table after the S3 folder `policies/`, NOT `raw_policies_csv`
  (AWS Glue docs: "The name of the table is based on the Amazon S3 prefix
  or folder name"). Lesson 1 already created `raw_policies_csv` manually in
  Athena, so do NOT run the crawler expecting that name, and do NOT query
  `policies` for the Lesson 1 slow/fast comparison — use `raw_policies_csv`.
  The crawler table is a second view of the same S3 data.
Note: this crawler only catalogues the raw policies CSV. It does NOT create the
Silver/Gold tables in Step 4 - those need the DDL there, after the Glue job runs.

If a new date partition arrives: run MSCK REPAIR TABLE or re-run crawler.

## Step 2 - Glue Job
Glue Console > Jobs > Create job
- Type: Spark, Glue 4.0, Python 3
- Script: upload / paste bronze_to_silver.py, or S3 path to script
- Worker type: G.1X, Number of workers: 5 for this small lab (in prod, tune by data size)
- Job parameters: --JOB_NAME, --TempDir s3://insurance-client-athena-results-dev/temp/
- Run job. Watch: Run status, CloudWatch logs link.

## Step 3 - What the script does (read it line by line in VS Code)
1. Read Bronze CSV + JSON
2. Clean: trim, upper state, cast premium Decimal, to_date, filter premium>0, dropDuplicates
3. Flatten claims.json: incident.type -> incident_type
4. Write Silver Parquet partitioned by state / status
5. Gold: join + groupBy(state, incident_type), sum claim_amount, count claims

## Step 4 - Create the Silver/Gold tables, then validate in Athena
The Glue script only writes Parquet files to S3 - it does NOT create Athena tables.
So Step 4 queries would fail with "table does not exist" if you skip this DDL.
Run these in Athena first (Workgroup insurance-analytics-dev, Database insurance_client_dev) —
ONE statement at a time. The Athena editor rejects a pasted block with
"Only one sql statement is allowed", so run the CREATE for silver_policies,
then MSCK REPAIR, then the CREATE for gold_claims_by_state, each as its own run.
The same statements are saved as files in `sql/` (01 to 06, in run order) —
copy one file at a time into the Athena editor:
```sql
CREATE EXTERNAL TABLE IF NOT EXISTS insurance_client_dev.silver_policies (
  policy_id string, customer_id string, product string,
  premium decimal(10,2), start_date date, status string
)
PARTITIONED BY (state string)
STORED AS PARQUET
LOCATION 's3://insurance-client-silver-dev/policies/';
MSCK REPAIR TABLE insurance_client_dev.silver_policies;

CREATE EXTERNAL TABLE IF NOT EXISTS insurance_client_dev.gold_claims_by_state (
  state string, incident_type string,
  total_claim_amount decimal(22,2), claim_count bigint
  -- decimal(22,2): Spark SUM widens decimal(12,2) by 10 precision places
)
STORED AS PARQUET
LOCATION 's3://insurance-client-gold-dev/claims_by_state/';
```
Why: `silver_policies` is partitioned by state, so `state` is the partition column,
not a file column - that is why it is listed separately. The Gold table is not
partitioned, so no MSCK REPAIR is needed for it. The claims Silver files at
s3://insurance-client-silver-dev/claims/ (partitioned by status) are written by the
same job; no query in this lesson reads them yet.
Then validate — again one query at a time (same one-statement rule):
```sql
SELECT COUNT(*) FROM insurance_client_dev.silver_policies; -- expect 100: 100 unique policies, all premiums > 0
SELECT state, COUNT(*) FROM insurance_client_dev.silver_policies GROUP BY state;
SELECT * FROM insurance_client_dev.gold_claims_by_state ORDER BY total_claim_amount DESC LIMIT 5;
```
If counts mismatch Bronze, check the filter step - that is your QA.
Verified end to end 2026-12-05: COUNT(*) = 100; Gold top-5 matches the source
data exactly (OH Water 81222.26/4, OH Fire 73416.01/5, NY Collision 63799.91/3,
TX Theft 60021.13/5, FL Water 56154.40/4); 18 groups, 60 claims, 782151.26 total.

## Step 5 - If job is slow (preview of incident playbook)
Check Glue Job Run > Logs > Spark UI link. Look for one task taking much longer = skew.
For now, just note the run time. Lesson 3 will tune it.
