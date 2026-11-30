-- Completitud: no debe haber huecos de fechas entre el primer y el ultimo dia de cada ciudad.
with span as (
    select city_id, min(date_day) as d0, max(date_day) as d1, count(*) as n_days
    from {{ ref('fct_weather_daily') }}
    group by city_id
)
select * from span
where (d1 - d0 + 1) <> n_days
