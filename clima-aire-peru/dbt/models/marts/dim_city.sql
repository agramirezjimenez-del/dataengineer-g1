{# Grano: una fila por ciudad. #}
select
    city_id,
    city_name,
    region,
    latitude,
    longitude
from {{ ref('cities') }}
