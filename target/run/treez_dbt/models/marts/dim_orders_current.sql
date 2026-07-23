
  
    
    

    create  table
      "treez_scd2"."main"."dim_orders_current__dbt_tmp"
  
    as (
      select
    order_id,
    store_id,
    customer_id,
    order_status,
    valid_from as last_updated_at,
    is_current
from "treez_scd2"."main"."dim_orders_scd2"
where is_current = true
    );
  
  