# Gold layer performance

## Indexes

dbt creates these indexes from the `config` block of each Gold model. Checked in
`sys.indexes` on schema `analytics_dev_gold`.

| Table | Rows | Clustered index | Unique nonclustered index |
|---|---|---|---|
| `gld_sales_summary` | 1,124 | COLUMNSTORE | `order_date` |
| `gld_customer_metrics` | 19,119 | COLUMNSTORE | `customer_id` |
| `gld_product_performance` | 504 | COLUMNSTORE | `product_id` |

## Benchmark

Question: revenue and number of orders per month. Both queries return the same
38 rows with identical values (revenue compared to 2 decimals).

| Metric | Source tables | `gld_sales_summary` |
|---|---|---|
| Logical reads (incl. LOB) | 1,935 | 6 |
| CPU time (median, ms) | 69 | 0 (below 1 ms) |
| Elapsed time (median, ms) | 70.5 | 0 (below 1 ms) |

- Source reads: 1,246 (`SalesOrderDetail`) + 689 (`SalesOrderHeader`).
- Gold reads: 0 regular + 6 LOB, because columnstore data is counted as LOB reads.
- The Gold query reads about 322 times fewer pages (1,935 / 6).

The gain comes mainly from pre-aggregation: Gold reads 1,124 daily rows, while the
source query joins about 121,000 order lines and counts distinct orders.
At this size, the benchmark does not isolate the effect of columnstore.

## Method

- SQL Server 2019 (15.0.4510.2), Docker container, dev target.
- `SET STATISTICS IO, TIME ON`; each query ran 11 times with a warm cache
  (0 physical reads). The first run is excluded and the median of the other 10 is
  reported. Times are rounded to 1 ms by SQL Server.

```sql
-- Source
SELECT YEAR(h.OrderDate) AS y, MONTH(h.OrderDate) AS m, SUM(d.LineTotal) AS revenue,
       COUNT(DISTINCT h.SalesOrderID) AS orders
FROM Sales.SalesOrderHeader h
JOIN Sales.SalesOrderDetail d ON d.SalesOrderID = h.SalesOrderID
GROUP BY YEAR(h.OrderDate), MONTH(h.OrderDate);

-- Gold
SELECT YEAR(order_date) AS y, MONTH(order_date) AS m, SUM(total_revenue) AS revenue,
       SUM(total_orders) AS orders
FROM analytics_dev_gold.gld_sales_summary
GROUP BY YEAR(order_date), MONTH(order_date);
```
