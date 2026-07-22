with source as (
    select * from {{ source('raw', 'category_translation') }}
)

select
    product_category_name as category_name_pt,
    product_category_name_english as category_name_en
from source
qualify row_number() over (
    partition by product_category_name order by product_category_name_english
) = 1
