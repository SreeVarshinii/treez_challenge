# Treez Event Stream Challenge: CDC Processing & Analytics

This repository contains a complete, production-grade analytics engineering solution using **dbt** and **DuckDB** to clean, process, and analyze a change-data-capture (CDC) event stream.

---

## 1. Why I Did SCD Type 2 for This Case

In a change-data-capture (CDC) stream, source systems emit event logs representing creates (`c`), updates (`u`), and deletes (`d`). I implemented a **Slowly Changing Dimension Type 2 (SCD 2)** pattern for the orders dataset because:
- **Historical Audit Trail**: Orders change states multiple times (e.g., from `pending` to `completed`, or to `refunded` or `deleted`). Overwriting these records (SCD Type 1) destroys historical context.
- **Time-Boundary Analytics**: SCD 2 models status transitions with active time boundaries (`valid_from` and `valid_to`), allowing point-in-time analytical joins. I can audit the state of any order at any historical moment (e.g. *"What was my order status distribution as of May 10th?"*).
- **Operational Metrics**: Tracking lifecycle states allows operations teams to calculate stage durations (e.g., average time to fulfill or refund orders).

---

## 2. Directory Layout & Contents

- **`data/`**: Raw CSV data sources:
  - `order_events.csv`: Append-only CDC stream containing creates, updates, and deletes.
  - `order_items.csv`: Transaction line items per order.
  - `products.csv`: Product catalog with base prices.
  - `stores.csv`: Metadata for stores.
- **`models/`**: DBT models:
  - **`staging/`**: Cleaned, typed views over raw CSV files:
    - `src_raw.yml`: External CSV data source configurations.
    - `stg_products.sql`: Catalog typing.
    - `stg_stores.sql`: Store metadata staging.
    - `stg_order_events.sql`: Standardized statuses and timestamp formats.
    - `stg_order_items.sql`: Corrected negative/zero unit prices and null discounts.
    - `stg_order_items.yml`: Automated schema tests for uniqueness and non-nullability constraints.
  - **`marts/`**: Fact and dimension tables:
    - `dim_orders_scd2.sql`: The main Slowly Changing Dimension (SCD Type 2) history table.
    - `dim_orders_current.sql`: Slice of the current active state of each order (one row per order).
    - `fct_order_items.sql`: Transaction-level fact table for line items with net revenue.
- **`outputs/`**: Folder containing processed database and CSV tables:
  - `treez_scd2.duckdb`: Compiled local DuckDB database.
  - `dim_orders_scd2.csv`: Exported SCD 2 order history table.
  - `dim_orders_current.csv`: Exported current order status dimension.
  - `fct_order_items.csv`: Cleaned fact table.
  - `may_2024_store_revenue.csv`: Answer for Q3(a) store completed net revenue.
  - `may_2024_store_top_category.csv`: Answer for Q3(b) store top categories.
- **`dbt_project.yml`**: DBT project configurations.
- **`profiles.yml`**: DBT adapter profile for DuckDB.
- **`analysis.ipynb`**: Jupyter Notebook containing connections and verification queries.
- **`solutions.md`**: Written answers, data quality profiling, and scaling details for all 6 questions.

---

## 3. How to Run the Project

1. **Activate Virtual Environment & Build dbt Models**:
   ```bash
   # Run from workspace root directory
   dbt build --profiles-dir .
   ```
   This will automatically compile staging views, materialise marts tables in DuckDB, and execute the schema tests.

2. **Run Analysis**:
   Open `analysis.ipynb` in your IDE and run all cells to connect to `outputs/treez_scd2.duckdb`, execute SQL queries, and inspect results.

---
