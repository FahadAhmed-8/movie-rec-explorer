# =============================================================
# ui.R
# Five-tab navbar UI built on bslib (Bootstrap 5).
# All dropdown choices are populated server-side after global.R
# finishes, so they show empty here until updateSelectInput()
# fires from server.R.
# =============================================================

ui <- page_navbar(
  title = "Movie Recommendation Explorer",
  theme = bs_theme(bootswatch = "flatly", primary = "#1F4E79"),
  underline = TRUE,

  # ===== TAB 1: Personalized =====
  nav_panel(
    "Personalized",
    layout_sidebar(
      sidebar = sidebar(
        selectInput("user_id", "Select user:", choices = NULL),
        selectInput(
          "algo", "Algorithm:",
          choices = c("UBCF", "IBCF", "SVD"),
          selected = "SVD"
        ),
        sliderInput("n_recs", "Number of recs:",
                    min = 5, max = 20, value = 10),
        actionButton("random_user", "Random user",
                     class = "btn-primary w-100")
      ),
      card(
        card_header("Top recommendations"),
        withSpinner(DTOutput("rec_table"))
      ),
      card(
        card_header("This user's recent ratings"),
        withSpinner(DTOutput("user_history"))
      )
    )
  ),

  # ===== TAB 2: Similar Movies =====
  nav_panel(
    "Similar Movies",
    layout_sidebar(
      sidebar = sidebar(
        selectizeInput(
          "target_movie", "Pick a movie:",
          choices = NULL,
          options = list(placeholder = "Type to search...")
        )
      ),
      card(
        card_header("Most similar movies"),
        withSpinner(DTOutput("similar_table"))
      ),
      card(
        card_header("Similarity scores"),
        withSpinner(plotlyOutput("sim_plot", height = "320px"))
      )
    )
  ),

  # ===== TAB 3: Cold Start =====
  nav_panel(
    "New User (Cold Start)",
    layout_sidebar(
      sidebar = sidebar(
        checkboxGroupInput("cs_genres", "Favorite genres:",
                           choices = NULL),
        sliderInput("cs_min_ratings", "Min # ratings:",
                    min = 10, max = 500, value = 100, step = 10)
      ),
      card(
        card_header("Recommendations for you"),
        withSpinner(DTOutput("cs_table"))
      )
    )
  ),

  # ===== TAB 4: Insights =====
  nav_panel(
    "Data Insights",
    layout_columns(
      card(
        card_header("Rating distribution"),
        withSpinner(plotlyOutput("plot_rating_dist"))
      ),
      card(
        card_header("Top 20 movies"),
        withSpinner(DTOutput("top_movies"))
      )
    ),
    layout_columns(
      card(
        card_header("Genre popularity"),
        withSpinner(plotlyOutput("plot_genres"))
      ),
      card(
        card_header("User activity"),
        withSpinner(plotlyOutput("plot_user_activity"))
      )
    )
  ),

  # ===== TAB 5: Model Comparison =====
  nav_panel(
    "Model Comparison",
    card(
      card_header("Algorithm performance"),
      p("Click the button to run a fresh evaluation. ",
        "This trains all five algorithms on an 80/20 split — ",
        "expect ~30-60 seconds."),
      actionButton("run_eval", "Run evaluation",
                   class = "btn-primary"),
      withSpinner(plotOutput("eval_plot", height = "500px")),
      withSpinner(DTOutput("eval_table"))
    )
  ),

  nav_spacer(),
  nav_item(
    tags$a("Docs", href = "https://github.com/", target = "_blank")
  )
)
