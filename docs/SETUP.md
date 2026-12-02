# Setup Guide for New Developers

Goal: from `git clone` to a green `dbt_transform` DAG run in under 30 minutes. Run every command in PowerShell from the repository root.

## 1. Install

- Windows 10/11, Docker Desktop (WSL2 backend), Git
- VS Code + SQL Server extension (`ms-mssql.mssql`) to browse the data
- Python 3.10+ (only needed to run the linters locally)

## 2. Get the code and create `.env`

```powershell
git clone https://github.com/trantho1615/DataOps.git
cd DataOps
Copy-Item .env.example .env
```

Open `.env` and set `DBT_PASSWORD` to a strong password of your choice (at least 8 characters with upper case, lower case, digits and symbols). `SLACK_WEBHOOK_URL` may stay empty. Never commit `.env`; it is already in `.gitignore`.

## 3. Start Docker

```powershell
docker compose up -d --build
docker compose ps
```

✅ The 5 services `sqlserver`, `postgres`, `airflow-webserver`, `airflow-scheduler`, `dbt` are `Up`. The first image build takes a few minutes. If a service fails, check `docker compose logs --tail 100 <service>`.

## 4. Restore AdventureWorks2014

```powershell
docker compose exec sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P 'YourStrong@Passw0rd' -Q "SELECT name FROM sys.databases"
# If AdventureWorks2014 is not listed:
docker compose exec sqlserver bash /tmp/restore_db.sh
```

## 5. Create the `dbt_user` login

Replace `<DBT_PASSWORD>` with **exactly** the value in your `.env`:

```powershell
docker compose exec sqlserver /opt/mssql-tools/bin/sqlcmd -b -S localhost -U sa -P 'YourStrong@Passw0rd' -Q "IF NOT EXISTS (SELECT 1 FROM sys.sql_logins WHERE name='dbt_user') CREATE LOGIN dbt_user WITH PASSWORD = '<DBT_PASSWORD>';"
docker compose exec sqlserver /opt/mssql-tools/bin/sqlcmd -b -S localhost -U sa -P 'YourStrong@Passw0rd' -d AdventureWorks2014 -Q "IF USER_ID('dbt_user') IS NULL CREATE USER dbt_user FOR LOGIN dbt_user; ALTER ROLE db_owner ADD MEMBER dbt_user;"
```

dbt uses `dbt_user` (only `db_owner` on AdventureWorks2014) instead of `sa` (full control of the server).

Browse the data in VS Code: `Ctrl+Shift+P` → **MS SQL: Connect** → Server `localhost,1433` (comma, not colon), SQL Login `dbt_user`, database `AdventureWorks2014`, Encrypt `Optional`, Trust server certificate `True`.

## 6. Run dbt

```powershell
docker compose up -d --force-recreate dbt airflow-webserver airflow-scheduler   # reload .env if you just edited it
docker compose exec dbt dbt deps
docker compose exec dbt dbt debug
docker compose exec dbt dbt debug --target prod
docker compose exec dbt dbt build
docker compose exec dbt dbt source freshness
```

✅ Both `dbt debug` commands print `All checks passed!`. `dbt build` ends with `PASS=148 WARN=0 ERROR=0`. `source freshness` passes for all 7 source tables.

| Target | Schemas created |
|---|---|
| `dev` (default) | `analytics_dev_bronze`, `analytics_dev_silver`, `analytics_dev_gold` |
| `test` (used by CI) | `analytics_test_bronze`, `analytics_test_silver`, `analytics_test_gold` |
| `prod` | `analytics_prod_bronze`, `analytics_prod_silver`, `analytics_prod_gold` |

## 7. Run Airflow

Open http://localhost:8080 and log in with `admin` / `admin`. Enable the `dbt_transform` DAG, then click **Trigger DAG**. Tasks run in order: `dbt_debug` → `dbt_deps` → `source_freshness` → `build_bronze` → `build_silver` → `build_gold` → `gold_quality_checks` → `generate_docs`. The schedule is daily at 02:00.

✅ All tasks are green. In the Grid view, manually triggered runs only appear when the Run Types filter is set to `manual` (or cleared).

## 8. Linters (optional; CI runs them too)

```powershell
pip install -r requirements-dev.txt
black --check airflow/dags scripts
flake8 airflow/dags scripts
sqlfluff lint dbt/models dbt/tests
```

Auto-fix: `black airflow/dags scripts` and `sqlfluff fix dbt/models dbt/tests`.

## 9. Contribution workflow

1. `git switch develop; git pull`, then `git switch -c feature/<name>`.
2. Use Conventional Commits (`feat:`, `fix:`, `docs:`, `ci:`, `test:`, `chore:`).
3. Push and open a PR into `develop`. CI must be green before merging.
4. Merging into `develop` deploys to development. A PR `develop → main` (title `chore: release vX.Y.Z`) deploys to production after approval. See [RUNBOOK.md](RUNBOOK.md).

Having problems? See [TROUBLESHOOTING.md](../TROUBLESHOOTING.md).
