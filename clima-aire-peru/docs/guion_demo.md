# Guion de la demo (10 minutos)

Todo el equipo participa: reparte las secciones y que cada quien responda preguntas de su parte.

| Min | Quién | Qué mostrar |
|-----|-------|-------------|
| 0:00–1:00 | Persona A | **El problema.** Cinco ciudades, tres regiones, climas distintos. Las 3 preguntas. |
| 1:00–2:30 | Persona B | **Arquitectura.** Diagrama del README: Open-Meteo → raw (disco + Postgres) → staging → marts. Por qué guardamos el JSON crudo. |
| 2:30–4:30 | Persona C | **Demo en vivo – ingesta.** Correr `pipeline daily` dos veces; mostrar que no se duplica (`select count(*)` antes y después). Mencionar reintentos y límites de la API. |
| 4:30–6:00 | Persona D | **Modelado y calidad.** Abrir `fct_heat_waves` (gaps and islands) y el grano de cada tabla. Mostrar `dbt build` con los tests y **un test que falla a propósito**. |
| 6:00–7:00 | Persona A | **Orquestación.** UI de Airflow: DAG, tareas por ciudad, reintentos, un backfill. |
| 7:00–8:30 | Persona B | **Respuestas a las preguntas.** Ejecutar las 3 consultas y leer la conclusión de cada una. |
| 8:30–10:00 | Todos | **Qué salió mal y qué haríamos distinto.** Problemas reales de la fuente, limitaciones (altitud de la grilla, aire desde 2022), siguientes pasos. |

## Plan B (si falla el internet o la API)
1. Tener `data/raw/` ya descargado → `reload-raw` + `dbt build` funciona sin red.
2. Tener capturas de la UI de Airflow y de los resultados de las consultas.
3. Tener la base ya poblada antes de entrar a presentar.

## Preguntas que te pueden hacer
- ¿Qué pasa si la API se cae 5 minutos? ¿Y si corres el pipeline dos veces el mismo día?
- Si encuentras un error en tu limpieza, ¿puedes reprocesar sin llamar a la API?
- ¿Qué representa una fila de `fct_air_quality_daily`?
- ¿Cómo definieron "ola de calor" y por qué el percentil 90 por ciudad?
- ¿Qué dato raro encontraron en la fuente y qué test les avisaría si vuelve a pasar?
- Si te vas una semana de vacaciones, ¿sigue funcionando? (DAG diario + reintentos + alertas en rojo)
