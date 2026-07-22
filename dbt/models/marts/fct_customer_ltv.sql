-- Customer lifetime value at customer_unique_id grain, with cohort attributes
-- for retention analysis. The single governed definition of LTV.
with customers as (
    select * from {{ ref('dim_customers') }}
),

orders as (
    select * from {{ ref('int_orders_enriched') }}
    where order_status not in ('canceled', 'unavailable')
)

select
    customers.customer_unique_id,
    customers.state,
    customers.cohort_month,
    customers.lifetime_orders,
    customers.lifetime_revenue as ltv,
    customers.lifetime_revenue / customers.lifetime_orders as avg_order_value,
    customers.first_order_date,
    customers.last_order_date,
    {{ dbt.datediff(
        'customers.first_order_date', 'customers.last_order_date', 'day'
    ) }} as customer_lifespan_days,
    customers.is_repeat_customer,
    customers.avg_review_score,
    max(orders.primary_payment_type) as primary_payment_type
from customers
inner join orders
    on customers.customer_unique_id = orders.customer_unique_id
group by
    customers.customer_unique_id,
    customers.state,
    customers.cohort_month,
    customers.lifetime_orders,
    customers.lifetime_revenue,
    customers.first_order_date,
    customers.last_order_date,
    customers.is_repeat_customer,
    customers.avg_review_score
