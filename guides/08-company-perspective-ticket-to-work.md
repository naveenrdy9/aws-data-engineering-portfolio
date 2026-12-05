# Company Perspective — From Getting a Ticket to Doing the Work
## Representative example — this is how it works in a real company. Do not confuse it with the Muse zip.

## 1. After you join a company, what do you have first?
- Laptop: a laptop given by the company, with VPN and SSO login already set up.
- Accounts: Email, Slack/Teams, Jira, Confluence, GitHub/GitLab, AWS SSO.
- Who gives them? IT / HR give them during onboarding. Your manager says in the intro call on the first day: "Your buddy is X, your Lead is Y."
- The first questions you should ask: "What is my team repo? What is the Confluence page? Which AWS account — Dev/QA/Prod?"

## 2. Where does a ticket come from? Where do the files come from?
A ticket is in Jira. A ticket usually has:
- Title, Description, Acceptance Criteria
- Repo link / Component name
- Example: Repository: pharma-client-data-platform (representative name), Folder: pipelines/claims/
- Who assigns it? The Scrum Master / Lead assigns it in Sprint Planning. If the ticket has no repo name, ask the Lead: "What is the repo for this ticket, and what is the branch strategy?"
- Nobody downloads the files and gives them to you. The files are in the Git repo. You must clone it yourself.

## 3. What is a repo? Simply put
A repo is the place where code is stored — a place like GitHub. It has all the files: Python code, SQL, Terraform, README, tests.
The Muse zip is my practice files. A company repo is the real code the whole team uses together.

## 4. Step-by-step — After the ticket arrives
### Step A — Read the ticket (in Jira)
Open Jira > open ticket DE-1245 > read the Description, Comments, Attachments.
If you have a doubt, comment on the ticket, or ask the Lead on Slack. Do not start the code.

### Step B — Get the repo name / link
- If the ticket has a link, click it.
- If not, check the "Team Repositories" page in Confluence.
- If not, ask the Lead: "Please give me the repo URL, I will clone it."
- Example URL (representative): https://github.com/company/pharma-client-data-platform.git

### Step C — Clone it on your laptop (in the VS Code terminal)
```bash
# First time only
git clone https://github.com/company/pharma-client-data-platform.git
cd pharma-client-data-platform
git branch -a   # see main, develop, feature branches
git checkout main
git pull
```
This is what "you need to download the files" means. Not a zip download — git clone.

### Step D — Open it in VS Code
```bash
code .
```
On the left side you will see the folders:
```
pharma-client-data-platform/
  src/pipelines/claims/   <- PySpark code here
  sql/athena/             <- SQL here
  terraform/              <- Infra code here
  tests/                  <- Tests here
  README.md               <- How to use the repo is written here - read it FIRST
```

### Step E — Local setup — follow the steps in the README
Typical steps:
```bash
python3 -m venv venv
source venv/bin/activate   # Windows lo: venv\Scripts\activate
pip install -r requirements.txt
```
AWS access: in a company they do not give you a key with `aws configure`. You log in with SSO:
```bash
aws sso login --profile dev
```
Profile name, region, account — the onboarding doc / Lead will tell you. Do not use your personal AWS keys for company work.

### Step F — Create a branch for the ticket
```bash
git checkout main
git pull
git checkout -b feature/DE-1245-texas-claims-slow
```
The branch name must have the ticket number — this is a team rule.

### Step G — Write the code, test it locally, commit it
- Edit the file in VS Code
- Run a small test in the DEV AWS account, not in prod
- If the test passes:
```bash
git status
git add src/pipelines/claims/claims_transform.py
git commit -m "DE-1245: Fix Texas claims Athena slowness - Parquet partition"
git push origin feature/DE-1245-texas-claims-slow
```

### Step H — Raise a PR, review, QA, Prod
Create a Pull Request in GitHub > the Lead / Senior will review it > fix the comments > CI checks must pass > QA will test it > if approved, CI/CD will deploy it to prod.
You do not change code directly in prod, and you do not deploy.

## 5. Who gives what? — Clear table
- IT/HR: Laptop, SSO, VPN, email
- Manager: Team intro, buddy, first tickets
- Tech Lead: Repo URL, architecture, KT, design approval
- Platform/DevOps: AWS access, CI/CD, Terraform process
- Data Owner/BA: Business rule, source of truth, acceptance criteria
- QA: Test data, test cases

## 6. What happens if you do not ask?
You do not know the repo, access does not come, and you do not understand what to do in the ticket. That is why you should ask on Day 1 itself:
1. What is the repo URL?
2. What is the README / Confluence link?
3. What is the Dev AWS account / profile?
4. Who is the Data Owner for this ticket?
5. What is the PR process? Who is the reviewer?

## 7. Muse practice vs Company real - difference
- Muse: I gave you a zip, you downloaded it, and you practise in your personal AWS. This is for learning.
- Company: there is no zip. Git clone, company laptop, company AWS SSO, company Jira, PR process.
- Pattern is the same: Ticket -> Repo -> Branch -> Code -> Test -> PR -> QA -> Prod. If you learn the pattern, it stays the same even if the company changes.
