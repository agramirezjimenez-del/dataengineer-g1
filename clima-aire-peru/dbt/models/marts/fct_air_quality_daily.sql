{# Grano: una fila por ciudad y dia.
   WHO 2021: guia de 24 h para PM2.5 = 15 ug/m3 y para PM10 = 45 ug/m3.
   hours_measured permite descartar dias incompletos al analizar. #}

select
    md5(city_id || '|' || date_day::text) as city_date_key,
    city_id,
    date_day,
    round(avg(pm2_5), 2)   as pm2_5_avg,
    max(pm2_5)             as pm2_5_max,
    round(avg(pm10), 2)    as pm10_avg,
    round(avg(no2), 2)     as no2_avg,
    round(avg(o3), 2)      as o3_avg,
    max(us_aqi)            as us_aqi_max,
    count(pm2_5)           as hours_measured,
    (avg(pm2_5) > 15)      as exceeds_who_pm2_5,
    (avg(pm10)  > 45)      as exceeds_who_pm10
from {{ ref('stg_air_quality_hourly') }}
group by city_id, date_day
