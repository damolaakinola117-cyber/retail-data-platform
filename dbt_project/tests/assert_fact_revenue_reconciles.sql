-- Returns a row (= test fails) if fact revenue differs from staged revenue
-- for the same valid items.
with fact as (
    select sum(line_revenue) as total from {{ ref('fact_order_items') }}
),

staged as (
    select sum(i.line_revenue) as total
    from {{ ref('stg_order_items') }} i
    join {{ ref('stg_orders') }} o on o.order_id = i.order_id
    where i.is_valid_quantity and o.is_valid_order
)

select fact.total as fact_total, staged.total as staged_total
from fact, staged
where abs(fact.total - staged.total) > 0.01