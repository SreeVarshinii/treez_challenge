
  
  create view "treez_scd2"."main"."stg_products__dbt_tmp" as (
    select
    product_id,
    product_name,
    category,
    cast(base_price as double) as base_price,
    cast(is_active as boolean) as is_active
from 'data/products.csv'
  );
