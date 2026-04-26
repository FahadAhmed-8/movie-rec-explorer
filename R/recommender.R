# =============================================================
# R/recommender.R
# Build sparse rating matrix, train UBCF / IBCF / SVD, and
# expose top-N + similar-item + cold-start recommend helpers.
# =============================================================

suppressPackageStartupMessages({
  library(recommenderlab)
  library(Matrix)
  library(dplyr)
})

#' Convert a long-format ratings data.frame into a
#' realRatingMatrix.
#'
#' @param ratings_df data.frame with USER_ID, MOVIE_ID, RATING
#'        (Snowflake returns columns as UPPERCASE).
#' @return list(rmat, user_ids, movie_ids)
build_rating_matrix <- function(ratings_df) {
  user_factor  <- factor(ratings_df$USER_ID)
  movie_factor <- factor(ratings_df$MOVIE_ID)

  m <- sparseMatrix(
    i = as.integer(user_factor),
    j = as.integer(movie_factor),
    x = ratings_df$RATING,
    dimnames = list(levels(user_factor), levels(movie_factor))
  )

  list(
    rmat      = as(m, "realRatingMatrix"),
    user_ids  = levels(user_factor),
    movie_ids = levels(movie_factor)
  )
}

#' Train UBCF + IBCF + SVD on a realRatingMatrix.
#' Tweak parameters here if eval suggests different defaults.
train_models <- function(rmat) {
  list(
    UBCF = Recommender(
      rmat, method = "UBCF",
      parameter = list(method = "Cosine", nn = 30, normalize = "center")
    ),
    IBCF = Recommender(
      rmat, method = "IBCF",
      parameter = list(method = "Cosine", k = 30, normalize = "center")
    ),
    SVD = Recommender(
      rmat, method = "SVD",
      parameter = list(k = 50, normalize = "center")
    )
  )
}

#' Top-N recommendations for one user.
#'
#' @param model recommenderlab Recommender
#' @param rmat  the same realRatingMatrix used at training
#' @param user_id row name (character) in `rmat`
#' @param n     number of recs
#' @return data.frame(movie_id, score)
recommend_for_user <- function(model, rmat, user_id, n = 10) {
  if (!user_id %in% rownames(rmat)) {
    return(data.frame(
      movie_id = character(0),
      score    = numeric(0),
      stringsAsFactors = FALSE
    ))
  }
  pred <- predict(model, rmat[user_id, ], n = n)
  recs <- as(pred, "list")[[1]]
  if (length(recs) == 0) {
    return(data.frame(
      movie_id = character(0),
      score    = numeric(0),
      stringsAsFactors = FALSE
    ))
  }
  scores <- as(pred, "matrix")[1, recs]
  data.frame(
    movie_id = recs,
    score    = as.numeric(scores),
    stringsAsFactors = FALSE
  )
}

#' Item-item similarity for a single target movie.
#' @return data.frame(movie_id, similarity) of top-N neighbours.
similar_movies <- function(rmat, target_movie, n = 10) {
  if (!target_movie %in% colnames(rmat)) return(NULL)
  sim_mat <- similarity(
    rmat[, target_movie], rmat,
    method = "cosine", which = "items"
  )
  sim_vec <- as(sim_mat, "matrix")[1, ]
  sim_vec <- sim_vec[names(sim_vec) != target_movie]
  sim_vec <- sim_vec[!is.na(sim_vec)]
  if (length(sim_vec) == 0) return(NULL)

  top <- sort(sim_vec, decreasing = TRUE)[seq_len(min(n, length(sim_vec)))]
  data.frame(
    movie_id   = names(top),
    similarity = as.numeric(top),
    stringsAsFactors = FALSE
  )
}

#' Cold-start: popularity-weighted top movies in the chosen genres.
#'
#' Score = avg_rating * log10(num_ratings) — penalises 5-star
#' movies that only have 3 ratings.
cold_start_recommend <- function(movie_stats,
                                 genres,
                                 n = 10,
                                 min_ratings = 50) {
  if (length(genres) == 0) {
    return(movie_stats[0, ])
  }
  pattern <- paste(genres, collapse = "|")
  movie_stats |>
    dplyr::filter(NUM_RATINGS >= min_ratings,
                  grepl(pattern, GENRES)) |>
    dplyr::mutate(score = AVG_RATING * log10(NUM_RATINGS)) |>
    dplyr::arrange(dplyr::desc(score)) |>
    head(n)
}
