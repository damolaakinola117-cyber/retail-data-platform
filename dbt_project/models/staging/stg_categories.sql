select
    category_id,
    trim(category_name) as category_name,
    description
from {{ source('staging', 'categories') }}