-- fct_daily_engagement.sql
-- Daily engagement metrics by user, role, school, and platform.
-- INCREMENTAL: only processes new event dates on subsequent runs.

{{
    config(
        materialized='incremental',
        unique_key=['event_date', 'user_id'],
        incremental_strategy='merge'
    )
}}

with classified_events as (
    select * from {{ ref('int_event_classification') }}
    {% if is_incremental() %}
    where event_date > (select max(event_date) from {{ this }})
    {% endif %}
),

users as (
    select * from {{ ref('stg_users') }}
),

daily_user_metrics as (
    select
        e.event_date,
        e.user_id,
        u.role,
        u.school_id,
        u.plan_type,
        u.tenure_segment,

        count(*) as total_events,
        count(distinct e.session_id) as session_count,
        count(case when e.event_category = 'content_consumption' then 1 end) as content_events,
        count(case when e.event_category = 'assessment' then 1 end) as assessment_events,
        count(case when e.event_category = 'planning' then 1 end) as planning_events,
        count(case when e.event_category = 'reporting' then 1 end) as reporting_events,
        count(case when e.engagement_tier = 'high_value' then 1 end) as high_value_events,
        count(distinct e.lesson_id) as distinct_lessons,
        {{ safe_divide('count(case when e.engagement_tier = \'high_value\' then 1 end)', 'count(*)') }} as high_value_ratio,
        min(e.event_timestamp) as first_event_at,
        max(e.event_timestamp) as last_event_at

    from classified_events e
    left join users u on e.user_id = u.user_id
    group by 1, 2, 3, 4, 5, 6
)

select * from daily_user_metrics
