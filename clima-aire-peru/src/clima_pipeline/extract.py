"""Extraccion desde Open-Meteo.

Robustez (criterio 2 de la rubrica):
- timeout en cada request
- reintentos con backoff exponencial ante 429 / 5xx / errores de red
- respeta el header Retry-After cuando la API limita la tasa
- el dato crudo se guarda en disco TAL CUAL llego (capa raw), sin transformar
- guardar el mismo (fuente, ciudad, ventana) dos veces sobrescribe el mismo archivo: idempotente
"""
from __future__ import annotations

import json
import logging
import time
from datetime import date, timedelta
from pathlib import Path

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

from . import config

log = logging.getLogger(__name__)


def build_session() -> requests.Session:
    retry = Retry(
        total=config.HTTP_MAX_RETRIES,
        backoff_factor=2,  # 0s, 2s, 4s, 8s, 16s...
        status_forcelist=(429, 500, 502, 503, 504),
        allowed_methods=("GET",),
        respect_retry_after_header=True,
        raise_on_status=False,
    )
    session = requests.Session()
    session.mount("https://", HTTPAdapter(max_retries=retry))
    session.headers.update({"User-Agent": "clima-aire-peru-curso/1.0"})
    return session


def fetch_json(session: requests.Session, url: str, params: dict) -> dict:
    resp = session.get(url, params=params, timeout=config.HTTP_TIMEOUT_SECONDS)
    if resp.status_code >= 400:
        # Open-Meteo devuelve {"error": true, "reason": "..."} en el body
        raise RuntimeError(f"Open-Meteo {resp.status_code} para {url}: {resp.text[:300]}")
    data = resp.json()
    if isinstance(data, dict) and data.get("error"):
        raise RuntimeError(f"Open-Meteo reporto error: {data.get('reason')}")
    return data


def raw_path(source: str, city_id: str, start: date, end: date) -> Path:
    return config.RAW_DATA_DIR / source / f"city_id={city_id}" / f"{start}_{end}.json"


def _params(source: str, city: config.City, start: date, end: date) -> tuple[str, dict]:
    common = {
        "latitude": city.latitude,
        "longitude": city.longitude,
        "start_date": start.isoformat(),
        "end_date": end.isoformat(),
        "timezone": config.TIMEZONE,
    }
    if source == "archive":
        return config.ARCHIVE_URL, {**common, "daily": ",".join(config.WEATHER_DAILY_VARS)}
    if source == "air_quality":
        return config.AIR_QUALITY_URL, {**common, "hourly": ",".join(config.AIR_HOURLY_VARS)}
    raise ValueError(f"fuente desconocida: {source}")


def clamp_window(source: str, start: date, end: date) -> tuple[date, date] | None:
    """La calidad del aire no existe antes de AIR_QUALITY_MIN_DATE: recorta o descarta."""
    if source == "air_quality":
        start = max(start, config.AIR_QUALITY_MIN_DATE)
    if start > end:
        return None
    return start, end


def extract_window(
    source: str,
    city_id: str,
    start: date,
    end: date,
    session: requests.Session | None = None,
    skip_existing: bool = False,
) -> Path | None:
    """Descarga una ventana y la deja en data/raw. Devuelve la ruta (o None si no aplica)."""
    window = clamp_window(source, start, end)
    if window is None:
        log.info("[%s/%s] ventana %s..%s fuera de rango, se omite", source, city_id, start, end)
        return None
    start, end = window

    path = raw_path(source, city_id, start, end)
    if skip_existing and path.exists():
        log.info("[%s/%s] ya existe %s, se omite", source, city_id, path.name)
        return path

    session = session or build_session()
    url, params = _params(source, config.CITIES[city_id], start, end)
    payload = fetch_json(session, url, params)

    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(payload), encoding="utf-8")
    tmp.replace(path)  # escritura atomica: nunca queda un archivo a medias
    log.info("[%s/%s] guardado %s", source, city_id, path)
    time.sleep(config.REQUEST_PAUSE_SECONDS)
    return path


def chunk_windows(start: date, end: date, days: int) -> list[tuple[date, date]]:
    """Parte [start, end] en ventanas de maximo `days` dias, sin solaparse."""
    if days < 1:
        raise ValueError("days debe ser >= 1")
    windows, cur = [], start
    while cur <= end:
        nxt = min(cur + timedelta(days=days - 1), end)
        windows.append((cur, nxt))
        cur = nxt + timedelta(days=1)
    return windows
