-- PM2.5 en ug/m3: negativo es imposible; > 1000 es casi seguro un error de la fuente.
select * from {{ ref('fct_air_quality_daily') }}
where pm2_5_avg < 0 or pm2_5_max > 1000
