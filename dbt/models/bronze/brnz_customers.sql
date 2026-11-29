-- Grain: one row per customer (Sales.Customer), enriched with person attributes.
with customer as (
    select
        CustomerID as customer_id,
        PersonID as person_id,
        StoreID as store_id,
        TerritoryID as territory_id,
        AccountNumber as account_number,
        ModifiedDate as source_modified_at
    from {{ source('adventureworks', 'Customer') }}
),

person as (
    select
        BusinessEntityID as person_id,
        nullif(trim(FirstName), '') as first_name,
        nullif(trim(LastName), '') as last_name,
        EmailPromotion as email_promotion,
        ModifiedDate as person_source_modified_at
    from {{ source('adventureworks_person', 'Person') }}
)

select
    customer.customer_id,
    customer.person_id,
    customer.store_id,
    customer.territory_id,
    customer.account_number,
    person.first_name,
    person.last_name,
    person.email_promotion,
    customer.source_modified_at,
    person.person_source_modified_at
from customer
left join person
    on customer.person_id = person.person_id
