// ============================================================================
// Power Query (M) Connection Script — Snowflake ANALYTICS -> Power BI
// Replace <account_locator>, <warehouse> if different in your Snowflake env.
// ============================================================================

let
    Source = Snowflake.Databases(
        "<account_locator>.snowflakecomputing.com",
        "MOVIE_WH"
    ),
    MovieDB = Source{[Name = "MOVIE_ANALYTICS_DB", Kind = "Database"]}[Data],
    AnalyticsSchema = MovieDB{[Name = "ANALYTICS", Kind = "Schema"]}[Data],

    // 1. Load Active Movie Dimension (SCD Type 2 filtered to is_current = true)
    DimMovieRaw = AnalyticsSchema{[Name = "DIM_MOVIE", Kind = "Table"]}[Data],
    DimMovieActive = Table.SelectRows(DimMovieRaw, each [IS_CURRENT] = true),
    DimMovieTyped = Table.TransformColumnTypes(
        DimMovieActive,
        {
            {"MOVIE_SK", Int64.Type},
            {"MOVIE_ID", Int64.Type},
            {"TITLE", type text},
            {"POPULARITY", type number},
            {"VOTE_AVG", type number},
            {"RUNTIME_MIN", Int64.Type},
            {"START_DATE", type date},
            {"END_DATE", type date},
            {"IS_CURRENT", type logical}
        }
    ),

    // 2. Load Normalized Genre Dimension
    DimGenreRaw = AnalyticsSchema{[Name = "DIM_GENRE", Kind = "Table"]}[Data],
    DimGenreTyped = Table.TransformColumnTypes(
        DimGenreRaw,
        {
            {"GENRE_SK", Int64.Type},
            {"GENRE_NAME", type text},
            {"GENRE_GROUP", type text}
        }
    ),

    // 3. Load Fact Table
    FactMoviesRaw = AnalyticsSchema{[Name = "FACT_MOVIES", Kind = "Table"]}[Data],
    FactMoviesTyped = Table.TransformColumnTypes(
        FactMoviesRaw,
        {
            {"FACT_SK", Int64.Type},
            {"MOVIE_SK", Int64.Type},
            {"GENRE_SK", Int64.Type},
            {"RELEASE_YEAR", Int64.Type},
            {"DECADE", type text},
            {"BUDGET_USD", Currency.Type},
            {"REVENUE_USD", Currency.Type},
            {"PROFIT_USD", Currency.Type},
            {"ROI_PCT", type number},
            {"VOTE_COUNT", Int64.Type},
            {"SNAPSHOT_DT", type date}
        }
    )
in
    [
        DIM_MOVIE = DimMovieTyped,
        DIM_GENRE = DimGenreTyped,
        FACT_MOVIES = FactMoviesTyped
    ]
