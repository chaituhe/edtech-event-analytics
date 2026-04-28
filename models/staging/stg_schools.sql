-- stg_schools.sql
-- Clean school dimension

with source as (
    select * from {{ ref('schools') }}
),

cleaned as (
    select
        school_id,
        trim(school_name) as school_name,
        trim(district) as district,
        upper(trim(state)) as state,
        lower(trim(tier)) as tier,
        contracted_seats,
        onboarded_at,
        datediff('day', onboarded_at, current_date()) as days_since_onboarding
    from source
    where school_id is not null
)

select * from cleaned
