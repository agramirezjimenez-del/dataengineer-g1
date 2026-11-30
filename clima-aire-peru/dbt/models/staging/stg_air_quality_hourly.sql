{# Grano: una fila por ciudad y hora (hora local de Lima, porque pedimos timezone=America/Lima). #}

with payloads as (
    select city_id, payload, ingested_at
    from {{ source('raw', 'open_meteo_payloads') }}
    where source = 'air_quality'
),

exploded as (
    select
        p.city_id,
        p.ingested_at,
        p.payload,
        t.value::timestamp   as ts_local,
        (t.ord - 1)::int     as idx
    from payloads p
    cross join lateral jsonb_array_elements_text(p.payload -> 'hourly' -> 'time')
        with ordinality as t(value, ord)
),

parsed as (
    select
        city_id,
        ts_local,
        (payload -> 'hourly' -> 'pm2_5'            ->> idx)::numeric as pm2_5,
        (payload -> 'hourly' -> 'pm10'             ->> idx)::numeric as pm10,
        (payload -> 'hourly' -> 'nitrogen_dioxide' ->> idx)::numeric as no2,
        (payload -> 'hourly' -> 'ozone'            ->> idx)::numeric as o3,
        (payload -> 'hourly' -> 'us_aqi'           ->> idx)::numeric as us_aqi,
        ingested_at
    from exploded
),

dedup as (
    select *,
        row_number() over (partition by city_id, ts_local order by ingested_at desc) as rn
    from parsed
)

select
    md5(city_id || '|' || ts_local::text) as city_hour_key,
    city_id, ts_local, ts_local::date as date_day,
    pm2_5, pm10, no2, o3, us_aqi, ingested_at
from dedup
where rn = 1
