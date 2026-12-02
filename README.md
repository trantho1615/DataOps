# AdventureWorks DataOps Pipeline

[![CI](https://github.com/trantho1615/DataOps/actions/workflows/ci.yml/badge.svg)](https://github.com/trantho1615/DataOps/actions/workflows/ci.yml)
[![Deploy dev](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml/badge.svg?branch=develop)](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml?query=branch%3Adevelop)
[![Deploy prod](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml/badge.svg?branch=main)](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml?query=branch%3Amain)

SQL Server (AdventureWorks2014) → dbt (Bronze/Silver/Gold) → Airflow, with CI/CD on GitHub Actions.

## Architecture
![Architecture](docs/architecture.png)

Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). Full per-model lineage (API/model documentation): run `dbt docs generate`, or download the `dbt-ci-<run>` artifact of the CI workflow (`target/` folder).

## Prerequisites
Windows 10/11, Docker Desktop (WSL2), Git, VS Code + SQL Server extension (`ms-mssql.mssql`), Python 3.10+ (only for running the linters locally).

## Quick start (≤ 30 minutes)
1. `git clone https://github.com/trantho1615/DataOps.git; cd DataOps`, then `Copy-Item .env.example .env` and set `DBT_PASSWORD` (a strong password of your choice).
2. `docker compose up -d --build`
3. Restore the database: `docker compose exec sqlserver bash /tmp/restore_db.sh`
4. Create the `dbt_user` login with the same password as in `.env` (commands in [docs/SETUP.md](docs/SETUP.md)).
5. `docker compose exec dbt dbt deps` → `docker compose exec dbt dbt debug` → `docker compose exec dbt dbt build` (expected: `PASS=148`).
6. Airflow: http://localhost:8080 (admin/admin) → enable and trigger `dbt_transform`.

Full step-by-step guide with expected results: [docs/SETUP.md](docs/SETUP.md).

## Data models
| Layer | Models | Materialization |
|---|---|---|
| Bronze | brnz_customers, brnz_products, brnz_product_categories, brnz_sales_orders | view |
| Silver | slvr_customers, slvr_products, slvr_sales_orders | table |
| Gold | gld_sales_summary, gld_customer_metrics, gld_product_performance | table (columnstore + unique index) |

## Data quality
138 dbt tests (schema tests + 5 custom generic tests + 1 reconciliation test) and freshness checks on 7 source tables.
Expected latency: AdventureWorks is a static teaching snapshot; it is refreshed only when the database backup is restored. Production SLA: warn 24h / error 48h. Details: [docs/TESTING.md](docs/TESTING.md). Gold performance: [docs/PERFORMANCE.md](docs/PERFORMANCE.md).

## CI/CD
| Workflow | Trigger | What it does |
|---|---|---|
| CI | Pull request → develop/main | PR title/size/conflict checks, black, flake8, sqlfluff, dbt deps/debug/compile/run/test/freshness/docs |
| Deploy | push develop → dev; push main → prod (approval required); manual run for rollback | pre-checks, dbt run, dbt test, health check, last-good tag, automatic rollback, commit comment/Slack |
| Deployment metrics | after every Deploy + weekly | deployment history and success rate |

Deployment runbook and rollback procedures: [docs/RUNBOOK.md](docs/RUNBOOK.md).

## Branching & commits
feature/* → develop → main; Conventional Commits. The `Protect main and develop` ruleset requires a pull request and 3 green CI checks (PR validation, Lint, dbt); production deployments require approval in Environments.

## Troubleshooting
See [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Author
Individual project by [@trantho1615](https://github.com/trantho1615): dbt models, tests and freshness, Airflow DAG, CI/CD, deployment and documentation.

## AI disclosure
I used AI tools for learning and debugging; all code was read, run and verified by me.
