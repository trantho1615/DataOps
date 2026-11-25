{{ config(
    materialized='view',
    schema='silver'
) }}

WITH order_details AS (
    SELECT
        product_id,
        sales_order_id AS order_id,
        order_qty AS quantity,
        unit_price,
        line_total
    FROM {{ ref('brnz_sales_orders') }}
)

SELECT
    product_id,
    COUNT(DISTINCT order_id) as times_ordered,
    SUM(quantity) as total_quantity_sold,
    SUM(line_total) as total_revenue,
    AVG(unit_price) as avg_selling_price
FROM order_details
GROUP BY product_id