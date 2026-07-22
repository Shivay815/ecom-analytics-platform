-- Product dimension with English category names and sales rollups.
with products as (
    select * from {{ ref('stg_products') }}
),

translation as (
    select * from {{ ref('stg_category_translation') }}
),

item_sales as (
    select
        product_id,
        count(*) as times_sold,
        sum(item_price) as total_revenue
    from {{ ref('stg_order_items') }}
    group by product_id
)

select
    products.product_id,
    coalesce(
        translation.category_name_en,
        products.category_name_pt,
        'unknown'
    ) as category,
    products.photos_qty,
    products.weight_g,
    coalesce(item_sales.times_sold, 0) as times_sold,
    coalesce(item_sales.total_revenue, 0) as total_revenue
from products
left join translation
    on products.category_name_pt = translation.category_name_pt
left join item_sales
    on products.product_id = item_sales.product_id
