mod_network_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::layout_column_wrap(
    width = 1,
    bslib::card(
      bslib::card_header(tr("network_title")),
      bslib::card_body(
        shiny::p(class = "note", tr("network_subtitle")),
        bslib::layout_columns(
          shiny::selectInput(
            ns("network_family"),
            tr("network_family"),
            choices = setNames(
              family_label(c(
                "family_publication_process",
                "family_image_integrity",
                "family_plagiarism_authorship"
              )),
              c(
                "family_publication_process",
                "family_image_integrity",
                "family_plagiarism_authorship"
              )
            ),
            selected = "family_publication_process"
          ),
          shiny::downloadButton(ns("download_network"), tr("download_table"))
        ),
        shiny::plotOutput(ns("network_plot"), width = "100%", height = "340px")
      )
    ),
    bslib::card(
      bslib::card_header(tr("network_table_title")),
      bslib::card_body(DT::DTOutput(ns("network_table")))
    ),
    bslib::card(
      bslib::card_header(tr("cluster_table_title")),
      bslib::card_body(DT::DTOutput(ns("cluster_table"))),
      bslib::card_footer(shiny::p(class = "note", tr("cluster_note")))
    )
  )
}

mod_network_server <- function(id, app_data) {
  shiny::moduleServer(id, function(input, output, session) {
    selected_network <- shiny::reactive({
      data <- app_data()$network
      shiny::req(data)
      data[data$analysis_family == input$network_family, , drop = FALSE]
    })

    network_snapshot <- shiny::eventReactive(
      input$download_network,
      {
        app_data()$network
      },
      ignoreNULL = TRUE
    )

    output$download_network <- shiny::downloadHandler(
      filename = function() "network_family.csv",
      content = function(file) {
        utils::write.csv(network_snapshot(), file, row.names = FALSE)
      }
    )

    output$network_plot <- shiny::renderPlot(width = 900, height = 340, {
      data <- selected_network()
      shiny::validate(shiny::need(nrow(data) > 0L, tr("no_network")))
      plot_data <- data.frame(
        metric = c(tr("repeat_edges_label"), tr("cross_year_edges")),
        ratio = c(
          data$repeat_observed_null_ratio[[1L]],
          data$multi_year_observed_null_ratio[[1L]]
        )
      )
      plot_data$metric <- factor(
        plot_data$metric,
        levels = plot_data$metric
      )
      ggplot2::ggplot(
        plot_data,
        ggplot2::aes(x = metric, y = ratio, fill = metric)
      ) +
        ggplot2::geom_col(width = 0.52) +
        ggplot2::geom_hline(
          yintercept = 1,
          linetype = "dashed",
          colour = "#7D898D"
        ) +
        ggplot2::geom_text(
          ggplot2::aes(label = round(ratio, 2)),
          vjust = -0.5,
          size = 4,
          colour = "#24343A"
        ) +
        ggplot2::scale_fill_manual(values = c("#2F8F9D", "#D96C62")) +
        ggplot2::labs(x = NULL, y = tr("network_ratio")) +
        theme_dashboard() +
        ggplot2::theme(legend.position = "none")
    })

    output$network_table <- DT::renderDT({
      data <- app_data()$network
      shiny::req(data)
      keep <- c(
        "analysis_family",
        "papers_with_edges",
        "nodes_with_edges",
        "repeat_edges",
        "repeat_observed_null_ratio",
        "multi_year_observed_null_ratio"
      )
      data <- data[, intersect(keep, names(data)), drop = FALSE]
      names(data) <- c(
        tr("family"),
        tr("edge_papers"),
        tr("edge_authors"),
        tr("repeat_edges"),
        tr("repeat_multiplier"),
        tr("cross_year_multiplier")
      )
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 8, scrollX = TRUE)
      )
    })

    output$cluster_table <- DT::renderDT({
      data <- app_data()$clusters
      shiny::req(data)
      keep <- c(
        "audit_cluster_id",
        "component_id",
        "authors",
        "network_papers",
        "first_year",
        "last_year",
        "share_2023",
        "top_publisher",
        "top_publisher_share",
        "cross_tier_share",
        "international_share",
        "bootstrap_stability_mean",
        "excluding_2023_stability"
      )
      data <- data[, intersect(keep, names(data)), drop = FALSE]
      names(data) <- c(
        tr("audit_cluster_id"),
        tr("component_id"),
        tr("authors"),
        tr("network_papers"),
        tr("first_year"),
        tr("last_year"),
        tr("share_2023"),
        tr("top_publisher"),
        tr("top_publisher_share"),
        tr("cross_tier_share"),
        tr("international_share"),
        tr("bootstrap_stability_mean"),
        tr("excluding_2023_stability")
      )
      DT::datatable(
        data,
        rownames = FALSE,
        options = list(pageLength = 10, scrollX = TRUE)
      )
    })
  })
}
