-- stg_events.sql
-- Deduplicate raw events, parse JSON properties, cast types, filter invalid records

with source as (
    select * from {{ ref('raw_events') }}
),

deduplicated as (
    select
        *,
        row_number() over (
            partition by event_id
            order by received_at desc
        ) as _row_num
    from source
    where event_id is not null
      and user_id is not null
      and event_timestamp is not null
),

cleaned as (
    select
        event_id,
        user_id,
        lower(trim(event_type)) as event_type,
        event_timestamp,
        lower(trim(platform)) as platform,
        session_id,

        -- Parse JSON properties
        try_parse_json(properties) as properties_json,
        case
            when try_parse_json(properties):lesson_id is not null
            then try_parse_json(properties):lesson_id::varchar
        end as lesson_id,
        case
            when try_parse_json(properties):page is not null
            then try_parse_json(properties):page::varchar
        end as page,
        case
            when try_parse_json(properties):assessment_id is not null
            then try_parse_json(properties):assessment_id::varchar
        end as assessment_id,
        case
            when try_parse_json(properties):query is not null
            then try_parse_json(properties):query::varchar
        end as search_query,
        case
            when try_parse_json(properties):track_id is not null
            then try_parse_json(properties):track_id::varchar
        end as track_id,

        received_at,
        datediff('second', event_timestamp, received_at) as ingestion_lag_seconds

    from deduplicated
    where _row_num = 1
)

select * from cleaned
