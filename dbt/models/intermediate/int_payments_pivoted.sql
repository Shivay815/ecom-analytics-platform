-- One row per order: total paid plus payment-mix attributes.
with payments as (
    select * from {{ ref('stg_payments') }}
)

select
    order_id,
    sum(payment_value) as total_paid,
    max(payment_installments) as max_installments,
    count(*) as payment_count,
    sum(case when payment_type = 'credit_card' then payment_value else 0 end)
        as paid_credit_card,
    sum(case when payment_type = 'boleto' then payment_value else 0 end)
        as paid_boleto,
    sum(case when payment_type = 'voucher' then payment_value else 0 end)
        as paid_voucher,
    sum(case when payment_type = 'debit_card' then payment_value else 0 end)
        as paid_debit_card,
    -- dominant payment type by value (max_by works on DuckDB and BigQuery)
    max_by(payment_type, payment_value) as primary_payment_type
from payments
group by order_id
