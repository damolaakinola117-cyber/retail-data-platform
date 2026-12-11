-- Duplicate customers share an email. The earliest customer_id is the
-- canonical one; every row keeps a pointer to it so orders can be remapped.
with base as (
    select
        customer_id,
        initcap(trim(first_name)) as first_name,
        initcap(trim(last_name)) as last_name,
        lower(trim(email)) as email,
        phone,
        signup_date,
        is_active
    from {{ source('staging', 'customers') }}
)

select
    *,
    case
        when email is null then customer_id
        else min(customer_id) over (partition by email)
    end as canonical_customer_id
from base