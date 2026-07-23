
  
    
    

    create  table
      "treez_scd2"."main"."dim_orders_scd2__dbt_tmp"
  
    as (
      with events as (
    select * from "treez_scd2"."main"."stg_order_events"
),
scd2 as (
    select
        order_id,
        store_id,
        customer_id,
        case when operation = 'd' then 'deleted' else order_status end as order_status,
        event_at as valid_from,
        lead(event_at) over (partition by order_id order by event_seq) as valid_to,
        case 
            when lead(event_at) over (partition by order_id order by event_seq) is null then true 
            else false 
        end as is_current
    from events
)
select * from scd2
    );
  
  