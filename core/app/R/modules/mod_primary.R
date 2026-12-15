mod_primary_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::layout_column_wrap(
    width = 1,
    bslib::card(
      bslib::card_header(tr("primary_title")),
      bslib::card_body(
        shiny::p(class = "note", tr("primary_subtitle")),
        bslib::layout_columns(
          shiny::selectInput(
            ns("family"),
            tr("family"),
            choices = c(
              setNames("all", tr("all")),
              setNames(
                c(
                  "family_publication_process",
                  "family_image_integrity",
                  "family_plagiarism_authorship"
                ),
                family_label(c(
                  "family_publication_process",
                  "family_image_integrity",
                  "family_plagiarism_authorship"
                ))
              )
            ),
            selected = "all"
          ),
          shiny::selectInput(
            ns("outcome"),
            tr("outcome"),
            choices = c(
              setNames("all", tr("all")),
              setNames(
                c(
                  "cross_tier",
                  "domestic_cross_province",
                  "international",
                  "positive_distance"
                ),
                outcome_label(c(
                  "cross_tier",
                  "domestic_cross_province",
                  "international",
                  "positive_distance"
                ))
              )
            ),
            selected = "all"
          ),
          shiny::downloadButton(ns("download_primary"), tr("download_table"))
        ),
        shiny::plotOutput(ns("primary_plot"), width = "100%", height = "470px")
      )
    ),
    bslib::card(
      bslib::card_header(tr("primary_title")),
      bslib::card_body(DT::DTOutput(ns("primary_table"))),
      bslib::card_footer(shiny::p(class = "note", tr("primary_note")))
    )
  )
}

mod_primary_server <- function(id, app_data) {
  shiny::moduleServer(id, function(input, output, session) {
    filtered_primary <- shiny::reactive({
      data <- app_data()$primary
      shiny::req(data)
      if (!identical(input$family, "all")) {
        data <- data[data$analysis_family == input$family, , drop = FALSE]
      }
      if (!identical(input$outcome, "all")) {
        data <- data[data$outcome == input$outcome, , drop = FALSE]
      }
      data
    })

    display <- shiny::reactive({
      primary_display(filtered_primary())
    })

    download_snapshot <- shiny::eventReactive(
      input$download_primary,
      {
        display()
      },
      ignoreNULL = TRUE
    )

    output$download_primary <- shiny::downloadHandler(
      filename = function() "primary_effects.csv",
      content = function(file) {
        utils::write.csv(download_snapshot(), file, row.names = FALSE)
      }
    )

    output$primary_plot <- shiny::renderPlot(width = 900, height = 470, {
      data <- filtered_primary()
      shiny::validate(shiny::need(nrow(data) > 0L, tr("no_primary")))
      data$label <- paste(
        family_label(data$analysis_family),
        outcome_label(data$outcome),
        sep = "\n"
      )
      data$label <- factor(data$label, levels = rev(unique(data$label)))
      ggplot2::ggplot(
        data,
        ggplot2::aes(
          x = primary_or,
          y = label,
          colour = family_label(data$analysis_family)
        )
      ) +
        ggplot2::geom_vline(
          xintercept = 1,
          linetype = "dashed",
          colour = "#7D898D",
          linewidth = 0.6
        ) +
        ggplot2::geom_pointrange(
          ggplot2::aes(xmin = primary_ci_low, xmax = primary_ci_high),
          size = 0.45,
          linewidth = 0.8
        ) +
        ggplot2::scale_x_log10(
          labels = scales::label_number(accuracy = 0.1)
        ) +
        ggplot2::scale_colour_manual(values = palette_b) +
        ggplot2::labs(
          x = tr("or_log"),
          y = NULL,
          colour = NULL
        ) +
        theme_dashboard()
    })

    output$primary_table <- DT::renderDT({
      data <- display()
      shiny::req(data)
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 8, scrollX = TRUE)
      )
    })
  })
}
