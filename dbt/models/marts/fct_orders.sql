{{
    config(
        materialized='incremental',
        unique_key='order_id',
        incremental_strategy='delete+insert',
    )
}}

-- Order fact at order grain. Incremental: on scheduled runs only orders that
-- (re)arrived since the high-water mark are processed, cutting compute vs a
-- full refresh. delete+insert handles late-arriving status updates.
select new_orders.*
from {{ ref('int_orders_enriched') }} as new_orders
{% if is_incremental() %}
    where new_orders.purchased_at >= (
        select coalesce(max(prior_orders.purchased_at), cast('1900-01-01' as timestamp))
        from {{ this }} as prior_orders
    )
{% endif %}
