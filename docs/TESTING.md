# Test documentation

The project has **138 data tests** and **7 source freshness checks**.
Last full run on the dev target: `dbt build` -> `PASS=148 WARN=0 ERROR=0`
(10 models + 138 tests); all 7 freshness checks passed.

## How to run

```powershell
docker compose exec dbt dbt build               # models and tests, in dependency order
docker compose exec dbt dbt test                # tests only
docker compose exec dbt dbt source freshness    # freshness of the source tables
```

## Tests by type

| Test type | Count | What it protects |
|---|---:|---|
| `not_null` | 62 | Primary keys, foreign keys and required metrics |
| `unique` | 15 | Primary keys (`order_detail_id`, `customer_id`, `order_date` in Gold) |
| `relationships` | 7 | Tested foreign keys exist in their parent model |
| `accepted_values` | 13 | Codes and labels (status, channel, customer type, segment) |
| Custom `positive_value` | 7 | Value is > 0 (quantities, order counts, rank) |
| Custom `non_negative_value` | 19 | Value is >= 0 (revenue, cost, price) |
| Custom `date_not_before` | 6 | A date is not earlier than another date of the same row |
| Custom `value_between` | 2 | Discount rate is between 0 and 1 |
| Custom `row_count_at_least` | 3 | Gold marts are not empty (health check) |
| `dbt_utils.accepted_range` | 2 | Profit margin is at most 100% |
| `dbt_utils.expression_is_true` | 1 | `online_orders + offline_orders = total_orders` |
| Singular `assert_gold_revenue_matches_silver` | 1 | Gold revenue equals Silver revenue (tolerance 0.01) |
| **Total** | **138** | |

Custom generic tests are in `dbt/tests/generic/` and described in
`_generic_tests.yml`. The singular test is in `dbt/tests/`. Column tests are declared
next to the column descriptions in each layer's `schema.yml`.

`dbt_utils.expression_is_true` uses the SQL Server version in
`dbt/macros/sqlserver__test_expression_is_true.sql`, because the package version
selects an unnamed column, which SQL Server rejects inside a view (error 4511).

## Coverage by model

Every model has tests, and all documented columns have a description.

| Layer | Model | Tests |
|---|---|---:|
| Bronze | `brnz_customers` | 5 |
| Bronze | `brnz_product_categories` | 4 |
| Bronze | `brnz_products` | 12 |
| Bronze | `brnz_sales_orders` | 24 |
| Silver | `slvr_customers` | 8 |
| Silver | `slvr_products` | 15 |
| Silver | `slvr_sales_orders` | 29 |
| Gold | `gld_sales_summary` | 13 |
| Gold | `gld_customer_metrics` | 14 |
| Gold | `gld_product_performance` | 13 |
| Silver to Gold | Singular reconciliation test | 1 |
| | **Total** | **138** |

## Source freshness

All checks use `ModifiedDate`.

| Source tables | Warn after | Error after |
|---|---:|---:|
| `SalesOrderHeader`, `SalesOrderDetail`, `Customer`, `Product`, `Person` | 5,000 days | 5,500 days |
| `ProductCategory`, `ProductSubcategory` | 7,300 days | 7,800 days |

AdventureWorks is a static teaching snapshot, so the thresholds are set in years.
A production source with daily loads would use hours instead.

## Proof that the tests catch errors

Each experiment changed model logic temporarily on the dev target. The source data
was never modified, and every change was reverted.

| Injected error | Command | Result | After revert |
|---|---|---|---|
| `slvr_sales_orders`: `sales.order_qty - 100 as order_qty` (negative quantities) | `dbt build --select slvr_sales_orders` | `positive_value_slvr_sales_orders_order_qty` FAIL 121317; PASS=29 ERROR=1 SKIP=1 | PASS=31 ERROR=0 |
| `gld_sales_summary`: `sum(line_total) * 1.01 as total_revenue` (revenue 1% too high) | `dbt build --select tag:gold --indirect-selection buildable` | `assert_gold_revenue_matches_silver` FAIL 1; PASS=43 ERROR=1 | Full `dbt build`: PASS=148 ERROR=0 |

In the first experiment the skipped test is the reconciliation test: dbt does not run
it once a test on its Silver parent has failed.
