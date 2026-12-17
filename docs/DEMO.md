# Demo Script

End-to-end demo of the pipeline, written as the script for the live demo (about 9–10 minutes) in the 15-minute presentation. Each scene lists what to **show**, what to **do** and what to **say**.

| # | Scene | Time in the demo |
|---|---|---|
| 1 | Repository and architecture | 0:00 – 0:45 |
| 2 | Local stack and dbt build | 0:45 – 1:45 |
| 3 | Airflow run | 1:45 – 3:00 |
| 4 | Lineage in dbt docs | 3:00 – 3:45 |
| 5 | Pull request and CI | 3:45 – 5:30 |
| 6 | Deploy to development and production | 5:30 – 7:30 |
| 7 | Rollback and monitoring | 7:30 – 9:00 |
| 8 | Wrap-up | 9:00 – 9:30 |

CI and each deploy take about 2.5 minutes: start them, talk over the wait or switch to the next scene, then come back to show the result.

---

## 0. Before the presentation (not shown)

**Stack and data**

```powershell
cd D:\advanced-devops\dbt_airflow_project_windows\dbt_airflow_project
docker compose up -d
docker compose ps                              # 5 services Up
docker compose exec dbt dbt build              # PASS=148: data is ready before the demo
docker compose exec dbt dbt docs generate
```

Start the docs server in a second terminal and leave it running:

```powershell
python -m http.server 8081 --directory dbt/target
```

**Git**

```powershell
git switch develop; git pull
git status --short dbt airflow docs            # must be empty
gh auth status                                 # gh is logged in
```

**Browser tabs, in this order**

1. `https://github.com/trantho1615/DataOps` (README with badges)
2. http://localhost:8080 (Airflow, logged in as admin; DAG `dbt_transform` enabled)
3. http://localhost:8081 (dbt docs)
4. `https://github.com/trantho1615/DataOps/pull/13` (red PR, kept as a fallback)
5. `https://github.com/trantho1615/DataOps/actions/runs/46819216665` (rollback drill run)
6. `https://github.com/trantho1615/DataOps/actions/workflows/deployment-metrics.yml` (latest metrics run)
7. `https://github.com/trantho1615/DataOps/tags`

**Screen hygiene**

- Do not open `.env`, `docker-compose.yml` or any file with a password. Clear the terminal (`Clear-Host`) so old commands with passwords are not visible.
- Close notifications, set the browser zoom to 110–125 % and the terminal font to 16 pt or larger.
- Share the screen at 1920×1080 and check that the projector shows the terminal text clearly.

---

## 1. Repository and architecture (0:00 – 0:45)

**Show:** tab 1, the README: the three badges, then scroll to the architecture image.

**Say:** “This is my DataOps project on the AdventureWorks 2014 sales database. Data flows from seven SQL Server tables through three dbt layers, Bronze, Silver and Gold. Airflow runs the pipeline every day, and GitHub Actions tests every pull request and deploys every merge. The three badges show CI, development and production are green.”

---

## 2. Local stack and dbt build (0:45 – 1:45)

**Do:**

```powershell
docker compose ps
docker compose exec dbt dbt build
```

**Show:** the five services `Up`, then the end of the build output: `Done. PASS=148 WARN=0 ERROR=0`.

**Say:** “Everything runs in Docker: SQL Server, Airflow with its PostgreSQL metadata database, and a dbt container. One `dbt build` creates the 10 models in dependency order and runs 138 tests: 148 nodes, all green. Bronze, Silver and Gold go to separate schemas, and the dev and prod targets write to different schemas, so tests never touch production.”

---

## 3. Airflow run (1:45 – 3:00)

**Do:** tab 2 → DAG `dbt_transform` → **Trigger DAG** (▶). Set the Grid filter **Run Types = manual** so the new run is visible. Open the **Graph** view.

**Show:** the 8 tasks turning green one after another: `dbt_debug` → `dbt_deps` → `source_freshness` → `build_bronze` → `build_silver` → `build_gold` → `gold_quality_checks` → `generate_docs`. Open the log of `build_gold` and scroll to `Done. PASS=...`.

**Say:** “The DAG runs daily at 02:00. Freshness runs before any build, so stale data stops the run early, and each layer is selected by its tag. Every task retries twice with exponential backoff and has a 30-minute timeout; a failure calls a callback that logs the error and can post to Slack.”

The run takes a few minutes: continue with scene 4 and come back to show the green Graph.

*Optional (live demo only, +2 minutes):* show the retry behaviour. Run `docker compose stop dbt`, trigger the DAG, show `dbt_debug` in `up_for_retry`, then `docker compose start dbt` and **Clear** the task so it goes green.

---

## 4. Lineage in dbt docs (3:00 – 3:45)

**Do:** tab 3 → open `gld_sales_summary` → **Lineage graph** (bottom right).

**Show:** the model page (description, columns, tests), then the lineage: sources → `brnz_*` → `slvr_*` → `gld_*`.

**Say:** “dbt generates this documentation from the descriptions in the schema files. The lineage shows the layering: Gold only reads Silver, Silver only reads Bronze, and Bronze only reads the sources. It matches the architecture diagram.”

Go back to tab 2 and show the finished, all-green Airflow run.

---

## 5. Pull request and CI (3:45 – 5:30)

**Do:** a small, safe documentation change.

```powershell
git switch develop; git pull
git switch -c docs/gold-description
(Get-Content dbt/models/gold/schema.yml -Raw) -replace 'daily sales KPIs for dashboards\.', 'daily sales KPIs for the sales dashboard.' | Set-Content dbt/models/gold/schema.yml -NoNewline
git diff --stat                                   # 1 file changed, 1 line
git add dbt/models/gold/schema.yml
git commit -m "docs(gold): clarify sales summary description"
git push -u origin docs/gold-description
gh pr create --base develop --title "docs(gold): clarify sales summary description" --body "Demo: description change only."
Start-Sleep 10                                    # let GitHub register the checks
gh pr checks --watch
```

**Show:** the PR page with the three required checks running: **PR validation**, **Lint (black, flake8, sqlfluff)**, **dbt compile, run, test, docs**. Open the dbt job and show it restoring a fresh SQL Server, then the test summary.

**Say:** “Every pull request must pass three required checks. The first validates the title and the files, the second runs the linters, and the third starts a throwaway SQL Server, restores AdventureWorks and runs the whole dbt pipeline on the `test` target. That is the test environment; development and production come next. The ruleset on main and develop blocks the merge until all three are green.”

While CI runs, switch to tab 4.

**Show:** PR #13, where the dbt check is red and merging is blocked.

**Say:** “Here I changed the data on purpose: the dbt tests caught it and the pull request could not be merged.”

---

## 6. Deploy to development and production (5:30 – 7:30)

**Do:** when the checks are green, merge the PR with **Create a merge commit**, or:

```powershell
gh pr merge --merge --delete-branch
```

**Show:** Actions → **Deploy** → the new run on `develop` → job summary: *Deployment plan* (environment `development`, target `dev`), *dbt test results*, *Post-deployment health check*, `Tagged ... as development-last-good`.

**Say:** “Merging into develop deploys to the development environment automatically: pre-checks, dbt run, dbt test, freshness and a health check on the Gold marts. Only when everything is green does the workflow move the development-last-good tag.”

**Do:** release to production.

```powershell
git switch develop; git pull
gh pr create --base main --head develop --title "chore: release v1.4.0" --body "Release: gold description update."
Start-Sleep 10
gh pr checks --watch
gh pr merge --merge
```

Then Actions → **Deploy** → the run on `main` → **Review deployments** → tick `production` → **Approve and deploy**.

**Show:** the run waiting for approval, then green; the job summary with target `prod`; the commit page of the merge commit with the bot comment “✅ Deployment to production (target `prod`): success”.

**Show:** after the production run, the job **Publish lineage to GitHub Pages**, then open https://trantho1615.github.io/DataOps/ and the lineage graph.

**Say:** “Production needs a manual approval in the production environment. After the deploy, the workflow comments the result on the commit, which is the deployment notification, and moves the production-last-good tag. It also republishes the interactive lineage on GitHub Pages.”

---

## 7. Rollback and monitoring (7:30 – 9:00)

**Do:** tab 5, the rollback drill run.

**Show:** the job steps: `Deploy - dbt test` red, the post-deploy steps and `Mark this commit as last good deployment` skipped, `Roll back to last good deployment` green. Scroll the summary to **Rolled back to `development-last-good` (3bb72ba)**.

**Say:** “To test the safety net, I deployed a commit that inflates Gold revenue by 1 %. The reconciliation test failed, so the workflow checked out the last good tag and rebuilt the tables, and the health check passed again. The job stays red on purpose so the incident is visible, and the bad commit was never tagged as good.”

**Do:** tab 7 (Tags), then tab 6 (latest Deployment metrics run).

**Show:** `development-last-good` and `production-last-good`; the *Deployment success rate* table and *Last 20 deployments*.

**Say:** “Every deployment is measured: success rate per environment and the last 20 runs. The single development failure is the rollback drill. Manual rollback and incident steps are in the runbook.”

*Optional:* open `docs/RUNBOOK.md` on GitHub and point at section 4, *Rollback*.

---

## 8. Wrap-up (9:00 – 9:30)

**Show:** tab 1, the README badges again.

**Say:** “To summarise: three tested dbt layers, a daily Airflow DAG with retries, CI that blocks bad changes, and deployments with approval, health checks and automatic rollback. Setup takes under 30 minutes with docs/SETUP.md. Thank you.”

---

## After the presentation

```powershell
git switch develop; git pull
git fetch --tags --force
```

`gh pr merge --delete-branch` already removed `docs/gold-description` locally and on GitHub. `git fetch --tags --force` updates the moved `last-good` tags on your machine.

If something fails during the demo, follow [TROUBLESHOOTING.md](../TROUBLESHOOTING.md) or show the screenshots of an earlier green run instead.
