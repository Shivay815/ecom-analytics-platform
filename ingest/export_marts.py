"""Export dashboard-facing marts to parquet for the Streamlit hub.

The hub (github.com/Shivay815/portfolio-hub) reads these artifacts over
HTTPS, so the dashboard serves real pipeline output without needing
warehouse credentials.
"""

from __future__ import annotations

from pathlib import Path

import duckdb

REPO_ROOT = Path(__file__).resolve().parents[1]
DB_PATH = REPO_ROOT / "warehouse" / "olist.duckdb"
OUT_DIR = REPO_ROOT / "hub_data"

EXPORTS = {
    "agg_monthly_kpis": "select * from main_marts.agg_monthly_kpis order by order_month",
    "agg_cohort_retention": "select * from main_marts.agg_cohort_retention",
    "category_revenue": """
        select category, sum(total_revenue) as revenue, sum(times_sold) as units
        from main_marts.dim_products
        group by category
        order by revenue desc
    """,
    "ltv_by_state": """
        select
            state,
            count(*) as customers,
            avg(ltv) as avg_ltv,
            avg(avg_order_value) as avg_order_value,
            avg(case when is_repeat_customer then 1.0 else 0.0 end) as repeat_rate
        from main_marts.fct_customer_ltv
        group by state
        order by customers desc
    """,
}

if __name__ == "__main__":
    OUT_DIR.mkdir(exist_ok=True)
    con = duckdb.connect(str(DB_PATH), read_only=True)
    for name, sql in EXPORTS.items():
        out = OUT_DIR / f"{name}.parquet"
        con.execute(f"copy ({sql}) to '{out}' (format parquet)")
        rows = con.execute(f"select count(*) from ({sql})").fetchone()[0]
        print(f"✓ {out.name:<28} {rows:>6,} rows  {out.stat().st_size/1024:,.0f} KB")
    con.close()
