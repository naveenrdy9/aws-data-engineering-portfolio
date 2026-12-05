# AWS Data Engineering — Learn by Doing

Learn how enterprise AWS data engineering actually works — from a Jira ticket to a
production pipeline — with realistic sample data, not just definitions. Start at
Lesson 1 and follow the folders in order. Every lesson was run for real, and every
lesson has an `expected-results.md` file so you can check your own numbers against
the verified ones.

> **Important:** Examples here are **representative training scenarios** built
> around insurance and financial domains. They are not claims about any specific
> client's production system, tools, or incidents. Use them to learn the pattern,
> then apply it to your own company's repo.

## Domains used for examples
| Order | Domain | Example data |
|---|---|---|
| 1 | Insurance Client (representative) | `policies.csv`, `claims.json` — policy, premium, claim |
| 2 | Finance Client (representative) | transactions, accounts, NAV — see `guides/` |
| New client | Pharma Client (readiness brief) | clinical / manufacturing / commercial — see `guides/04-pharma-client-brief.md` |

Keep the domains separate. Insurance Client examples use insurance data, Finance Client examples use finance data,
and Pharma Client rules stay in its own brief. Never mix them.

> **Note on names:** the AWS resource names in this repo use the generic prefix `insurance-client-` (for example `insurance-client-raw-dev`, `insurance_client_dev`, `insurance-analytics-dev`). They are lab labels for the insurance example, not a real client name. No real client is named anywhere in this repo.

## Prerequisites — before Lesson 1
- An AWS account (a basic/free-tier account is enough for these labs).
- Tools installed: AWS CLI, Terraform, Python 3, Git, VS Code.
  On Mac use `python3`, on Windows use `python`.
- **Region: use `us-east-2`.** In some AWS accounts an AWS Organizations rule
  (SCP `p-3i3nuztk`) blocks `s3:CreateBucket` in `us-east-1` — bucket creation
  fails there with `403 AccessDenied`, but works in `us-east-2` (verified
  2026-11-25). The Terraform in Lesson 1 already sets `us-east-2`. Do not
  switch the region to `us-east-1` unless you know your account allows it.
- Clone this repo, open it in VS Code. Do not download it as a zip — use Git,
  so you can pull updates later.

## Learning path — follow in order
| # | Lesson | What you will do | Folder |
|---|---|---|---|
| 1 | S3 + Parquet + Athena | Create buckets with Terraform, upload raw CSV/JSON, query the slow way, convert to Parquet with CTAS, query the fast way — and measure the difference (32x less data scanned) | `lessons/01-s3-parquet-athena/` |
| 2 | Glue: Bronze → Silver → Gold | Run the crawler, run a PySpark Glue job that cleans the data and writes Silver/Gold Parquet, create the tables in Athena, validate the counts | `lessons/02-glue-bronze-silver/` |
| 3 | Redshift tuning | COPY the Silver Parquet into Redshift, compare bad vs good tables (DISTKEY/SORTKEY) with EXPLAIN and SVL_QLOG — do this only after Lesson 2 | `lessons/03-redshift-tuning/` |

## How to use each lesson folder
Each lesson folder has everything you need, in run order:
- `README.md` — the full lesson, step by step, in simple English.
- `sql/` — one SQL file per step, numbered in run order. Copy one file into the
  Athena editor and run it. Never paste several statements at once — Athena runs
  only one statement per run.
- `expected-results.md` — the numbers you should get (verified by running the lab).
  If your numbers differ, that is a real finding — stop and check before moving on.
- Lesson 1 also has `terraform/` (the buckets, Glue database, crawler, Athena
  workgroup). Lesson 2 also has `glue/` (the PySpark script).

## Repo structure
```
.
├── lessons/                   # Learn here, in order
│   ├── 01-s3-parquet-athena/  # README + terraform/ + sql/ + expected-results.md
│   ├── 02-glue-bronze-silver/ # README + glue/ + sql/ + expected-results.md
│   └── 03-redshift-tuning/    # README + sql/redshift_tuning.sql
├── data/                      # The only sample data: data/raw/policies.csv (100 rows)
│   └── raw/                   #   and data/raw/claims.json (60 rows)
├── guides/                    # Read alongside the lessons: onboarding, Jira ticket
│                              #   flow, incident playbook, Pharma Client brief, GitHub push
├── reference/                 # Future lessons (stubs for now): Lambda, Airflow,
│                              #   EMR, monitoring, IAM/security
└── .gitignore
```

## ⚠️ The Terraform folder moved — read this before you run Terraform
The Terraform code used to live at `aws/s3/terraform/`. It now lives at
**`lessons/01-s3-parquet-athena/terraform/`**. The old folder is gone.

**If you already ran Terraform from the old folder** (your laptop has
`terraform.tfstate` and a `.terraform/` folder under `aws/s3/terraform/`):
1. Do NOT run any `terraform` command from the old path again.
2. Copy `terraform.tfstate`, `terraform.tfstate.backup` and the `.terraform/`
   folder from `aws/s3/terraform/` into `lessons/01-s3-parquet-athena/terraform/`.
   The state file is Terraform's memory of the real AWS resources — without it,
   Terraform would try to create the buckets a second time and fail.
3. Then `cd lessons/01-s3-parquet-athena/terraform` and run
   `terraform plan -var env=dev`. It must say
   **"No changes. Your infrastructure matches the configuration."**
   If it says that, the move worked. If it wants to create or destroy things,
   stop and check the state file is in the right place.
4. Only after the plan shows no changes, delete the old `aws/s3/terraform/`
   folder from your laptop.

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

## How work flows in a company
```
Jira Ticket → Read ticket → Clone repo → git checkout -b feature/DE-1234-xxx
→ Code in DEV → Test counts & totals → git push → Pull Request
→ Review → QA → CI/CD → Prod → Monitor → Close ticket with evidence
```
Full guides: `guides/05-jira-ticket-to-solution.md` and
`guides/08-company-perspective-ticket-to-work.md`

## Performance checklist
- [ ] Parquet, not CSV, for analytics
- [ ] Partition by a column you filter on (e.g. `state`, `business_date`)
- [ ] Select only needed columns — no `SELECT *`
- [ ] File size ~128 MB, avoid 1000s of tiny files
- [ ] Broadcast small dimension tables, salt hot keys for skew
- [ ] Athena Workgroup limit to stop runaway queries

## Contributing
This is a learning repo. If you add a lesson, put it in `lessons/` with a
`README.md`, numbered `sql/` files in run order, and an `expected-results.md`
with numbers you actually measured — never invent results. Label representative
scenarios clearly.

## License
MIT — learn, use, and share with credit.
