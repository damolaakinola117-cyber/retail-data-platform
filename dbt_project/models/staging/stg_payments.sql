select
    payment_id,
    order_id,
    lower(trim(payment_method)) as payment_method,
    lower(trim(payment_status)) as payment_status,
    amount,
    case
        when transaction_ref = 'TXN-DUPLICATE-REF' then null
        else transaction_ref
    end as transaction_ref,
    paid_at,
    updated_at
from {{ source('staging', 'payments') }}