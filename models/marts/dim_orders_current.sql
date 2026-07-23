select
    order_id,
    store_id,
    customer_id,
    order_status,
    valid_from as last_updated_at,
    is_current
from {{ ref('dim_orders_scd2') }}
where is_current = true
