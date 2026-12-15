palette_b <- c(
  "#2F8F9D", "#D96C62", "#86B86E", "#EDB75C", "#9580B3"
)

app_theme <- function() {
  bslib::bs_theme(
    version = 5,
    bootswatch = "flatly",
    primary = "#2F8F9D",
    secondary = "#D96C62",
    bg = "#FBFAF7",
    fg = "#24343A"
  )
}

app_css <- "
  body { background: #FBFAF7; color: #24343A; }
  .navbar { background: #24343A !important; }
  .navbar-brand { font-weight: 700; letter-spacing: 0.2px; }
  .card { border: 1px solid #E4DFD5; box-shadow: 0 2px 10px rgba(36,52,58,0.05); }
  .card-header { background: #FFFFFF; border-bottom: 1px solid #E4DFD5;
                 font-weight: 700; color: #24343A; }
  .value-box .value { font-size: 1.6rem; font-weight: 700; }
  .note { color: #5C6B70; font-size: 0.9rem; line-height: 1.55; }
  table.dataTable thead th { background: #F2EEE6; color: #24343A; }
  .data-source { color: #FBFAF7; font-size: 0.86rem; padding-right: 0.5rem; }
"

theme_dashboard <- function() {
  ggplot2::theme_minimal(base_size = 12, base_family = "sans") +
    ggplot2::theme(
      plot.title = ggplot2::element_text(
        face = "bold",
        size = 14,
        colour = "#24343A",
        hjust = 0.5
      ),
      plot.subtitle = ggplot2::element_text(
        size = 10,
        colour = "#5C6B70",
        hjust = 0.5
      ),
      axis.title = ggplot2::element_text(size = 10, colour = "#24343A"),
      axis.text = ggplot2::element_text(size = 9, colour = "#24343A"),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        colour = "#E4DFD5",
        linewidth = 0.3
      ),
      panel.grid.major.y = ggplot2::element_line(
        colour = "#E4DFD5",
        linewidth = 0.3
      ),
      plot.background = ggplot2::element_rect(fill = "#FBFAF7", colour = NA),
      panel.background = ggplot2::element_rect(fill = "#FBFAF7", colour = NA),
      legend.position = "bottom"
    )
}
