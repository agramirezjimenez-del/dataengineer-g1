-- Falla si alguna fila tiene temperatura maxima menor que la minima.
select * from {{ ref('fct_weather_daily') }}
where temp_max_c < temp_min_c
