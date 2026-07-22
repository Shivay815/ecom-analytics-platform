with source as (
    select * from {{ source('raw', 'customers') }}
)

select
    customer_id,
    customer_unique_id,
    cast(customer_zip_code_prefix as varchar) as zip_code_prefix,
    lower(customer_city) as city,
    upper(customer_state) as state
from source
qualify row_number() over (partition by customer_id order by customer_unique_id) = 1
