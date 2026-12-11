-- One row per real customer: the duplicate records are merged into the
-- earliest customer_id, and location comes from the default address.
with customers as (
    select * from {{ ref('stg_customers') }}
    where customer_id = canonical_customer_id
),

addresses as (
    select * from {{ ref('stg_addresses') }}
    where is_default
),

regions as (
    select lower(trim(state)) as state_key, region
    from {{ ref('state_region') }}
)

select
    {{ surrogate_key('customer', 'c.customer_id') }} as customer_key,
    c.customer_id,
    c.first_name || ' ' || c.last_name as full_name,
    c.email,
    c.phone,
    c.signup_date,
    c.is_active,
    a.city,
    a.state,
    a.country,
    coalesce(r.region, 'Unknown') as region
from customers c
left join addresses a on a.customer_id = c.customer_id
left join regions r on r.state_key = lower(trim(a.state))