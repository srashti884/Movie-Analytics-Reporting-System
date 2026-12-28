# Movie Analytics & Reporting System (AWS S3 • Snowflake • SQL • Power BI)

![Snowflake](https://img.shields.io/badge/Snowflake-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white)
![AWS S3](https://img.shields.io/badge/Amazon_S3-569A31?style=for-the-badge&logo=amazons3&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-Star_Schema_SCD2-4F46E5?style=for-the-badge)
![Power BI](https://img.shields.io/badge/Power_BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)

An end-to-end **cloud data engineering and business intelligence pipeline** analyzing historical **IMDb movie datasets (1960–2015)** — covering automated ingestion from **Amazon S3 via Snowpipe**, medallion-layer transformations in **Snowflake** (`RAW` → `STAGING` → `ANALYTICS`), **Star Schema dimensional modeling with SCD Type 2**, and executive **Power BI reporting**.

---

## Project Objectives

- Build an **automated, scalable ingestion pipeline** from raw IMDb CSV files into Snowflake using **Amazon S3, External Stages, and Snowpipe**.
- Design a clean **Medallion Architecture** (`RAW`, `STAGING`, `ANALYTICS`) for data quality enforcement, deduplication, genre normalization, and KPI enrichment.
- Implement a **Star Schema with SCD Type 2 (`DIM_MOVIE`)** to preserve historical changes in movie ratings and popularity over time.
- Deliver **Power BI dashboards and analytical SQL views** answering key business questions around **genre trends, budget vs. revenue, profitability (ROI %), critical ratings (`vote_avg >= 8.0`), and audience popularity**.

---

## End-to-End Architecture

![End-to-End Pipeline Architecture](assets/architecture_diagram.png)

**Pipeline Flow:**  
`IMDb CSV Files` → `Amazon S3 (Raw Zone)` → `Snowflake External Stage` → `Snowpipe (Auto-Ingest)` → `RAW Schema (Bronze)` → `STAGING Schema (Silver)` → `ANALYTICS Star Schema w/ SCD Type 2 (Gold)` → `Power BI Dashboards`

---

## Star Schema Design (with SCD Type 2)

![Star Schema Data Model with SCD Type 2](assets/star_schema_diagram.png)

- **`DIM_MOVIE` (SCD Type 2):** Uses surrogate key `movie_sk`, business key `movie_id`, SHA-256 `record_hash`, and `start_date` / `end_date` / `is_current` columns to track historical changes in `vote_avg`, `popularity`, and `runtime_min`.
- **`DIM_GENRE`:** Normalized genre lookup table with surrogate key `genre_sk`, unique `genre_name`, and analytical `genre_group` rollups.
- **`FACT_MOVIES`:** Quantitative fact table storing `release_year`, `decade`, `budget_usd`, `revenue_usd`, `profit_usd`, `roi_pct`, and `vote_count`.
- **Incremental Orchestration:** Snowflake `STREAM` (`STR_STG_IMDB_MOVIES`) + Stored Procedure (`SP_LOAD_STAR_SCHEMA`) + scheduled `TASK` (`TASK_LOAD_STAR_SCHEMA`).

Deep dive: [`docs/architecture_and_scd2.md`](docs/architecture_and_scd2.md)

---

## Reporting & Dashboard Previews

### Executive Overview Dashboard
![Executive Dashboard Overview](assets/dashboard_overview.png)

### Genre Ratings & Critical Quality (`vote_avg >= 8.0`)
![Genre Ratings and High-Rated Quality](assets/genre_ratings_and_quality.png)

### Genre Financials & Audience Popularity
![Genre Financials and Popularity](assets/genre_financials_and_popularity.png)

---

## Key Analytical Insights

From the reproducible sample dataset (`500` movies, `20` genres, `1960–2015`):

- **Portfolio Scale:** **$29.57B** total budget generated **$71.06B** in box-office revenue (**$41.49B** net profit, **140.3% overall ROI**).
- **Volume Leader:** **Drama** leads catalog volume (**76 movies / 15.2%**) and critically acclaimed releases (**29 movies rated `>= 8.0`**).
- **Revenue Leader:** **Action** drives the highest total revenue (**$11.29B**) and total profit (**$6.43B**), followed by **Science Fiction ($9.51B)**.
- **ROI Champion:** **Horror** delivers the highest portfolio return (**206.4% ROI**), ahead of **Animation (165.9%)** and **Drama (158.2%)**.
- **Audience Popularity:** **Thriller** leads core genres in average popularity (**59.50**), while **Action** averages **8,913 votes/movie**.
- **Critical Ratings:** Among core genres, **Drama (`7.78 / 10`)** and **Thriller (`7.51 / 10`)** lead average vote scores; across all 20 genres, **Animation (`7.86 / 10`)** ranks #1.

Full breakdown: [`docs/business_insights.md`](docs/business_insights.md)

---

## Repository Structure

```text
Movie-Analytics-Reporting-System/
├── README.md
├── .gitignore
├── sql/
│   ├── 01_snowflake_s3_snowpipe_setup.sql   # Warehouse, DB, schemas, S3 integration, stage & Snowpipe
│   ├── 02_raw_and_staging_layer.sql         # Bronze table + Silver cleaning, dedup, profit/ROI & genre split
│   ├── 03_star_schema_scd2.sql              # DIM_MOVIE (SCD2), DIM_GENRE, FACT_MOVIES, Stream, Proc & Task
│   ├── 04_analytics_views.sql               # BI-ready semantic views for Power BI
│   └── 05_analytical_queries.sql            # 10 analytical queries (ratings, >=8, ROI, popularity, SCD2 audit)
├── powerbi/
│   ├── dax_measures.dax                     # Clean DAX KPIs (AVERAGE / SUM / DIVIDE / CALCULATE)
│   ├── power_query_steps.m                  # Power Query (M) script connecting Snowflake ANALYTICS -> Power BI
│   ├── dashboard_layout_guide.md            # Step-by-step guide to rebuild the .pbix report in ~15 min
│   └── movie_analytics_theme.json           # Ready-to-import Power BI executive JSON theme
├── data/
│   ├── imdb_movies_1960_2015_sample.csv     # 500-movie sample dataset (1960–2015 schema)
│   └── computed_stats.json                  # Exact computed metrics powering insights & visuals
├── docs/
│   ├── architecture_and_scd2.md             # Architecture & SCD Type 2 lifecycle documentation
│   └── business_insights.md                 # Executive summary & key findings report
├── scripts/
│   └── generate_dataset_and_charts.ps1      # Reproducible dataset & PNG visual generator (GDI+)
└── assets/
    ├── architecture_diagram.png
    ├── star_schema_diagram.png
    ├── dashboard_overview.png
    ├── genre_ratings_and_quality.png
    └── genre_financials_and_popularity.png
```

---

## How to Run / Reproduce

### 1. Snowflake Pipeline
1. Open a Snowflake worksheet and run `sql/01_snowflake_s3_snowpipe_setup.sql` (update the AWS IAM Role ARN & S3 bucket placeholders).
2. Run `sql/02_raw_and_staging_layer.sql` to create `RAW.RAW_IMDB_MOVIES` and transform into `STAGING.STG_IMDB_MOVIES`.
3. Run `sql/03_star_schema_scd2.sql` to initialize `DIM_GENRE`, `DIM_MOVIE` (SCD Type 2), `FACT_MOVIES`, Stream, Stored Procedure, and Task.
4. Execute `CALL ANALYTICS.SP_LOAD_STAR_SCHEMA();` and run `sql/04_analytics_views.sql` followed by `sql/05_analytical_queries.sql`.

### 2. Power BI Dashboard
Follow [`powerbi/dashboard_layout_guide.md`](powerbi/dashboard_layout_guide.md) to import `powerbi/movie_analytics_theme.json`, connect via `powerbi/power_query_steps.m` (or the sample CSV), and load measures from `powerbi/dax_measures.dax`.

### 3. Regenerate Sample Dataset & Visuals (Offline)
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\generate_dataset_and_charts.ps1
```

---

## Note on Archived Trial Environment & Sample Data

This project was originally built and presented using a **Snowflake free trial warehouse**, **Amazon S3**, and **Power BI Desktop**. Because the original free trial environment and `.pbix` workspace have since expired, this repository preserves the **complete SQL architecture, SCD Type 2 modeling, DAX measures, Power Query scripts, and documentation** alongside a **reproducible 500-movie synthetic sample dataset** (`data/imdb_movies_1960_2015_sample.csv`) and generated dashboard previews (`assets/*.png`) so anyone can review and re-run the entire workflow locally.

---

## Tech Stack

- **Cloud Storage & Ingestion:** Amazon S3, IAM Storage Integration, Snowflake External Stage, Snowpipe (`AUTO_INGEST`)
- **Data Warehousing & Modeling:** Snowflake SQL, Medallion Architecture (`RAW`/`STAGING`/`ANALYTICS`), Star Schema, SCD Type 2, Streams & Tasks
- **BI & Visualization:** Power BI, DAX, Power Query (M), Custom JSON Theme
- **Automation & Visuals:** PowerShell (`System.Drawing`) reproducible chart & dataset pipeline
