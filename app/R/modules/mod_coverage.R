mod_coverage_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::layout_column_wrap(
    width = 1,
    bslib::card(
      bslib::card_header(tr("coverage_title")),
      bslib::card_body(
        shiny::uiOutput(ns("boxes")),
        shiny::p(class = "note", tr("coverage_subtitle")),
        shiny::plotOutput(ns("coverage_plot"), width = "100%", height = "430px")
      )
    ),
    bslib::card(
      bslib::card_header(tr("sample_flow")),
      bslib::card_body(DT::DTOutput(ns("coverage_table"))),
      bslib::card_footer(shiny::p(class = "note", tr("coverage_note")))
    )
  )
}

mod_coverage_server <- function(id, app_data) {
  shiny::moduleServer(id, function(input, output, session) {
    output$boxes <- shiny::renderUI({
      data <- app_data()
      if (is.null(data$coverage)) {
        return(shiny::p(class = "note", tr("data_load_failed")))
      }
      metric_value <- function(metric) {
        values <- data$coverage$value[data$coverage$metric == metric]
        if (length(values) == 0L) NA else values[[1L]]
      }
      bslib::layout_column_wrap(
        width = 1 / 4,
        bslib::value_box(
          tr("main_sample"),
          format_number(metric_value("Mainland main-analysis papers")),
          theme = "primary"
        ),
        bslib::value_box(
          tr("matched_cases"),
          format_number(metric_value("Matched cases")),
          theme = "secondary"
        ),
        bslib::value_box(
          tr("controls"),
          format_number(metric_value("Final non-retraction controls")),
          theme = "success"
        ),
        bslib::value_box(
          tr("network_complete"),
          format_number(metric_value("Network-complete papers")),
          theme = "info"
        )
      )
    })

    output$coverage_plot <- shiny::renderPlot(width = 900, height = 430, {
      data <- app_data()$coverage
      shiny::req(data)
      data$metric <- factor(data$metric, levels = rev(data$metric))
      ggplot2::ggplot(data, ggplot2::aes(x = value, y = metric)) +
        ggplot2::geom_col(fill = "#2F8F9D", width = 0.62) +
        ggplot2::geom_text(
          ggplot2::aes(label = format_number(value)),
          hjust = -0.12,
          size = 3.4,
          colour = "#24343A"
        ) +
        ggplot2::scale_x_continuous(
          expand = ggplot2::expansion(mult = c(0, 0.18)),
          labels = scales::comma
        ) +
        ggplot2::labs(x = NULL, y = NULL) +
        theme_dashboard() +
        ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())
    })

    output$coverage_table <- DT::renderDT({
      data <- coverage_display(app_data()$coverage)
      shiny::req(data)
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 14, dom = "t", scrollX = TRUE)
      )
    })
  })
}
