# Power BI Dashboard Layout & Rebuild Guide

This guide documents how to rebuild the `.pbix` report in Power BI Desktop in ~15 minutes using either:
- **Live Snowflake connection** (`powerbi/power_query_steps.m` → `MOVIE_ANALYTICS_DB.ANALYTICS`), or
- **Local sample CSV** (`data/imdb_movies_1960_2015_sample.csv`) for quick offline demos.

> **Why isn't `.pbix` committed?**  
> The original Snowflake free trial and Power BI workspace expired. Because `.pbix` is a proprietary binary format, this repository provides the complete reproducible **DAX measures**, **Power Query (M) script**, **custom JSON theme**, and **page specifications** alongside generated visual previews in `assets/`.

---

## Step 1: Data Model Relationships (Star Schema)

Configure single-direction relationships (`1 : *`) from the dimensions to the fact table:

| From (Dimension) | Key | To (Fact) | Key | Cardinality | Cross Filter |
| --- | --- | --- | --- | --- | --- |
| `DIM_MOVIE` (filtered `is_current = TRUE`) | `movie_sk` | `FACT_MOVIES` | `movie_sk` | 1 : * | Single |
| `DIM_GENRE` | `genre_sk` | `FACT_MOVIES` | `genre_sk` | 1 : * | Single |

Import **`powerbi/movie_analytics_theme.json`** via **View → Themes → Browse for themes**.

---

## Step 2: Report Pages

### Page 1 — Executive Overview
*(Visual reference: `assets/dashboard_overview.png`)*
- **Top KPI Row (Card Visuals):**
  - `[Total Movies]`
  - `[Avg Budget (M USD)]`
  - `[Avg Revenue (M USD)]`
  - `[Avg Profit (M USD)]`
  - `[Avg Vote Score]`
  - `[Avg Popularity]`
- **Filters / Slicers (Left/Header):**
  - `DIM_GENRE[genre_name]` (list slicer)
  - `FACT_MOVIES[decade]` (dropdown/tile slicer)
- **Main Visuals:**
  - **Clustered Column Chart:** `Avg Budget (M USD)` vs. `Avg Revenue (M USD)` by `DIM_GENRE[genre_name]` (sorted descending by Avg Revenue)
  - **Donut Chart:** `[Total Movies]` by `DIM_GENRE[genre_name]` (catalog share %)
  - **Column Chart:** `[Total Movies]` by `DIM_GENRE[genre_name]` (all 20 genres)
  - **Table:** Top 5 Most Profitable Movies (`title`, `release_year`, `genre`, `profit_usd`, `roi_pct`, `vote_avg`)

### Page 2 — Genre Ratings & Critical Quality
*(Visual reference: `assets/genre_ratings_and_quality.png`)*
- **Horizontal Bar Chart:** `[Avg Vote Score]` by `DIM_GENRE[genre_name]` (prefer horizontal bars over pie charts for comparing averages)
- **Column Chart:** `[High-Rated Movies (8.0+)]` by `DIM_GENRE[genre_name]`
- **KPI Card:** `[% High-Rated Movies]`

### Page 3 — Financials & Audience Popularity
*(Visual reference: `assets/genre_financials_and_popularity.png`)*
- **Clustered Column Chart:** `[Total Budget (USD)]` vs. `[Total Revenue (USD)]` by `DIM_GENRE[genre_name]`
- **Column Chart:** `[Avg Popularity]` by `DIM_GENRE[genre_name]`
- **Line Chart (optional drill-through):** `[Avg Budget (M USD)]`, `[Avg Revenue (M USD)]` by `FACT_MOVIES[decade]`
