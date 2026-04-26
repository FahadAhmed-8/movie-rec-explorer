# =============================================================
# R/evaluation.R
# Train/test split, ROC + Precision/Recall + RMSE for the
# three CF algorithms vs. Random / Popular baselines.
# =============================================================

suppressPackageStartupMessages({
  library(recommenderlab)
})

#' Run recommenderlab's standard evaluation protocol.
#'
#' @param rmat        realRatingMatrix
#' @param train_pct   fraction held for training (default 0.8)
#' @param given       N held-out ratings per test user
#' @param good_rating threshold for "relevant" (>=4 by default)
#' @param topN        vector of top-N cutoffs to evaluate
#' @return list(topn = ..., ratings = ...)
evaluate_models <- function(rmat,
                            train_pct   = 0.8,
                            given       = 10,
                            good_rating = 4,
                            topN        = c(5, 10, 20)) {

  scheme <- evaluationScheme(
    rmat,
    method     = "split",
    train      = train_pct,
    given      = given,
    goodRating = good_rating
  )

  algorithms <- list(
    "Random"  = list(name = "RANDOM"),
    "Popular" = list(name = "POPULAR"),
    "UBCF"    = list(name = "UBCF",
                     param = list(method = "Cosine", nn = 30)),
    "IBCF"    = list(name = "IBCF",
                     param = list(method = "Cosine", k = 30)),
    "SVD"     = list(name = "SVD",
                     param = list(k = 50))
  )

  topn_results <- evaluate(scheme, algorithms,
                           type = "topNList", n = topN)
  pred_results <- evaluate(scheme, algorithms,
                           type = "ratings")

  list(topn = topn_results, ratings = pred_results)
}

#' Quick visual: ROC + Precision-Recall side by side.
plot_eval <- function(eval_results) {
  op <- par(mfrow = c(1, 2))
  on.exit(par(op), add = TRUE)
  plot(eval_results$topn,
       annotate = TRUE, legend = "topleft",
       main = "ROC Curves")
  plot(eval_results$topn, "prec/rec",
       annotate = TRUE, main = "Precision-Recall")
}

#' Tidy summary table — one row per algorithm at top-N.
summarise_eval <- function(eval_results, n = 10) {
  topn   <- avg(eval_results$topn)
  ratings <- avg(eval_results$ratings)

  algos <- names(topn)
  out <- lapply(algos, function(a) {
    row_topn   <- topn[[a]]
    row_rating <- ratings[[a]]
    target_idx <- which(rownames(row_topn) == as.character(n))
    if (length(target_idx) == 0) target_idx <- 1
    data.frame(
      algorithm = a,
      RMSE      = unname(row_rating[, "RMSE"]),
      MAE       = unname(row_rating[, "MAE"]),
      precision = unname(row_topn[target_idx, "precision"]),
      recall    = unname(row_topn[target_idx, "recall"]),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, out)
}
