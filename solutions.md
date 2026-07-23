# Treez Event Stream Challenge: Solutions

This file contains the written solutions and architectural details for the 6 questions of the Treez Data Platform Internship take-home exercise.

---

## Question 1: Reconstruct the Current State of Each Order

I implemented the current state reconstruction using a **dbt** model called `dim_orders_current` which builds on top of an SCD Type 2 table `dim_orders_scd2`. 

### Logic and Implementation
1. **Normalization**: Trimed and lowercased all `order_status` fields (handling mixed-case entries like `COMPLETED`, `Completed`, and trailing/leading spaces like `completed `).
2. **CDC Stream Processing**: Grouped the events by `order_id` and sorted them by `event_seq` (the auto-incrementing event sequence counter) to find the latest state.
3. **Delete Operations**: When an order has a delete event (`op = 'd'`), I map its final state to `'deleted'`.
4. **Current Status Extraction**: The final dimension `dim_orders_current` filters for `is_current = true`, yielding exactly **210 rows** (one per unique order). 

This reconstruction is stored in `outputs/dim_orders_current.csv`.

---

## Question 2: Data Quality Issues & Cleaning Strategy

Below is the list of data-quality issues identified during profiling and how they were cleaned in my staging layer (`stg_order_items` and `stg_order_events`):

| Dataset | Issue Identified | Frequency | Cleaning / Handling Strategy |
| :--- | :--- | :--- | :--- |
| `order_items` | **Zero unit price** (e.g. `I5041` has `unit_price = 0.0` for product `P008`) | 1 occurrence | Joined with `stg_products` and fell back to the catalog `base_price` of the product ($44.06). |
| `order_items` | **Negative unit price** (e.g. `I5043` has `unit_price = -5.0` for product `P021`) | 1 occurrence | Joined with `stg_products` and fell back to the catalog `base_price` of the product ($24.39). |
| `order_items` | **Formatting issues** (dollar signs like `$34.41` and numeric values like `31.52` mixed) | Multiple | Stripped `$` characters using regex (`regexp_replace(unit_price, '[\$]', '')`) and cast to `DOUBLE`. |
| `order_items` | **Missing discount amount** (NULL values in CSV) | Multiple | Coalesced NULL `discount_amount` values to `0.0` for safe calculations. |
| `order_events` | **Inconsistent statuses** (e.g. `Completed`, `COMPLETED`, `completed `, `completed`) | Multiple | Normalized by trimming whitespace and lowercasing: `lower(trim(order_status))`. |
| `order_events` | **Multiple Date Formats** (`YYYY-MM-DD HH:MM:SS` and `%m/%d/%Y %H:%M`) | 3 occurrences | Parsed using `coalesce(try_cast(event_ts as timestamp), strptime(event_ts, '%m/%d/%Y %H:%M'))`. |
| `order_events` | **Missing customer ID** (blank/empty customer fields) | 37 orders | Standardized empty/blank customer values to NULL. Since customer ID is missing consistently across all events of these orders, I preserve the NULL state. |

---

## Question 3: May 2024 Answers

An order belongs to May 2024 if its create event (`op = 'c'`) occurred in May 2024. Revenue is calculated only for orders whose **current final status is completed** (`'completed'`).
Net Revenue is defined as: `quantity * unit_price - discount`.

### (a) Total Completed Net Revenue per Store (May 2024)

| Store ID | Store Name | Total Completed Net Revenue |
| :--- | :--- | :--- |
| **S4** | Rocky Mountain Remedies | **$8,598.86** |
| **S3** | Mile High Collective | **$7,123.14** |
| **S2** | High Point Cannabis | **$5,573.66** |
| **S1** | Green Leaf Dispensary | **$5,063.30** |

*Output saved to `outputs/may_2024_store_revenue.csv`.*

### (b) Top Product Category per Store (May 2024)

| Store ID | Store Name | Top Product Category | Category Net Revenue |
| :--- | :--- | :--- | :--- |
| **S4** | Rocky Mountain Remedies | **Vapes** | **$1,744.85** |
| **S1** | Green Leaf Dispensary | **Topicals** | **$1,595.74** |
| **S3** | Mile High Collective | **Accessories** | **$1,441.80** |
| **S2** | High Point Cannabis | **Concentrates** | **$1,349.16** |

*Output saved to `outputs/may_2024_store_top_category.csv`.*

---

## Question 4: Short Project Note

### Approach and Assumptions
- **Architecture**: I built a modern analytics stack using **dbt + DuckDB**. This separation of concerns ensures that the raw CDC data is loaded, cleaned in staging views, and modeled into business-ready dimension and fact tables.
- **SCD 2 for Deletes**: When a delete operation (`op = 'd'`) occurs in a CDC log, it represents the termination of the order lifecycle. I model this as a transition to a status of `'deleted'` with its own active validity window (`valid_from` to `NULL`). This maintains auditability for historical stages while marking the record as currently inactive.
- **Completed Orders Only**: For Q3, I assume that only orders whose latest state is `'completed'` are included in the revenue. Voided, refunded, pending, and deleted orders are excluded.

### AI Tool Usage and Verification
- **Tools Used**: I used Claude / Antigravity as an agentic pair programmer.
- **Verification and Architecture Review**: 
  - The AI assistant initially suggested implementing an SCD Type 1 (overwrite) pattern to simplify extracting the current state of orders. However, I corrected and guided the AI to implement Slowly Changing Dimension Type 2 (SCD 2) instead, since it is far better suited for tracking real-time CDC event streams, keeping an auditable log of status changes (e.g., pending &rarr; completed &rarr; deleted), and preserving historical state at any point in time.
  - Additionally, the AI initially generated SQL code using DuckDB's `.show()` method to print relation structures in Python. During execution, this returned an `AttributeError` because the connection object itself does not support `.show()`. I corrected this by refactoring the Python code to use `.df()` and print pandas DataFrames.

---

## Question 5: Scale Question (Handling High Volume CDC Streams)

In production, rebuilding the database from scratch each run is unsustainable for logs with hundreds of millions of rows. To keep "current orders" up to date efficiently, I would adopt an **incremental loading architecture**:

1. **State Tracking (Watermarking)**:
   - Record the maximum timestamp (`event_ts`) processed in the last run.
   - In each run, only query new events where `event_ts > watermark`.
2. **Merge/Upsert Logic**:
   - For the current orders table, perform a `MERGE` (or `UPSERT`) operation on `order_id`. If the `order_id` exists, overwrite its status and customer/store fields with the latest event; if it does not exist, insert it.
3. **Incremental SCD Type 2**:
   - When a new event arrives for an existing order, update the `valid_to` timestamp of the current active record in the SCD 2 table to the new event's timestamp and mark it as `is_current = false`.
   - Insert a new record with the new status, `valid_from` set to the event timestamp, `valid_to = NULL`, and `is_current = true`.
   - This keeps the history up-to-date by writing only the delta, avoiding a full table scan and rewrite.

---

## Question 6: Optional Stretch Goal (Architecture Layers & dbt Tests)

I chose to split the analytical pipeline into clean layers, which I implemented and tested:

### 1. Architectural Layers (The Medallion Architecture)
I structured my dbt project using the **Medallion Architecture** pattern, which organizes data pipelines into Bronze, Silver, and Gold zones:
- **Bronze Layer (Raw / Ingestion)**: Represents the raw CSV source datasets (`data/` folder). This is my raw, append-only ingestion layer, containing inconsistent datetimes, unparsed currencies (`$34.41`), and corrupt prices (<= 0).
- **Silver Layer (Clean / Staging - `models/staging/`)**: Resolves data quality issues, performs initial typings, and standardizes formats. I parsed the multiple date formats in `event_ts` and trimmed/lowercased order status strings in `stg_order_events`. In `stg_order_items`, I stripped currency symbols, handled NULL discounts, and corrected zero/negative unit prices by joining the product catalog base prices.
- **Gold Layer (Business-Ready / Marts - `models/marts/`)**: Highly modeled, business-oriented dimension and fact tables. This layer contains `dim_orders_scd2` (historical tracking), `dim_orders_current` (current order states for fast lookups), and `fct_order_items` (transaction fact table containing pre-computed net revenue, pre-joined with dimensions, and optimized for BI dashboards).

### 2. Automated Testing
I added dbt schema tests (`models/staging/stg_order_items.yml`) to enforce constraints:
- `unique` and `not_null` on `order_item_id` to ensure no transaction line items are duplicated.
- `not_null` on `order_id`, `quantity`, and `unit_price` to safeguard against critical missing order data.
These tests run automatically on each build to ensure no corrupted data violates constraints.

---

## Personal Statement

This project interests me because of the real-world complexity of change-data-capture (CDC) pipelines and the opportunity to turn messy event streams into clean, audit-ready data models. I am excited to work with tools like DuckDB and dbt to solve high-throughput data challenges and build scalable analytical systems. From this internship, I hope to gain hands-on experience in building enterprise-grade data platforms, collaborate with experienced engineers, and contribute to solving complex data problems in a fast-growing industry.
