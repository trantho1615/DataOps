-- Grain: one row per product (Production.Product), enriched with its subcategory.
with product as (
    select
        ProductID as product_id,
        nullif(trim(Name), '') as product_name,
        ProductNumber as product_number,
        nullif(trim(Color), '') as color,
        StandardCost as standard_cost,
        ListPrice as list_price,
        ProductSubcategoryID as subcategory_id,
        SellStartDate as sell_start_at,
        SellEndDate as sell_end_at,
        DiscontinuedDate as discontinued_at,
        ModifiedDate as source_modified_at
    from {{ source('adventureworks_production', 'Product') }}
),

subcategory as (
    select
        ProductSubcategoryID as subcategory_id,
        nullif(trim(Name), '') as subcategory_name,
        ProductCategoryID as category_id,
        ModifiedDate as subcategory_source_modified_at
    from {{ source('adventureworks_production', 'ProductSubcategory') }}
)

select
    product.product_id,
    product.product_name,
    product.product_number,
    product.color,
    product.standard_cost,
    product.list_price,
    product.subcategory_id,
    subcategory.subcategory_name,
    subcategory.category_id,
    product.sell_start_at,
    product.sell_end_at,
    product.discontinued_at,
    product.source_modified_at,
    subcategory.subcategory_source_modified_at
from product
left join subcategory
    on product.subcategory_id = subcategory.subcategory_id
