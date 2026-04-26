# =============================================================
# global.R
# Loaded ONCE before app start. Heavy work (Snowflake fetch +
# model training) happens here so the UI starts fast.
#
# On a warm cache run, this should finish in <5 seconds.
# On a cold start (no cache/models.rds), it takes ~30-45s.
# =============================================================

suppressPackageStartupMessages({
  library(shiny)
  library(bslib)
  library(DT)
  library(plotly)
  library(dplyr)
  library(memoise)
  library(shinycssloaders)
})

# Read .Renviron in case the app is launched outside RStudio
if (file.exists(".Renviron")) {
  readRenviron(".Renviron")
}

source("R/connect.R",      local = FALSE)
source("R/data_loader.R",  local = FALSE)
source("R/recommender.R",  local = FALSE)
source("R/helpers.R",      local = FALSE)

CACHE_FILE <- "cache/models.rds"

if (file.exists(CACHE_FILE)) {
  message("[global] Loading cached app data from ", CACHE_FILE)
  app_data <- readRDS(CACHE_FILE)
} else {
  message("[global] No cache found. Connecting to Snowflake...")
  con <- get_snowflake_conn()

  message("[global] Pulling filtered ratings...")
  ratings <- load_filtered_ratings(con)
  message("[global]   ", nrow(ratings), " ratings loaded")

  message("[global] Pulling movies + stats + genres...")
  movies <- load_movies(con)
  stats  <- load_movie_stats(con)
  genres <- load_genre_breakdown(con)

  dbDisconnect(con)

  message("[global] Building sparse rating matrix...")
  rm_obj <- build_rating_matrix(ratings)
  message("[global]   matrix is ",
          nrow(rm_obj$rmat), " users x ",
          ncol(rm_obj$rmat), " movies")

  message("[global] Training UBCF + IBCF + SVD...")
  models <- train_models(rm_obj$rmat)

  app_data <- list(
    rmat      = rm_obj$rmat,
    user_ids  = rm_obj$user_ids,
    movie_ids = rm_obj$movie_ids,
    movies    = movies,
    stats     = stats,
    genres    = genres,
    models    = models
  )

  dir.create("cache", showWarnings = FALSE)
  saveRDS(app_data, CACHE_FILE)
  message("[global] Cached models to ", CACHE_FILE)
}

# --- Type harmonization ---
# The sparse rating matrix uses CHARACTER row/col names (movie IDs).
# Snowflake returns MOVIE_ID as numeric. Force movies$MOVIE_ID and
# stats$MOVIE_ID to character so left_joins on movie_id work for both
# fresh loads and cached app_data from prior versions.
app_data$movies$MOVIE_ID <- as.character(app_data$movies$MOVIE_ID)
app_data$stats$MOVIE_ID  <- as.character(app_data$stats$MOVIE_ID)

# Memoise expensive prediction calls — second hit returns instantly.
cached_recommend <- memoise(recommend_for_user)
cached_similar   <- memoise(similar_movies)

message("[global] Ready. ",
        length(app_data$user_ids), " users, ",
        nrow(app_data$movies),     " movies.")
