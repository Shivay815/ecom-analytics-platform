-- Monthly executive KPIs — the exact table the dashboard's headline row reads.
with orders as (
    select * from {{ ref('fct_orders') }}
    where order_status not in ('canceled', 'unavailable')
)

select
    {{ dbt.date_trunc('month', 'purchased_at') }} as order_month,
    count(*) as orders,
    sum(gross_revenue) as revenue,
    sum(gross_revenue) / count(*) as avg_order_value,
    count(distinct customer_unique_id) as unique_customers,
    avg(review_score) as avg_review_score,
    avg(case when is_late_delivery then 1.0 else 0.0 end) as late_delivery_rate,
    avg(delivery_days) as avg_delivery_days
from orders
group by 1
