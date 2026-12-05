# LESSON 3 - Redshift Tuning (JD focus: Performance Optimisation)
## Do this only after Lesson 2 - Silver Parquet must already be in S3.
## Representative scenario - Insurance Client sample data. NOT a real client's production data.

## Status (2026-12-05)
Lesson 2 is complete and verified: Glue job `insurance-bronze-to-silver-dev` succeeded,
Silver COUNT(*) = 100, Gold top-5 matches the source data exactly. So the Lesson 3
prerequisite is met - Silver Parquet is in S3 at
`s3://insurance-client-silver-dev/policies/` (partitioned by state) and
`s3://insurance-client-silver-dev/claims/` (partitioned by status).
Not done yet: the Redshift Serverless workgroup does not exist yet, and no IAM role
exists yet for Redshift to read S3. Both are Step 0 below. After the lab, pause or
delete the workgroup - otherwise it keeps costing money.

## Goal in 1 line
Athena is for ad-hoc queries. Redshift is for repeated, fast warehouse queries and
dashboards. Same query, same data - you will measure yourself how much faster it gets
when you change the table design.

## 1. Intro - What is Redshift? (simple words)
Redshift is a columnar data warehouse. You COPY Parquet from S3 into Redshift, store
it as a table, and query it fast with SQL. Athena is serverless. Redshift runs on a
cluster or a Serverless workgroup. When a dashboard asks the same query every day,
putting it in Redshift is better - the answer is fast and the cost is predictable.

## 2. Why do we use it? (business use case - Insurance Client first)
At the Insurance Client, the business team asks every day: "How much are the Collision claims in Texas?
Is it more than last month?" In Athena, every run scans S3 again. In a Redshift Gold
table, the dashboard answers in seconds.
At the Finance Client the same pattern applies, only the domain changes: a daily NAV table,
queried by fund_id and valuation_date. Keep the two separate - Insurance Client examples with insurance data, Finance Client examples with finance data. Never mix them.
Pharma Client (the new client, pharma) is separate again - do not mix pharma rules in here.

## 3. Architecture
```
S3 Silver Parquet (Lesson 2 output)
  ↓  COPY (Parquet, no CSV re-scan)
Redshift staging/bad tables  →  Redshift good tables (DISTKEY/SORTKEY)
  ↓  Gold aggregate table
QuickSight / Tableau / Power BI → Business users
```

## 4. Source systems & Source of truth
Source of truth: Policy Admin / Claims system (Insurance Client representative scenario). Bronze
(Lesson 1) and Silver (Lesson 2) came from there. Do not create new data in Redshift -
COPY the Silver Parquet. The numbers in Redshift must match Silver. If they do not,
that is a load mistake, not tuning.

## 5. Key concepts - simple words
- **DISTKEY:** If you put the join column as DISTKEY, the rows that join together
  stay on the same node. Data does not move from node to node. We join on
  `policy_id`, so `policy_id` is the DISTKEY.
- **SORTKEY:** If you put the filter column as SORTKEY, Redshift skips the blocks it
  does not need. `claim_date >= '2026-11-01'` means `claim_date` is the SORTKEY.
- **DISTSTYLE ALL:** A small dimension table (like a list of states) is copied to
  every node, so the join needs no data movement. Never use it for a big table.
- **EXPLAIN:** Look at the query plan. `DS_BCAST_INNER` / `DS_DIST_ALL_INNER` means
  data is moving (slow). `DS_DIST_NONE` means no movement (good).
- **SVL_QLOG:** History of slow queries. `elapsed` is in microseconds.
- **VACUUM + ANALYZE:** After a DELETE, clean up the space (VACUUM) and give the
  planner fresh statistics (ANALYZE). Otherwise the planner picks a wrong plan.

## 6. UI walkthrough - Redshift Serverless (for the lab)
1. AWS Console > Amazon Redshift > Serverless > Create workgroup (small, for dev).
   Set the admin username and password in the namespace - never share the password.
2. Open Query Editor v2 and connect to the workgroup.
3. Run the SQL in `lessons/03-redshift-tuning/sql/redshift_tuning.sql` section by section - never run
   the whole file at once. Check the output of every step.
4. After the lab, pause or delete the workgroup - otherwise it keeps costing money.

## 7. Sample data
We use the same Lesson 1-2 data: `policies.csv` 100 rows, `claims.json` 60 rows.
Silver Parquet is partitioned by `state` for policies and by `status` for claims.
There is no new data.
Claims columns after Lesson 2 flattening: `claim_id, policy_id, claim_amount,
claim_date, status, incident_type, incident_city` - the nested `incident` is flattened.

## 8. Implementation - step by step
File: `lessons/03-redshift-tuning/sql/redshift_tuning.sql` - the section numbers match this doc.
0. **Step 0 - Create the IAM role first (nothing to COPY without it).** No Redshift
   role exists yet - the Glue role cannot be used, because its trust policy is for
   Glue, not Redshift. In IAM, create a role for Redshift (`redshift.amazonaws.com`)
   with S3 read access to the Silver bucket (lab only: `AmazonS3ReadOnlyAccess` is
   enough), copy its ARN, and put that ARN in every COPY statement where the file
   says `<iam-role-arn>`. In a real company, the Platform/IAM team gives you this
   role - you do not create it yourself.
1. **Section 1 - Bad vs Good tables:** Same columns, two versions. Bad has no keys.
   Good has `DISTKEY(policy_id)`, `SORTKEY(claim_date/start_date)`.
2. **Section 2 - COPY: read this warning first.** The Silver files do NOT contain
   the partition column inside them. Spark writes `state` only in the folder name
   (`state=TX/`), not in the Parquet file - that is how partitioning works, and the
   Athena table knows `state` only because it is declared as a partition column.
   Redshift COPY reads only the file contents, so a plain
   `COPY ... FROM 's3://insurance-client-silver-dev/policies/'` would load `state` as
   NULL (or fail with an unmatched-columns error - AWS docs: COPY maps fields to
   columns in order by default, and a column list loads only the columns present in
   the file, filling the omitted column with NULL). The fix in the SQL file is:
   COPY one partition folder at a time, list only the columns that are actually in
   the files, then UPDATE the partition value from the folder name. Policies: 5
   state folders (CA, FL, NY, OH, TX). Claims: 3 status folders (APPROVED, PENDING,
   REJECTED). This is tedious on purpose - it is the lesson: a partition value lives
   in the folder name, not in the data.
3. **Section 3 - QA first:** Bad vs Good counts/sums must be SAME. If they mismatch,
   stop - fix the load before any tuning. Also check the new null checks: `state`,
   `status` and `claim_date` must have zero NULLs. If `state` is NULL, Section 2
   was run the old way and the load must be redone.
4. **Section 4 - Query + EXPLAIN:** Run the same join query on both tables. Look at
   the difference in the plan.
5. **Section 5 - Measure:** Look at `elapsed` in `SVL_QLOG`. Run the query 3 times
   and take the middle value - the first run has a cold cache.
6. **Section 6 - Gold:** Create the `gold_claims_by_state` aggregate table, ready
   for a dashboard.
7. **Section 7 - Incremental:** Production pattern - staging -> DELETE that date ->
   INSERT -> VACUUM -> ANALYZE. You do not need to run this in the lab - learn the
   pattern only. Note: the commented example loads from a `status=` folder, because
   claims are partitioned by status, not by date.

## 9. Benchmark table - you fill this in (never invent numbers)
| Query | Table | Elapsed (sec) | Plan note |
|---|---|---|---|
| Texas claims join | claims_bad + policies_bad |  |  |
| Texas claims join | claims_good + policies_good |  |  |
| Gold top-10 | gold_claims_by_state |  |  |
With small lab data (100/60 rows) the difference may be tiny - that is normal.
The difference only shows on real data (lakhs/crores of rows). If there is no
difference, do not invent numbers - write "lab data too small to show a difference".
That is an honest finding.

## 10. Bronze / Silver / Gold - in this lesson
- Bronze: Lesson 1 raw CSV/JSON (do not touch).
- Silver: Lesson 2 Parquet - this is the COPY source for Redshift.
- Gold: `gold_claims_by_state` Redshift table - business-ready aggregate.

## 11. Repo / Git - the company workflow
```bash
git checkout -b lesson/redshift-tuning
# add lessons/03-redshift-tuning/README.md + lessons/03-redshift-tuning/sql/redshift_tuning.sql
git add lessons/03-redshift-tuning
git commit -m "Add Lesson 3: Redshift tuning - DISTKEY/SORTKEY, EXPLAIN, SVL_QLOG"
git push origin lesson/redshift-tuning
# Open a PR on GitHub, merge after review
```
This lesson lives on this branch - it was not pushed straight to main.

## 12. QA checks (evidence to close the ticket)
- [ ] Bad vs Good row counts equal (policies, claims)
- [ ] Bad vs Good SUM(premium) / SUM(claim_amount) equal
- [ ] `state` has zero NULLs in policies_bad and policies_good (expect 100 rows, 5 states)
- [ ] `status` has zero NULLs in claims_bad and claims_good (expect 60 rows)
- [ ] `claim_date` has zero NULLs in claims_bad and claims_good
- [ ] EXPLAIN bad vs good - did you note the plan difference?
- [ ] SVL_QLOG elapsed for 3 runs - did you note it?
- [ ] Gold table top-10 - does it match the Athena Gold table?

## 13. Production - how it looks in a company
- In dev, you test it yourself. In QA, it is tested with test data. In prod, you have
  no direct write permission - only CI/CD does.
- In prod, never do a full reload - use the Section 7 incremental pattern.
- COPY needs an IAM role and workgroup access - the Platform team gives it, you do
  not create it yourself.
- At the Pharma Client (new client, pharma): never put patient/trial data on a laptop or in
  Slack like lab data. Validation, lineage and audit trail are strict - on Day 1,
  follow exactly the rules your Lead gives you.

## 14. Troubleshooting
- **COPY fails - S3 permission:** Is the IAM role ARN correct? Does the role have
  S3 read? Ask the Platform team.
- **COPY fails - column mismatch / state is NULL:** The partition column is not in
  the file. Use the Section 2 pattern: COPY one partition folder at a time with a
  column list, then UPDATE the partition value from the folder name.
- **Query is still slow:** Check EXPLAIN - is DISTKEY the join column? Is SORTKEY
  the filter column? Did you run ANALYZE? If the lab data is small, no difference
  is also a finding.
- **Disk full / VACUUM:** After a DELETE, space is not cleared until you VACUUM.
  Run `VACUUM DELETE ONLY` + `ANALYZE`.
- **Workgroup cost:** If you do not pause/delete the workgroup after the lab, you
  get a bill. Check the workgroup status in the console.

## 15. Daily activities / Scrum
Say this in standup: "In Lesson 3 I am practising Redshift tuning - comparing bad
vs good tables with DISTKEY/SORTKEY and measuring elapsed time in SVL_QLOG. The lab
data is small, so the difference was X sec." If there is a ticket (DE-1245 pattern):
put the ticket number, before/after elapsed time and QA counts in the ticket comment,
then close it. If you have a doubt, check EXPLAIN + SVL_QLOG first, then ask your
Lead - never just say "query is slow", ask with the plan and the elapsed time.

## Homework - send me these 3 answers
1. Bad vs Good QA counts/sums - are they equal? Send a screenshot or a table.
2. In SVL_QLOG, what was the bad vs good elapsed time? (middle value of 3 runs)
3. In EXPLAIN, what did the bad plan show, and what changed in the good plan?

Next Lesson: Airflow / MWAA orchestration - how to run this Redshift load as a daily
DAG, and how the alert works when it fails.
