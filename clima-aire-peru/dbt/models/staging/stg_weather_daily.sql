{# Grano: una fila por ciudad y dia.
   Desempaqueta los arrays paralelos del JSON de "archive" y se queda con la
   version mas reciente de cada (ciudad, dia) por si las ventanas se solapan (backfill + diario). #}

with payloads as (
    select city_id, payload, ingested_at
    from {{ source('raw', 'open_meteo_payloads') }}
    where source = 'archive'
),

exploded as (
    select
        p.city_id,
        p.ingested_at,
        p.payload,
        t.value::date        as date_day,
        (t.ord - 1)::int     as idx
    from payloads p
    cross join lateral jsonb_array_elements_text(p.payload -> 'daily' -> 'time')
        with ordinality as t(value, ord)
),

parsed as (
    select
        city_id,
        date_day,
        (payload -> 'daily' -> 'temperature_2m_max'  ->> idx)::numeric as temp_max_c,
        (payload -> 'daily' -> 'temperature_2m_min'  ->> idx)::numeric as temp_min_c,
        (payload -> 'daily' -> 'temperature_2m_mean' ->> idx)::numeric as temp_mean_c,
        (payload -> 'daily' -> 'precipitation_sum'   ->> idx)::numeric as precipitation_mm,
        (payload -> 'daily' -> 'rain_sum'            ->> idx)::numeric as rain_mm,
        (payload ->> 'elevation')::numeric                             as elevation_m,
        ingested_at
    from exploded
),

dedup as (
    select *,
        row_number() over (partition by city_id, date_day order by ingested_at desc) as rn
    from parsed
)

select
    md5(city_id || '|' || date_day::text) as city_date_key,
    city_id, date_day, temp_max_c, temp_min_c, temp_mean_c,
    precipitation_mm, rain_mm, elevation_m, ingested_at
from dedup
where rn = 1
