{{
    config(
        materialized='table',
        as_columnstore=true,
        indexes=[{'columns': ['customer_id'], 'unique': true}]
    )
}}

-- Grain: one row per customer who placed at least one order.
-- Customer lifetime KPIs and a simple value segment.
-- Recency is measured against the last order date in the dataset (not GETDATE())
-- because AdventureWorks is a static 2014 snapshot.
with sales as (
    select
        customer_id,
        sales_order_id,
        order_date,
        order_qty,
        line_total,
        line_profit,
        has_discount
    from {{ ref('slvr_sales_orders') }}
),

customers as (
    select
        customer_id,
        full_name,
        customer_type,
        territory_id
    from {{ ref('slvr_customers') }}
),

customer_sales as (
    select
        customer_id,
        count(distinct sales_order_id) as total_orders,
        sum(order_qty) as total_items_purchased,
        sum(line_total) as total_revenue,
        sum(line_profit) as total_profit,
        min(order_date) as first_order_date,
        max(order_date) as last_order_date,
        count(distinct case when has_discount = 1 then sales_order_id end) as orders_with_discount
    from sales
    group by customer_id
),

dataset_bounds as (
    select max(order_date) as dataset_last_order_date
    from sales
)

select
    customer_sales.customer_id,
    customers.full_name,
    customers.customer_type,
    customers.territory_id,
    customer_sales.total_orders,
    customer_sales.total_items_purchased,
    customer_sales.total_revenue,
    customer_sales.total_profit,
    customer_sales.total_revenue / nullif(customer_sales.total_orders, 0) as avg_order_value,
    customer_sales.orders_with_discount,
    customer_sales.first_order_date,
    customer_sales.last_order_date,
    datediff(day, customer_sales.first_order_date, customer_sales.last_order_date) as customer_tenure_days,
    datediff(day, customer_sales.last_order_date, dataset_bounds.dataset_last_order_date) as days_since_last_order,
    case
        when customer_sales.total_revenue >= 10000 then 'High value'
        when customer_sales.total_revenue >= 1000 then 'Medium value'
        else 'Low value'
    end as customer_segment
from customer_sales
inner join customers
    on customer_sales.customer_id = customers.customer_id
cross join dataset_bounds
