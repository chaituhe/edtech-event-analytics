-- int_event_classification.sql
-- Map raw event types to functional categories for downstream analysis.

with events as (
    select * from {{ ref('stg_events') }}
),

classified as (
    select
        event_id,
        user_id,
        event_type,
        event_timestamp,
        date_trunc('day', event_timestamp)::date as event_date,
        date_trunc('week', event_timestamp)::date as event_week,
        date_trunc('month', event_timestamp)::date as event_month,
        platform,
        session_id,

        -- Functional category mapping
        case
            when event_type in ('lesson_open', 'lesson_complete', 'book_open', 'book_complete', 'music_play')
                then 'content_consumption'
            when event_type in ('assessment_start', 'assessment_complete')
                then 'assessment'
            when event_type in ('plan_create', 'plan_edit', 'plan_publish')
                then 'planning'
            when event_type in ('dashboard_view', 'report_view', 'report_export')
                then 'reporting'
            when event_type in ('login', 'logout')
                then 'authentication'
            when event_type in ('page_view', 'search', 'help_click')
                then 'navigation'
            when event_type in ('resource_download')
                then 'resource_access'
            when event_type in ('settings_change')
                then 'administration'
            else 'other'
        end as event_category,

        -- Engagement depth tier
        case
            when event_type in ('lesson_complete', 'assessment_complete', 'plan_publish', 'book_complete', 'report_export')
                then 'high_value'
            when event_type in ('lesson_open', 'assessment_start', 'plan_create', 'plan_edit', 'book_open', 'resource_download')
                then 'medium_value'
            else 'low_value'
        end as engagement_tier,

        -- Boolean flags for easy aggregation
        event_type in ('lesson_complete', 'assessment_complete', 'book_complete') as is_completion_event,
        event_type = 'login' as is_login_event,
        event_type in ('plan_create', 'plan_edit', 'plan_publish') as is_planning_event,

        -- Parsed fields carried forward
        lesson_id,
        page,
        assessment_id,
        search_query

    from events
)

select * from classified
