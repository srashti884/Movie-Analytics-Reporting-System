/*
================================================================================
File:        03_star_schema_scd2.sql
Project:     Movie Analytics & Reporting System
Description: Builds the Gold-layer Star Schema:
               - ANALYTICS.DIM_GENRE   (normalized genre dimension)
               - ANALYTICS.DIM_MOVIE   (SCD Type 2 dimension tracking history)
               - ANALYTICS.FACT_MOVIES (financial & voting metrics fact table)
             Includes a Snowflake Stream, stored procedure for incremental
             SCD Type 2 loading, and scheduled Task orchestration.
================================================================================
*/

USE DATABASE MOVIE_ANALYTICS_DB;

-- ----------------------------------------------------------------------------
-- 1. Dimension Table: DIM_GENRE (Clean surrogate key PK + unique genre name)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ANALYTICS.DIM_GENRE (
    genre_sk      NUMBER AUTOINCREMENT START 1 INCREMENT 1 PRIMARY KEY,
    genre_name    VARCHAR(100) NOT NULL UNIQUE,
    genre_group   VARCHAR(50)  NOT NULL,
    created_at    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
)
COMMENT = 'Normalized movie genre dimension with surrogate key';

-- ----------------------------------------------------------------------------
-- 2. Dimension Table: DIM_MOVIE (SCD Type 2 for tracking rating/popularity)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ANALYTICS.DIM_MOVIE (
    movie_sk      NUMBER AUTOINCREMENT START 1 INCREMENT 1 PRIMARY KEY,
    movie_id      NUMBER(12,0) NOT NULL,      -- Business Key
    title         VARCHAR(500) NOT NULL,
    popularity    FLOAT        NOT NULL,
    vote_avg      FLOAT        NOT NULL,
    runtime_min   NUMBER(5,0),
    record_hash   VARCHAR(64)  NOT NULL,      -- SHA-256 change detection key
    start_date    DATE         NOT NULL,      -- SCD2 effective start date
    end_date      DATE,                       -- SCD2 effective end date (NULL = current)
    is_current    BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
)
COMMENT = 'Movie dimension implementing SCD Type 2 to preserve historical changes in vote_avg and popularity';

-- ----------------------------------------------------------------------------
-- 3. Fact Table: FACT_MOVIES (Grain: one row per active Movie x Genre)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ANALYTICS.FACT_MOVIES (
    fact_sk       NUMBER AUTOINCREMENT START 1 INCREMENT 1 PRIMARY KEY,
    movie_sk      NUMBER       NOT NULL REFERENCES ANALYTICS.DIM_MOVIE(movie_sk),
    genre_sk      NUMBER       NOT NULL REFERENCES ANALYTICS.DIM_GENRE(genre_sk),
    release_year  NUMBER(4,0)  NOT NULL,
    decade        VARCHAR(10)  NOT NULL,
    budget_usd    NUMBER(18,2) NOT NULL,
    revenue_usd   NUMBER(18,2) NOT NULL,
    profit_usd    NUMBER(18,2) NOT NULL,
    roi_pct       FLOAT,
    vote_count    NUMBER(12,0) NOT NULL,
    snapshot_dt   DATE         NOT NULL,
    loaded_at     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
)
COMMENT = 'Movie financial and audience metrics fact table joined to DIM_MOVIE and DIM_GENRE';

-- ----------------------------------------------------------------------------
-- 4. Snowflake Stream on STAGING to capture CDC inserts/updates
-- ----------------------------------------------------------------------------
CREATE STREAM IF NOT EXISTS STAGING.STR_STG_IMDB_MOVIES
    ON TABLE STAGING.STG_IMDB_MOVIES
    APPEND_ONLY = FALSE
    COMMENT = 'Tracks new/changed staged movie records for incremental Star Schema loading';

-- ----------------------------------------------------------------------------
-- 5. Stored Procedure: Load DIM_GENRE, apply SCD Type 2 to DIM_MOVIE,
--    and populate FACT_MOVIES
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE ANALYTICS.SP_LOAD_STAR_SCHEMA()
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
BEGIN
    -- Step A: Merge new genres into DIM_GENRE
    MERGE INTO ANALYTICS.DIM_GENRE tgt
    USING (
        SELECT DISTINCT
            genre AS genre_name,
            CASE
                WHEN genre IN ('Action', 'Adventure', 'Science Fiction', 'Fantasy') THEN 'Blockbuster & Sci-Fi'
                WHEN genre IN ('Drama', 'Biography', 'History', 'War', 'Documentary') THEN 'Drama & Non-Fiction'
                WHEN genre IN ('Thriller', 'Crime', 'Mystery', 'Horror') THEN 'Suspense & Thrills'
                WHEN genre IN ('Comedy', 'Romance', 'Family', 'Animation', 'Music') THEN 'Light & Entertainment'
                ELSE 'Other'
            END AS genre_group
        FROM STAGING.STG_IMDB_MOVIES
    ) src
    ON tgt.genre_name = src.genre_name
    WHEN NOT MATCHED THEN
        INSERT (genre_name, genre_group)
        VALUES (src.genre_name, src.genre_group);

    -- Step B: SCD Type 2 — Expire changed active rows in DIM_MOVIE
    UPDATE ANALYTICS.DIM_MOVIE tgt
    SET
        end_date   = DATEADD(DAY, -1, src.snapshot_dt),
        is_current = FALSE
    FROM (
        SELECT DISTINCT movie_id, record_hash, snapshot_dt
        FROM STAGING.STG_IMDB_MOVIES
    ) src
    WHERE tgt.movie_id = src.movie_id
      AND tgt.is_current = TRUE
      AND tgt.record_hash <> src.record_hash;

    -- Step C: SCD Type 2 — Insert new movies and new versions of changed movies
    INSERT INTO ANALYTICS.DIM_MOVIE (
        movie_id, title, popularity, vote_avg, runtime_min,
        record_hash, start_date, end_date, is_current
    )
    SELECT DISTINCT
        src.movie_id,
        src.title,
        src.popularity,
        src.vote_avg,
        src.runtime_min,
        src.record_hash,
        src.snapshot_dt AS start_date,
        NULL            AS end_date,
        TRUE            AS is_current
    FROM STAGING.STG_IMDB_MOVIES src
    LEFT JOIN ANALYTICS.DIM_MOVIE tgt
        ON src.movie_id = tgt.movie_id
       AND tgt.is_current = TRUE
    WHERE tgt.movie_id IS NULL;

    -- Step D: Load FACT_MOVIES referencing the active surrogate keys
    MERGE INTO ANALYTICS.FACT_MOVIES tgt
    USING (
        SELECT
            dm.movie_sk,
            dg.genre_sk,
            s.release_year,
            s.decade,
            s.budget_usd,
            s.revenue_usd,
            s.profit_usd,
            s.roi_pct,
            s.vote_count,
            s.snapshot_dt
        FROM STAGING.STG_IMDB_MOVIES s
        INNER JOIN ANALYTICS.DIM_MOVIE dm
            ON s.movie_id = dm.movie_id
           AND dm.is_current = TRUE
        INNER JOIN ANALYTICS.DIM_GENRE dg
            ON s.genre = dg.genre_name
    ) src
    ON  tgt.movie_sk = src.movie_sk
    AND tgt.genre_sk = src.genre_sk
    AND tgt.snapshot_dt = src.snapshot_dt
    WHEN MATCHED THEN UPDATE SET
        budget_usd  = src.budget_usd,
        revenue_usd = src.revenue_usd,
        profit_usd  = src.profit_usd,
        roi_pct     = src.roi_pct,
        vote_count  = src.vote_count,
        loaded_at   = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT (
        movie_sk, genre_sk, release_year, decade,
        budget_usd, revenue_usd, profit_usd, roi_pct, vote_count, snapshot_dt
    ) VALUES (
        src.movie_sk, src.genre_sk, src.release_year, src.decade,
        src.budget_usd, src.revenue_usd, src.profit_usd, src.roi_pct, src.vote_count, src.snapshot_dt
    );

    RETURN 'Star Schema & SCD Type 2 load completed successfully.';
END;
$$;

-- ----------------------------------------------------------------------------
-- 6. Automated Task triggered when STAGING stream receives new records
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TASK ANALYTICS.TASK_LOAD_STAR_SCHEMA
    WAREHOUSE = MOVIE_WH
    SCHEDULE = '15 MINUTE'
    WHEN SYSTEM$STREAM_HAS_DATA('STAGING.STR_STG_IMDB_MOVIES')
AS
    CALL ANALYTICS.SP_LOAD_STAR_SCHEMA();

-- Enable task after validating initial load:
-- ALTER TASK ANALYTICS.TASK_LOAD_STAR_SCHEMA RESUME;
-- Manual execution:
-- CALL ANALYTICS.SP_LOAD_STAR_SCHEMA();
