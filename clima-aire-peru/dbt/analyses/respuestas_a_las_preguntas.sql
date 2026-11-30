-- Las 3 preguntas del proyecto, respondidas con consultas SENCILLAS sobre la capa final (marts).
-- Ejecutalas en psql / DBeaver (en dbt: `dbt compile` las deja listas en target/compiled/).

-- 1) ¿Que ciudad tuvo mas dias de lluvia el ultimo año?
select
    c.city_name,
    count(*) filter (where w.is_rainy_day) as dias_de_lluvia,
    round(sum(w.precipitation_mm), 1)      as lluvia_total_mm
from marts.fct_weather_daily w
join marts.dim_city c using (city_id)
where w.date_day > (select max(date_day) from marts.fct_weather_daily) - 365
group by c.city_name
order by dias_de_lluvia desc;

-- 2) ¿En que meses empeora el PM2.5 en Lima?
--    (promedio por mes del año; con varios años de datos se ve la estacionalidad)
select
    extract(month from date_day)::int as mes,
    round(avg(pm2_5_avg), 1)          as pm2_5_promedio,
    count(*) filter (where exceeds_who_pm2_5) as dias_sobre_guia_oms
from marts.fct_air_quality_daily
where city_id = 'lima'
  and hours_measured >= 18          -- ignora dias incompletos
group by 1
order by pm2_5_promedio desc;

-- 3) ¿Cuantas olas de calor hubo por ciudad?
select
    c.city_name,
    count(*)                       as olas_de_calor,
    max(h.duration_days)           as ola_mas_larga_dias,
    max(h.peak_temp_c)             as temperatura_pico_c
from marts.fct_heat_waves h
join marts.dim_city c using (city_id)
group by c.city_name
order by olas_de_calor desc;
