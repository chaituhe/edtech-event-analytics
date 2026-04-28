-- tests/assert_events_after_signup.sql
-- Validates that no event occurred before the user's signup date.
-- Failing rows indicate either bad event data or incorrect signup dates.

select
    e.event_id,
    e.user_id,
    e.event_timestamp,
    u.signup_date
from {{ ref('stg_events') }} e
inner join {{ ref('stg_users') }} u on e.user_id = u.user_id
where e.event_timestamp::date < u.signup_date
