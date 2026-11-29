{% test positive_value(model, column_name) %}
-- Fails for every row where the value is zero or negative.
-- NULLs are ignored: combine with not_null when the column is mandatory.
select *
from {{ model }}
where {{ column_name }} <= 0
{% endtest %}