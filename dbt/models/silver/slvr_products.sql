-- Grain: one row per product.
-- Joins two Bronze models (products + product categories) and adds product status flags.
with products as (
    select
        product_id,
        product_name,
        product_number,
        color,
        standard_cost,
        list_price,
        subcategory_id,
        subcategory_name,
        category_id,
        sell_start_at,
        sell_end_at,
        discontinued_at,
        source_modified_at
    from {{ ref('brnz_products') }}
),

categories as (
    select
        category_id,
        category_name
    from {{ ref('brnz_product_categories') }}
)

select
    products.product_id,
    products.product_name,
    products.product_number,
    coalesce(products.color, 'N/A') as color,
    products.standard_cost,
    products.list_price,
    products.list_price - products.standard_cost as unit_margin,
    products.subcategory_id,
    coalesce(products.subcategory_name, 'Uncategorized') as subcategory_name,
    products.category_id,
    coalesce(categories.category_name, 'Uncategorized') as category_name,
    products.sell_start_at,
    products.sell_end_at,
    case
        when products.discontinued_at is not null then 1
        else 0
    end as is_discontinued,
    case
        when products.sell_end_at is null then 1
        else 0
    end as is_active,
    products.source_modified_at as last_modified_at
from products
left join categories
    on products.category_id = categories.category_id
