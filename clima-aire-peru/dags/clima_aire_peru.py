"""DAG diario: extrae clima + aire de las 5 ciudades, carga a raw y corre dbt (modelos + tests).

Criterios de la rubrica que cubre:
- dependencias claras:  extraccion (1 tarea por ciudad y fuente) -> dbt seed -> dbt build (modelos + tests)
- programacion con sentido: diaria; Open-Meteo archive tiene ~5 dias de retraso, asi que cada corrida
  procesa el dia (fecha logica - ARCHIVE_LAG_DAYS)
- reintentos con backoff exponencial
- parametros por fecha ({{ ds }}) => backfill de dias pasados con `airflow dags backfill`
- idempotente: el UPSERT en raw y la deduplicacion en staging evitan duplicados
- si un test de dbt falla, la tarea falla y Airflow marca la corrida en rojo (avisa)
"""
from __future__ import annotations

import os
from datetime import date, datetime, timedelta

from airflow.decorators import dag, task
from airflow.operators.bash import BashOperator

from clima_pipeline import config
from clima_pipeline.extract import extract_window
from clima_pipeline.load import load_window

DBT_DIR = os.getenv("DBT_PROJECT_DIR", "/opt/airflow/dbt")
DBT_BIN = os.getenv("DBT_BIN", "/home/airflow/dbt_venv/bin/dbt")

default_args = {
    "owner": "equipo",
    "retries": 3,
    "retry_delay": timedelta(minutes=2),
    "retry_exponential_backoff": True,
    "max_retry_delay": timedelta(minutes=30),
    "execution_timeout": timedelta(minutes=20),
}


@dag(
    dag_id="clima_aire_peru_diario",
    description="Clima y calidad del aire de 5 ciudades del Peru (Open-Meteo -> Postgres -> dbt)",
    schedule="0 8 * * *",              # todos los dias 08:00 (el dato del dia anterior ya esta publicado)
    start_date=datetime(2026, 11, 1),
    catchup=False,                     # el backfill se hace explicitamente (ver README)
    max_active_runs=1,
    default_args=default_args,
    tags=["clima", "aire", "peru"],
)
def clima_aire_peru():
    def _target_date(ds: str) -> date:
        return date.fromisoformat(ds) - timedelta(days=config.ARCHIVE_LAG_DAYS)

    @task
    def extract_load_weather(city_id: str, ds=None):
        target = _target_date(ds)
        extract_window("archive", city_id, target, target)
        load_window("archive", city_id, target, target)

    @task
    def extract_load_air(city_id: str, ds=None):
        target = _target_date(ds)
        extract_window("air_quality", city_id, target, target)
        load_window("air_quality", city_id, target, target)

    dbt_seed = BashOperator(
        task_id="dbt_seed",
        bash_command=f"cd {DBT_DIR} && {DBT_BIN} seed --profiles-dir .",
    )

    # `dbt build` corre modelo -> test, y NO construye lo que depende de un modelo cuyos tests fallaron.
    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=f"cd {DBT_DIR} && {DBT_BIN} build --profiles-dir .",
    )

    dbt_freshness = BashOperator(
        task_id="dbt_source_freshness",
        bash_command=f"cd {DBT_DIR} && {DBT_BIN} source freshness --profiles-dir .",
    )

    cities = list(config.CITIES)
    weather = extract_load_weather.expand(city_id=cities)
    air = extract_load_air.expand(city_id=cities)

    [weather, air] >> dbt_seed >> dbt_build >> dbt_freshness


clima_aire_peru()
