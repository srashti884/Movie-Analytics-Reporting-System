# Architecture & SCD Type 2 Deep Dive

## 1. End-to-End Pipeline Flow

The pipeline follows a **Medallion Architecture** (`RAW` → `STAGING` → `ANALYTICS`) on Snowflake backed by event-driven ingestion from Amazon S3:

1. **Source Layer (`IMDb CSV Files`):** Historical movie catalog spanning **1960–2015** containing movie metadata, genres, production budget, box-office revenue, vote ratings, vote counts, and popularity metrics.
2. **Cloud Landing Zone (`Amazon S3`):** Raw CSV files land in `s3://<bucket>/imdb/raw/`. S3 ObjectCreated event notifications trigger SQS messages automatically.
3. **External Stage (`@RAW.IMDB_S3_STAGE`):** Connects Snowflake securely to S3 via IAM Role-based `STORAGE INTEGRATION` (zero hardcoded AWS access keys).
4. **Automated Ingestion (`Snowpipe`):** `RAW.IMDB_AUTO_INGEST_PIPE` continuously loads new files into `RAW.RAW_IMDB_MOVIES` with audit columns (`source_file`, `file_row_number`, `loaded_at`).
5. **Bronze → Silver Transformation (`STAGING.STG_IMDB_MOVIES`):**
   - Safe casting via `TRY_TO_NUMBER`, `TRY_TO_DOUBLE`, `TRY_TO_DATE`
   - Null handling & deduplication (`QUALIFY ROW_NUMBER()`)
   - Genre explosion (`LATERAL SPLIT_TO_TABLE`) and standardization (`Sci-Fi` → `Science Fiction`)
   - Derived metrics: `profit_usd`, `roi_pct`, `decade`, `is_high_rated`, `rating_tier`
   - SHA-256 `record_hash` generated for efficient change detection
6. **Silver → Gold Modeling (`ANALYTICS` Star Schema):**
   - `DIM_GENRE` — normalized genre lookup dimension with surrogate key `genre_sk`
   - `DIM_MOVIE` — **SCD Type 2** dimension preserving historical changes in `vote_avg`, `popularity`, and `runtime_min`
   - `FACT_MOVIES` — quantitative fact table at the `Movie × Genre × Snapshot` grain
   - Orchestrated incrementally using a Snowflake `STREAM` (`STAGING.STR_STG_IMDB_MOVIES`), Stored Procedure (`SP_LOAD_STAR_SCHEMA`), and scheduled `TASK`.
7. **Semantic & BI Layer (`Power BI`):** Connects directly to `ANALYTICS` views (`VW_MOVIE_CURRENT`, `VW_GENRE_SUMMARY`, `VW_DECADE_TRENDS`, `VW_TOP_PERFORMING_MOVIES`) filtered to active SCD2 records (`is_current = TRUE`).

---

## 2. Why SCD Type 2 on `DIM_MOVIE`?

Unlike static attributes (such as `release_year`), a movie's **IMDb rating (`vote_avg`)** and **popularity score** evolve over time. Overwriting those values (SCD Type 1) loses historical trend visibility.

### Example Lifecycle for `movie_id = 1042`

| `movie_sk` | `movie_id` | `title` | `vote_avg` | `popularity` | `start_date` | `end_date` | `is_current` |
| :---: | :---: | --- | :---: | :---: | :---: | :---: | :---: |
| 42 | 1042 | Midnight Signal | 7.6 | 52.40 | 2024-01-15 | 2024-06-30 | `FALSE` |
| 501 | 1042 | Midnight Signal | 7.9 | 61.85 | 2024-07-01 | `NULL` | `TRUE` |

- **Current-state BI queries** filter `WHERE is_current = TRUE` so every movie is counted once with its latest metrics.
- **Historical audit queries** inspect all rows for a `movie_id` to analyze rating or popularity drift across snapshots.

---

## 3. Data Quality & Engineering Improvements

During rebuilding and documentation, two subtle design issues from the initial prototype were refined:
1. **Clean Surrogate Key on `DIM_GENRE`:** Standardized `genre_sk` as the Primary Key (referencing `FACT_MOVIES.genre_sk`) with a `UNIQUE` constraint on `genre_name`.
2. **Accurate DAX Aggregations:** Replaced summed-average KPI cards (`Sum of avg_budget_usd`) with proper row-level `AVERAGE()` / `SUM()` / `DIVIDE()` DAX measures so portfolio metrics remain mathematically accurate across slicer selections.
