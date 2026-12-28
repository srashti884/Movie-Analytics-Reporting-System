/*
================================================================================
File:        04_analytics_views.sql
Project:     Movie Analytics & Reporting System
Description: BI-ready semantic views in the ANALYTICS schema consumed directly
             by Power BI dashboards (ensuring clean joins and is_current = TRUE
             filtering for SCD Type 2 accuracy).
================================================================================
*/

USE DATABASE MOVIE_ANALYTICS_DB;
USE SCHEMA ANALYTICS;

-- 1. Denormalized active movie view (primary Power BI fact+dimension feed)
CREATE OR REPLACE VIEW VW_MOVIE_CURRENT AS
SELECT
    dm.movie_sk,
    dm.movie_id,
    dm.title,
    dg.genre_sk,
    dg.genre_name                                      AS genre,
    dg.genre_group,
    fm.release_year,
    fm.decade,
    dm.runtime_min,
    fm.budget_usd,
    fm.revenue_usd,
    fm.profit_usd,
    fm.roi_pct,
    ROUND(fm.budget_usd / 1000000, 2)                  AS budget_musd,
    ROUND(fm.revenue_usd / 1000000, 2)                 AS revenue_musd,
    ROUND(fm.profit_usd / 1000000, 2)                  AS profit_musd,
    dm.vote_avg,
    fm.vote_count,
    dm.popularity,
    IFF(dm.vote_avg >= 8.0, TRUE, FALSE)               AS is_high_rated,
    IFF(fm.profit_usd > 0, TRUE, FALSE)                AS is_profitable,
    dm.start_date,
    dm.is_current
FROM FACT_MOVIES fm
INNER JOIN DIM_MOVIE dm
    ON fm.movie_sk = dm.movie_sk
   AND dm.is_current = TRUE
INNER JOIN DIM_GENRE dg
    ON fm.genre_sk = dg.genre_sk;

-- 2. Genre-level Executive Summary View
CREATE OR REPLACE VIEW VW_GENRE_SUMMARY AS
SELECT
    genre,
    genre_group,
    COUNT(DISTINCT movie_id)                           AS movie_count,
    ROUND(AVG(budget_usd) / 1000000, 2)                AS avg_budget_musd,
    ROUND(AVG(revenue_usd) / 1000000, 2)               AS avg_revenue_musd,
    ROUND(AVG(profit_usd) / 1000000, 2)                AS avg_profit_musd,
    ROUND(SUM(budget_usd) / 1000000000, 2)             AS total_budget_busd,
    ROUND(SUM(revenue_usd) / 1000000000, 2)            AS total_revenue_busd,
    ROUND(SUM(profit_usd) / 1000000000, 2)             AS total_profit_busd,
    ROUND(((SUM(revenue_usd) - SUM(budget_usd)) / NULLIF(SUM(budget_usd), 0)) * 100, 1) AS portfolio_roi_pct,
    ROUND(AVG(vote_avg), 2)                            AS avg_vote,
    COUNT_IF(vote_avg >= 8.0)                          AS high_rated_count,
    ROUND(AVG(popularity), 2)                          AS avg_popularity,
    ROUND(AVG(vote_count), 0)                          AS avg_vote_count
FROM VW_MOVIE_CURRENT
GROUP BY genre, genre_group;

-- 3. High-Rated Genres View (vote_avg >= 8.0)
CREATE OR REPLACE VIEW VW_HIGH_RATED_GENRES AS
SELECT
    genre,
    COUNT(DISTINCT movie_id)                           AS high_rated_movies,
    ROUND(AVG(vote_avg), 2)                            AS avg_rating_of_top_movies,
    ROUND(AVG(profit_usd) / 1000000, 2)                AS avg_profit_musd
FROM VW_MOVIE_CURRENT
WHERE vote_avg >= 8.0
GROUP BY genre;

-- 4. Decade-over-Decade Industry Trends View (1960s - 2010s)
CREATE OR REPLACE VIEW VW_DECADE_TRENDS AS
SELECT
    decade,
    COUNT(DISTINCT movie_id)                           AS movie_count,
    ROUND(AVG(budget_usd) / 1000000, 2)                AS avg_budget_musd,
    ROUND(AVG(revenue_usd) / 1000000, 2)               AS avg_revenue_musd,
    ROUND(AVG(profit_usd) / 1000000, 2)                AS avg_profit_musd,
    ROUND(AVG(vote_avg), 2)                            AS avg_vote,
    ROUND(AVG(popularity), 2)                          AS avg_popularity
FROM VW_MOVIE_CURRENT
GROUP BY decade
ORDER BY decade;

-- 5. Top Performing Movies Leaderboard View
CREATE OR REPLACE VIEW VW_TOP_PERFORMING_MOVIES AS
SELECT
    movie_id,
    title,
    genre,
    release_year,
    budget_musd,
    revenue_musd,
    profit_musd,
    roi_pct,
    vote_avg,
    vote_count,
    popularity,
    DENSE_RANK() OVER (ORDER BY profit_usd DESC)       AS profit_rank,
    DENSE_RANK() OVER (ORDER BY roi_pct DESC)          AS roi_rank,
    DENSE_RANK() OVER (ORDER BY popularity DESC)       AS popularity_rank
FROM VW_MOVIE_CURRENT;
