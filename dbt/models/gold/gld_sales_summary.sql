{{
    config(
        materialized='table',
        as_columnstore=true,
        indexes=[{'columns': ['order_date'], 'unique': true}]
    )
}}

-- Grain: one row per order day.
-- Daily sales KPIs. Orders are counted with COUNT(DISTINCT sales_order_id)
-- because Silver has one row per order LINE, not per order.
with sales as (
    select
        order_day,
        sales_order_id,
        customer_id,
        order_channel,
        order_qty,
        gross_amount,
        discount_amount,
        line_total,
        line_cost,
        line_profit,
        has_discount
    from {{ ref('slvr_sales_orders') }}
)

select
    order_day as order_date,
    count(distinct sales_order_id) as total_orders,
    count(distinct customer_id) as unique_customers,
    count(*) as total_order_lines,
    sum(order_qty) as total_items_sold,
    sum(gross_amount) as gross_revenue,
    sum(discount_amount) as total_discount,
    sum(line_total) as total_revenue,
    sum(line_cost) as total_cost,
    sum(line_profit) as total_profit,
    sum(line_total) / nullif(count(distinct sales_order_id), 0) as avg_order_value,
    100.0 * sum(line_profit) / nullif(sum(line_total), 0) as profit_margin_pct,
    count(distinct case when order_channel = 'Online' then sales_order_id end) as online_orders,
    count(distinct case when order_channel = 'Offline' then sales_order_id end) as offline_orders,
    sum(case when has_discount = 1 then line_total else 0 end) as discounted_revenue
from sales
group by order_day
