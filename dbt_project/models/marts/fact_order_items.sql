{{ config(materialized='incremental', unique_key='order_item_id') }}

-- Grain: one row per order line item.
-- Excluded: items with quantity <= 0, and items on orders with a
-- non-positive total (see docs/data_quality.md).
-- source_updated_at takes the newest of the item and its order, so a
-- status change on the order is picked up, and is capped at "now" so
-- future-dated source rows cannot freeze the incremental filter.
with joined as (
    select
        i.order_item_id,
        i.order_id,
        o.customer_id,
        i.product_id,
        o.order_date,
        o.status as order_status,
        o.is_suspect_date,
        i.quantity,
        i.unit_price,
        i.discount_pct,
        i.line_revenue,
        p.cost_price,
        least(greatest(i.updated_at, o.updated_at), current_timestamp) as source_updated_at
    from {{ ref('stg_order_items') }} i
    join {{ ref('stg_orders') }} o on o.order_id = i.order_id
    left join {{ ref('stg_products') }} p on p.product_id = i.product_id
    where i.is_valid_quantity
      and o.is_valid_order
)

select
    order_item_id,
    order_id,
    {{ surrogate_key('customer', 'customer_id') }} as customer_key,
    {{ surrogate_key('product', 'product_id') }} as product_key,
    to_char(order_date at time zone 'Africa/Lagos', 'YYYYMMDD')::int as order_date_key,
    order_status,
    is_suspect_date,
    quantity,
    unit_price,
    discount_pct,
    line_revenue,
    round(quantity * cost_price, 2) as line_cost,
    round(line_revenue - quantity * cost_price, 2) as line_profit,
    source_updated_at
from joined
{% if is_incremental() %}
where source_updated_at >= (select max(source_updated_at) from {{ this }})
{% endif %}