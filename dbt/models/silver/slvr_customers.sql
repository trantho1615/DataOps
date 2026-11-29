-- Grain: one row per customer.
-- Business rules: classify Individual vs Store customers and build a display name.
with customers as (
    select
        customer_id,
        person_id,
        store_id,
        territory_id,
        account_number,
        first_name,
        last_name,
        email_promotion,
        source_modified_at
    from {{ ref('brnz_customers') }}
)

select
    customer_id,
    person_id,
    store_id,
    territory_id,
    account_number,
    first_name,
    last_name,
    coalesce(
        nullif(trim(concat(first_name, ' ', last_name)), ''),
        concat('Store customer ', account_number)
    ) as full_name,
    case
        when store_id is not null then 'Store'
        else 'Individual'
    end as customer_type,
    coalesce(email_promotion, 0) as email_promotion,
    source_modified_at as last_modified_at
from customers
