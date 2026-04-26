-- =============================================================
-- 02_create_tables.sql
-- Movie Recommendation Explorer — RAW table definitions
-- Run AFTER 01_setup_db.sql.
-- =============================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE COMPUTE_WH;
USE DATABASE MOVIELENS_DB;
USE SCHEMA RAW;

-- Movie metadata
CREATE OR REPLACE TABLE RAW.MOVIES (
  movie_id  INT,
  title     VARCHAR(500),
  genres    VARCHAR(500)
);

-- Core ratings table (timestamp loaded as raw NUMBER for now,
-- converted to TIMESTAMP in step 04)
CREATE OR REPLACE TABLE RAW.RATINGS (
  user_id   INT,
  movie_id  INT,
  rating    FLOAT,
  rated_at  TIMESTAMP
);

-- Free-text tags (optional, used for content-based stretch goal)
CREATE OR REPLACE TABLE RAW.TAGS (
  user_id   INT,
  movie_id  INT,
  tag       VARCHAR(500),
  tagged_at TIMESTAMP
);

-- External IDs (IMDB / TMDB) for poster fetching stretch goal
CREATE OR REPLACE TABLE RAW.LINKS (
  movie_id  INT,
  imdb_id   VARCHAR(20),
  tmdb_id   VARCHAR(20)
);

-- Verify
SHOW TABLES IN SCHEMA RAW;
