-- Peru: ninguna de estas ciudades deberia salir de -15 a 45 C. Si pasa, hay un dato corrupto.
select * from {{ ref('fct_weather_daily') }}
where temp_max_c not between -15 and 45
   or temp_min_c not between -15 and 45
