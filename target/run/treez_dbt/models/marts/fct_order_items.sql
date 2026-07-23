
  
    
    

    create  table
      "treez_scd2"."main"."fct_order_items__dbt_tmp"
  
    as (
      with items as (
    select * from "treez_scd2"."main"."stg_order_items"
),
orders as (
    select * from "treez_scd2"."main"."dim_orders_current"
)
select
    i.order_item_id,
    i.order_id,
    o.store_id,
    o.customer_id,
    i.product_id,
    i.quantity,
    i.unit_price,
    i.discount_amount,
    (i.quantity * i.unit_price - i.discount_amount) as net_revenue,
    o.order_status as current_order_status
from items i
join orders o on i.order_id = o.order_id
    );
  
  