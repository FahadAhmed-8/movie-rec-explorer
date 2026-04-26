# =============================================================
# R/data_loader.R
# SQL pushdown queries — return slim data frames to R.
#
# Key principle: aggregate / filter in Snowflake, never in R.
# =============================================================

suppressPackageStartupMessages({
  library(DBI)
  library(dplyr)
})

#' Pull only "useful" ratings into R.
#'
#' Filters down to active users and popular movies before
#' transferring to R, which keeps the sparse matrix small.
#'
#' @param con   live Snowflake connection
#' @param min_user_ratings  drop users with fewer than N ratings
#' @param min_movie_ratings drop movies with fewer than N ratings
#' @return data.frame with columns USER_ID, MOVIE_ID, RATING
load_filtered_ratings <- function(con,
                                  min_user_ratings  = 20,
                                  min_movie_ratings = 50) {
  query <- sprintf("
    WITH active_users AS (
      SELECT user_id
      FROM RAW.RATINGS
      GROUP BY user_id
      HAVING COUNT(*) >= %d
    ),
    popular_movies AS (
      SELECT movie_id
      FROM RAW.RATINGS
      GROUP BY movie_id
      HAVING COUNT(*) >= %d
    )
    SELECT r.user_id, r.movie_id, r.rating
    FROM RAW.RATINGS r
    JOIN active_users  u USING (user_id)
    JOIN popular_movies m USING (movie_id)
  ", min_user_ratings, min_movie_ratings)

  dbGetQuery(con, query)
}

#' Movie metadata: id, title, pipe-delimited genre string.
load_movies <- function(con) {
  dbGetQuery(con, "
    SELECT movie_id, title, genres
    FROM RAW.MOVIES
  ")
}

#' Per-movie aggregate stats (uses ANALYTICS.MOVIE_STATS).
load_movie_stats <- function(con, min_ratings = 10) {
  q <- sprintf("
    SELECT *
    FROM ANALYTICS.MOVIE_STATS
    WHERE num_ratings >= %d
    ORDER BY avg_rating DESC
  ", min_ratings)
  dbGetQuery(con, q)
}

#' Genre-level rollup (uses ANALYTICS.GENRE_BREAKDOWN).
load_genre_breakdown <- function(con) {
  dbGetQuery(con, "
    SELECT genre, n_movies
    FROM ANALYTICS.GENRE_BREAKDOWN
    ORDER BY n_movies DESC
  ")
}

#' Convenience: pull a small sample for sanity-checking.
load_sample_ratings <- function(con, n = 1000) {
  q <- sprintf("SELECT user_id, movie_id, rating FROM RAW.RATINGS LIMIT %d", n)
  dbGetQuery(con, q)
}
