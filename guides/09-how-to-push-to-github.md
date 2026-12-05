# How to push this to YOUR GitHub — step by step

## Step 1 — Create a repo in GitHub (in your account)
1. Open github.com > + > New repository
2. Repository name: `aws-data-engineering-portfolio`
3. Description: `Real-time AWS Data Engineering practice - S3, Glue, Athena, Terraform, Bronze Silver Gold`
4. Select Public (Public is better to show in a job search)
5. Add README, .gitignore, License — UNCHECK all of them (we already have the files ready)
6. Click Create repository
7. Copy the URL that appears then, example: https://github.com/<your-username>/aws-data-engineering-portfolio.git
8. Give that URL to me — I will give you the next commands with that link. Do not give the password.

## Step 2 — Push from your laptop
In the VS Code terminal, in this repo folder:
```bash
cd aws-data-engineering-portfolio
git init
git add .
git commit -m "Initial commit: AWS Data Engineering portfolio - S3, Glue, Athena, Bronze Silver Gold"
git branch -M main
git remote add origin https://github.com/<your-username>/aws-data-engineering-portfolio.git
git push -u origin main
```
If GitHub asks for username/password, use a Personal Access Token in place of the password (GitHub > Settings > Developer settings > Tokens). Do not give the token to me.

## Step 3 — Work on a branch for every lesson (company practice)
```bash
git checkout -b lesson/glue-bronze-silver
# edit the files
git add .
git commit -m "Add Lesson 2: Glue Bronze to Silver"
git push origin lesson/glue-bronze-silver
# Create a Pull Request in GitHub, merge it
```

## Step 4 — Turn the repo into a portfolio
- GitHub repo > About > add Topics: aws, glue, athena, pyspark, terraform, data-engineering, etl
- Read the Architecture diagram in the README — you can share the link in an interview / job search.
- For every topic, keep adding a folder / doc — it will be useful for people who search.
