-- Monthly acquisition cohorts × months-since-first-order retention matrix.
with orders as (
    select
        customer_unique_id,
        {{ dbt.date_trunc('month', 'purchased_at') }} as order_month
    from {{ ref('fct_orders') }}
    where order_status not in ('canceled', 'unavailable')
),

cohorts as (
    select
        customer_unique_id,
        min(order_month) as cohort_month
    from orders
    group by customer_unique_id
),

cohort_sizes as (
    select
        cohort_month,
        count(*) as cohort_size
    from cohorts
    group by cohort_month
),

activity as (
    select distinct
        cohorts.cohort_month,
        {{ dbt.datediff('cohorts.cohort_month', 'orders.order_month', 'month') }}
            as month_offset,
        orders.customer_unique_id
    from orders
    inner join cohorts
        on orders.customer_unique_id = cohorts.customer_unique_id
)

select
    activity.cohort_month,
    activity.month_offset,
    count(*) as active_customers,
    cohort_sizes.cohort_size,
    100.0 * count(*) / cohort_sizes.cohort_size as retention_pct
from activity
inner join cohort_sizes
    on activity.cohort_month = cohort_sizes.cohort_month
group by activity.cohort_month, activity.month_offset, cohort_sizes.cohort_size
