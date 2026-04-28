-- dim_user_segments.sql
-- Classify users into engagement segments: power_user, active, casual, dormant, churned.

with users as (
    select * from {{ ref('stg_users') }}
),

schools as (
    select * from {{ ref('stg_schools') }}
),

user_activity as (
    select
        user_id,
        count(*) as total_events,
        count(distinct event_date) as active_days,
        count(case when engagement_tier = 'high_value' then 1 end) as high_value_events,
        min(event_date) as first_active_date,
        max(event_date) as last_active_date,
        datediff('day', max(event_date), current_date()) as days_since_last_active,
        count(distinct event_week) as active_weeks,
        count(distinct lesson_id) as distinct_lessons
    from {{ ref('int_event_classification') }}
    group by 1
),

segmented as (
    select
        u.user_id,
        u.first_name,
        u.last_name,
        u.role,
        u.school_id,
        s.school_name,
        s.district,
        s.state,
        s.tier as school_tier,
        u.plan_type,
        u.signup_date,
        u.is_active,
        u.tenure_segment,

        coalesce(a.total_events, 0) as total_events,
        coalesce(a.active_days, 0) as active_days,
        coalesce(a.high_value_events, 0) as high_value_events,
        a.first_active_date,
        a.last_active_date,
        coalesce(a.days_since_last_active, 999) as days_since_last_active,
        coalesce(a.active_weeks, 0) as active_weeks,
        coalesce(a.distinct_lessons, 0) as distinct_lessons,

        -- Engagement segment
        case
            when a.user_id is null then 'never_activated'
            when a.days_since_last_active > 60 then 'churned'
            when a.days_since_last_active > 30 then 'dormant'
            when a.active_days >= 20 and a.high_value_events >= 10 then 'power_user'
            when a.active_days >= 5 then 'active'
            else 'casual'
        end as engagement_segment,

        -- Weekly engagement rate (active weeks / weeks since signup)
        {{ safe_divide(
            'coalesce(a.active_weeks, 0)',
            'greatest(datediff(\'week\', u.signup_date, current_date()), 1)'
        ) }} as weekly_engagement_rate

    from users u
    left join user_activity a on u.user_id = a.user_id
    left join schools s on u.school_id = s.school_id
)

select * from segmented
