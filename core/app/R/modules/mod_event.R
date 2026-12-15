mod_event_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::layout_column_wrap(
    width = 1,
    bslib::card(
      bslib::card_header(tr("event_title")),
      bslib::card_body(
        shiny::p(class = "note", tr("event_subtitle")),
        shiny::plotOutput(ns("event_plot"), width = "100%", height = "320px")
      )
    ),
    bslib::layout_columns(
      bslib::card(
        bslib::card_header(tr("publisher")),
        bslib::card_body(DT::DTOutput(ns("publisher_table")))
      ),
      bslib::card(
        bslib::card_header(tr("funding_title")),
        bslib::card_body(
          shiny::plotOutput(ns("funding_plot"), width = "100%", height = "260px"),
          DT::DTOutput(ns("funding_table"))
        )
      )
    ),
    bslib::card(
      bslib::card_header(tr("identity_title")),
      bslib::card_body(DT::DTOutput(ns("funding_identity_table")))
    ),
    bslib::card(
      bslib::card_header(tr("match_title")),
      bslib::card_body(DT::DTOutput(ns("match_status_table"))),
      bslib::card_footer(
        shiny::downloadButton(ns("download_event"), tr("download_event"))
      )
    )
  )
}

mod_event_server <- function(id, app_data) {
  shiny::moduleServer(id, function(input, output, session) {
    event_snapshot <- shiny::eventReactive(
      input$download_event,
      {
        app_data()$event_summary
      },
      ignoreNULL = TRUE
    )

    output$download_event <- shiny::downloadHandler(
      filename = function() "event_2023_summary.csv",
      content = function(file) {
        utils::write.csv(event_snapshot(), file, row.names = FALSE)
      }
    )

    output$event_plot <- shiny::renderPlot(width = 900, height = 320, {
      data <- app_data()$event_monthly
      shiny::req(data)
      data$month <- as.Date(paste0(data$month, "-01"))
      ggplot2::ggplot(data, ggplot2::aes(x = month, y = papers)) +
        ggplot2::geom_line(colour = "#6FA35B", linewidth = 1.1) +
        ggplot2::geom_point(colour = "#6FA35B", size = 2.2) +
        ggplot2::geom_text(
          ggplot2::aes(label = papers),
          vjust = -0.8,
          size = 3.1,
          colour = "#253432"
        ) +
        ggplot2::scale_x_date(date_labels = "%Y-%m") +
        ggplot2::scale_y_continuous(labels = scales::comma) +
        ggplot2::labs(x = NULL, y = tr("papers")) +
        theme_dashboard()
    })

    output$publisher_table <- DT::renderDT({
      data <- app_data()$event_publishers
      shiny::req(data)
      data <- head(data, 10L)
      data <- data[, c("publisher", "papers", "paper_share"), drop = FALSE]
      names(data) <- c(tr("publisher"), tr("papers"), tr("coverage"))
      data[[tr("coverage")]] <- format_percent(data[[tr("coverage")]])
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 10, dom = "t", scrollX = TRUE)
      )
    })

    output$funding_plot <- shiny::renderPlot(width = 520, height = 260, {
      data <- app_data()$funding_groups
      shiny::req(data)
      data$group <- vapply(
        data$analysis_group,
        function(item) tr(item, item),
        character(1)
      )
      data$group <- factor(data$group, levels = data$group)
      ggplot2::ggplot(
        data,
        ggplot2::aes(x = group, y = union_any_coverage, fill = group)
      ) +
        ggplot2::geom_col(width = 0.55) +
        ggplot2::geom_errorbar(
          ggplot2::aes(
            ymin = union_any_ci_low,
            ymax = union_any_ci_high
          ),
          width = 0.15,
          colour = "#7D898D"
        ) +
        ggplot2::geom_text(
          ggplot2::aes(label = format_percent(union_any_coverage)),
          vjust = -0.5,
          size = 3.5
        ) +
        ggplot2::scale_fill_manual(
          values = c("#2F8F9D", "#D96C62", "#86B86E")
        ) +
        ggplot2::scale_y_continuous(
          labels = scales::percent_format(accuracy = 1),
          limits = c(0, 1)
        ) +
        ggplot2::labs(x = NULL, y = tr("coverage")) +
        theme_dashboard() +
        ggplot2::theme(legend.position = "none")
    })

    output$funding_table <- DT::renderDT({
      data <- app_data()$funding_groups
      shiny::req(data)
      data <- data[, c(
        "analysis_group",
        "papers",
        "union_any_coverage",
        "union_any_ci_low",
        "union_any_ci_high"
      ), drop = FALSE]
      names(data) <- c(
        tr("funding_group"),
        tr("papers"),
        tr("coverage"),
        tr("ci_low"),
        tr("ci_high")
      )
      data[[tr("coverage")]] <- format_percent(data[[tr("coverage")]])
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 5, dom = "t", scrollX = TRUE)
      )
    })

    output$funding_identity_table <- DT::renderDT({
      data <- app_data()$funding_identity
      shiny::req(data)
      names(data) <- c(tr("metric"), tr("value"))
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 12, dom = "t")
      )
    })

    output$match_status_table <- DT::renderDT({
      data <- app_data()$match_status
      shiny::req(data)
      names(data) <- c(tr("status"), tr("effects_estimated"), tr("reasons"))
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 5, dom = "t", scrollX = TRUE)
      )
    })
  })
}
