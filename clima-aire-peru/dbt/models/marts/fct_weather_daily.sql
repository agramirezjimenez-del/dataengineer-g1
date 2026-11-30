{# Grano: una fila por ciudad y dia.
   Dia de lluvia = precipitacion >= 1 mm (convencion comun; cambia el umbral en una sola linea). #}
{% set rainy_threshold_mm = 1.0 %}

select
    city_date_key,
    city_id,
    date_day,
    temp_max_c,
    temp_min_c,
    temp_mean_c,
    precipitation_mm,
    (coalesce(precipitation_mm, 0) >= {{ rainy_threshold_mm }}) as is_rainy_day,
    elevation_m
from {{ ref('stg_weather_daily') }}
