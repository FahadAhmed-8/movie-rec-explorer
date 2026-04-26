# Movie Recommendation Explorer

End-to-end interactive analytics app: **Snowflake** (data warehouse) → **R + recommenderlab** (collaborative filtering) → **Shiny + bslib** (frontend).

Five tabs: Personalized recs, Similar movies, Cold-start, Data insights, Model comparison.

---

## Project layout

```
movie-rec-explorer/
├── R/                 # R modules sourced by global.R
│   ├── connect.R
│   ├── data_loader.R
│   ├── recommender.R
│   ├── evaluation.R
│   └── helpers.R
├── sql/               # Snowflake SQL scripts (run in order)
│   ├── 01_setup_db.sql
│   ├── 02_create_tables.sql
│   ├── 03_load_data.sql
│   └── 04_analytics_views.sql
├── scripts/
│   ├── install_packages.R     # one-shot R package install
│   └── download_data.R        # fetches MovieLens ml-latest-small
├── data/              # CSVs (gitignored)
├── cache/             # cached models.rds (gitignored)
├── www/style.css      # custom CSS
├── global.R           # heavy startup work + caching
├── ui.R               # 5-tab navbar layout
├── server.R           # reactive logic
├── app.R              # entry point
├── Dockerfile         # optional container build
├── .Renviron.example  # copy to .Renviron and fill creds
└── .gitignore
```

---

## End-to-end setup (do this once)

### 1. Install R + RStudio + Snowflake ODBC driver

- R 4.2+: https://cran.r-project.org
- RStudio Desktop: https://posit.co/download/rstudio-desktop/
- Snowflake ODBC driver: https://docs.snowflake.com/en/developer-guide/odbc/odbc
  - On Windows, after install, open **ODBC Data Sources (64-bit)** → Drivers tab → confirm `SnowflakeDSIIDriver` is listed.
  - On Mac, the driver lives at `/opt/snowflake/snowflakeodbc/lib/`.
  - On Linux, also `apt-get install unixodbc unixodbc-dev`.

### 2. Create a Snowflake free trial account

1. Go to https://signup.snowflake.com.
2. Standard edition, AWS, any region.
3. Verify email, set password.
4. Note your account identifier — it looks like `xy12345.us-east-1.aws`.
   - Your full server hostname is `<account>.snowflakecomputing.com`.
   - You get a 30-day, $400 trial — more than enough for this project.

### 3. Clone the project and install R packages

```r
# In RStudio, with this folder set as the working directory:
source("scripts/install_packages.R")
```

### 4. Download the MovieLens dataset

```r
source("scripts/download_data.R")
# → drops movies.csv / ratings.csv / tags.csv / links.csv into data/
```

### 5. Run the SQL scripts in Snowsight

In Snowflake's web UI (Snowsight), open a **SQL Worksheet** and run, in order:

1. `sql/01_setup_db.sql` — creates the warehouse, database, RAW + ANALYTICS schemas.
2. `sql/02_create_tables.sql` — creates the four RAW tables.
3. **Load CSVs** — easiest path is the Snowsight UI loader:
   - Data → Databases → MOVIELENS_DB → RAW → click each table → **Load Data** button (top right).
   - Upload the matching CSV from `data/`. Wizard defaults work; check "First line contains the headers".
   - Repeat for all four tables.
   - For the harder scripted path (named stage + `COPY INTO`), see `sql/03_load_data.sql`.
4. `sql/04_analytics_views.sql` — builds `ANALYTICS.MOVIE_STATS`, `ANALYTICS.GENRE_BREAKDOWN`, and clusters the ratings table.

Validate with the queries at the bottom of each file. Expected counts for `ml-latest-small`:

| Table     | Rows     |
|-----------|----------|
| MOVIES    | ~9,742   |
| RATINGS   | ~100,836 |
| TAGS      | ~3,683   |
| LINKS     | ~9,742   |

### 6. Set up your .Renviron

```bash
cp .Renviron.example .Renviron
# then edit .Renviron and fill in your real Snowflake values
```

Restart your R session (Session → Restart R). Test:

```r
source("R/connect.R")
test_connection()
# → Connected. Snowflake version: 8.x.x
```

### 7. Run the Shiny app

In RStudio, open `app.R` and click the blue **Run App** button.

Cold start (first run, no `cache/models.rds`): ~30–45s. Warm cache: ~3s.

---

## Two-week implementation timeline

The doc breaks the build into 14 days. Quick map of where each scaffolded file fits:

**Week 1 — backend**

| Day | What you do                                                 | Touches                                     |
|-----|-------------------------------------------------------------|---------------------------------------------|
| 1   | Sign up Snowflake. Install R / RStudio / ODBC.              | `scripts/install_packages.R`                |
| 2   | Run all SQL scripts. Load 4 CSVs. Validate counts.          | `sql/*.sql`                                 |
| 3   | Set up `.Renviron`. Run `test_connection()`.                | `.Renviron`, `R/connect.R`                  |
| 4   | Pull filtered ratings, build sparse matrix.                 | `R/data_loader.R`, `R/recommender.R`        |
| 5   | Train UBCF + IBCF + SVD. `saveRDS()` into `cache/`.         | `R/recommender.R`, `global.R`               |
| 6   | Run `evaluate_models()`. Generate ROC + PR plots.           | `R/evaluation.R`                            |
| 7   | Buffer day. Refactor + comment.                             |                                             |

**Week 2 — frontend & polish**

| Day | What you do                                                 | Touches                                     |
|-----|-------------------------------------------------------------|---------------------------------------------|
| 8   | Skeleton Shiny app. 5 empty tabs render.                    | `ui.R`, `server.R`, `global.R`, `app.R`     |
| 9   | Tab 1 (Personalized): user dropdown + algo + table.         | `server.R`                                  |
| 10  | Tab 2 (Similar Movies): searchable dropdown + bar chart.    | `server.R`                                  |
| 11  | Tab 3 (Cold Start) + Tab 4 (Insights).                      | `server.R`                                  |
| 12  | Tab 5 (Model Comparison). Apply theme + custom CSS.         | `ui.R`, `www/style.css`                     |
| 13  | Deploy to shinyapps.io. Set env vars.                       | (see Deployment below)                      |
| 14  | README, screenshots, 2-min demo, push to GitHub.            |                                             |

---

## Deployment

### shinyapps.io (free tier — recommended)

```r
install.packages("rsconnect")
# Get token from https://www.shinyapps.io → Account → Tokens → Show
# Paste the rsconnect::setAccountInfo(...) line into the R console.
```

In RStudio, open `app.R` → click the blue **Publish** button.

**Important:** the `.Renviron` file is *not* uploaded. Set environment variables in the shinyapps.io dashboard:

> Apps → your app → Settings → Variables → add `SF_USER`, `SF_PWD`, `SF_SERVER`, `SF_DATABASE`, `SF_SCHEMA`, `SF_WAREHOUSE`, `SF_ROLE`.

### Posit Connect Cloud (alternative)

- Visit https://connect.posit.cloud and connect your GitHub.
- Push this repo, then in Connect Cloud → Publish → select repo.
- Set the same environment variables under app settings.

### Local Docker demo

```bash
docker build -t movierec .
docker run --rm -p 3838:3838 \
  -e SF_SERVER=...  -e SF_USER=...  -e SF_PWD=... \
  -e SF_DATABASE=MOVIELENS_DB -e SF_SCHEMA=RAW \
  -e SF_WAREHOUSE=COMPUTE_WH  -e SF_ROLE=ACCOUNTADMIN \
  movierec
# → open http://localhost:3838/movierec/
```

---

## Pre-deploy checklist

- [ ] No credentials anywhere in code (grep the repo).
- [ ] `.Renviron` is in `.gitignore`.
- [ ] `data/` and `cache/` are gitignored.
- [ ] App tested with cleared cache (delete `cache/models.rds`, restart).
- [ ] Live URL works in an incognito window.
- [ ] Snowflake env vars correctly set on the deploy host.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `nanodbc/nanodbc.cpp:xxx: 00000: [unixODBC][Driver Manager]Can't open lib 'SnowflakeDSIIDriver'` | Driver not on the path. Re-install Snowflake ODBC. On Linux, also install `unixodbc-dev`. |
| `dbConnect` hangs / times out | `SF_SERVER` must include the full account locator (`xy12345.us-east-1.aws.snowflakecomputing.com`). Warehouse may be suspended; first connect takes 5–10s. |
| Memory error in `build_rating_matrix` | Raise the filter thresholds: `load_filtered_ratings(con, min_user_ratings = 50, min_movie_ratings = 100)`. |
| `recommenderlab` very slow | UBCF is the slowest. Drop `nn = 30` to `15`, or set the default algo to SVD. |
| Shiny app blank screen | Open browser dev console (F12). Usually a missing `library()` in `global.R` or a typo in a UI element id. |
| `shinyapps.io` deploy fails | Inspect the deploy log. Run `rsconnect::appDependencies()` to see what's being uploaded. |
| Snowflake credits running low | Confirm warehouse `AUTO_SUSPEND = 60`. Stay on `XSMALL`. |
| Models retrain on every app start | `cache/models.rds` isn't being written. Check the `cache/` folder exists and the process has write permission. |
| Column case mismatch in dplyr joins | Snowflake returns columns in UPPERCASE. Use `USER_ID`, `MOVIE_ID`, `TITLE`, `GENRES` — not lowercase. |

---

## References

- recommenderlab vignette: https://cran.r-project.org/web/packages/recommenderlab/vignettes/recommenderlab.pdf
- Shiny tutorial: https://shiny.posit.co/r/getstarted/
- bslib themes: https://rstudio.github.io/bslib/
- Snowflake ODBC docs: https://docs.snowflake.com/en/developer-guide/odbc/odbc
- DBI + odbc guide: https://solutions.posit.co/connections/db/databases/snowflake/
- MovieLens datasets: https://grouplens.org/datasets/movielens/

**Citation for MovieLens** (required if you publish this work):

> F. Maxwell Harper and Joseph A. Konstan. 2015. *The MovieLens Datasets: History and Context.* ACM Transactions on Interactive Intelligent Systems (TiiS) 5, 4: 19:1–19:19.
