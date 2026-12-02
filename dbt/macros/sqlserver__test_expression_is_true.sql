{#
  SQL Server version of dbt_utils.expression_is_true.
  dbt-sqlserver wraps every test in a view, and a view column must have a name,
  so the package's "select 1" fails with error 4511.
#}
{% macro sqlserver__test_expression_is_true(model, expression, column_name) %}

select *
from {{ model }}
where not ({{ column_name or '' }} {{ expression }})

{% endmacro %}
