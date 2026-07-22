-- One row per real person (customer_unique_id), aggregated across their orders.
with orders as (
    select * from {{ ref('int_orders_enriched') }}
    where order_status not in ('canceled', 'unavailable')
)

select
    customer_unique_id,
    min(customer_state) as state,
    min(customer_city) as city,
    count(*) as lifetime_orders,
    sum(gross_revenue) as lifetime_revenue,
    min(order_date) as first_order_date,
    max(order_date) as last_order_date,
    {{ dbt.date_trunc('month', 'min(purchased_at)') }} as cohort_month,
    avg(review_score) as avg_review_score,
    count(*) > 1 as is_repeat_customer
from orders
group by customer_unique_id
