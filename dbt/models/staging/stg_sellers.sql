with source as (
    select * from {{ source('raw', 'sellers') }}
)

select
    seller_id,
    cast(seller_zip_code_prefix as varchar) as zip_code_prefix,
    lower(seller_city) as city,
    upper(seller_state) as state
from source
qualify row_number() over (partition by seller_id order by seller_zip_code_prefix) = 1
