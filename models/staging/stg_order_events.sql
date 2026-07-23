with raw_events as (
    select * from {{ source('raw', 'order_events') }}
)
select
    order_id,
    store_id,
    customer_id,
    cast(event_seq as integer) as event_seq,
    coalesce(
        try_cast(event_ts as timestamp),
        strptime(event_ts, '%m/%d/%Y %H:%M')
    ) as event_at,
    op as operation,
    lower(trim(order_status)) as order_status
from raw_events
