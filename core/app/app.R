library(shiny)
library(bslib)
library(DT)
library(ggplot2)
library(scales)
library(shinyFiles)

source(file.path("R", "data.R"), encoding = "UTF-8")
source(file.path("R", "theme.R"), encoding = "UTF-8")
source(file.path("R", "modules", "mod_coverage.R"), encoding = "UTF-8")
source(file.path("R", "modules", "mod_primary.R"), encoding = "UTF-8")
source(file.path("R", "modules", "mod_network.R"), encoding = "UTF-8")
source(file.path("R", "modules", "mod_event.R"), encoding = "UTF-8")

default_data_dir <- resolve_app_data_dir()
app_data <- shiny::reactiveVal(
  load_app_data(default_data_dir)
)
data_roots <- c(
  Home = normalizePath("~", winslash = "/", mustWork = FALSE),
  Project = normalizePath(getwd(), winslash = "/", mustWork = FALSE)
)

ui <- page_navbar(
  title = tr("app_title"),
  theme = app_theme(),
  header = tags$head(tags$style(HTML(app_css))),
  nav_item(
    tags$div(
      class = "data-source",
      shinyFiles::shinyDirButton(
        "data_dir",
        tr("data_dir_button"),
        tr("choose_data_dir"),
        icon = shiny::icon("folder-open"),
        class = "btn btn-outline-light btn-sm"
      )
    )
  ),
  nav_panel(
    tr("nav_coverage"),
    mod_coverage_ui("coverage")
  ),
  nav_panel(
    tr("nav_primary"),
    mod_primary_ui("primary")
  ),
  nav_panel(
    tr("nav_network"),
    mod_network_ui("network")
  ),
  nav_panel(
    tr("nav_event"),
    mod_event_ui("event")
  ),
  nav_item(
    tags$span(
      class = "data-source",
      tr("data_source_note")
    )
  )
)

server <- function(input, output, session) {
  shinyFiles::shinyDirChoose(
    input,
    "data_dir",
    roots = data_roots,
    filetypes = c("csv")
  )

  shiny::observeEvent(input$data_dir, {
    selected <- tryCatch(
      shinyFiles::parseDirPath(data_roots, input$data_dir),
      error = function(error) character()
    )
    if (length(selected) == 0L) {
      return()
    }
    loaded <- tryCatch(
      load_app_data(selected),
      error = function(error) empty_app_data(selected)
    )
    if (!isTRUE(loaded$ok)) {
      shiny::showNotification(
        tr("data_load_failed"),
        type = "error",
        duration = 6
      )
      return()
    }
    app_data(loaded)
    shiny::showNotification(
      paste(tr("data_loaded"), loaded$path),
      type = "message",
      duration = 4
    )
  })

  mod_coverage_server("coverage", app_data)
  mod_primary_server("primary", app_data)
  mod_network_server("network", app_data)
  mod_event_server("event", app_data)
}

shinyApp(ui, server)
