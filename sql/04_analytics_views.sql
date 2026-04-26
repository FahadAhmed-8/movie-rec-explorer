-- =============================================================
-- 04_analytics_views.sql
-- Movie Recommendation Explorer — analytics view + clustering
--
-- Run AFTER all four CSVs are loaded into the RAW schema.
-- Pre-aggregates per-movie statistics so the Shiny app doesn't
-- recompute them on every page load.
-- =============================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE COMPUTE_WH;
USE DATABASE MOVIELENS_DB;

-- -------------------------------------------------------------
-- 1. Convert any Unix-epoch timestamps that slipped through as
--    strings (only needed if you used the Snowsight UI loader
--    and the timestamp column ended up as VARCHAR/NUMBER).
--    Safe to skip if they're already TIMESTAMP.
-- -------------------------------------------------------------
-- UPDATE RAW.RATINGS SET rated_at  = TO_TIMESTAMP(rated_at::NUMBER);
-- UPDATE RAW.TAGS    SET tagged_at = TO_TIMESTAMP(tagged_at::NUMBER);

-- -------------------------------------------------------------
-- 2. Movie-level rollup
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW ANALYTICS.MOVIE_STATS AS
SELECT
  m.movie_id,
  m.title,
  m.genres,
  COUNT(r.rating)        AS num_ratings,
  AVG(r.rating)          AS avg_rating,
  STDDEV(r.rating)       AS rating_std,
  MIN(r.rated_at)        AS first_rated,
  MAX(r.rated_at)        AS last_rated
FROM MOVIELENS_DB.RAW.MOVIES m
LEFT JOIN MOVIELENS_DB.RAW.RATINGS r ON m.movie_id = r.movie_id
GROUP BY m.movie_id, m.title, m.genres;

-- -------------------------------------------------------------
-- 3. Genre-level rollup (LATERAL split on the pipe-delimited
--    genres column)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW ANALYTICS.GENRE_BREAKDOWN AS
SELECT TRIM(value) AS genre,
       COUNT(*)   AS n_movies
FROM MOVIELENS_DB.RAW.MOVIES,
     LATERAL SPLIT_TO_TABLE(genres, '|')
GROUP BY TRIM(value)
ORDER BY n_movies DESC;

-- -------------------------------------------------------------
-- 4. Clustering on (user_id, movie_id) — index-equivalent for
--    the recommender filter queries.
-- -------------------------------------------------------------
ALTER TABLE MOVIELENS_DB.RAW.RATINGS CLUSTER BY (user_id, movie_id);

-- -------------------------------------------------------------
-- 5. Validate
-- -------------------------------------------------------------
SELECT * FROM ANALYTICS.MOVIE_STATS
  ORDER BY num_ratings DESC
  LIMIT 10;

SELECT * FROM ANALYTICS.GENRE_BREAKDOWN LIMIT 10;
