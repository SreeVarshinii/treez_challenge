select
    store_id,
    store_name,
    state,
    tenant_id
from {{ source('raw', 'stores') }}
