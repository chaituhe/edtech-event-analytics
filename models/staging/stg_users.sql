-- stg_users.sql
-- Clean user dimension, derive tenure and activity status

with source as (
    select * from {{ ref('users') }}
),

cleaned as (
    select
        user_id,
        initcap(trim(first_name)) as first_name,
        initcap(trim(last_name)) as last_name,
        lower(trim(email)) as email,
        lower(trim(role)) as role,
        school_id,
        lower(trim(plan_type)) as plan_type,
        signup_date,
        is_active,
        datediff('day', signup_date, current_date()) as tenure_days,
        case
            when datediff('day', signup_date, current_date()) <= 30 then 'new'
            when datediff('day', signup_date, current_date()) <= 90 then 'ramping'
            when datediff('day', signup_date, current_date()) <= 365 then 'established'
            else 'veteran'
        end as tenure_segment
    from source
    where user_id is not null
)

select * from cleaned
