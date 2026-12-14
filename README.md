# Online Retail Data Platform

A data pipeline for an online retail company. It extracts from a read-only PostgreSQL source (`shop` schema on Supabase), loads into a local PostgreSQL warehouse, and models a star schema with dbt.

## Architecture

```mermaid
flowchart LR
    A[(Source DB<br/>Supabase Postgres<br/>schema shop, read-only)] -->|Python extract and load<br/>full + incremental| B[(Warehouse: staging<br/>raw copies)]
    B -->|dbt staging models<br/>clean and standardise| C[(analytics_stg<br/>stg_ views)]
    C -->|dbt marts| D[(Warehouse: analytics<br/>star schema)]
    D --> E[SQL analysis<br/>5 business questions]
```

| Schema | Contents |
|---|---|
| `staging` | Raw copies of the 7 source tables, plus `etl_watermark` |
| `analytics_stg` | dbt cleaning views (`stg_*`) |
| `analytics` | Star schema: 3 dimensions, 2 facts |

## Extraction approach: Python

I chose Python over Airbyte because [[your reason, for example: it gives full control over watermarks, chunked reads, retries and logging, and more Python practice]].

How it works:
- **Full load** (truncate and reload in one transaction): `categories`, `products`.
- **Incremental load** using `updated_at`: `customers`, `addresses`, `orders`, `order_items`, `payments`.
- **Watermark:** the newest `updated_at` loaded is stored in `staging.etl_watermark`, saved in the same transaction as the data, so a failed run can never skip rows. It is capped at the current time because the source contains future-dated rows.
- **No duplicates:** loads use `INSERT ... ON CONFLICT (primary key) DO UPDATE`, so re-running is safe.
- **Chunked reads:** rows stream from the source in batches of 5,000 using a server-side cursor.
- **Retries:** connection errors are retried 3 times with a 5 second wait.
- **Logging:** every run writes start, end, rows read, rows loaded and errors to `logs/pipeline_<date>.log`.

## Warehouse model

**Grain.** `fact_order_items`: one row per order line item. `fact_payments`: one row per payment attempt.

**Design decision.** [[paste your design decision paragraph from docs/warehouse_erd.md]]

Another decision: duplicate customer records (same email) are merged into the earliest `customer_id` in dbt, and their orders are remapped to it, so customer counts and lifetime values are correct.

[[paste the mermaid ERD block from docs/warehouse_erd.md here]]

Full notes: [docs/warehouse_erd.md](docs/warehouse_erd.md).

## How to run

Prerequisites: Python 3.13+, PostgreSQL running locally, read-only credentials for the source.

```powershell
git clone <repo-url>
cd retail-data-platform
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env      # then fill in the values

# create the warehouse (once)
psql -U postgres -c "CREATE DATABASE retail_dw;"
psql -U postgres -d retail_dw -f sql/warehouse_ddl.sql

# extract and load
python src/main.py                 # all tables
python src/main.py orders          # one table

# transform and test
python run_dbt.py build            # seed + models + tests
python run_dbt.py docs generate

# analysis
psql -U postgres -d retail_dw -f sql/analysis_queries.sql
```

`run_dbt.py` runs dbt through Python and loads `.env`. It exists because Windows Application Control blocked `dbt.exe` on my machine. On other machines `dbt build` from `dbt_project/` works too, with the `WAREHOUSE_DB_*` variables set.

## Reliability evidence

**Counts after a full run (source = staging):**

| Table | Rows |
|---|---|
| categories | 8 |
| products | 48 |
| customers | 310 |
| addresses | 465 |
| orders | 1,500 |
| order_items | 3,651 |
| payments | 1,583 |

**Re-run:** a second run leaves every count unchanged. [[paste the two compare_counts outputs]]

**Incremental:** [[paste the second-run log lines showing small row counts and since=...]]

**Failure and recovery.** I pointed the warehouse at a wrong port to simulate a dropped connection:

```
[[paste the retry warnings, the "failed after 3 attempts" error and the FAILURES line]]
```

After restoring the port, the same command succeeded:

```
[[paste the success log line]]
```

## Data quality

[[N]] problems found and handled in dbt (duplicate customers, inconsistent order status, invalid quantities, orphan-like empty orders, future-dated orders and others). See [docs/data_quality.md](docs/data_quality.md).

## dbt

- 7 sources, 7 staging models, 5 marts (3 dimensions, 2 facts), 1 seed (`state_region`)
- Incremental model: `fact_order_items`
- 38 tests, all passing, including `unique`, `not_null`, `relationships`, `accepted_values` and a custom revenue reconciliation test

![dbt lineage graph](docs/lineage_graph.png)

## SQL analysis

Five business questions, each with a one-line interpretation: [sql/analysis_queries.sql](sql/analysis_queries.sql).

## Project structure

```
src/            extract, load, logging, retry, main
sql/            warehouse DDL, exploration and analysis queries
dbt_project/    sources, staging models, marts, seed, tests
docs/           ERD, data quality report, lineage graph
tests/          connection and count-comparison checks
logs/           run logs (git-ignored)
```

`sql/dev_mock_source.sql` is a development fixture I used to test the pipeline while source credentials were pending. It is not part of the pipeline.
