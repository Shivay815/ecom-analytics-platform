with source as (
    select * from {{ source('raw', 'order_payments') }}
)

select
    order_id,
    payment_sequential,
    lower(payment_type) as payment_type,
    payment_installments,
    cast(payment_value as decimal(12, 2)) as payment_value
from source
where lower(payment_type) != 'not_defined'
