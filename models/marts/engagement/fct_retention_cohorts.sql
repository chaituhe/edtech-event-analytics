-- fct_retention_cohorts.sql
-- Weekly cohort retention matrix.
-- Each row = one cohort × one week offset, showing retained user count and rate.

with users as (
    select
        user_id,
        date_trunc('week', signup_date)::date as cohort_week
    from {{ ref('stg_users') }}
),

user_activity as (
    select distinct
        user_id,
        date_trunc('week', event_date)::date as activity_week
    from {{ ref('int_event_classification') }}
),

cohort_size as (
    select
        cohort_week,
        count(distinct user_id) as cohort_users
    from users
    group by 1
),

retention_matrix as (
    select
        u.cohort_week,
        a.activity_week,
        datediff('week', u.cohort_week, a.activity_week) as weeks_since_signup,
        count(distinct a.user_id) as active_users
    from users u
    inner join user_activity a on u.user_id = a.user_id
    where a.activity_week >= u.cohort_week
    group by 1, 2, 3
),

final as (
    select
        r.cohort_week,
        r.activity_week,
        r.weeks_since_signup,
        c.cohort_users,
        r.active_users as retained_users,
        {{ safe_divide('r.active_users', 'c.cohort_users') }} as retention_rate
    from retention_matrix r
    left join cohort_size c on r.cohort_week = c.cohort_week
    where r.weeks_since_signup between 0 and 26
)

select * from final
order by cohort_week, weeks_since_signup
