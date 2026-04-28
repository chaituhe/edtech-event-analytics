-- tests/assert_retention_rate_bounds.sql
-- Validates retention rate is always between 0 and 1 (inclusive).

select
    cohort_week,
    weeks_since_signup,
    retention_rate
from {{ ref('fct_retention_cohorts') }}
where retention_rate < 0 or retention_rate > 1
