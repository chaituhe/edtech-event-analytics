-- macros/generate_schema_name.sql
-- Override default dbt behavior to use clean schema names
-- (STAGING instead of RAW_STAGING, PRODUCT instead of RAW_PRODUCT, etc.)

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
