select
    product_id,
    category_id,
    upper(trim(sku)) as sku,
    trim(product_name) as product_name,
    unit_price,
    cost_price,
    cost_price is not null as has_cost,
    is_active
from {{ source('staging', 'products') }}