# =============================================================
# scripts/install_packages.R
# Run once after installing R + RStudio.
# =============================================================

pkgs <- c(
  "DBI",             # database interface
  "odbc",            # ODBC bridge for Snowflake
  "dplyr",           # data wrangling
  "dbplyr",          # SQL translation
  "tidyr",           # tidy ops
  "recommenderlab",  # CF models
  "Matrix",          # sparse matrices
  "shiny",           # web framework
  "bslib",           # Bootstrap 5 themes
  "shinydashboard",  # extra layout helpers
  "DT",              # interactive tables
  "plotly",          # interactive plots
  "ggplot2",         # static plots
  "memoise",         # function caching
  "shinycssloaders", # loading spinners
  "rsconnect"        # deploy to shinyapps.io
)

to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install) > 0) {
  message("Installing: ", paste(to_install, collapse = ", "))
  install.packages(to_install)
} else {
  message("All required packages already installed.")
}

invisible(lapply(pkgs, function(p) {
  ok <- requireNamespace(p, quietly = TRUE)
  message(sprintf("  %s ... %s", p, if (ok) "OK" else "MISSING"))
}))
