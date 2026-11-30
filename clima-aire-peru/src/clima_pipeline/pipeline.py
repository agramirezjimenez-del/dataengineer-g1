"""CLI del pipeline.

Ejemplos:
  python -m clima_pipeline.pipeline daily --date 2026-11-29
  python -m clima_pipeline.pipeline range --start 2025-01-01 --end 2025-03-31
  python -m clima_pipeline.pipeline backfill --years 5
  python -m clima_pipeline.pipeline reload-raw
"""
from __future__ import annotations

import argparse
import logging
from datetime import date, timedelta

from . import config
from .extract import build_session, chunk_windows, extract_window
from .load import load_window, reload_all_from_disk

SOURCES = ("archive", "air_quality")
log = logging.getLogger("clima_pipeline")


def run_window(source: str, city_id: str, start: date, end: date, skip_existing: bool = False) -> None:
    extract_window(source, city_id, start, end, skip_existing=skip_existing)
    load_window(source, city_id, start, end)


def run_daily(logical_date: date) -> None:
    """Carga incremental: un dia (fecha logica - lag). Re-ejecutarla no duplica nada."""
    target = logical_date - timedelta(days=config.ARCHIVE_LAG_DAYS)
    session = build_session()
    for source in SOURCES:
        for city_id in config.CITIES:
            extract_window(source, city_id, target, target, session=session)
            load_window(source, city_id, target, target)


def run_backfill(years: int, chunk_days: int = 90) -> None:
    """Historico: ventanas de 90 dias. Reanudable: si ya existe el archivo no vuelve a pedirlo."""
    end = date.today() - timedelta(days=config.ARCHIVE_LAG_DAYS)
    start = end - timedelta(days=365 * years)
    session = build_session()
    for s, e in chunk_windows(start, end, chunk_days):
        for source in SOURCES:
            for city_id in config.CITIES:
                extract_window(source, city_id, s, e, session=session, skip_existing=True)
                load_window(source, city_id, s, e)


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)

    d = sub.add_parser("daily")
    d.add_argument("--date", type=date.fromisoformat, default=date.today())

    r = sub.add_parser("range")
    r.add_argument("--start", type=date.fromisoformat, required=True)
    r.add_argument("--end", type=date.fromisoformat, required=True)

    b = sub.add_parser("backfill")
    b.add_argument("--years", type=int, default=5)

    sub.add_parser("reload-raw")

    a = p.parse_args()
    if a.cmd == "daily":
        run_daily(a.date)
    elif a.cmd == "range":
        for s, e in chunk_windows(a.start, a.end, 90):
            for source in SOURCES:
                for city_id in config.CITIES:
                    run_window(source, city_id, s, e)
    elif a.cmd == "backfill":
        run_backfill(a.years)
    elif a.cmd == "reload-raw":
        log.info("Archivos recargados: %d", reload_all_from_disk())


if __name__ == "__main__":
    main()
