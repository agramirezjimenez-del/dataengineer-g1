select * from {{ ref('fct_weather_daily') }}
where precipitation_mm < 0
