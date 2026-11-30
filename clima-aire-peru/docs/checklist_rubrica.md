# Checklist contra la rúbrica (20 puntos)

Marca cada casilla ANTES de entregar. Las preguntas son las de la columna "Pregúntate antes de entregar".

## 1. Problema y preguntas (2 pts)
- [ ] El problema se explica en una frase (README, arriba).
- [ ] Las 3 preguntas están respondidas **con datos reales** en la sección Resultados del README.
- [ ] Puedes explicarlo en 30 segundos a alguien ajeno al curso.

## 2. Extracción e ingesta (3 pts)
- [x] Automática, con timeout y reintentos con backoff (`extract.py`).
- [x] Respeta límites de la API (429 / `Retry-After` / pausa entre llamadas).
- [x] Idempotente: UPSERT en raw + dedup en staging.
- [x] Sin keys en el código (`.env`, ignorado por git).
- [ ] **Pruébalo:** corre `daily` dos veces el mismo día y comprueba que el conteo de filas en `marts` no cambia.
- Respuesta a "¿y si la API se cae 5 minutos?": reintenta con backoff y, si sigue caída, la tarea de Airflow reintenta 3 veces más (2, 4, 8… min).

## 3. Capas y almacenamiento (2 pts)
- [x] Raw (disco + JSONB) → staging → marts con nombres claros.
- [x] Raw se guarda tal cual llegó.
- [ ] **Pruébalo:** `reload-raw` + `dbt build` reconstruye todo sin llamar a la API.
- [ ] Sabes explicar por qué JSON/JSONB y no Parquet (ver README).

## 4. Transformación y modelado (4 pts)
- [x] SQL en dbt, por pasos (staging → marts).
- [x] Grano claro por tabla (tabla en el README).
- [x] Fechas y tipos casteados; nulos conservados y documentados.
- [x] Las preguntas se responden con consultas cortas sobre marts.
- [ ] Cada integrante puede decir qué representa una fila de cada tabla final.

## 5. Calidad de datos (3 pts)
- [x] Más de 5 tests (unique, not_null, relationships, accepted_values, rangos, frescura).
- [x] Corren solos dentro de `dbt build` en el DAG; si fallan, la corrida queda en rojo.
- [ ] Completa la tabla "Problemas encontrados en la fuente" del README con datos reales.
- [ ] **Demo útil:** rompe un dato a propósito (p. ej. `update raw...` o un test) y muestra que el test avisa.

## 6. Orquestación (2 pts)
- [x] DAG con dependencias claras, schedule diario, reintentos, parámetros por fecha (`ds`).
- [x] Backfill posible (`airflow dags backfill`, `scripts/backfill.sh`).
- [ ] **Pruébalo:** deja el DAG activo un par de días (o corre un backfill de 3 días) antes de la demo.

## 7. Código y reproducibilidad (2 pts)
- [x] README con diagrama, requisitos y pasos; dependencias fijadas; cero credenciales.
- [ ] **Commits frecuentes de TODO el equipo** (la rúbrica lo mira): reparte tareas y haz commits desde cada cuenta.
- [ ] Pide a alguien de otro grupo que lo levante solo con el README.

## 8. Presentación y demo (2 pts)
- [ ] Ensayo completo al menos una vez (guion en `docs/guion_demo.md`).
- [ ] Plan B si falla el internet: datos ya descargados en `data/raw` + capturas + `reload-raw`.
