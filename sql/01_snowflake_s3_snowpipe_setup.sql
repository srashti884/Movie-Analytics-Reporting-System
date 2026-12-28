/*
================================================================================
File:        01_snowflake_s3_snowpipe_setup.sql
Project:     Movie Analytics & Reporting System
Description: Sets up the Snowflake compute warehouse, medallion database schemas
             (RAW, STAGING, ANALYTICS), CSV file format, AWS S3 storage
             integration, external stage, and Snowpipe for automated ingestion.
================================================================================
*/

-- 1. Create Compute Warehouse (cost-optimized XSMALL with auto-suspend)
CREATE WAREHOUSE IF NOT EXISTS MOVIE_WH
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE
    COMMENT = 'Compute warehouse for Movie Analytics ETL and BI queries';

USE WAREHOUSE MOVIE_WH;

-- 2. Create Database and Medallion Layer Schemas
CREATE DATABASE IF NOT EXISTS MOVIE_ANALYTICS_DB
    COMMENT = 'End-to-end IMDb Movie Analytics Warehouse (1960-2015)';

USE DATABASE MOVIE_ANALYTICS_DB;

CREATE SCHEMA IF NOT EXISTS RAW
    COMMENT = 'Bronze layer: Raw landing tables ingested via Snowpipe';

CREATE SCHEMA IF NOT EXISTS STAGING
    COMMENT = 'Silver layer: Cleaned, deduplicated, and enriched movie data';

CREATE SCHEMA IF NOT EXISTS ANALYTICS
    COMMENT = 'Gold layer: Star Schema (SCD Type 2) and BI-ready semantic views';

-- 3. Define CSV File Format for IMDb Files
CREATE OR REPLACE FILE FORMAT RAW.IMDB_CSV_FORMAT
    TYPE = 'CSV'
    FIELD_DELIMITER = ','
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('', 'NULL', 'null', 'N/A', 'NA')
    EMPTY_FIELD_AS_NULL = TRUE
    TRIM_SPACE = TRUE
    ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE
    COMMENT = 'Standard UTF-8 CSV format for IMDb/TMDb movie files';

-- 4. Create AWS S3 Storage Integration (replace placeholders with your AWS values)
CREATE OR REPLACE STORAGE INTEGRATION S3_IMDB_INTEGRATION
    TYPE = EXTERNAL_STAGE
    STORAGE_PROVIDER = 'S3'
    ENABLED = TRUE
    STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::<YOUR_AWS_ACCOUNT_ID>:role/snowflake-s3-imdb-role'
    STORAGE_ALLOWED_LOCATIONS = ('s3://<your-bucket-name>/imdb/raw/')
    COMMENT = 'Secure IAM role-based integration to Amazon S3 Raw Zone';

-- Run DESC INTEGRATION to retrieve STORAGE_AWS_IAM_USER_ARN & STORAGE_AWS_EXTERNAL_ID
-- and add them to the AWS IAM Role Trust Policy.
DESC INTEGRATION S3_IMDB_INTEGRATION;

-- 5. Create External Stage pointing to Amazon S3 Raw Zone
CREATE OR REPLACE STAGE RAW.IMDB_S3_STAGE
    STORAGE_INTEGRATION = S3_IMDB_INTEGRATION
    URL = 's3://<your-bucket-name>/imdb/raw/'
    FILE_FORMAT = RAW.IMDB_CSV_FORMAT
    COMMENT = 'External stage for incoming IMDb CSV files in S3';

-- Verify files available in the external stage
-- LIST @RAW.IMDB_S3_STAGE;

-- 6. Create Snowpipe for Event-Driven Auto-Ingestion
-- Note: After creating the pipe, run SHOW PIPES to get the notification_channel (SQS ARN)
-- and configure an S3 Event Notification (s3:ObjectCreated:*) to trigger this pipe.
CREATE OR REPLACE PIPE RAW.IMDB_AUTO_INGEST_PIPE
    AUTO_INGEST = TRUE
    COMMENT = 'Auto-ingests newly uploaded IMDb CSV files from S3 into RAW.RAW_IMDB_MOVIES'
AS
COPY INTO RAW.RAW_IMDB_MOVIES (
    movie_id,
    title,
    genre,
    release_year,
    runtime_min,
    budget_usd,
    revenue_usd,
    vote_avg,
    vote_count,
    popularity,
    snapshot_dt,
    source_file,
    file_row_number,
    loaded_at
)
FROM (
    SELECT
        $1::VARCHAR,
        $2::VARCHAR,
        $3::VARCHAR,
        $4::VARCHAR,
        $5::VARCHAR,
        $6::VARCHAR,
        $7::VARCHAR,
        $8::VARCHAR,
        $9::VARCHAR,
        $10::VARCHAR,
        $11::VARCHAR,
        METADATA$FILENAME,
        METADATA$FILE_ROW_NUMBER,
        CURRENT_TIMESTAMP()
    FROM @RAW.IMDB_S3_STAGE
)
FILE_FORMAT = (FORMAT_NAME = 'RAW.IMDB_CSV_FORMAT')
ON_ERROR = 'CONTINUE';

-- Check Snowpipe status & copy history
-- SHOW PIPES LIKE 'IMDB_AUTO_INGEST_PIPE' IN SCHEMA RAW;
-- SELECT SYSTEM$PIPE_STATUS('MOVIE_ANALYTICS_DB.RAW.IMDB_AUTO_INGEST_PIPE');
