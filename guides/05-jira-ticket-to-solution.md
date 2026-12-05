# Jira Ticket: From Assignment to Solution — Insurance Client Example
## Representative scenario

## Example Ticket
**DE-1245 | Claims Athena query slow - Texas claims report taking 12 mins**
Type: Bug / Task | Priority: High | Sprint: Sprint 24 | Assignee: You | Reporter: Business Analyst
Acceptance Criteria:
- Texas claims report < 2 mins
- Total claim amount must match Silver table exactly (no change in numbers)
- Cost per run < $0.50 scanned

## Step 1 - Read the ticket (15 min)
- Read the description, acceptance criteria, attachments, and comments.
- If you have a doubt, comment on the ticket itself: "Source table silver_claims or raw_claims? What is the business date?"
- Do not start code before this is clear.

## Step 2 - Reproduce (30 min)
- Take the slow query run ID from Athena History and check Data Scanned: e.g. 850 GB scanned.
- Check the query: SELECT * FROM raw_claims_csv WHERE state='TX' - no partition, not Parquet.
- Put the evidence on the ticket: screenshot / query ID / scanned GB.

## Step 3 - Design + Lead approval (15 min)
- Fix plan: CSV -> Parquet CTAS, partition by state, only needed columns.
- Tell the Lead: "Numbers will not change, only the format will change, I will test in DEV."
- Do not do it in prod without approval.

## Step 4 - Branch + Code (DEV only)
```bash
git checkout main; git pull
git checkout -b fix/DE-1245-athena-texas-claims
# edit lessons/01-s3-parquet-athena/sql/ + terraform for workgroup limit if needed
git add .; git commit -m "DE-1245: Convert claims to partitioned Parquet, add state filter"
git push origin fix/DE-1245-athena-texas-claims
```
## Step 5 - Test in DEV/QA
- Row count: raw 60 vs silver 60? Sum claim_amount same?
- Time: 12 min -> 1.5 min? Scanned: 850 GB -> 62 GB?
- Put the results on the ticket.

## Step 6 - PR -> Review -> QA -> Prod
In the PR: What changed, Why, Test evidence, Rollback plan.
Fix the reviewer comments. QA validates. UAT/Business approves if needed.
CI/CD deploys to PROD. You monitor first prod run in CloudWatch/Athena History.

## Step 7 - Close
Jira status: Done. Comment: Before/After time, cost, counts. Runbook update if needed.
What to say in Scrum: "Yesterday I reproduced DE-1245, today I tested the fix in DEV, no blocker."

## How does a ticket get assigned in Scrum?
Sprint Planning (2 weeks): the Product Owner sets the priority, the team estimates (Story Points), the Lead assigns.
Daily Standup: if there is a blocker, say it there.
Backlog Refinement: clarify the next sprint tickets.
