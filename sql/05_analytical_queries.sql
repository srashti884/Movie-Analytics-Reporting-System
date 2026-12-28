/*
================================================================================
File:        05_analytical_queries.sql
Project:     Movie Analytics & Reporting System
Description: Business & analytical SQL queries corresponding to the Power BI
             report pages and presentation slides (1960-2015 IMDb analysis).
================================================================================
*/

USE DATABASE MOVIE_ANALYTICS_DB;
USE SCHEMA ANALYTICS;

-- Q1. Which genres have the highest average IMDb vote rating?
SELECT
    genre,
    movie_count,
    avg_vote
FROM VW_GENRE_SUMMARY
ORDER BY avg_vote DESC;

-- Q2. Which genres have the highest number of movies with vote_avg >= 8.0?
SELECT
    genre,
    high_rated_movies,
    avg_rating_of_top_movies
FROM VW_HIGH_RATED_GENRES
ORDER BY high_rated_movies DESC;

-- Q3. Which genres have the highest total budget and total revenue?
SELECT
    genre,
    movie_count,
    total_budget_busd,
    total_revenue_busd,
    total_profit_busd,
    portfolio_roi_pct
FROM VW_GENRE_SUMMARY
ORDER BY total_revenue_busd DESC;

-- Q4. Which genres have the highest average audience popularity?
SELECT
    genre,
    movie_count,
    avg_popularity,
    avg_vote_count
FROM VW_GENRE_SUMMARY
ORDER BY avg_popularity DESC;

-- Q5. Top 10 most profitable movies across the entire 1960-2015 catalog
SELECT
    profit_rank,
    title,
    genre,
    release_year,
    budget_musd,
    revenue_musd,
    profit_musd,
    roi_pct,
    vote_avg
FROM VW_TOP_PERFORMING_MOVIES
WHERE profit_rank <= 10
ORDER BY profit_rank;

-- Q6. Top 10 movies by Return on Investment (ROI %)
SELECT
    roi_rank,
    title,
    genre,
    release_year,
    budget_musd,
    revenue_musd,
    roi_pct
FROM VW_TOP_PERFORMING_MOVIES
WHERE roi_rank <= 10
ORDER BY roi_rank;

-- Q7. Decade-wise industry growth (1960s through 2010s)
SELECT
    decade,
    movie_count,
    avg_budget_musd,
    avg_revenue_musd,
    avg_profit_musd,
    avg_vote,
    avg_popularity
FROM VW_DECADE_TRENDS
ORDER BY decade;

-- Q8. Genre share of total catalog and revenue contribution (%)
SELECT
    genre,
    movie_count,
    ROUND(movie_count * 100.0 / SUM(movie_count) OVER (), 2)          AS catalog_share_pct,
    total_revenue_busd,
    ROUND(total_revenue_busd * 100.0 / SUM(total_revenue_busd) OVER (), 2) AS revenue_share_pct
FROM VW_GENRE_SUMMARY
ORDER BY movie_count DESC;

-- Q9. Box-office underperformers (movies where revenue < budget)
SELECT
    genre,
    COUNT(DISTINCT movie_id)                                          AS loss_making_movies,
    ROUND(AVG(profit_usd) / 1000000, 2)                               AS avg_loss_musd
FROM VW_MOVIE_CURRENT
WHERE is_profitable = FALSE
GROUP BY genre
ORDER BY loss_making_movies DESC;

-- Q10. SCD Type 2 Audit Query — Inspect historical versions of updated movies
SELECT
    movie_id,
    title,
    vote_avg,
    popularity,
    start_date,
    end_date,
    is_current,
    COUNT(*) OVER (PARTITION BY movie_id) AS total_versions
FROM DIM_MOVIE
ORDER BY total_versions DESC, movie_id, start_date DESC
LIMIT 25;
