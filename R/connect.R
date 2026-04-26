# =============================================================
# R/connect.R
# Snowflake connection helper.
#
# Uses RSA key-pair authentication (required because the trial
# account enforces MFA, which blocks plain password auth from
# both Python and ODBC). The private key lives at
# .snowflake/rsa_key.p8 (gitignored).
# =============================================================

suppressPackageStartupMessages({
  library(DBI)
  library(odbc)
})

#' Open a Snowflake ODBC connection (key-pair auth).
get_snowflake_conn <- function() {
  key_file <- Sys.getenv("SF_PRIV_KEY_FILE", ".snowflake/rsa_key.p8")
  # ODBC needs an absolute path on Windows
  if (!file.exists(key_file)) {
    stop("Private key file not found: ", normalizePath(key_file, mustWork = FALSE))
  }
  key_file_abs <- normalizePath(key_file)

  dbConnect(
    odbc::odbc(),
    Driver        = "SnowflakeDSIIDriver",
    Server        = Sys.getenv("SF_SERVER"),
    UID           = Sys.getenv("SF_USER"),
    AUTHENTICATOR = "SNOWFLAKE_JWT",
    PRIV_KEY_FILE = key_file_abs,
    Database      = Sys.getenv("SF_DATABASE", "MOVIELENS_DB"),
    Schema        = Sys.getenv("SF_SCHEMA",   "RAW"),
    Warehouse     = Sys.getenv("SF_WAREHOUSE", "COMPUTE_WH"),
    Role          = Sys.getenv("SF_ROLE",      "ACCOUNTADMIN"),
    timeout       = 30
  )
}

#' Quick smoke test. Prints the Snowflake server version on success.
test_connection <- function() {
  con <- tryCatch(
    get_snowflake_conn(),
    error = function(e) {
      message("Connection failed: ", e$message)
      NULL
    }
  )
  if (is.null(con)) return(FALSE)

  on.exit(dbDisconnect(con), add = TRUE)
  res <- dbGetQuery(con, "SELECT CURRENT_VERSION() AS v, CURRENT_USER() AS u, CURRENT_ROLE() AS r")
  message("Connected.")
  message("  Snowflake : ", res$V[[1]])
  message("  User      : ", res$U[[1]])
  message("  Role      : ", res$R[[1]])
  TRUE
}

# Run interactively with: source("R/connect.R"); test_connection()
