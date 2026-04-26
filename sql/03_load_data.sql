-- =============================================================
-- 03_load_data.sql
-- Movie Recommendation Explorer — Loading the MovieLens CSVs
--
-- The easiest path is the Snowsight UI loader. You don't run
-- this whole file in one shot — it documents both methods:
--
--   METHOD A (recommended for free trial):
--     Use the Snowsight "Load Data" wizard, one CSV per table.
--
--   METHOD B (scripted, for repeatable loads):
--     Use a named file format + COPY INTO.
--
-- After loading, run 04_analytics_views.sql to build the view
-- and convert Unix timestamps.
-- =============================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE COMPUTE_WH;
USE DATABASE MOVIELENS_DB;
USE SCHEMA RAW;


-- -------------------------------------------------------------
-- METHOD A — Snowsight UI (recommended)
-- -------------------------------------------------------------
-- 1. Snowsight → Data → Databases → MOVIELENS_DB → RAW.
-- 2. Click on the table (e.g. MOVIES) → "Load Data" (top right).
-- 3. In the wizard:
--      • File:           movies.csv
--      • Header:         "First line contains the headers"
--      • Field delim:    Comma
--      • Encoding:       UTF-8
--    The wizard maps columns by position; double-check.
-- 4. Repeat for ratings.csv → RAW.RATINGS,
--                tags.csv    → RAW.TAGS,
--                links.csv   → RAW.LINKS.
--
-- NOTE: ratings.timestamp and tags.timestamp are Unix epoch
-- seconds. The wizard may load them into the rated_at /
-- tagged_at columns as NULL (because the CSV value won't fit
-- a TIMESTAMP cast). Two fixes are possible:
--   (a) Re-load into a staging table with rated_at as NUMBER,
--       then INSERT into RAW.RATINGS with TO_TIMESTAMP().
--   (b) ALTER the column to NUMBER, load, then convert.
-- The simpler fix is in 04_analytics_views.sql which assumes
-- you used Method B below (or staged into NUMBER).


-- -------------------------------------------------------------
-- METHOD B — Scripted load via internal stage
-- -------------------------------------------------------------
-- Use this if you want to re-run the load reproducibly.

-- Step 1: Create a CSV file format
CREATE OR REPLACE FILE FORMAT RAW.CSV_FMT
  TYPE = CSV
  FIELD_DELIMITER = ','
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('NULL', 'null', '')
  EMPTY_FIELD_AS_NULL = TRUE;

-- Step 2: Create an internal stage
CREATE OR REPLACE STAGE RAW.MOVIELENS_STAGE
  FILE_FORMAT = RAW.CSV_FMT;

-- Step 3: Upload the four CSVs to the stage.
-- Run these with SnowSQL CLI (not in Snowsight worksheet):
--
--   snowsql -a <account> -u <user> -d MOVIELENS_DB -s RAW
--   PUT file://<path>/movies.csv  @MOVIELENS_STAGE AUTO_COMPRESS=FALSE;
--   PUT file://<path>/ratings.csv @MOVIELENS_STAGE AUTO_COMPRESS=FALSE;
--   PUT file://<path>/tags.csv    @MOVIELENS_STAGE AUTO_COMPRESS=FALSE;
--   PUT file://<path>/links.csv   @MOVIELENS_STAGE AUTO_COMPRESS=FALSE;

LIST @RAW.MOVIELENS_STAGE;

-- Step 4: Stage RATINGS into a temp table with rated_at as NUMBER
CREATE OR REPLACE TEMP TABLE RAW.RATINGS_STG (
  user_id   INT,
  movie_id  INT,
  rating    FLOAT,
  ts_unix   NUMBER
);

COPY INTO RAW.RATINGS_STG
  FROM @RAW.MOVIELENS_STAGE/ratings.csv
  FILE_FORMAT = (FORMAT_NAME = RAW.CSV_FMT)
  ON_ERROR = 'CONTINUE';

INSERT INTO RAW.RATINGS (user_id, movie_id, rating, rated_at)
SELECT user_id, movie_id, rating, TO_TIMESTAMP(ts_unix)
FROM RAW.RATINGS_STG;

-- Same trick for TAGS
CREATE OR REPLACE TEMP TABLE RAW.TAGS_STG (
  user_id   INT,
  movie_id  INT,
  tag       VARCHAR(500),
  ts_unix   NUMBER
);

COPY INTO RAW.TAGS_STG
  FROM @RAW.MOVIELENS_STAGE/tags.csv
  FILE_FORMAT = (FORMAT_NAME = RAW.CSV_FMT)
  ON_ERROR = 'CONTINUE';

INSERT INTO RAW.TAGS (user_id, movie_id, tag, tagged_at)
SELECT user_id, movie_id, tag, TO_TIMESTAMP(ts_unix)
FROM RAW.TAGS_STG;

-- MOVIES and LINKS load directly
COPY INTO RAW.MOVIES
  FROM @RAW.MOVIELENS_STAGE/movies.csv
  FILE_FORMAT = (FORMAT_NAME = RAW.CSV_FMT)
  ON_ERROR = 'CONTINUE';

COPY INTO RAW.LINKS
  FROM @RAW.MOVIELENS_STAGE/links.csv
  FILE_FORMAT = (FORMAT_NAME = RAW.CSV_FMT)
  ON_ERROR = 'CONTINUE';


-- -------------------------------------------------------------
-- Validation queries (run regardless of method)
-- -------------------------------------------------------------
SELECT 'movies'  AS tbl, COUNT(*) AS rows FROM RAW.MOVIES
UNION ALL SELECT 'ratings', COUNT(*) FROM RAW.RATINGS
UNION ALL SELECT 'tags',    COUNT(*) FROM RAW.TAGS
UNION ALL SELECT 'links',   COUNT(*) FROM RAW.LINKS;

-- Expected (ml-latest-small):
--   movies   ~9,742
--   ratings  ~100,836
--   tags     ~3,683
--   links    ~9,742
