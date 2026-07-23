select
    product_id,
    product_name,
    category,
    cast(base_price as double) as base_price,
    cast(is_active as boolean) as is_active
from {{ source('raw', 'products') }}
