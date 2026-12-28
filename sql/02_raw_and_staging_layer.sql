/*
================================================================================
File:        02_raw_and_staging_layer.sql
Project:     Movie Analytics & Reporting System
Description: Defines the RAW landing table (Bronze) and creates the cleaned,
             deduplicated, enriched STAGING layer (Silver) including profit,
             ROI %, rating tiers, decade buckets, and genre standardization.
================================================================================
*/

USE DATABASE MOVIE_ANALYTICS_DB;

-- ----------------------------------------------------------------------------
-- BRONZE LAYER: RAW Landing Table (all attributes kept as VARCHAR to prevent
-- load failures from malformed source rows)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS RAW.RAW_IMDB_MOVIES (
    movie_id        VARCHAR,
    title           VARCHAR,
    genre           VARCHAR,
    release_year    VARCHAR,
    runtime_min     VARCHAR,
    budget_usd      VARCHAR,
    revenue_usd     VARCHAR,
    vote_avg        VARCHAR,
    vote_count      VARCHAR,
    popularity      VARCHAR,
    snapshot_dt     VARCHAR,
    source_file     VARCHAR,
    file_row_number NUMBER,
    loaded_at       TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
)
COMMENT = 'Untouched landing table populated by Snowpipe from Amazon S3';

-- ----------------------------------------------------------------------------
-- Optional: Manual backfill using COPY INTO when testing without S3 events
-- (Uses data/imdb_movies_1960_2015_sample.csv column order)
-- ----------------------------------------------------------------------------
/*
COPY INTO RAW.RAW_IMDB_MOVIES (
    movie_id, title, genre, release_year, runtime_min,
    budget_usd, revenue_usd, vote_avg, vote_count, popularity, snapshot_dt
)
FROM (
    SELECT
        $1, $2, $3, $4, $5, $6, $7, $10, $11, $12, $13
    FROM @RAW.IMDB_S3_STAGE/imdb_movies_1960_2015_sample.csv
)
FILE_FORMAT = (FORMAT_NAME = 'RAW.IMDB_CSV_FORMAT')
ON_ERROR = 'CONTINUE';
*/

-- ----------------------------------------------------------------------------
-- SILVER LAYER: STAGING Table (Typed, Cleaned, Deduplicated, Enriched)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE STAGING.STG_IMDB_MOVIES (
    movie_id        NUMBER(12,0)   NOT NULL,
    title           VARCHAR(500)   NOT NULL,
    genre           VARCHAR(100)   NOT NULL,
    release_year    NUMBER(4,0)    NOT NULL,
    decade          VARCHAR(10)    NOT NULL,
    runtime_min     NUMBER(5,0),
    budget_usd      NUMBER(18,2)   NOT NULL,
    revenue_usd     NUMBER(18,2)   NOT NULL,
    profit_usd      NUMBER(18,2)   NOT NULL,
    roi_pct         FLOAT,
    vote_avg        FLOAT          NOT NULL,
    vote_count      NUMBER(12,0)   NOT NULL,
    popularity      FLOAT          NOT NULL,
    is_high_rated   BOOLEAN        NOT NULL,
    rating_tier     VARCHAR(30)    NOT NULL,
    snapshot_dt     DATE           NOT NULL,
    record_hash     VARCHAR(64)    NOT NULL,
    staged_at       TIMESTAMP_NTZ  DEFAULT CURRENT_TIMESTAMP()
)
COMMENT = 'Cleaned and enriched movie records ready for Star Schema loading';

-- Transformation & Cleaning Logic (handles pipe-delimited multi-genre raw CSVs
-- gracefully via LATERAL SPLIT_TO_TABLE, nulls, bad types, and duplicates)
INSERT OVERWRITE INTO STAGING.STG_IMDB_MOVIES (
    movie_id,
    title,
    genre,
    release_year,
    decade,
    runtime_min,
    budget_usd,
    revenue_usd,
    profit_usd,
    roi_pct,
    vote_avg,
    vote_count,
    popularity,
    is_high_rated,
    rating_tier,
    snapshot_dt,
    record_hash,
    staged_at
)
WITH typed_raw AS (
    SELECT
        TRY_TO_NUMBER(TRIM(movie_id))                     AS movie_id,
        NULLIF(TRIM(title), '')                           AS title,
        COALESCE(NULLIF(TRIM(genre), ''), 'Unknown')      AS raw_genres,
        TRY_TO_NUMBER(TRIM(release_year))                 AS release_year,
        TRY_TO_NUMBER(TRIM(runtime_min))                  AS runtime_min,
        COALESCE(TRY_TO_NUMBER(TRIM(budget_usd), 18, 2), 0)  AS budget_usd,
        COALESCE(TRY_TO_NUMBER(TRIM(revenue_usd), 18, 2), 0) AS revenue_usd,
        TRY_TO_DOUBLE(TRIM(vote_avg))                     AS vote_avg,
        COALESCE(TRY_TO_NUMBER(TRIM(vote_count)), 0)      AS vote_count,
        COALESCE(TRY_TO_DOUBLE(TRIM(popularity)), 0)      AS popularity,
        COALESCE(TRY_TO_DATE(TRIM(snapshot_dt)), CURRENT_DATE()) AS snapshot_dt,
        loaded_at
    FROM RAW.RAW_IMDB_MOVIES
),
valid_movies AS (
    SELECT *
    FROM typed_raw
    WHERE movie_id IS NOT NULL
      AND title IS NOT NULL
      AND release_year BETWEEN 1960 AND 2015
      AND budget_usd > 0
      AND revenue_usd >= 0
      AND vote_avg BETWEEN 0 AND 10
    -- Keep latest record per movie_id + snapshot_dt
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY movie_id, snapshot_dt
        ORDER BY loaded_at DESC
    ) = 1
),
exploded_genres AS (
    SELECT
        v.movie_id,
        v.title,
        INITCAP(TRIM(g.value::VARCHAR)) AS genre,
        v.release_year,
        v.runtime_min,
        v.budget_usd,
        v.revenue_usd,
        v.vote_avg,
        v.vote_count,
        v.popularity,
        v.snapshot_dt
    FROM valid_movies v,
         LATERAL SPLIT_TO_TABLE(v.raw_genres, '|') g
    WHERE TRIM(g.value::VARCHAR) <> ''
)
SELECT
    movie_id,
    title,
    -- Standardize common genre abbreviations
    CASE
        WHEN UPPER(genre) IN ('SCI-FI', 'SCIFI') THEN 'Science Fiction'
        WHEN UPPER(genre) = 'TV MOVIE'           THEN 'TV Movie'
        ELSE genre
    END                                                   AS genre,
    release_year,
    CONCAT((FLOOR(release_year / 10) * 10)::INT, 's')     AS decade,
    runtime_min,
    budget_usd,
    revenue_usd,
    (revenue_usd - budget_usd)                            AS profit_usd,
    ROUND(((revenue_usd - budget_usd) / NULLIF(budget_usd, 0)) * 100, 2) AS roi_pct,
    ROUND(vote_avg, 2)                                    AS vote_avg,
    vote_count,
    ROUND(popularity, 2)                                  AS popularity,
    IFF(vote_avg >= 8.0, TRUE, FALSE)                     AS is_high_rated,
    CASE
        WHEN vote_avg >= 8.0 THEN 'Acclaimed (8.0+)'
        WHEN vote_avg >= 7.0 THEN 'Strong (7.0-7.9)'
        WHEN vote_avg >= 6.0 THEN 'Average (6.0-6.9)'
        ELSE 'Below Average (<6.0)'
    END                                                   AS rating_tier,
    snapshot_dt,
    -- SHA-256 hash used to detect SCD Type 2 attribute changes in DIM_MOVIE
    SHA2(CONCAT_WS('|', title, ROUND(popularity, 2)::VARCHAR, ROUND(vote_avg, 2)::VARCHAR, COALESCE(runtime_min::VARCHAR, '')), 256) AS record_hash,
    CURRENT_TIMESTAMP()                                   AS staged_at
FROM exploded_genres;

-- Data Quality Check Summary
SELECT
    COUNT(*)                        AS total_staged_rows,
    COUNT(DISTINCT movie_id)        AS distinct_movies,
    COUNT(DISTINCT genre)           AS distinct_genres,
    MIN(release_year)               AS min_year,
    MAX(release_year)               AS max_year,
    COUNT_IF(profit_usd < 0)        AS loss_making_rows,
    COUNT_IF(is_high_rated = TRUE)  AS high_rated_rows
FROM STAGING.STG_IMDB_MOVIES;
