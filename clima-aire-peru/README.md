# Clima y aire en el Perú

Pipeline de datos que arma un **histórico diario de temperatura, lluvia y calidad del aire** de
Lima, Arequipa, Cusco, Piura e Iquitos para compararlas y detectar días extremos.

> **En 30 segundos:** Perú tiene costa, sierra y selva, y sus climas no se parecen en nada. Este
> proyecto junta el clima y el aire de cinco ciudades en una sola tabla limpia y verificada, para
> responder con una consulta sencilla *quién tuvo más días de lluvia, cuándo empeora el aire en
> Lima y cuántas olas de calor hubo en cada ciudad*.

## Preguntas que responde

| # | Pregunta | Dónde se responde |
|---|----------|-------------------|
| 1 | ¿Qué ciudad tuvo más días de lluvia el último año? | `dbt/analyses/respuestas_a_las_preguntas.sql` (consulta 1) |
| 2 | ¿En qué meses empeora el PM2.5 en Lima? | consulta 2 |
| 3 | ¿Cuántas olas de calor hubo por ciudad? | consulta 3 |

> Después de correr el pipeline, **pega aquí los resultados reales** (tabla o captura) en la sección
> [Resultados](#resultados). La rúbrica pide que las preguntas "se respondan con datos".

## Arquitectura

```mermaid
flowchart LR
    A[Open-Meteo<br/>archive + air-quality] -->|requests + reintentos| B[(data/raw<br/>JSON tal cual llegó)]
    B -->|UPSERT idempotente| C[(Postgres<br/>raw.open_meteo_payloads)]
    C -->|dbt| D[staging<br/>stg_weather_daily<br/>stg_air_quality_hourly]
    D -->|dbt| E[marts<br/>dim_city, fct_weather_daily,<br/>fct_air_quality_daily,<br/>fct_clima_aire_diario,<br/>fct_heat_waves]
    E --> F[Consultas SQL<br/>respuestas a las 3 preguntas]
    G{{Airflow DAG diario}} -.orquesta.-> B
    G -.orquesta.-> D
    H[[dbt tests]] -.valida.-> D
    H -.valida.-> E
```

## Capas y decisiones

| Capa | Dónde | Qué guarda | Por qué |
|------|-------|-----------|---------|
| **Raw (disco)** | `data/raw/<fuente>/city_id=<ciudad>/<ini>_<fin>.json` | La respuesta de la API sin tocar | Si encuentro un error en mi limpieza, reproceso con `reload-raw` **sin volver a llamar a la API** |
| **Raw (Postgres)** | `raw.open_meteo_payloads` (JSONB) | El mismo JSON, 1 fila por fuente+ciudad+ventana | La PK `(source, city_id, window_start, window_end)` hace la carga idempotente |
| **Staging** | `staging.*` (vistas dbt) | Arrays del JSON desempaquetados, tipos correctos, deduplicado | Separa "limpiar" de "modelar" |
| **Marts** | `marts.*` (tablas dbt) | Hechos y dimensión con grano claro | Las preguntas se responden con consultas cortas |

Por qué JSON + JSONB y no Parquet: el volumen es pequeño (5 ciudades × 5 años), la fuente ya
entrega JSON y Postgres lo consulta bien con `jsonb`. Con más ciudades o más variables, el
siguiente paso sería guardar el raw como Parquet particionado por ciudad y año.

### Grano de cada tabla final

| Tabla | Una fila representa... |
|-------|------------------------|
| `dim_city` | una ciudad |
| `fct_weather_daily` | el clima de una ciudad en un día |
| `fct_air_quality_daily` | la calidad del aire de una ciudad en un día (agregado de las horas) |
| `fct_clima_aire_diario` | clima + aire de una ciudad en un día |
| `fct_heat_waves` | un evento de ola de calor en una ciudad |

### Definiciones usadas

- **Día de lluvia:** precipitación ≥ 1 mm.
- **Ola de calor:** ≥ 3 días consecutivos con temperatura máxima ≥ percentil 90 de la histórica *de esa ciudad* (así Iquitos y Cusco se comparan contra su propio clima).
- **Día sobre la guía OMS:** PM2.5 promedio diario > 15 µg/m³ (guía OMS 2021).

## Robustez de la ingesta

- Timeout de 30 s y hasta 5 reintentos con backoff exponencial ante 429/5xx/red; respeta `Retry-After`.
- Pausa entre llamadas para no abusar de la API gratuita.
- Escritura atómica del archivo raw (no quedan JSON a medias).
- **Idempotente:** correr dos veces el mismo día sobrescribe el mismo archivo, hace UPSERT en raw y staging se queda con la versión más reciente de cada (ciudad, día). No hay duplicados.
- **Sin API key:** Open-Meteo no la requiere. Las credenciales de la base van en `.env` (ignorado por git).
- El backfill es **reanudable**: salta las ventanas que ya están en disco.

## Calidad de datos

Se ejecutan automáticamente en `dbt build` (si un test falla, dbt no construye lo que depende de él y la tarea de Airflow queda en rojo):

- `unique` / `not_null` en las claves de todas las tablas
- `relationships`: toda ciudad de los hechos existe en `dim_city`
- `accepted_values` en `city_id` y en `source`
- Tests singulares (`dbt/tests/`): temperatura máx ≥ mín, temperaturas en rango plausible, precipitación ≥ 0, PM2.5 plausible, sin huecos de fechas por ciudad
- **Frescura** de la fuente: `dbt source freshness` (aviso a 2 días, error a 7)

### Problemas encontrados en la fuente y cómo se resolvieron

> **Completa esta tabla con lo que veas en TUS datos** (la rúbrica pide documentarlo). Puntos para revisar:

| Problema | Qué hacer / cómo se resolvió |
|----------|------------------------------|
| El endpoint `archive` publica con ~5 días de retraso | La carga diaria pide `hoy − ARCHIVE_LAG_DAYS` |
| La calidad del aire no existe antes de mediados de 2022 (verifica la fecha exacta en la documentación) | `AIR_QUALITY_MIN_DATE` recorta la ventana; el clima sí llega más atrás; `LEFT JOIN` deja `NULL` en el aire |
| La grilla del modelo es gruesa: en Cusco/Arequipa la altitud del punto de la grilla puede diferir de la ciudad | Se guarda `elevation_m`; menciónalo como limitación en la demo |
| Valores `null` en las series | Los conserva como `NULL`; `hours_measured` permite descartar días incompletos |
| _(agrega aquí lo que encuentres al correr)_ | |

## Cómo levantarlo

Requisitos: Docker y Docker Compose.

```bash
# 1. Configurar credenciales
cp .env.example .env            # edita WAREHOUSE_PASSWORD

# 2. Levantar Postgres + Airflow
docker compose up -d --build
#   Airflow UI: http://localhost:8080  (usuario/clave admin: ver logs: docker compose logs airflow | grep -i password)
#   Postgres:   localhost:5433

# 3. Backfill de 5 años (reto extra) -- tarda; es reanudable
bash scripts/backfill.sh

# 4. Activar el DAG diario en la UI: clima_aire_peru_diario
```

Correr un solo día a mano:

```bash
docker compose exec airflow python -m clima_pipeline.pipeline daily --date 2026-11-29
```

Backfill de días pasados con Airflow (usa la fecha lógica `{{ ds }}`):

```bash
docker compose exec airflow airflow dags backfill clima_aire_peru_diario -s 2026-11-01 -e 2026-11-20
```

Reprocesar todo desde el disco sin llamar a la API:

```bash
docker compose exec airflow python -m clima_pipeline.pipeline reload-raw
```

Pruebas unitarias (local, sin docker): `pip install -r requirements.txt && pytest`

## Resultados

_(Pega aquí las tablas devueltas por `dbt/analyses/respuestas_a_las_preguntas.sql` y una conclusión de una línea por pregunta.)_

## Estructura del repositorio

```
├── dags/clima_aire_peru.py        # DAG de Airflow
├── src/clima_pipeline/            # extracción, carga, CLI
├── dbt/
│   ├── models/staging|marts/      # modelos
│   ├── tests/                     # tests singulares
│   ├── seeds/cities.csv
│   └── analyses/                  # consultas que responden las preguntas
├── sql/init.sql                   # schemas y tabla raw
├── scripts/backfill.sh
├── tests/                         # pytest
├── docker-compose.yml  Dockerfile  requirements*.txt  .env.example
└── docs/                          # checklist de rúbrica y guion de demo
```

## Qué haríamos distinto

- Guardar el raw como Parquet particionado y mover el warehouse a algo columnar si crece.
- Alertas por correo/Slack cuando falle un test (hoy la corrida queda en rojo en Airflow).
- Ajustar la altitud de la grilla a la de cada ciudad antes de comparar temperaturas.
