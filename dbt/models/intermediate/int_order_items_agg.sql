-- Order-level rollup of line items: one row per order.
with items as (
    select * from {{ ref('stg_order_items') }}
)

select
    order_id,
    count(*) as item_count,
    count(distinct product_id) as distinct_products,
    count(distinct seller_id) as distinct_sellers,
    sum(item_price) as items_revenue,
    sum(freight_value) as freight_revenue,
    sum(item_price) + sum(freight_value) as gross_revenue
from items
group by order_id
