-- int_sessions.sql
-- Sessionize events using a 30-minute inactivity window.
-- Computes session-level metrics: duration, event count, content depth.

with events as (
    select * from {{ ref('stg_events') }}
),

session_boundaries as (
    select
        *,
        lag(event_timestamp) over (
            partition by user_id
            order by event_timestamp
        ) as prev_event_at,
        case
            when lag(event_timestamp) over (
                partition by user_id order by event_timestamp
            ) is null then 1
            when datediff('second', lag(event_timestamp) over (
                partition by user_id order by event_timestamp
            ), event_timestamp) > 1800 then 1
            else 0
        end as is_new_session
    from events
),

session_ids as (
    select
        *,
        sum(is_new_session) over (
            partition by user_id
            order by event_timestamp
            rows unbounded preceding
        ) as session_sequence,
        user_id || '-' || sum(is_new_session) over (
            partition by user_id
            order by event_timestamp
            rows unbounded preceding
        ) as computed_session_id
    from session_boundaries
),

session_agg as (
    select
        computed_session_id,
        user_id,
        min(event_timestamp) as session_start,
        max(event_timestamp) as session_end,
        datediff('second', min(event_timestamp), max(event_timestamp)) as session_duration_seconds,
        count(*) as event_count,
        count(distinct event_type) as distinct_event_types,
        min(platform) as platform,
        count(case when event_type in ('lesson_open', 'lesson_complete', 'book_open', 'book_complete') then 1 end) as content_events,
        count(case when event_type in ('assessment_start', 'assessment_complete') then 1 end) as assessment_events,
        count(case when event_type in ('plan_create', 'plan_edit', 'plan_publish') then 1 end) as planning_events,
        count(distinct lesson_id) as lessons_touched
    from session_ids
    group by 1, 2
)

select * from session_agg
