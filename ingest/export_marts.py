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

# Money columns are cast to double: parquet decimals load as Python Decimal
# objects in pandas, which breaks float arithmetic in the dashboard.
EXPORTS = {
    "agg_monthly_kpis": """
        select
            order_month,
            orders,
            cast(revenue as double) as revenue,
            cast(avg_order_value as double) as avg_order_value,
            unique_customers,
            cast(avg_review_score as double) as avg_review_score,
            cast(late_delivery_rate as double) as late_delivery_rate,
            cast(avg_delivery_days as double) as avg_delivery_days
        from main_marts.agg_monthly_kpis
        order by order_month
    """,
    "agg_cohort_retention": "select * from main_marts.agg_cohort_retention",
    "category_revenue": """
        select
            category,
            cast(sum(total_revenue) as double) as revenue,
            sum(times_sold) as units
        from main_marts.dim_products
        group by category
        order by revenue desc
    """,
    "ltv_by_state": """
        select
            state,
            count(*) as customers,
            cast(avg(ltv) as double) as avg_ltv,
            cast(avg(avg_order_value) as double) as avg_order_value,
            cast(
                avg(case when is_repeat_customer then 1.0 else 0.0 end) as double
            ) as repeat_rate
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
