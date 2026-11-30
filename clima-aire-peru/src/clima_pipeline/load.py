"""Carga del dato crudo a Postgres (schema raw) con UPSERT => idempotente."""
from __future__ import annotations

import json
import logging
from datetime import date
from pathlib import Path

import psycopg2
from psycopg2.extras import Json

from . import config
from .extract import raw_path

log = logging.getLogger(__name__)

UPSERT_SQL = """
INSERT INTO raw.open_meteo_payloads (source, city_id, window_start, window_end, payload, ingested_at)
VALUES (%s, %s, %s, %s, %s, now())
ON CONFLICT (source, city_id, window_start, window_end)
DO UPDATE SET payload = EXCLUDED.payload, ingested_at = now();
"""


def load_file(path: Path, source: str, city_id: str, start: date, end: date) -> None:
    payload = json.loads(path.read_text(encoding="utf-8"))
    with psycopg2.connect(**config.warehouse_dsn()) as conn, conn.cursor() as cur:
        cur.execute(UPSERT_SQL, (source, city_id, start, end, Json(payload)))
    log.info("[%s/%s] cargado %s..%s en raw", source, city_id, start, end)


def load_window(source: str, city_id: str, start: date, end: date) -> None:
    # extract_window puede haber recortado la ventana (calidad del aire), buscamos el archivo real
    from .extract import clamp_window

    window = clamp_window(source, start, end)
    if window is None:
        return
    s, e = window
    load_file(raw_path(source, city_id, s, e), source, city_id, s, e)


def reload_all_from_disk() -> int:
    """Reprocesa TODO lo que hay en data/raw hacia Postgres sin llamar otra vez a la API.
    Util si se borra la base o si cambias algo en la capa raw."""
    n = 0
    for f in sorted(config.RAW_DATA_DIR.glob("*/city_id=*/*.json")):
        source = f.parent.parent.name
        city_id = f.parent.name.split("=", 1)[1]
        start_s, end_s = f.stem.split("_")
        load_file(f, source, city_id, date.fromisoformat(start_s), date.fromisoformat(end_s))
        n += 1
    return n
