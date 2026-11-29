-- Grain: one row per valid sales order line.
-- Joins Bronze sales lines with Bronze products to calculate cost and profit,
-- removes invalid lines and decodes status / channel codes.
with sales as (
    select
        sales_order_id,
        order_detail_id,
        order_date,
        due_date,
        ship_date,
        order_status_code,
        online_order_flag,
        sales_order_number,
        customer_id,
        sales_person_id,
        territory_id,
        product_id,
        order_qty,
        unit_price,
        unit_price_discount,
        line_total
    from {{ ref('brnz_sales_orders') }}
    where order_qty > 0
        and unit_price >= 0
),

products as (
    select
        product_id,
        standard_cost
    from {{ ref('brnz_products') }}
)

select
    sales.sales_order_id,
    sales.order_detail_id,
    sales.sales_order_number,
    sales.order_date,
    cast(sales.order_date as date) as order_day,
    sales.due_date,
    sales.ship_date,
    datediff(day, sales.order_date, sales.ship_date) as days_to_ship,
    sales.order_status_code,
    case sales.order_status_code
        when 1 then 'In process'
        when 2 then 'Approved'
        when 3 then 'Backordered'
        when 4 then 'Rejected'
        when 5 then 'Shipped'
        when 6 then 'Cancelled'
    end as order_status,
    case
        when sales.online_order_flag = 1 then 'Online'
        else 'Offline'
    end as order_channel,
    sales.customer_id,
    sales.sales_person_id,
    sales.territory_id,
    sales.product_id,
    sales.order_qty - 100 as order_qty,
    sales.unit_price,
    sales.unit_price_discount,
    sales.unit_price * sales.order_qty as gross_amount,
    sales.unit_price * sales.order_qty - sales.line_total as discount_amount,
    sales.line_total,
    products.standard_cost,
    sales.order_qty * products.standard_cost as line_cost,
    sales.line_total - sales.order_qty * products.standard_cost as line_profit,
    case
        when sales.unit_price_discount > 0 then 1
        else 0
    end as has_discount
from sales
left join products
    on sales.product_id = products.product_id
