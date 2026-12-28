# Analytical & Business Insights Report (1960–2015)

> **Data Basis:** All figures below are computed deterministically from `data/imdb_movies_1960_2015_sample.csv` (`n = 500` movies, `20` genres, `1960–2015`), a reproducible sample dataset modeled after the project's original IMDb/TMDb Snowflake warehouse schema.

---

## Executive Snapshot

| Metric | Value |
| --- | ---: |
| Total Movies Analyzed | **500** |
| Unique Genres | **20** |
| Total Production Budget | **$29.57B** |
| Total Box-Office Revenue | **$71.06B** |
| Total Net Profit | **$41.49B** |
| Portfolio ROI | **140.3%** |
| Avg Budget / Movie | **$59.13M** |
| Avg Revenue / Movie | **$142.11M** |
| Avg Profit / Movie | **$82.98M** |
| Avg Vote Score | **7.18 / 10** |
| High-Rated Movies (`vote_avg >= 8.0`) | **88 (17.6%)** |
| Avg Audience Popularity | **51.07** |

---

## Key Findings by Analysis Area

### 1. Genre Volume & Catalog Concentration
- **Drama** dominates catalog volume with **76 movies (15.2%)**, followed by **Comedy (49, 9.8%)**, **Action (41, 8.2%)**, **Science Fiction (38, 7.6%)**, and **Romance (36, 7.2%)**.
- The top 5 genres collectively account for **48%** of all analyzed titles.

### 2. Box-Office Revenue, Budget & Profitability
- **Highest Total Revenue:** **Action** (**$11.29B** total revenue on **$4.85B** budget; **$6.43B** net profit).
- **Runner-up Total Revenue:** **Science Fiction** (**$9.51B** revenue; **$5.44B** profit) and **Adventure** (**$8.41B** revenue; **$4.98B** profit).
- **Highest Average Revenue per Movie:** **Adventure** (**$311.41M**), **Animation** (**$280.86M**), and **Action** (**$275.26M**).
- **Highest Portfolio ROI %:** **Horror** leads at **206.4% ROI** (driven by low average budgets of **$21.23M**), followed by **Animation (165.9%)** and **Drama (158.2%)**.

### 3. Critical Ratings & High-Rated Movie Counts
- Across the **6 core genres** (`Drama`, `Thriller`, `Sci-Fi`, `Comedy`, `Action`, `Romance`):
  - **Drama** leads both **Average Vote (`7.78 / 10`)** and **High-Rated Movies `>= 8.0` (`29` movies)**.
  - **Thriller** follows with **7.51 / 10** average rating and **6** movies rated `>= 8.0`.
- Across all **20 genres**, **Animation** achieves the highest overall average vote (**7.86 / 10**), followed by **Drama (7.78)** and **Documentary (7.61)**.

### 4. Audience Popularity
- **Thriller** achieves the highest average popularity index (**59.50**) among core genres, narrowly ahead of **Drama (57.11)** and **Action (56.92)**.
- **Action** records the highest average vote count (**8,913 votes/movie**), reflecting strong mainstream audience engagement.

### 5. Top 5 Most Profitable Movies (Sample Dataset)

| Rank | Title (Year) | Genre | Budget | Revenue | Net Profit | ROI % | Vote Avg |
| :---: | --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Shattered Journey (2015) | Science Fiction | $169.61M | $610.04M | **$440.43M** | 259.67% | 7.8 |
| 2 | Midnight Signal 8 (1998) | Fantasy | $165.53M | $540.50M | **$374.97M** | 226.53% | 5.3 |
| 3 | Electric Crown 2 (2007) | Action | $164.91M | $527.81M | **$362.90M** | 220.06% | 8.1 |
| 4 | Velvet River (1961) | Action | $171.74M | $533.53M | **$361.79M** | 210.66% | 6.0 |
| 5 | Fallen Horizon (1996) | Action | $157.93M | $514.88M | **$356.95M** | 226.02% | 6.6 |

### 6. Decade-over-Decade Trend (1960s–2010s)

| Decade | Movies | Avg Budget | Avg Revenue | Avg Vote |
| :---: | ---: | ---: | ---: | ---: |
| 1960s | 41 | $53.90M | $129.89M | 6.96 |
| 1970s | 22 | $56.52M | $120.63M | 7.31 |
| 1980s | 71 | $58.54M | $134.76M | 7.14 |
| 1990s | 130 | $60.38M | $143.63M | 7.21 |
| 2000s | 151 | $60.51M | $150.65M | 7.13 |
| 2010s | 85 | $58.48M | $142.21M | 7.33 |

---

## Strategic Takeaways
1. **Balanced Portfolio Strategy:** Pair high-volume, critically acclaimed **Drama** titles (awards & prestige) with tentpole **Action / Sci-Fi / Adventure** releases (top-line revenue scale).
2. **ROI Efficiency Opportunity:** **Horror** (`206.4%` ROI) and **Animation** (`165.9%` ROI) deliver exceptional capital efficiency compared to high-budget blockbusters.
3. **Quality ≠ Pure Popularity:** **Thriller** maximizes audience buzz (`59.50` popularity), while **Drama** and **Animation** lead critical ratings (`7.78` and `7.86`).
