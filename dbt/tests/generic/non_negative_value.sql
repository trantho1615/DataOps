{% test non_negative_value(model, column_name) %}
-- Fails for every row where the value is negative (zero is allowed).
select *
from {{ model }}
where {{ column_name }} < 0
{% endtest %}