-- Se ejecuta una sola vez al crear el contenedor de Postgres.
CREATE SCHEMA IF NOT EXISTS raw;       -- dato crudo tal cual llego (JSON)
CREATE SCHEMA IF NOT EXISTS staging;   -- limpieza y tipado (dbt)
CREATE SCHEMA IF NOT EXISTS marts;     -- modelo final para responder preguntas (dbt)

-- Capa RAW: una fila por (fuente, ciudad, ventana de fechas).
-- La PK hace la carga idempotente: correr dos veces la misma ventana
-- actualiza la fila en vez de duplicarla.
CREATE TABLE IF NOT EXISTS raw.open_meteo_payloads (
    source        TEXT        NOT NULL CHECK (source IN ('archive', 'air_quality')),
    city_id       TEXT        NOT NULL,
    window_start  DATE        NOT NULL,
    window_end    DATE        NOT NULL,
    payload       JSONB       NOT NULL,
    ingested_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (source, city_id, window_start, window_end)
);

CREATE INDEX IF NOT EXISTS idx_raw_payloads_city ON raw.open_meteo_payloads (city_id, source);
