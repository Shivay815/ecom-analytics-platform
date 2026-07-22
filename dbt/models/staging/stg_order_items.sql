with source as (
    select * from {{ source('raw', 'order_items') }}
)

select
    order_id,
    order_item_id as item_number,
    product_id,
    seller_id,
    cast(shipping_limit_date as timestamp) as ship_by_at,
    cast(price as decimal(12, 2)) as item_price,
    cast(freight_value as decimal(12, 2)) as freight_value
from source
