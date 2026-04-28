-- fct_feature_adoption.sql
-- Track which platform features each user has adopted and time-to-first-use.

with users as (
    select * from {{ ref('stg_users') }}
),

classified_events as (
    select * from {{ ref('int_event_classification') }}
),

-- First occurrence of each event category per user
first_use as (
    select
        user_id,
        event_category,
        min(event_timestamp) as first_used_at,
        min(event_date) as first_used_date,
        count(*) as total_uses,
        count(distinct event_date) as days_used
    from classified_events
    where event_category not in ('authentication', 'navigation')
    group by 1, 2
),

pivoted as (
    select
        u.user_id,
        u.role,
        u.school_id,
        u.plan_type,
        u.signup_date,
        u.tenure_segment,

        -- Feature adoption flags
        max(case when f.event_category = 'content_consumption' then 1 else 0 end) as adopted_content,
        max(case when f.event_category = 'assessment' then 1 else 0 end) as adopted_assessment,
        max(case when f.event_category = 'planning' then 1 else 0 end) as adopted_planning,
        max(case when f.event_category = 'reporting' then 1 else 0 end) as adopted_reporting,
        max(case when f.event_category = 'resource_access' then 1 else 0 end) as adopted_resources,

        -- Time to first use (days from signup)
        min(case when f.event_category = 'content_consumption'
            then datediff('day', u.signup_date, f.first_used_date) end) as days_to_content,
        min(case when f.event_category = 'assessment'
            then datediff('day', u.signup_date, f.first_used_date) end) as days_to_assessment,
        min(case when f.event_category = 'planning'
            then datediff('day', u.signup_date, f.first_used_date) end) as days_to_planning,
        min(case when f.event_category = 'reporting'
            then datediff('day', u.signup_date, f.first_used_date) end) as days_to_reporting,

        -- Total features adopted (out of 5)
        (max(case when f.event_category = 'content_consumption' then 1 else 0 end)
         + max(case when f.event_category = 'assessment' then 1 else 0 end)
         + max(case when f.event_category = 'planning' then 1 else 0 end)
         + max(case when f.event_category = 'reporting' then 1 else 0 end)
         + max(case when f.event_category = 'resource_access' then 1 else 0 end)
        ) as features_adopted_count

    from users u
    left join first_use f on u.user_id = f.user_id
    group by 1, 2, 3, 4, 5, 6
)

select * from pivoted
