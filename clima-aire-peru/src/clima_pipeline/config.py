"""Configuracion central. Todo lo sensible viene de variables de entorno (nunca del codigo)."""
import os
from dataclasses import dataclass
from datetime import date
from pathlib import Path

try:  # en docker las variables ya vienen del entorno
    from dotenv import load_dotenv

    load_dotenv()
except ImportError:
    pass


@dataclass(frozen=True)
class City:
    city_id: str
    name: str
    latitude: float
    longitude: float
    region: str


CITIES: dict[str, City] = {
    c.city_id: c
    for c in [
        City("lima", "Lima", -12.0464, -77.0428, "Costa central"),
        City("arequipa", "Arequipa", -16.4090, -71.5375, "Sierra sur"),
        City("cusco", "Cusco", -13.5319, -71.9675, "Sierra sur"),
        City("piura", "Piura", -5.1945, -80.6328, "Costa norte"),
        City("iquitos", "Iquitos", -3.7437, -73.2516, "Selva"),
    ]
}

TIMEZONE = "America/Lima"

ARCHIVE_URL = "https://archive-api.open-meteo.com/v1/archive"
AIR_QUALITY_URL = "https://air-quality-api.open-meteo.com/v1/air-quality"

WEATHER_DAILY_VARS = [
    "temperature_2m_max",
    "temperature_2m_min",
    "temperature_2m_mean",
    "precipitation_sum",
    "rain_sum",
]
AIR_HOURLY_VARS = ["pm2_5", "pm10", "nitrogen_dioxide", "ozone", "us_aqi"]

HTTP_TIMEOUT_SECONDS = 30
HTTP_MAX_RETRIES = 5
REQUEST_PAUSE_SECONDS = 0.5  # cortesia con la API gratuita

ARCHIVE_LAG_DAYS = int(os.getenv("ARCHIVE_LAG_DAYS", "5"))
AIR_QUALITY_MIN_DATE = date.fromisoformat(os.getenv("AIR_QUALITY_MIN_DATE", "2022-08-01"))

RAW_DATA_DIR = Path(os.getenv("RAW_DATA_DIR", "./data/raw"))


def warehouse_dsn() -> dict:
    return {
        "host": os.getenv("WAREHOUSE_HOST", "localhost"),
        "port": int(os.getenv("WAREHOUSE_PORT", "5433")),
        "dbname": os.environ["WAREHOUSE_DB"],
        "user": os.environ["WAREHOUSE_USER"],
        "password": os.environ["WAREHOUSE_PASSWORD"],
    }
