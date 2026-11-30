#!/usr/bin/env bash
# Backfill de 5 años (reto extra). Es reanudable: si se corta, vuelve a correrlo y salta lo ya descargado.
set -euo pipefail

docker compose exec airflow bash -c "
  cd /opt/airflow &&
  python -m clima_pipeline.pipeline backfill --years 5 &&
  cd dbt &&
  /home/airflow/dbt_venv/bin/dbt seed --profiles-dir . &&
  /home/airflow/dbt_venv/bin/dbt build --profiles-dir .
"
