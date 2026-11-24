# LESSON 3 - Redshift Tuning (JD focus - after Glue is solid)
## Representative scenario

## Why Redshift in this JD?
Athena is for ad-hoc S3 queries. Redshift is for repeated, fast warehouse queries and dashboards.
Your JD says: tune Redshift, analyse execution plans, partitioning, joins, incremental processing.

## Key concepts in simple words
- Distribution Key (DISTKEY): which column decides which node stores a row. Join column ni DISTKEY ga pettina, data move avvadhu.
- Sort Key (SORTKEY): data ni disk lo sort chesi pettadam. WHERE filter lo vade column ni SORTKEY ga pettina, Redshift unwanted blocks skip chesthundi.
- EXPLAIN: query plan chudu - Seq Scan vs Hash Join, cost chudu.
- STL / SVL views: slow queries history chudu: SELECT * FROM SVL_QLOG ORDER BY elapsed DESC LIMIT 10;

## Good vs Bad
Bad: SELECT * FROM claims JOIN policies ON claim_id = policy_id -- no DISTKEY, no filter
Good: 
```sql
-- DISTKEY(policy_id), SORTKEY(claim_date) tho create chesina table meedha
SELECT p.state, SUM(c.claim_amount)
FROM claims c JOIN policies p ON c.policy_id = p.policy_id
WHERE c.claim_date >= DATE '2026-11-01'
GROUP BY p.state;
```

## Practice task (after Lesson 2)
1. Load Silver policies into Redshift (COPY from S3 Parquet).
2. Run EXPLAIN on the join above, note the plan.
3. Change DISTKEY/SORTKEY, run again, compare elapsed time in SVL_QLOG.
4. Record before/after in a ticket comment format - this is the Performance Optimisation evidence your JD asks for.
