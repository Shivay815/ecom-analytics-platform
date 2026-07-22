.PHONY: setup load build test lint export all clean

DBT_FLAGS := --project-dir dbt --profiles-dir dbt

setup:            ## install deps + dbt packages
	pip install -r requirements.txt
	dbt deps $(DBT_FLAGS)

load:             ## extract-load Olist data into DuckDB
	python ingest/load_raw.py

build:            ## run + test all dbt models
	dbt deps $(DBT_FLAGS)
	dbt build $(DBT_FLAGS)

test:             ## dbt tests only
	dbt test $(DBT_FLAGS)

lint:             ## lint all model SQL
	sqlfluff lint dbt/models

export:           ## export marts to parquet for the Streamlit hub
	python ingest/export_marts.py

all: load build export

clean:
	rm -rf warehouse data/raw dbt/target dbt/dbt_packages hub_data
