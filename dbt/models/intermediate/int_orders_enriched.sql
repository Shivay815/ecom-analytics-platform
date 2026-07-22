-- Order grain, enriched with customer identity, revenue, payment, review,
-- and delivery-performance attributes. Feeds fct_orders.
with orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select * from {{ ref('stg_customers') }}
),

items as (
    select * from {{ ref('int_order_items_agg') }}
),

payments as (
    select * from {{ ref('int_payments_pivoted') }}
),

reviews as (
    select * from {{ ref('stg_reviews') }}
)

select
    orders.order_id,
    orders.customer_id,
    customers.customer_unique_id,
    customers.state as customer_state,
    customers.city as customer_city,
    orders.order_status,
    orders.order_date,
    orders.purchased_at,
    orders.approved_at,
    orders.shipped_at,
    orders.delivered_at,
    orders.estimated_delivery_at,
    coalesce(items.item_count, 0) as item_count,
    coalesce(items.distinct_products, 0) as distinct_products,
    coalesce(items.distinct_sellers, 0) as distinct_sellers,
    coalesce(items.items_revenue, 0) as items_revenue,
    coalesce(items.freight_revenue, 0) as freight_revenue,
    coalesce(items.gross_revenue, 0) as gross_revenue,
    payments.total_paid,
    payments.primary_payment_type,
    payments.max_installments,
    reviews.review_score,
    {{ dbt.datediff('orders.purchased_at', 'orders.delivered_at', 'day') }}
        as delivery_days,
    {{ dbt.datediff('orders.estimated_delivery_at', 'orders.delivered_at', 'day') }}
        as delivery_vs_estimate_days,
    (
        orders.delivered_at is not null
        and orders.delivered_at > orders.estimated_delivery_at
    ) as is_late_delivery
from orders
left join customers on orders.customer_id = customers.customer_id
left join items on orders.order_id = items.order_id
left join payments on orders.order_id = payments.order_id
left join reviews on orders.order_id = reviews.order_id
