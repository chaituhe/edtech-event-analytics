-- macros/pivot_events.sql
-- Pivot event categories into columns for a given aggregation.

{% macro pivot_events(column, values, agg='count', then_value='1', else_value='null', prefix='', suffix='') %}
    {% for value in values %}
        {{ agg }}(
            case when {{ column }} = '{{ value }}' then {{ then_value }} else {{ else_value }} end
        ) as {{ prefix }}{{ value | replace(' ', '_') }}{{ suffix }}
        {%- if not loop.last %},{% endif %}
    {% endfor %}
{% endmacro %}
