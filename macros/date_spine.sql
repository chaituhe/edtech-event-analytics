-- macros/date_spine.sql
-- Generate a continuous date range for gap-filling time series data.

{% macro date_spine(start_date, end_date) %}
    with date_spine as (
        select
            dateadd('day', seq4(), '{{ start_date }}'::date) as date_day
        from table(generator(rowcount => datediff('day', '{{ start_date }}'::date, '{{ end_date }}'::date) + 1))
    )
    select date_day from date_spine
{% endmacro %}
