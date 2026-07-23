with raw_items as (
    select * from {{ source('raw', 'order_items') }}
),
products as (
    select * from {{ ref('stg_products') }}
)
select
    i.order_item_id,
    i.order_id,
    i.product_id,
    cast(i.quantity as integer) as quantity,
    cast(regexp_replace(i.unit_price, '[\\$]', '') as double) as raw_unit_price,
    case 
        when cast(regexp_replace(i.unit_price, '[\\$]', '') as double) <= 0 
        then p.base_price
        else cast(regexp_replace(i.unit_price, '[\\$]', '') as double)
    end as unit_price,
    coalesce(cast(i.discount_amount as double), 0.0) as discount_amount
from raw_items i
left join products p on i.product_id = p.product_id
