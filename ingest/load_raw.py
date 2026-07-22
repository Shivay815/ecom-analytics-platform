"""Extract-Load: fetch the Olist e-commerce dataset and load it into DuckDB.

Idempotent: re-running replaces the raw tables atomically. The download is
cached under data/raw/ — pass --refresh to force a re-download.

Source: public GitHub mirror of the Kaggle "Brazilian E-Commerce Public
Dataset by Olist" (100k real orders, 2016-2018, CC BY-NC-SA 4.0).
"""

from __future__ import annotations

import argparse
import sys
import tarfile
import time
import urllib.request
from pathlib import Path

import duckdb

MIRROR_URL = (
    "https://codeload.github.com/spdrio/"
    "Brazilian-E-Commerce-Public-Dataset-by-Olist/tar.gz/refs/heads/master"
)

REPO_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = REPO_ROOT / "data" / "raw"
DEFAULT_DB = REPO_ROOT / "warehouse" / "olist.duckdb"

# file name -> (raw table name, minimum expected rows after CSV parsing)
EXPECTED = {
    "olist_customers_dataset.csv": ("customers", 99_000),
    "olist_order_items_dataset.csv": ("order_items", 112_000),
    "olist_order_payments_dataset.csv": ("order_payments", 103_000),
    "olist_order_reviews_dataset.csv": ("order_reviews", 98_000),
    "olist_orders_dataset.csv": ("orders", 99_000),
    "olist_products_dataset.csv": ("products", 32_000),
    "olist_sellers_dataset.csv": ("sellers", 3_000),
    "product_category_name_translation.csv": ("category_translation", 70),
}


def download(refresh: bool) -> None:
    if not refresh and all((RAW_DIR / f).exists() for f in EXPECTED):
        print(f"✓ using cached CSVs in {RAW_DIR}")
        return
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    archive = RAW_DIR / "olist.tar.gz"
    print(f"↓ downloading dataset from mirror …")
    urllib.request.urlretrieve(MIRROR_URL, archive)
    with tarfile.open(archive) as tar:
        for member in tar.getmembers():
            name = Path(member.name).name
            if name in EXPECTED:
                member.name = name  # flatten
                tar.extract(member, RAW_DIR)
    archive.unlink()
    missing = [f for f in EXPECTED if not (RAW_DIR / f).exists()]
    if missing:
        sys.exit(f"✗ archive did not contain expected files: {missing}")
    print(f"✓ extracted {len(EXPECTED)} CSVs to {RAW_DIR}")


def load(db_path: Path) -> None:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(db_path))
    con.execute("CREATE SCHEMA IF NOT EXISTS raw")
    started = time.perf_counter()
    for filename, (table, min_rows) in EXPECTED.items():
        csv_path = RAW_DIR / filename
        con.execute(
            f"""
            CREATE OR REPLACE TABLE raw.{table} AS
            SELECT *, current_timestamp AS _loaded_at
            FROM read_csv_auto(?, header = true)
            """,
            [str(csv_path)],
        )
        rows = con.execute(f"SELECT count(*) FROM raw.{table}").fetchone()[0]
        if rows < min_rows:
            sys.exit(
                f"✗ ingestion contract violated: raw.{table} has {rows:,} rows, "
                f"expected >= {min_rows:,}"
            )
        print(f"✓ raw.{table:<22} {rows:>8,} rows")
    elapsed = time.perf_counter() - started
    print(f"✓ loaded 8 tables in {elapsed:.1f}s → {db_path}")
    con.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help="DuckDB path")
    parser.add_argument("--refresh", action="store_true", help="force re-download")
    args = parser.parse_args()
    download(args.refresh)
    load(args.db)
