{% macro surrogate_key(prefix, col) %}
md5('{{ prefix }}|' || cast({{ col }} as text))
{% endmacro %}