# =============================================================
# server.R
# Reactive logic. Reads from `app_data` (built in global.R),
# wires the dropdowns, and renders all tables / plots.
# =============================================================

server <- function(input, output, session) {

  # ----- Populate dropdowns once on connect -----
  observe({
    # Users dropdown: pick a random one to start
    updateSelectInput(
      session, "user_id",
      choices  = app_data$user_ids,
      selected = sample(app_data$user_ids, 1)
    )

    # Movies — server-side selectize (9k options, slow client-side)
    movie_choices <- setNames(
      app_data$movies$MOVIE_ID,
      app_data$movies$TITLE
    )
    updateSelectizeInput(
      session, "target_movie",
      choices = movie_choices,
      server  = TRUE
    )

    # Genres — derived from the movies frame
    all_genres <- unique_genres(app_data$movies)
    updateCheckboxGroupInput(
      session, "cs_genres",
      choices  = all_genres,
      selected = intersect(c("Action", "Comedy"), all_genres)
    )
  })

  # =========================================================
  # TAB 1 — Personalized
  # =========================================================
  observeEvent(input$random_user, {
    updateSelectInput(
      session, "user_id",
      selected = sample(app_data$user_ids, 1)
    )
  })

  recs_data <- reactive({
    req(input$user_id, input$algo, input$n_recs)
    cached_recommend(
      app_data$models[[input$algo]],
      app_data$rmat,
      input$user_id,
      input$n_recs
    ) |>
      left_join(app_data$movies,
                by = c("movie_id" = "MOVIE_ID")) |>
      transmute(
        Title  = TITLE,
        Genres = GENRES,
        Score  = round_safe(score, 3)
      )
  })

  output$rec_table <- renderDT({
    df <- recs_data()
    if (nrow(df) == 0) {
      return(datatable(
        data.frame(Message = "No recommendations available for this user."),
        rownames = FALSE, options = list(dom = "t")
      ))
    }
    datatable(df,
              options = list(pageLength = 10, dom = "tip"),
              rownames = FALSE) |>
      formatStyle("Score",
                  background = styleColorBar(c(0, 5), "#aed4f7"))
  })

  output$user_history <- renderDT({
    req(input$user_id)
    user_row <- app_data$rmat[input$user_id, ]
    rated <- as(user_row, "data.frame")
    if (nrow(rated) == 0) {
      return(datatable(
        data.frame(Message = "No ratings recorded for this user."),
        rownames = FALSE, options = list(dom = "t")
      ))
    }
    rated |>
      arrange(desc(rating)) |>
      head(20) |>
      mutate(item = as.character(item)) |>
      left_join(app_data$movies,
                by = c("item" = "MOVIE_ID")) |>
      transmute(Title = TITLE, Genres = GENRES, Rating = rating) |>
      datatable(rownames = FALSE,
                options = list(pageLength = 10, dom = "tip"))
  })

  # =========================================================
  # TAB 2 — Similar Movies
  # =========================================================
  similar_data <- reactive({
    req(input$target_movie)
    sim <- cached_similar(app_data$rmat, input$target_movie, 10)
    if (is.null(sim) || nrow(sim) == 0) return(NULL)
    sim |>
      left_join(app_data$movies,
                by = c("movie_id" = "MOVIE_ID")) |>
      transmute(
        Title      = TITLE,
        Genres     = GENRES,
        Similarity = round_safe(similarity, 3)
      )
  })

  output$similar_table <- renderDT({
    df <- similar_data()
    if (is.null(df)) {
      return(datatable(
        data.frame(Message = "No similar movies found for this title."),
        rownames = FALSE, options = list(dom = "t")
      ))
    }
    datatable(df, rownames = FALSE,
              options = list(pageLength = 10, dom = "tip"))
  })

  output$sim_plot <- renderPlotly({
    df <- similar_data()
    req(df)
    plot_ly(
      df,
      x = ~Similarity,
      y = ~reorder(Title, Similarity),
      type = "bar", orientation = "h",
      marker = list(color = "#1F4E79")
    ) |>
      layout(
        yaxis = list(title = ""),
        xaxis = list(title = "Cosine similarity"),
        margin = list(l = 220)
      )
  })

  # =========================================================
  # TAB 3 — Cold Start
  # =========================================================
  output$cs_table <- renderDT({
    req(input$cs_genres)
    df <- cold_start_recommend(
      app_data$stats,
      input$cs_genres,
      n           = 15,
      min_ratings = input$cs_min_ratings
    )
    if (nrow(df) == 0) {
      return(datatable(
        data.frame(Message = "No movies match those filters. Lower the rating threshold or pick more genres."),
        rownames = FALSE, options = list(dom = "t")
      ))
    }
    df |>
      transmute(
        Title      = TITLE,
        Genres     = GENRES,
        AvgRating  = round_safe(AVG_RATING, 2),
        NumRatings = NUM_RATINGS
      ) |>
      datatable(rownames = FALSE,
                options = list(pageLength = 15, dom = "tip"))
  })

  # =========================================================
  # TAB 4 — Data Insights
  # =========================================================
  output$plot_rating_dist <- renderPlotly({
    rat <- as(app_data$rmat, "data.frame")
    plot_ly(rat, x = ~rating, type = "histogram",
            nbinsx = 10,
            marker = list(color = "#2E74B5")) |>
      layout(xaxis = list(title = "Rating"),
             yaxis = list(title = "Count"))
  })

  output$top_movies <- renderDT({
    app_data$stats |>
      filter(NUM_RATINGS >= 100) |>
      arrange(desc(AVG_RATING)) |>
      head(20) |>
      transmute(Title = TITLE, Genres = GENRES,
                AvgRating = round_safe(AVG_RATING, 2),
                N = NUM_RATINGS) |>
      datatable(rownames = FALSE,
                options = list(pageLength = 10, dom = "tip"))
  })

  output$plot_genres <- renderPlotly({
    plot_ly(
      app_data$genres,
      x = ~N_MOVIES,
      y = ~reorder(GENRE, N_MOVIES),
      type = "bar", orientation = "h",
      marker = list(color = "#1F4E79")
    ) |>
      layout(xaxis = list(title = "Number of movies"),
             yaxis = list(title = ""))
  })

  output$plot_user_activity <- renderPlotly({
    rat <- as(app_data$rmat, "data.frame")
    counts <- rat |>
      count(user, name = "n_ratings") |>
      arrange(desc(n_ratings))
    plot_ly(counts, x = ~n_ratings, type = "histogram",
            marker = list(color = "#5DA5DA")) |>
      layout(xaxis = list(title = "Ratings per user"),
             yaxis = list(title = "Number of users"))
  })

  # =========================================================
  # TAB 5 — Model Comparison
  # =========================================================
  eval_results <- eventReactive(input$run_eval, {
    source("R/evaluation.R", local = TRUE)
    withProgress(message = "Evaluating models...", value = 0.2, {
      res <- evaluate_models(app_data$rmat)
      incProgress(0.7)
      res
    })
  })

  output$eval_plot <- renderPlot({
    req(eval_results())
    source("R/evaluation.R", local = TRUE)
    plot_eval(eval_results())
  })

  output$eval_table <- renderDT({
    req(eval_results())
    source("R/evaluation.R", local = TRUE)
    summarise_eval(eval_results(), n = 10) |>
      mutate(across(where(is.numeric), \(x) round_safe(x, 3))) |>
      datatable(rownames = FALSE,
                options = list(pageLength = 5, dom = "t"))
  })
}
