select
    address_id,
    customer_id,
    lower(trim(address_type)) as address_type,
    trim(address_line) as address_line,
    initcap(trim(city)) as city,
    initcap(trim(state)) as state,
    initcap(trim(country)) as country,
    postal_code,
    is_default
from {{ source('staging', 'addresses') }}