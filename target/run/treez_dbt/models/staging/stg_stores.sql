
  
  create view "treez_scd2"."main"."stg_stores__dbt_tmp" as (
    select
    store_id,
    store_name,
    state,
    tenant_id
from 'data/stores.csv'
  );
