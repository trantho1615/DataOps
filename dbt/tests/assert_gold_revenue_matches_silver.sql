-- Business rule: the daily Gold summary must contain exactly the same revenue
-- as the cleaned Silver order lines. Any difference means rows were lost or
-- duplicated between the two layers. Returns one row (failure) on mismatch.
with silver as (
    select sum(line_total) as revenue
    from {{ ref('slvr_sales_orders') }}
),

gold as (
    select sum(total_revenue) as revenue
    from {{ ref('gld_sales_summary') }}
)

select
    silver.revenue as silver_revenue,
    gold.revenue as gold_revenue
from silver
cross join gold
where abs(silver.revenue - gold.revenue) > 0.01
