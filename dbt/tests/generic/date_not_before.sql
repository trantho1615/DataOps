{% test date_not_before(model, column_name, start_column) %}
-- Fails when column_name is earlier than start_column,
-- for example a due_date or ship_date before the order_date.
select *
from {{ model }}
where {{ column_name }} is not null
  and {{ start_column }} is not null
  and {{ column_name }} < {{ start_column }}
{% endtest %}