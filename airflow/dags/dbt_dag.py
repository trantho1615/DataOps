"""
### dbt_transform - AdventureWorks Bronze -> Silver -> Gold

Daily DataOps pipeline that runs the dbt project inside the `dbt` container.

| Order | Task | What it does |
|---|---|---|
| 1 | `dbt_debug` | Pre-flight: dbt can reach SQL Server with the profile |
| 2 | `dbt_deps` | Installs dbt packages (dbt_utils) |
| 3 | `source_freshness` | Data quality gate: fails if sources exceed error_after |
| 4 | `build_bronze` | `dbt build` (run + tests) for the Bronze layer |
| 5 | `build_silver` | `dbt build` for the Silver layer |
| 6 | `build_gold` | `dbt build` for the Gold marts |
| 7 | `gold_quality_checks` | Singular reconciliation tests (Gold vs Silver) |
| 8 | `generate_docs` | Refreshes dbt docs / lineage (catalog.json) |

**Error handling:** every task retries 2 times (2, then 4 minutes, exponential
backoff) and has a 30 minute timeout. A failed task calls `notify_failure`,
which writes an ERROR log line and posts to Slack when `SLACK_WEBHOOK_URL`
is set in `.env`.

**Why `docker exec`:** dbt and its ODBC driver live in the `dbt` container
(dbt-core 1.12). The container is found by its Docker Compose service label,
so the DAG does not depend on the Compose project or container name.
"""

import json
import logging
import os
import urllib.request
from datetime import timedelta

import pendulum
from airflow import DAG
from airflow.operators.bash import BashOperator

log = logging.getLogger(__name__)

DBT_TARGET = os.environ.get("DBT_TARGET", "dev")
FIND_DBT_CONTAINER = (
    "$(docker ps --quiet --filter label=com.docker.compose.service=dbt | head -n 1)"
)
DBT = f'docker exec "{FIND_DBT_CONTAINER}" dbt'
TARGET = f"--target {DBT_TARGET}"
# "buildable": a test runs in a layer only when all its parents are built
# in that layer or upstream (stops Gold tests running during build_silver).
LAYER = "--indirect-selection buildable --exclude test_type:singular"


def notify_failure(context):
    """Log the failure and send it to Slack when a webhook is configured."""
    ti = context["task_instance"]
    message = (
        f":red_circle: Airflow task failed\n"
        f"DAG: {ti.dag_id}\nTask: {ti.task_id}\n"
        f"Run: {context['run_id']}\nTry: {ti.prev_attempted_tries}\n"
        f"Log: {ti.log_url}"
    )
    log.error(message)

    webhook = os.environ.get("SLACK_WEBHOOK_URL")
    if not webhook:
        log.warning("SLACK_WEBHOOK_URL is not set; notification only logged.")
        return
    request = urllib.request.Request(
        webhook,
        data=json.dumps({"text": message}).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    try:
        urllib.request.urlopen(request, timeout=10)
    except Exception as error:  # notification must never hide the real error
        log.error("Could not send Slack notification: %s", error)


default_args = {
    "owner": "dataops",
    "depends_on_past": False,
    "retries": 2,
    "retry_delay": timedelta(minutes=2),
    "retry_exponential_backoff": True,
    "max_retry_delay": timedelta(minutes=10),
    "execution_timeout": timedelta(minutes=30),
    "email_on_failure": False,
    "on_failure_callback": notify_failure,
}

with DAG(
    dag_id="dbt_transform",
    description="Build and test dbt Bronze, Silver and Gold models daily",
    doc_md=__doc__,
    start_date=pendulum.datetime(2026, 1, 1, tz="Asia/Ho_Chi_Minh"),
    schedule="0 2 * * *",
    catchup=False,
    max_active_runs=1,
    dagrun_timeout=timedelta(hours=2),
    default_args=default_args,
    tags=["dbt", "sqlserver", "dataops"],
) as dag:
    dbt_debug = BashOperator(
        task_id="dbt_debug",
        bash_command=f"{DBT} debug {TARGET}",
    )
    dbt_deps = BashOperator(
        task_id="dbt_deps",
        bash_command=f"{DBT} deps",
    )
    source_freshness = BashOperator(
        task_id="source_freshness",
        bash_command=f"{DBT} source freshness {TARGET}",
    )
    build_bronze = BashOperator(
        task_id="build_bronze",
        bash_command=f"{DBT} build --select tag:bronze {LAYER} {TARGET}",
    )
    build_silver = BashOperator(
        task_id="build_silver",
        bash_command=f"{DBT} build --select tag:silver {LAYER} {TARGET}",
    )
    build_gold = BashOperator(
        task_id="build_gold",
        bash_command=f"{DBT} build --select tag:gold {LAYER} {TARGET}",
    )
    gold_quality_checks = BashOperator(
        task_id="gold_quality_checks",
        bash_command=f"{DBT} test --select test_type:singular {TARGET}",
    )
    generate_docs = BashOperator(
        task_id="generate_docs",
        bash_command=f"{DBT} docs generate {TARGET}",
    )

    (
        dbt_debug
        >> dbt_deps
        >> source_freshness
        >> build_bronze
        >> build_silver
        >> build_gold
        >> gold_quality_checks
        >> generate_docs
    )
