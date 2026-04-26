# =============================================================
# app.R
# Entry point. Sources global, ui, server in order and launches.
#
# Run from RStudio with the blue "Run App" button, or from a
# terminal:
#   R -e "shiny::runApp(getwd(), launch.browser = TRUE)"
# =============================================================

source("global.R", local = FALSE)
source("ui.R",     local = FALSE)
source("server.R", local = FALSE)

shinyApp(ui = ui, server = server)
