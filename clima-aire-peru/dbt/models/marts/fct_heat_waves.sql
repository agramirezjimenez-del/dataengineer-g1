{# Grano: una fila por OLA DE CALOR (evento) y ciudad.

   Definicion (documentada en el README):
     dia caluroso = temp_max >= percentil 90 de la temp_max historica de ESA ciudad
     ola de calor = 3 o mas dias calurosos consecutivos

   Tecnica "gaps and islands": en los dias calurosos, (fecha - numero_de_fila) es constante
   mientras los dias sean consecutivos, asi que sirve como identificador del grupo. #}
{% set min_consecutive_days = 3 %}
{% set hot_percentile = 0.90 %}

with thresholds as (
    select
        city_id,
        percentile_cont({{ hot_percentile }}) within group (order by temp_max_c) as hot_threshold_c
    from {{ ref('fct_weather_daily') }}
    where temp_max_c is not null
    group by city_id
),

hot_days as (
    select w.city_id, w.date_day, w.temp_max_c, t.hot_threshold_c
    from {{ ref('fct_weather_daily') }} w
    join thresholds t using (city_id)
    where w.temp_max_c >= t.hot_threshold_c
),

islands as (
    select
        *,
        (date_day - (row_number() over (partition by city_id order by date_day))::int) as grp
    from hot_days
)

select
    md5(city_id || '|' || min(date_day)::text) as heat_wave_id,
    city_id,
    min(date_day)                              as start_date,
    max(date_day)                              as end_date,
    count(*)                                   as duration_days,
    max(temp_max_c)                            as peak_temp_c,
    max(hot_threshold_c)                       as hot_threshold_c
from islands
group by city_id, grp
having count(*) >= {{ min_consecutive_days }}
