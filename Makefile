.PHONY: setup load build test lint export all clean

DBT := dbt --project-dir dbt --profiles-dir dbt

setup:            ## install deps + dbt packages
	pip install -r requirements.txt
	$(DBT) deps

load:             ## extract-load Olist data into DuckDB
	python ingest/load_raw.py

build:            ## run + test all dbt models
	$(DBT) build

test:             ## dbt tests only
	$(DBT) test

lint:             ## lint all model SQL
	sqlfluff lint dbt/models

export:           ## export marts to parquet for the Streamlit hub
	python ingest/export_marts.py

all: load build export

clean:
	rm -rf warehouse data/raw dbt/target dbt/dbt_packages hub_data
