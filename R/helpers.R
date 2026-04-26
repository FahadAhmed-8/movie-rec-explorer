# =============================================================
# R/helpers.R
# Small utilities used across the app: genre parsing, formatting,
# safe lookups.
# =============================================================

suppressPackageStartupMessages({
  library(dplyr)
})

#' Split a pipe-delimited genres string into a character vector.
parse_genres <- function(genre_str) {
  if (is.null(genre_str) || is.na(genre_str) || genre_str == "") {
    return(character(0))
  }
  strsplit(genre_str, "\\|")[[1]]
}

#' All distinct genres across the movies frame.
unique_genres <- function(movies_df) {
  sort(unique(unlist(lapply(movies_df$GENRES, parse_genres))))
}

#' Round a numeric vector for display, NA-safe.
round_safe <- function(x, digits = 2) {
  ifelse(is.na(x), NA_real_, round(x, digits))
}

#' Look up titles for a vector of movie IDs (returns same length).
titles_for <- function(movie_ids, movies_df) {
  idx <- match(movie_ids, movies_df$MOVIE_ID)
  movies_df$TITLE[idx]
}

#' Pretty-print a star rating (e.g. 4.25 -> "4.25 ★").
star <- function(x) {
  paste0(format(round_safe(x, 2), nsmall = 2), " ★")
}
