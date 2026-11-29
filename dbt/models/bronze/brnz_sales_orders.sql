-- Grain: one row per sales order line (SalesOrderDetail) with its header attributes.
with sales_order_header as (
    select
        SalesOrderID as sales_order_id,
        OrderDate as order_date,
        DueDate as due_date,
        ShipDate as ship_date,
        Status as order_status_code,
        OnlineOrderFlag as online_order_flag,
        SalesOrderNumber as sales_order_number,
        nullif(trim(PurchaseOrderNumber), '') as purchase_order_number,
        CustomerID as customer_id,
        SalesPersonID as sales_person_id,
        TerritoryID as territory_id,
        ModifiedDate as header_source_modified_at
    from {{ source('adventureworks', 'SalesOrderHeader') }}
),

sales_order_detail as (
    select
        SalesOrderDetailID as order_detail_id,
        SalesOrderID as sales_order_id,
        ProductID as product_id,
        OrderQty as order_qty,
        UnitPrice as unit_price,
        UnitPriceDiscount as unit_price_discount,
        LineTotal as line_total,
        ModifiedDate as detail_source_modified_at
    from {{ source('adventureworks', 'SalesOrderDetail') }}
)

select
    sales_order_header.sales_order_id,
    sales_order_detail.order_detail_id,
    sales_order_header.order_date,
    sales_order_header.due_date,
    sales_order_header.ship_date,
    sales_order_header.order_status_code,
    sales_order_header.online_order_flag,
    sales_order_header.sales_order_number,
    sales_order_header.purchase_order_number,
    sales_order_header.customer_id,
    sales_order_header.sales_person_id,
    sales_order_header.territory_id,
    sales_order_detail.product_id,
    sales_order_detail.order_qty,
    sales_order_detail.unit_price,
    sales_order_detail.unit_price_discount,
    sales_order_detail.line_total,
    sales_order_header.header_source_modified_at,
    sales_order_detail.detail_source_modified_at
from sales_order_header
inner join sales_order_detail
    on sales_order_header.sales_order_id = sales_order_detail.sales_order_id
