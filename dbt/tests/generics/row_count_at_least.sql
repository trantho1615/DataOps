{% test row_count_at_least(model, min_rows=1) %}
-- Model-level health check: fails when the model has fewer than min_rows rows.
select count(*) as actual_rows
from {{ model }}
having count(*) < {{ min_rows }}
{% endtest %}