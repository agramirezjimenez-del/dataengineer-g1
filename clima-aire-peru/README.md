# Clima y aire en el Perú

Pipeline de datos que arma un **histórico diario de temperatura, lluvia y calidad del aire** de
Lima, Arequipa, Cusco, Piura e Iquitos para compararlas y detectar días extremos.

> **En 30 segundos:** Perú tiene costa, sierra y selva, y sus climas no se parecen en nada. Este
> proyecto junta el clima y el aire de cinco ciudades en una sola tabla limpia y verificada, para
> responder con una consulta sencilla *qué ciudad llovió más, cuándo empeora el aire en Lima y
> cuántas olas de calor hubo en cada ciudad*.

**Autor/a:** AMÉRICA GABRIELA RAMIREZ JIMENEZ

**Datos cargados:** clima de 5 años (≈ 2021-11 → 2026-11, 1.826 días por ciudad, 9.130 filas) y calidad del aire desde 2022-08 (7.890 filas).

> Si clonaste el repo completo del curso, entra primero a la carpeta del proyecto: `cd clima-aire-peru`

## Preguntas y resultados

Las consultas están en `dbt/analyses/respuestas_a_las_preguntas.sql` y se ejecutan sobre la capa final (`marts`).

### 1. ¿Qué ciudad tuvo más días de lluvia el último año?
(Día de lluvia = precipitación ≥ 1 mm; últimos 365 días disponibles.)

| Ciudad   | Días de lluvia | Lluvia total (mm) |
|----------|---------------:|------------------:|
| Iquitos  | 309 | 3262.5 |
| Cusco    | 185 | 1016.3 |
| Piura    |  60 |  395.6 |
| Arequipa |  59 |  399.3 |
| Lima     |  35 |  134.5 |

**Conclusión:** Iquitos fue la más lluviosa, con lluvia en cerca de 85 % de los días, seguida de Cusco. Piura y Arequipa quedaron casi empatadas (60 y 59 días) y Lima fue la más seca. El orden sigue el gradiente selva → sierra → costa.

### 2. ¿En qué meses empeora el PM2.5 en Lima?
(Promedio mensual de PM2.5 en µg/m³ y % de días sobre la guía OMS 2021 de 24 h: 15 µg/m³.)

| Mes | PM2.5 prom. | % de días sobre guía OMS |
|----:|------------:|-------------------------:|
| 1 | 14.0 | 41.9 |
| 2 | 14.5 | 38.9 |
| 3 | 14.8 | 47.6 |
| 4 | 13.0 | 28.3 |
| 5 | 13.3 | 30.6 |
| 6 | 13.2 | 25.0 |
| 7 | 12.8 | 17.7 |
| 8 | 12.5 | 15.1 |
| 9 | 13.2 | 21.3 |
| 10 | 12.0 | 16.1 |
| 11 | 12.2 | 14.5 |
| 12 | 12.7 | 24.2 |

**Conclusión:** el PM2.5 empeora de enero a marzo. Marzo es el peor mes, con un promedio de 14,8 µg/m³ y casi la mitad de sus días (47,6 %) sobre la guía de la OMS, frente a 14,5 % en noviembre. De julio a noviembre el aire está mejor. Son datos de modelo (CAMS), no de estaciones de medición, así que conviene contrastarlos con estaciones oficiales antes de usarlos como diagnóstico.

### 3. ¿Cuántas olas de calor hubo por ciudad?
(Ola de calor = ≥ 3 días seguidos con temperatura máxima ≥ percentil 90 de esa ciudad.)

| Ciudad   | Olas | Más larga (días) | Pico (°C) |
|----------|-----:|-----------------:|----------:|
| Cusco    | 26 | 19 | 25.0 |
| Iquitos  | 22 |  7 | 36.7 |
| Piura    | 21 | 24 | 38.2 |
| Arequipa | 19 |  9 | 26.5 |
| Lima     | 13 | 34 | 28.6 |

**Conclusión:** Cusco tuvo más olas (26), aunque su pico fue de solo 25 °C, porque la definición es relativa al clima de cada ciudad. Piura registró la temperatura más alta (38,2 °C) y Lima la ola más larga (34 días seguidos).

Las olas más largas fueron: Lima del 2024-01-25 al 2024-02-27 (34 días, pico 28,0 °C), Piura del 2024-03-23 al 2024-04-15 (24 días, 38,1 °C), Lima del 2023-03-28 al 2023-04-20 (24 días) y Lima del 2026-11-06 al 2026-11-25 (20 días). La última termina en la última fecha cargada, por lo que puede seguir en curso y estar cortada por el límite de los datos. Como el umbral es un único percentil 90 por ciudad para todo el año, las olas tienden a concentrarse en la época cálida de cada una.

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
| **Raw (disco)** | `data/raw/<fuente>/city_id=<ciudad>/<ini>_<fin>.json` | La respuesta de la API sin tocar | Si se encuentra un error en la limpieza, se reprocesa con `reload-raw` **sin volver a llamar a la API** |
| **Raw (Postgres)** | `raw.open_meteo_payloads` (JSONB) | El mismo JSON, 1 fila por fuente+ciudad+ventana | La PK `(source, city_id, window_start, window_end)` hace la carga idempotente |
| **Staging** | `staging.*` (vistas dbt) | Arrays del JSON desempaquetados, tipos correctos, deduplicado | Separa "limpiar" de "modelar" |
| **Marts** | `marts.*` (tablas dbt) | Hechos y dimensión con grano claro | Las preguntas se responden con consultas cortas |

Por qué JSON + JSONB y no Parquet: el volumen es pequeño (5 ciudades × 5 años), la fuente ya entrega JSON y Postgres lo consulta bien con `jsonb`. Con más ciudades o variables, el siguiente paso sería guardar el raw como Parquet particionado por ciudad y año.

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
- **Ola de calor:** ≥ 3 días consecutivos con temperatura máxima ≥ percentil 90 de la histórica *de esa ciudad* (así cada ciudad se compara contra su propio clima).
- **Día sobre la guía OMS:** PM2.5 promedio diario > 15 µg/m³ (guía OMS 2021).

## Robustez de la ingesta

- Timeout de 30 s y hasta 5 reintentos con backoff exponencial ante 429/5xx/red; respeta `Retry-After`.
- Pausa entre llamadas para no abusar de la API gratuita.
- Escritura atómica del archivo raw (no quedan JSON a medias).
- **Idempotente:** correr dos veces el mismo día reemplaza las mismas filas (UPSERT en raw) y staging se queda con la versión más reciente de cada (ciudad, día). No hay duplicados.
- **Sin API key:** Open-Meteo no la requiere. Las credenciales de la base van en `.env` (ignorado por git).
- El backfill es **reanudable**: salta las ventanas que ya están en disco.

## Calidad de datos

Se ejecutan automáticamente en `dbt build` (si un test falla, dbt no construye lo que depende de él y la tarea de Airflow falla):

- `unique` / `not_null` en las claves de todas las tablas
- `relationships`: toda ciudad de los hechos existe en `dim_city`
- `accepted_values` en `city_id` y en `source`
- Tests singulares (`dbt/tests/`): temperatura máx ≥ mín, temperaturas en rango plausible, precipitación ≥ 0, PM2.5 plausible, sin huecos de fechas por ciudad
- **Frescura** de la fuente: `dbt source freshness` (aviso a 2 días, error a 7)

Total: 30 tests, todos en verde tras la carga completa. No se encontraron huecos de fechas, precipitaciones negativas ni temperaturas fuera de rango.

### Problemas encontrados en la fuente y cómo se resolvieron

| Problema encontrado | Cómo se resolvió / qué decidimos |
|---|---|
| La calidad del aire solo existe desde mediados de 2022: 7.890 filas de aire contra 9.130 de clima (≈1.578 vs 1.826 días por ciudad) | `AIR_QUALITY_MIN_DATE` recorta las ventanas del backfill; `LEFT JOIN` deja el aire en `NULL` antes de esa fecha |
| Los archivos históricos de clima se publican con unos días de retraso | La carga diaria pide `hoy − ARCHIVE_LAG_DAYS` (5 por defecto, configurable en `.env`) |
| Un mismo día puede llegar por dos caminos (ventana grande del backfill y carga diaria) | UPSERT en raw y deduplicación en staging; test `unique` en cada tabla final |
| Los datos son de modelo (reanálisis), no de estaciones: la lluvia total de Lima (134,5 mm en un año) parece alta | Se documenta como limitación; las conclusiones son comparativas entre ciudades, no valores oficiales |
| Desempaquetar el JSON horario del aire es lento (~140 s en `fct_air_quality_daily`) | Aceptado por el volumen; mejora futura: materializar o hacer incremental el staging horario |
| Días con menos de 24 horas de aire | `hours_measured` permite filtrar días incompletos (≥ 18 h en las consultas) |

## Pruebas realizadas

| Qué se probó | Resultado |
|---|---|
| Carga completa: backfill de 5 años + `dbt build` | `PASS=38 ERROR=0` |
| **Idempotencia, mismo día dos veces** | Las 10 filas de la ventana se actualizan (`ingested_at` cambia), no se agregan |
| **Idempotencia, día nuevo** | `raw` pasa de 260 a 270 filas con la corrida 1 y se queda en 270 con la corrida 2; staging mantiene 9.130 filas = 9.130 claves únicas |
| **Test que falla a propósito** (temperatura 99 °C en una fila) | `assert_temperature_in_plausible_range` falla (`PASS=29 ERROR=1`); `dbt build` reconstruye y vuelve a `PASS=38` |
| **Reprocesar sin la API** | `reload-raw` + `dbt build` → `PASS=38 ERROR=0` |
| **DAG completo** con `airflow dags test clima_aire_peru_diario 2026-11-20` | Corrida en `success`, incluyendo `dbt build` y la frescura de la fuente |

## Cómo levantarlo

Requisitos: Docker y Docker Compose.

```bash
# 1. Configurar credenciales
cp .env.example .env            # edita WAREHOUSE_PASSWORD

# 2. Levantar Postgres + Airflow
docker compose up -d --build
#   Airflow UI: http://localhost:8081  (usuario: admin; la clave está en /opt/airflow/standalone_admin_password.txt dentro del contenedor)
#   Git Bash en Windows: anteponer MSYS_NO_PATHCONV=1 al comando docker compose exec que use rutas /opt/...
#   Postgres:   localhost:5433

# 3. Backfill de 5 años (reto extra) -- tarda; es reanudable
bash scripts/backfill.sh

# 4. Activar el DAG diario en la UI: clima_aire_peru_diario
```

Si la interfaz web de Airflow no levanta, el DAG se puede validar igual desde la terminal:

```bash
docker compose exec airflow airflow dags list-import-errors
docker compose exec airflow airflow dags test clima_aire_peru_diario 2026-11-20
```

Correr un solo día a mano:

```bash
docker compose exec airflow python -m clima_pipeline.pipeline daily --date 2026-11-29
```

Backfill de días pasados con Airflow (usa la fecha lógica `{{ ds }}`):

```bash
docker compose exec airflow airflow dags backfill clima_aire_peru_diario -s 2026-11-18 -e 2026-11-20
```

Reprocesar todo desde el disco sin llamar a la API:

```bash
docker compose exec airflow python -m clima_pipeline.pipeline reload-raw
```

Pruebas unitarias (local, sin docker): `pip install -r requirements.txt && pytest`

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

## Qué salió mal y qué aprendimos

- **dbt:** al fijar solo `dbt-postgres`, pip instaló la última versión del motor, que no soporta Postgres. Se fijó también `dbt-core==1.8.*`.
- **Puerto 8080 ocupado** por otro Airflow en la máquina: se movió este proyecto a 8081.
- **Git Bash en Windows** convierte rutas como `/opt/...` en rutas de Windows: se usa `MSYS_NO_PATHCONV=1`.
- **Airflow en modo `standalone`** tardó mucho en levantar la interfaz web con poca memoria para Docker; el DAG se validó con `airflow dags test`.

## Qué haríamos distinto

- Guardar el raw como Parquet particionado y mover el warehouse a algo columnar si el volumen crece.
- Materializar o hacer incremental el staging horario del aire, que es el modelo más lento.
- Alertas por correo o Slack cuando falle un test (hoy la corrida queda en rojo en Airflow).
- Usar estaciones de medición oficiales para contrastar el reanálisis, y ajustar la altitud de la grilla a la de cada ciudad.
