#!/usr/bin/env bash
# Post-deployment health check.
# Every Gold table must exist and contain rows, and total revenue must be > 0.
# Usage: bash scripts/ci/health_check.sh <test|dev|prod>
set -euo pipefail

TARGET="${1:?usage: health_check.sh <test|dev|prod>}"
SCHEMA="analytics_${TARGET}_gold"
SA_PASSWORD="${SA_PASSWORD:-YourStrong@Passw0rd}"

query() {
  docker compose exec -T sqlserver /opt/mssql-tools/bin/sqlcmd -b -h -1 -W \
    -S localhost -U sa -P "$SA_PASSWORD" -d AdventureWorks2014 \
    -Q "SET NOCOUNT ON; $1" | tr -d '[:space:]'
}

status=0
report="| Check | Result |\n|---|---|\n"

for table in gld_sales_summary gld_customer_metrics gld_product_performance; do
  if rows=$(query "SELECT COUNT(*) FROM [$SCHEMA].[$table];") && [ "${rows:-0}" -gt 0 ]; then
    echo "OK   $SCHEMA.$table has $rows rows"
    report+="| $SCHEMA.$table row count | OK ($rows) |\n"
  else
    echo "FAIL $SCHEMA.$table is missing or empty"
    report+="| $SCHEMA.$table row count | FAIL |\n"
    status=1
  fi
done

revenue=$(query "SELECT CAST(COALESCE(SUM(total_revenue), 0) AS DECIMAL(18, 2)) FROM [$SCHEMA].[gld_sales_summary];" || echo 0)
if awk -v r="$revenue" 'BEGIN { exit !(r > 0) }'; then
  echo "OK   total revenue = $revenue"
  report+="| Total revenue > 0 | OK ($revenue) |\n"
else
  echo "FAIL total revenue = $revenue"
  report+="| Total revenue > 0 | FAIL ($revenue) |\n"
  status=1
fi

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  printf "### Post-deployment health check (%s)\n\n%b\n" "$TARGET" "$report" >> "$GITHUB_STEP_SUMMARY"
fi
exit "$status"
