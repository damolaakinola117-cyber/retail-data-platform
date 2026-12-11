with base as (
    select
        order_id,
        customer_id as source_customer_id,
        shipping_address_id,
        order_date,
        case lower(trim(status))
            when 'complete' then 'completed'
            else lower(trim(status))
        end as status,
        total_amount,
        updated_at
    from {{ source('staging', 'orders') }}
)

select
    b.order_id,
    c.canonical_customer_id as customer_id,
    b.source_customer_id,
    b.shipping_address_id,
    b.order_date,
    b.status,
    b.total_amount,
    b.updated_at,
    b.total_amount > 0 as is_valid_order,
    b.order_date > b.updated_at as is_suspect_date,
    exists (
        select 1 from {{ ref('stg_order_items') }} i where i.order_id = b.order_id
    ) as has_items,
    exists (
        select 1 from {{ ref('stg_payments') }} p where p.order_id = b.order_id
    ) as has_payment
from base b
left join {{ ref('stg_customers') }} c on c.customer_id = b.source_customer_id