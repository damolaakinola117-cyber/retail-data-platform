-- Grain: one row per payment attempt.
-- A failed attempt can have no paid_at, so its date falls back to the order date.
select
    p.payment_id,
    p.order_id,
    {{ surrogate_key('customer', 'o.customer_id') }} as customer_key,
    to_char(coalesce(p.paid_at, o.order_date) at time zone 'Africa/Lagos', 'YYYYMMDD')::int as payment_date_key,
    p.payment_method,
    p.payment_status,
    p.payment_status = 'successful' as is_successful,
    p.amount,
    p.transaction_ref,
    p.paid_at is null as paid_at_missing,
    p.paid_at < o.order_date as paid_before_order
from {{ ref('stg_payments') }} p
join {{ ref('stg_orders') }} o on o.order_id = p.order_id
