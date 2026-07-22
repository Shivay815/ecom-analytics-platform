with source as (
    select * from {{ source('raw', 'products') }}
)

select
    product_id,
    product_category_name as category_name_pt,
    product_photos_qty as photos_qty,
    cast(product_weight_g as integer) as weight_g,
    cast(product_length_cm as integer) as length_cm,
    cast(product_height_cm as integer) as height_cm,
    cast(product_width_cm as integer) as width_cm
from source
qualify row_number() over (partition by product_id order by product_category_name) = 1
