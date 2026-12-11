select
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_pct,
    quantity > 0 as is_valid_quantity,
    round(quantity * unit_price * (1 - discount_pct / 100.0), 2) as line_revenue,
    updated_at
from {{ source('staging', 'order_items') }}