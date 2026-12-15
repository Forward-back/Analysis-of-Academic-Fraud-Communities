# Shared figure helpers for the legacy audit figure series; colors follow palette D.
# ASCII-only source: the project locale is MBCS, so Chinese literals must stay
# in the analysis scripts, which are parsed under a UTF-8 locale by launchers.

morandi_ink <- "#24343A"
morandi_paper <- "#FFFFFF"
morandi_grid <- "#E7E6E0"
morandi_neutral <- "#7F7A73"
morandi_three <- c(
  mega = "#DCA7EB",
  small = "#A0D0D0",
  singleton = "#A7C0DF"
)
morandi_four <- c(
  pink = "#D5AABE",
  blue = "#A7C0DF",
  green = "#B7F5DE",
  orange = "#EAE936"
)

morandi_theme <- function(base_size = 8.5) {
  ggplot2::theme_minimal(
    base_family = "SimHei",
    base_size = base_size
  ) +
    ggplot2::theme(
      text = ggplot2::element_text(color = morandi_ink, family = "SimHei"),
      plot.background = ggplot2::element_rect(
        fill = morandi_paper,
        color = NA
      ),
      panel.background = ggplot2::element_rect(
        fill = morandi_paper,
        color = NA
      ),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        color = morandi_grid,
        linewidth = 0.3
      ),
      axis.line = ggplot2::element_line(
        color = morandi_neutral,
        linewidth = 0.6
      ),
      axis.ticks = ggplot2::element_line(
        color = morandi_neutral,
        linewidth = 0.6
      ),
      axis.text = ggplot2::element_text(
        color = morandi_ink,
        size = 8,
        family = "SimHei"
      ),
      axis.title = ggplot2::element_text(
        color = morandi_ink,
        size = 8.5,
        family = "SimHei"
      ),
      plot.title = ggplot2::element_text(
        family = "SimHei",
        color = morandi_ink,
        size = 10.5,
        face = "bold",
        hjust = 0.5
      ),
      plot.subtitle = ggplot2::element_text(
        family = "SimHei",
        color = morandi_ink,
        size = 8.5,
        hjust = 0.5,
        margin = ggplot2::margin(b = 6)
      ),
      plot.caption = ggplot2::element_text(
        family = "SimHei",
        color = "#6B7377",
        size = 7.5,
        hjust = 0
      ),
      plot.caption.position = "plot",
      plot.title.position = "plot",
      legend.position = "top",
      legend.justification = "center",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(size = 8, family = "SimHei"),
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
}

save_morandi_figure <- function(
    plot,
    output_dir,
    figure_id,
    width_mm = 165,
    height_mm = 95,
    desktop_width_px = 1600L,
    desktop_height_px = 1000L,
    mobile_width_px = 800L,
    mobile_height_px = 1200L) {
  ensure_dir(output_dir)
  final_paths <- c(
    svg = file.path(output_dir, paste0(figure_id, ".svg")),
    desktop_png = file.path(output_dir, paste0(figure_id, ".png"))
  )
  temp_paths <- file.path(
    tempdir(),
    paste0(
      "morandi_figure_",
      sprintf("%02d", abs(sum(utf8ToInt(figure_id)) %% 97L)),
      c(".svg", ".png")
    )
  )
  names(temp_paths) <- names(final_paths)
  on.exit(unlink(temp_paths), add = TRUE)

  ggplot2::ggsave(
    filename = temp_paths[["svg"]],
    plot = plot,
    device = grDevices::svg,
    width = width_mm,
    height = height_mm,
    units = "mm",
    bg = morandi_paper
  )
  ragg::agg_png(
    filename = temp_paths[["desktop_png"]],
    width = as.integer(desktop_width_px),
    height = as.integer(desktop_height_px),
    units = "px",
    res = 144,
    background = morandi_paper,
    scaling = 1
  )
  print(plot)
  grDevices::dev.off()

  for (name in names(final_paths)) {
    if (!file.copy(temp_paths[[name]], final_paths[[name]], overwrite = TRUE)) {
      stop("Failed to copy rendered figure: ", final_paths[[name]])
    }
  }
  final_paths
}

wilson_ci <- function(k, n, z = 1.959964) {
  if (n <= 0L) {
    return(c(NA_real_, NA_real_))
  }
  p <- k / n
  denominator <- 1 + z^2 / n
  center <- (p + z^2 / (2 * n)) / denominator
  half <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / denominator
  c(max(0, center - half), min(1, center + half))
}
