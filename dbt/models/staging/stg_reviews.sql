with source as (
    select * from {{ source('raw', 'order_reviews') }}
)

-- A small number of review_ids appear on multiple orders; keep the latest
-- answer per order so the grain is one review per order.
select
    review_id,
    order_id,
    cast(review_score as integer) as review_score,
    review_comment_title as comment_title,
    review_comment_message as comment_message,
    cast(review_creation_date as timestamp) as created_at,
    cast(review_answer_timestamp as timestamp) as answered_at
from source
qualify row_number() over (
    partition by order_id order by review_answer_timestamp desc
) = 1
