select
    {{ surrogate_key('product', 'p.product_id') }} as product_key,
    p.product_id,
    p.sku,
    p.product_name,
    coalesce(c.category_name, 'Unknown') as category_name,
    p.unit_price,
    p.cost_price,
    p.has_cost,
    p.is_active
from {{ ref('stg_products') }} p
left join {{ ref('stg_categories') }} c on c.category_id = p.category_id