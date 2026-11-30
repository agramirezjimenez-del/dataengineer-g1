FROM apache/airflow:2.10.5-python3.11

USER airflow

# dbt va en su propio virtualenv para evitar conflictos de dependencias con Airflow.
RUN python -m venv /home/airflow/dbt_venv \
    && /home/airflow/dbt_venv/bin/pip install --no-cache-dir "dbt-core==1.8.*" "dbt-postgres==1.8.*"

COPY requirements-airflow.txt /tmp/requirements-airflow.txt
RUN pip install --no-cache-dir -r /tmp/requirements-airflow.txt
