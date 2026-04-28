-- macros/safe_divide.sql
-- Safely divide two expressions, returning 0 when denominator is 0 or null.

{% macro safe_divide(numerator, denominator, precision=4) %}
    case
        when {{ denominator }} is null or {{ denominator }} = 0 then 0
        else round(({{ numerator }})::numeric / ({{ denominator }})::numeric, {{ precision }})
    end
{% endmacro %}
