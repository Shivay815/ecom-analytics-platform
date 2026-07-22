# 📊 E-commerce Analytics Platform

**Live dashboard:** [shivanshu-analytics.streamlit.app/Analytics_Platform](https://shivanshu-analytics.streamlit.app/Analytics_Platform) · **Portfolio:** [shivanshu-analytics.vercel.app](https://shivanshu-analytics.vercel.app)

![CI](https://github.com/Shivay815/ecom-analytics-platform/actions/workflows/ci.yml/badge.svg)

End-to-end analytics engineering on 100k real e-commerce orders: raw CSVs →
ingestion contract → DuckDB/BigQuery warehouse → 17 layered dbt models →
78 automated tests → parquet artifacts → live Streamlit dashboard.

![Executive dashboard — live pipeline output](docs/dashboard-overview.png)

## TL;DR (30-second version)

A single governed source of truth for revenue, LTV, and delivery-performance
metrics that every consumer (dashboard, exports, ad-hoc SQL) reads identically.
**Measured on this repo: full pipeline (load → build → test → export) runs in
under 30 seconds locally and in CI on every push; 78 tests gate every merge; 0
test failures at head.**

## 1. Business Problem

Growth teams can't answer "what is our true customer LTV by acquisition
cohort?" when every spreadsheet computes 'revenue' differently (items only?
with freight? canceled orders?). This platform fixes the disagreement at the
root: one tested definition per metric, downstream consumers can only read
governed marts.

## 2. System Architecture

```mermaid
flowchart LR
    A[Olist dataset<br/>8 CSVs, 100k orders] -->|ingest/load_raw.py<br/>ingestion contract| B[(warehouse<br/>raw schema)]
    B -->|dbt: 8 staging views| C[staging<br/>rename · cast · dedupe]
    C -->|3 intermediate views| D[intermediate<br/>order-grain rollups]
    D -->|6 marts| E[marts<br/>fct_orders · fct_customer_ltv<br/>dim_customers · dim_products<br/>agg_monthly_kpis · agg_cohort_retention]
    E -->|ingest/export_marts.py| F[parquet artifacts]
    F --> G[Streamlit dashboard]
    H[GitHub Actions<br/>lint · build · 78 tests · freshness] -.gates.-> E
```

- **Warehouse duality**: `dev` target is local DuckDB (zero credentials — you
  can run everything after `git clone`); `prod` target is BigQuery. Models use
  dbt cross-database macros (`dbt.datediff`, `dbt.date_trunc`) and portable SQL
  (`max_by`, `qualify`), so the same code compiles on both.
- **Ingestion contract**: the loader refuses to replace raw tables if expected
  files are missing or row counts fall below floors — bad extracts fail loudly
  *before* they can poison the warehouse.
- **Exposure-declared consumer**: the dashboard is a dbt `exposure`, so
  `dbt docs` lineage shows exactly what breaks if a mart changes.

## 3. Engineering Decisions & Trade-offs

| Decision | Alternative considered | Why this |
|---|---|---|
| Incremental `fct_orders` (delete+insert on purchase-timestamp high-water mark) | Full refresh (simpler) | Measured locally: incremental run 0.44–0.59s vs 0.87–1.05s full refresh (~40% less) on 100k rows. Honest caveat: at this scale both are fast — the pattern is what matters; on BigQuery it's the difference between scanning a partition and scanning the table. delete+insert (not append) because order statuses mutate. |
| DuckDB dev target + BigQuery prod | BigQuery-only | Anyone can clone → run in minutes; CI needs zero secrets; reviewers don't need GCP accounts. Portability enforced by cross-db macros. |
| Parquet artifacts for the dashboard | Dashboard queries warehouse directly | Streamlit Community Cloud would need service-account keys in a third-party host; artifacts keep credentials out entirely and make dashboard reads instant. Trade-off: freshness is bounded by pipeline runs (nightly CI), acceptable for daily-grain KPIs. |
| `qualify row_number()` dedupe in staging | `distinct` / `group by` | Explicit tie-break ordering; identical semantics on DuckDB and BigQuery. |
| Late review deduped to one-per-order in staging | Handle duplicates downstream | The grain contract ("one review per order") is enforced once, at the boundary, and tested with `unique`. |

## 4. Data Quality & Testing

**78 data tests + 8 source-freshness checks, run in CI on every push and nightly.**

| Layer | What is enforced |
|---|---|
| Ingestion (`load_raw.py`) | Expected files present; per-table minimum row counts |
| Sources | Freshness SLA (warn 24h / error 48h on `_loaded_at`) |
| Staging | Keys `unique` + `not_null`; `accepted_values` on statuses & payment types; `relationships` back to orders; value-range contracts (prices ≥ 0, review scores 1–5, purchase dates in the dataset window) via `dbt-expectations` |
| Marts | Grain uniqueness on every mart; row-count anomaly bounds on `fct_orders`; `late_delivery_rate` bounded [0, 1]; retention bounded [0, 100] |

Cohort retention and LTV-by-state, straight from the marts:

![Cohort retention view](docs/dashboard-cohorts.png)

## 5. Verified Numbers (from this pipeline, at head)

- 96,478 delivered orders · R$15.42M gross revenue · 12.5-day avg delivery
- 93k+ unique customers · avg LTV R$165.65 · 3.04% repeat-purchase rate
- 17 models · 78 tests · 0 failures · full local pipeline < 30s

## 6. Run It Yourself

```bash
git clone https://github.com/Shivay815/ecom-analytics-platform
cd ecom-analytics-platform
python3 -m venv .venv && source .venv/bin/activate
make setup   # pip install + dbt deps
make load    # download dataset, enforce contract, load DuckDB
make build   # run all 17 models + 78 tests
make export  # write parquet artifacts for the dashboard
```

Verify: `make test` (tests only) · `make lint` (sqlfluff over all models).

Prod target: `dbt build --target prod` with `GCP_PROJECT` set (requires
`dbt-bigquery` and gcloud oauth).

## 7. Roadmap

- dbt model contracts (enforced column types) on marts
- `dbt docs` lineage site published via GitHub Pages
- Slim CI (`state:modified+`) once the model count justifies it
- Semantic-layer metric definitions (MetricFlow)

## Data & License

Code: MIT. Data: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
(CC BY-NC-SA 4.0) — 100k anonymized real orders, 2016–2018.
