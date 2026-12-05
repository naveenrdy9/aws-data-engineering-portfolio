# Lesson 2 - expected results (verified 2026-12-05)

## Glue job run

- Job: `insurance-bronze-to-silver-dev` (Spark, Glue 4.0, Python 3, G.1X, 5 workers)
- First run: Succeeded, start 14:36:08, end 14:37:28
- Duration: **1m 13s** (start-up 7 seconds), **0.101944 DPU hours**
- Run id: `jr_840bee04a5d37f1d5e0d948dfe76031528612b0458433639559-90411669024a3`
- Log group: `/aws-glue/jobs/output`

## Validation 1 - Silver row count (04-validate-count.sql)

- `SELECT COUNT(*) FROM insurance_client_dev.silver_policies;` = **100**
- Run time 499 ms. Exactly the 100 unique policies from Bronze.

## Validation 2 - policies per state (05-validate-state-counts.sql)

| State | Count |
|---|---|
| CA | 22 |
| FL | 17 |
| NY | 23 |
| OH | 21 |
| TX | 17 |

## Validation 3 - Gold top 5 (06-validate-gold-top5.sql)

- Run time 338 ms, Data scanned **0.41 KB**

| State | Incident type | Total claim amount | Claim count |
|---|---|---|---|
| OH | Water | 81222.26 | 4 |
| OH | Fire | 73416.01 | 5 |
| NY | Collision | 63799.91 | 3 |
| TX | Theft | 60021.13 | 5 |
| FL | Water | 56154.40 | 4 |

These five rows were checked against the source files (`data/raw/policies.csv`
+ `data/raw/claims.json`) and match exactly, to the cent. Full Gold table:
**18 groups, 60 claims, total claim amount 782151.26**.
