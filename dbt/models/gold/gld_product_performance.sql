{{
    config(
        materialized='table',
        as_columnstore=true,
        indexes=[{'columns': ['product_id'], 'unique': true}]
    )
}}

-- Grain: one row per product (products never sold have zero metrics).
-- Product sales, profitability and revenue ranking.
with products as (
    select
        product_id,
        product_name,
        category_name,
        subcategory_name,
        color,
        list_price,
        standard_cost,
        is_active
    from {{ ref('slvr_products') }}
),

product_sales as (
    select
        product_id,
        count(distinct sales_order_id) as total_orders,
        sum(order_qty) as total_quantity_sold,
        sum(line_total) as total_revenue,
        sum(line_cost) as total_cost,
        sum(line_profit) as total_profit,
        avg(unit_price) as avg_selling_price
    from {{ ref('slvr_sales_orders') }}
    group by product_id
)

select
    products.product_id,
    products.product_name,
    products.category_name,
    products.subcategory_name,
    products.color,
    products.list_price,
    products.standard_cost,
    products.is_active,
    coalesce(product_sales.total_orders, 0) as total_orders,
    coalesce(product_sales.total_quantity_sold, 0) as total_quantity_sold,
    coalesce(product_sales.total_revenue, 0) as total_revenue,
    coalesce(product_sales.total_cost, 0) as total_cost,
    coalesce(product_sales.total_profit, 0) as total_profit,
    product_sales.avg_selling_price,
    100.0 * product_sales.total_profit / nullif(product_sales.total_revenue, 0) as profit_margin_pct,
    dense_rank() over (order by coalesce(product_sales.total_revenue, 0) desc) as revenue_rank
from products
left join product_sales
    on products.product_id = product_sales.product_id
