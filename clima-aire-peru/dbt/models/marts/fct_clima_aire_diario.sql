{# Grano: una fila por ciudad y dia (clima + aire juntos). Es la tabla "para comparar ciudades".
   LEFT JOIN: el clima llega desde 1940, el aire solo desde 2022; los dias sin aire quedan con NULL. #}

select
    w.city_date_key,
    w.city_id,
    c.city_name,
    w.date_day,
    w.temp_max_c,
    w.temp_min_c,
    w.temp_mean_c,
    w.precipitation_mm,
    w.is_rainy_day,
    a.pm2_5_avg,
    a.pm10_avg,
    a.us_aqi_max,
    a.exceeds_who_pm2_5,
    a.hours_measured
from {{ ref('fct_weather_daily') }} w
join {{ ref('dim_city') }} c using (city_id)
left join {{ ref('fct_air_quality_daily') }} a using (city_id, date_day)
