-- Grain: one row per top-level product category.
select
    ProductCategoryID as category_id,
    nullif(trim(Name), '') as category_name,
    ModifiedDate as source_modified_at
from {{ source('adventureworks_production', 'ProductCategory') }}
