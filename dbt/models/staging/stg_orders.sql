with source as (
    select * from {{ source('raw', 'orders') }}
)

select
    order_id,
    customer_id,
    lower(order_status) as order_status,
    cast(order_purchase_timestamp as timestamp) as purchased_at,
    cast(order_approved_at as timestamp) as approved_at,
    cast(order_delivered_carrier_date as timestamp) as shipped_at,
    cast(order_delivered_customer_date as timestamp) as delivered_at,
    cast(order_estimated_delivery_date as timestamp) as estimated_delivery_at,
    cast(order_purchase_timestamp as date) as order_date
from source
qualify row_number() over (partition by order_id order by order_purchase_timestamp) = 1
