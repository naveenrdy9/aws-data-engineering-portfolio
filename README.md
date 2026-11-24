# AWS Data Engineering — Real-Time Practice Portfolio

Learn how enterprise AWS data engineering actually works — from a Jira ticket to a production pipeline — with realistic sample data, not just definitions.

> **Important:** Examples here are **representative training scenarios** built around insurance and financial domains. They are not claims about any specific client's production system, tools, or incidents. Use them to learn the pattern, then apply it to your own company's repo.

## What you will learn here
- Bronze → Silver → Gold medallion architecture on S3
- AWS Glue (PySpark), Athena, S3, Terraform — Console **and** IaC
- Performance optimisation: partitioning, Parquet, file sizing, data skew, shuffle, cost ($5 / TB scanned in Athena)
- Git workflow: clone → branch → PR → QA → Prod
- Daily work: Scrum, Jira, KT, incident handling, governance, monitoring

## Domains used for examples
| Order | Domain | Example data |
|---|---|---|
| 1 | AAA Insurance (representative) | `policies.csv`, `claims.json` — policy, premium, claim |
| 2 | BNY Mellon Financial (representative) | transactions, accounts, NAV — see `docs/` |
| New client | Eli Lilly Pharma (readiness brief) | clinical / manufacturing / commercial — see `docs/04-eli-lilly-new-client-brief.md` |

## Architecture
```
Source (Policy / Claims system)
  ↓  SFTP / API / DMS
S3 Raw — Bronze (CSV / JSON as-is)
  ↓  Glue PySpark — clean, type, deduplicate, flatten nested JSON
S3 Silver — Parquet, partitioned by state
  ↓  Glue / Athena — join, aggregate, business rules
S3 Gold — Parquet, business-ready
  ↓
Athena / QuickSight / Tableau — dashboards & reports
```

## Repo structure
```
.
├── code/
│   ├── glue/bronze_to_silver.py      # Bronze -> Silver -> Gold PySpark
│   ├── athena/athena_queries.sql     # Good vs bad Athena queries, CTAS
│   ├── redshift/redshift_tuning.sql  # DISTKEY/SORTKEY, EXPLAIN, SVL_QLOG
│   └── terraform/main.tf             # S3 + Glue DB + Athena Workgroup (10 GB cutoff)
├── data/
│   ├── raw/policies.csv              # 100 AAA policies
│   └── raw/claims.json               # 60 AAA claims, nested incident
├── docs/
│   ├── 01-day1-30-onboarding-kt.md
│   ├── 02-live-lab-s3-glue-athena.md
│   ├── 03-incident-playbook-30min-to-3hrs.md
│   ├── 04-eli-lilly-new-client-brief.md
│   ├── 05-jira-ticket-to-solution.md
│   ├── 06-lesson1-s3-parquet-athena.md
│   ├── 07-lesson2-glue-bronze-silver.md
│   ├── 08-company-perspective-ticket-to-work.md
│   ├── 09-how-to-push-to-github.md
│   └── 10-lesson3-redshift-tuning.md
└── .gitignore
```

## Quick start — Lesson 1 (15 minutes)
1. Clone this repo, open it in VS Code.
2. Check tools: `aws --version`, `terraform --version`
3. Create the bucket with Terraform:
   ```bash
   cd code/terraform
   terraform init
   terraform fmt && terraform validate
   terraform plan -var env=dev
   terraform apply -var env=dev
   ```
4. Upload Bronze data:
   ```bash
   aws s3 cp ../../data/raw/policies.csv s3://<your-bucket>/policies/year=2026/month=11/day=24/
   ```
5. In Athena, run the queries in `code/athena/athena_queries.sql`.
   Full steps: `docs/06-lesson1-s3-parquet-athena.md`

## How work flows in a company
```
Jira Ticket → Read ticket → Clone repo → git checkout -b feature/DE-1234-xxx
→ Code in DEV → Test counts & totals → git push → Pull Request
→ Review → QA → CI/CD → Prod → Monitor → Close ticket with evidence
```
Full guide: `docs/05-jira-ticket-to-solution.md` and `docs/08-company-perspective-ticket-to-work.md`

## Performance checklist
- [ ] Parquet, not CSV, for analytics
- [ ] Partition by a column you filter on (e.g. `state`, `business_date`)
- [ ] Select only needed columns — no `SELECT *`
- [ ] File size ~128 MB, avoid 1000s of tiny files
- [ ] Broadcast small dimension tables, salt hot keys for skew
- [ ] Athena Workgroup limit to stop runaway queries

## Contributing
This is a learning repo. If you add a lesson, follow the 15-section pattern in the docs: simple explanation first, then business use case, architecture, sample data, code, Bronze/Silver/Gold, Git/QA/Prod, troubleshooting, and daily work. Label representative scenarios clearly.

## License
MIT — learn, use, and share with credit.
