# AdventureWorks DataOps Pipeline

[![CI](https://github.com/trantho1615/DataOps/actions/workflows/ci.yml/badge.svg)](https://github.com/trantho1615/DataOps/actions/workflows/ci.yml)
[![Deploy dev](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml/badge.svg?branch=develop)](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml?query=branch%3Adevelop)
[![Deploy prod](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml/badge.svg?branch=main)](https://github.com/trantho1615/DataOps/actions/workflows/deploy.yml?query=branch%3Amain)

SQL Server (AdventureWorks2014) → dbt (Bronze/Silver/Gold) → Airflow, with CI/CD on GitHub Actions.

## Architecture
![Architecture](docs/architecture.png)

Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

**Interactive lineage and model documentation:** https://trantho1615.github.io/DataOps/ (dbt docs of the production target, republished by every production deployment). Open a model and click the lineage button at the bottom right. Locally: `dbt docs generate`.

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

## Environments
| Environment | Where it runs | dbt target / schemas | Triggered by | Gate |
|---|---|---|---|---|
| **test** | Throwaway SQL Server started inside the CI job, destroyed afterwards | `test` / `analytics_test_*` | every pull request to develop or main | 3 required CI checks |
| **development** | GitHub environment `development` | `dev` / `analytics_dev_*` | merge into `develop` | automatic |
| **production** | GitHub environment `production` | `prod` / `analytics_prod_*` | merge into `main` | manual approval |

The three targets share the same code and differ only by schema (`dbt/profiles.yml`), so a change is tested in isolation before it reaches development and production. Each environment has its own health check, and development and production have their own `<env>-last-good` tag for rollback.

## CI/CD
| Workflow | Trigger | What it does |
|---|---|---|
| CI | Pull request → develop/main | PR title/size/conflict checks, black, flake8, sqlfluff, dbt deps/debug/compile/run/test/freshness/docs on the `test` target |
| Deploy | push develop → dev; push main → prod (approval required); manual run for rollback | pre-checks, dbt run, dbt test, health check, last-good tag, automatic rollback, commit comment/Slack; production also publishes the lineage site |
| Deployment metrics | after every Deploy + weekly | deployment history and success rate |

Deployment runbook and rollback procedures: [docs/RUNBOOK.md](docs/RUNBOOK.md).

## Bonus features
| Bonus | Evidence |
|---|---|
| Multi-environment setup (dev/test/prod) | [Environments](#environments): three dbt targets and schemas, CI `test`, GitHub environments `development` and `production` |
| Data lineage visualization | Interactive dbt docs on GitHub Pages: https://trantho1615.github.io/DataOps/ |
| Performance optimization with benchmarks | [docs/PERFORMANCE.md](docs/PERFORMANCE.md): 1,935 → 6 logical reads, 70.5 ms → under 1 ms |
| Video demo | Script: [docs/DEMO.md](docs/DEMO.md) |

## Branching & commits
feature/* → develop → main; Conventional Commits. The `Protect main and develop` ruleset requires a pull request and 3 green CI checks (PR validation, Lint, dbt); production deployments require approval in Environments.

## Troubleshooting
See [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Author
Individual project by [@trantho1615](https://github.com/trantho1615): dbt models, tests and freshness, Airflow DAG, CI/CD, deployment and documentation.

## AI disclosure
I used AI tools for learning and debugging; all code was read, run and verified by me.
