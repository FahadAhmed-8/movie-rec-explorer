# =============================================================
# scripts/download_data.R
# One-shot fetch of MovieLens ml-latest-small (~1 MB zipped,
# ~3 MB unzipped). Idempotent — skips if already present.
#
# Usage from RStudio:
#   source("scripts/download_data.R")
# Or from a terminal in the project root:
#   Rscript scripts/download_data.R
# =============================================================

ZIP_URL  <- "https://files.grouplens.org/datasets/movielens/ml-latest-small.zip"
DEST_DIR <- "data"
TMP_ZIP  <- file.path(DEST_DIR, "ml-latest-small.zip")
NEEDED   <- c("movies.csv", "ratings.csv", "tags.csv", "links.csv")

dir.create(DEST_DIR, showWarnings = FALSE)

have_all <- all(file.exists(file.path(DEST_DIR, NEEDED)))
if (have_all) {
  message("All four CSVs already present in '", DEST_DIR, "'. Skipping download.")
} else {
  message("Downloading ml-latest-small from ", ZIP_URL)
  utils::download.file(ZIP_URL, TMP_ZIP, mode = "wb")

  message("Unzipping...")
  utils::unzip(TMP_ZIP, exdir = DEST_DIR)

  # The archive nests files inside ml-latest-small/. Flatten.
  inner <- file.path(DEST_DIR, "ml-latest-small")
  if (dir.exists(inner)) {
    for (f in NEEDED) {
      src <- file.path(inner, f)
      if (file.exists(src)) {
        file.rename(src, file.path(DEST_DIR, f))
      }
    }
    unlink(inner, recursive = TRUE)
  }

  unlink(TMP_ZIP)
  message("Done. Files in data/:")
  print(list.files(DEST_DIR))
}

# Sanity-check: row counts of each CSV
for (f in NEEDED) {
  p <- file.path(DEST_DIR, f)
  if (file.exists(p)) {
    n <- length(readLines(p, warn = FALSE)) - 1L  # minus header
    message(sprintf("  %-12s  %7d rows", f, n))
  }
}
