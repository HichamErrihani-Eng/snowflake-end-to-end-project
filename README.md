# ❄️ Snowflake End-to-End Data Pipeline — Namaste Mart

**A production-style Snowflake data engineering project: from raw CSV/JSON files to a trustworthy, query-ready star schema — fully automated, tested, secured, and documented.**

> Built by **Hicham Errihani** — Data Analyst & Data Engineer (Casablanca, Morocco)

---

## 🎯 Business Problem

Raw operational files (customers, products, orders, order items, clickstream events) arrive daily, but they are:
- **Unreliable** (duplicates, invalid emails, inconsistent statuses),
- **Unstructured** (mixing CSV and semi-structured JSON),
- **Hard to query** (no history, no star schema),
- **Insecure** (customer emails exposed to every analyst).

This project builds a **complete, automated data pipeline** in Snowflake that turns those messy files into clean, reliable, and secure data for business analytics — with no manual intervention.

---

## 🏗️ Architecture — Medallion Model
```
┌──────────────────────────────┐
CSV / JSON ──►│ @LANDING (Internal Stage) │
└──────────────┬───────────────┘
│ COPY INTO
▼
┌──────────────────────────────┐
│ RAW (Bronze) │
│ exact copy of source files │
│ + Streams (CDC, append-only)│
└──────────────┬───────────────┘
│ Streams + MERGE / INSERT
▼
┌──────────────────────────────┐
│ CLEAN (Silver) │
│ deduplicated • typed • valid │
└──────────────┬───────────────┘
│ Star schema + SCD Type 2
▼
┌──────────────────────────────┐
│ MARTS (Gold) │
│ FACT_SALES + Dimensions │
│ ready for BI & analytics │
└──────────────────────────────┘
```

---

## ⚙️ What This Project Covers

| Pillar | Highlights |
| :--- | :--- |
| **Ingest** | Internal stage, CSV & JSON file formats, `COPY INTO`, semi-structured `VARIANT` + `FLATTEN` |
| **Model** | Medallion architecture, deduplication, star schema, SCD Type 2 for customer history |
| **Automate** | Streams (CDC), task DAG (`T_LOAD_RAW → … → T_FACT_SALES`), Dynamic Tables with incremental refresh |
| **Trust & Serve** | 10 automated data quality checks (`DQ_CHECKS`), email masking policy, business-ready analytics |

---

## 🔄 Orchestration — Task DAG
```
T_LOAD_RAW (scheduled 6 AM)
├── T_CLEAN_SALES ───────────────┐
└── T_CLEAN_MASTER │
└── T_DIMENSIONS ──────────┴──► T_FACT_SALES
```

- **Load** new files from `@LANDING` into `RAW`
- **Clean** in parallel: sales branch and master-data branch
- **Build dimensions** (SCD2 for customers, SCD1 for products)
- **Rebuild the fact table** once both branches succeed

---

## 📜 Repository Structure

| File | Purpose |
| :--- | :--- |
| `01_setup.sql` | Role, warehouse, cost guardrail (resource monitor), database & schemas |
| `02_stages.sql` | File formats (`CSV_FF`, `JSON_FF`) and internal stage `@LANDING` |
| `03_load_raw.sql` | Load CSV/JSON files into RAW tables |
| `04_semi_structured.sql` | Explore JSON clickstream events (`VARIANT`, paths, `FLATTEN`) |
| `05_clean.sql` | Deduplicate, type and validate data in CLEAN |
| `06_star_schema.sql` | Build the star schema (`FACT_SALES`, dimensions) |
| `07_scd2.sql` | SCD Type 2 for `DIM_CUSTOMER` (full history) |
| `08_incremental.sql` | Incremental loads with streams and `MERGE` |
| `09_tasks.sql` | Task DAG orchestration |
| `10_dynamic_tables.sql` | Dynamic tables for auto-refreshed aggregates |
| `11_quality_security.sql` | Data quality checks & email masking policy |
| `12_serve.sql` | Business questions answered from the star schema |

---

## 🔐 Data Quality & Security

- **10 automated checks** (`DQ_CHECKS` view): orphan orders, missing items, duplicate IDs, negative amounts, future dates, invalid emails, SCD2 anomalies, fact/clean status sync…
- **Masking policy** on `DIM_CUSTOMER.email`: analysts see `*****@domain.com`, only authorized roles see real emails.
- **Least privilege**: dedicated `ANALYST_ROLE` with read-only access to `MARTS`.

---

## 🛠️ Tech Stack

**Snowflake SQL** · Streams · Tasks (DAG) · Dynamic Tables · Masking Policies · SCD Type 2 · Semi-structured Data (`VARIANT`, `FLATTEN`) · Resource Monitors

---

## 📊 Example Business Questions Answered

- Daily revenue and day-over-day change (%)
- Revenue share by product category
- Top 5 customers by revenue (with current city)
- Payment method mix and cancellation rate
- Website conversion rate from clickstream events
- Repeat customer rate across days

---

## 👤 About the Author

**Hicham Errihani** — Data Analyst & Data Engineer  
📍 Casablanca, Morocco  
📧 errihanihicham1@gmail.com  
🔗 [LinkedIn](https://www.linkedin.com/in/hicham-errihani)

> *Transforming raw data into reliable pipelines and actionable insights.*
