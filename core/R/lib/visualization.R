visualization_config <- yaml::read_yaml("config/visualization.yml")
audit_palettes <- visualization_config$palettes
audit_auxiliary_palettes <- visualization_config$auxiliary_palettes

audit_font_family <- function() {
  if (!requireNamespace("systemfonts", quietly = TRUE)) {
    return("sans")
  }
  available <- unique(systemfonts::system_fonts()[["family"]])
  if ("Arial" %in% available) {
    return("Arial")
  }
  if ("Microsoft YaHei" %in% available) {
    return("Microsoft YaHei")
  }
  "sans"
}

audit_theme <- function(palette_name = c("D", "B", "C"), base_size = 8.5) {
  palette_name <- match.arg(palette_name)
  palette <- audit_palettes[[palette_name]]
  font_family <- audit_font_family()

  ggplot2::theme_minimal(
    base_family = font_family,
    base_size = base_size
  ) +
    ggplot2::theme(
      text = ggplot2::element_text(color = palette[["ink"]]),
      plot.background = ggplot2::element_rect(
        fill = palette[["paper"]],
        color = NA
      ),
      panel.background = ggplot2::element_rect(
        fill = palette[["paper"]],
        color = NA
      ),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        color = "#DDDAD3",
        linewidth = 0.3
      ),
      axis.line = ggplot2::element_line(
        color = palette[["neutral"]],
        linewidth = 0.6
      ),
      axis.ticks = ggplot2::element_line(
        color = palette[["neutral"]],
        linewidth = 0.6
      ),
      axis.text = ggplot2::element_text(
        color = palette[["ink"]],
        size = 8
      ),
      axis.title = ggplot2::element_text(
        color = palette[["ink"]],
        size = 8.5
      ),
      plot.title = ggplot2::element_text(
        family = font_family,
        color = palette[["ink"]],
        size = 10.5,
        face = "bold",
        hjust = 0.5
      ),
      plot.subtitle = ggplot2::element_text(
        family = font_family,
        color = palette[["ink"]],
        size = 8.5,
        hjust = 0.5,
        margin = ggplot2::margin(b = 6)
      ),
      plot.caption = ggplot2::element_text(
        family = font_family,
        color = palette[["neutral"]],
        size = 7.5,
        hjust = 0
      ),
      plot.caption.position = "plot",
      plot.title.position = "plot",
      legend.position = "top",
      legend.justification = "center",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(size = 8),
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
}

audit_figure_layout <- c(
  p4_funding_coverage_source_symmetric = "资助审计/01_同源资助覆盖对比",
  p4_funding_source_agreement = "资助审计/02_资助来源一致性",
  p4_funding_official_verification_status = "资助审计/03_官方核验状态",
  review_00_palette_swatches = "配色审查/01_色板总览",
  review_01_tableau10_group_coverage = "配色审查/02_Tableau10组间覆盖",
  review_02_viridis_funding_heatmap = "配色审查/03_Viridis资助热图",
  review_03_rdbu_source_difference = "配色审查/04_RdBu来源差异",
  review_04_bloomberg_monthly_index = "配色审查/05_Bloomberg月度指数",
  review_05_signed_pair_source_difference = "配色审查/06_冷暖双色对来源差异",
  review_06_tab10_soft_cluster_scatter = "配色审查/07_Tab10柔和色板簇散点",
  review_07_gray_accent_batches = "配色审查/08_灰加强调批次图",
  review_08_morandi_group_coverage = "配色审查/09_Morandi组间覆盖",
  review_09_okabe_ito_group_coverage = "配色审查/10_OkabeIto组间覆盖",
  style_test_b_group_coverage = "风格测试/01_B色板组间覆盖",
  style_test_c_event_monthly = "风格测试/02_C色板事件月度"
)

save_audit_figure <- function(
    plot,
    output_dir,
    figure_id,
    palette_name = c("D", "B", "C"),
    report_width_mm = 165,
    report_height_mm = 95,
    desktop_width_px = 1600L,
    desktop_height_px = 1000L,
    mobile_width_px = 800L,
    mobile_height_px = 1200L) {
  palette_name <- match.arg(palette_name)
  palette <- audit_palettes[[palette_name]]

  relative_target <- if (figure_id %in% names(audit_figure_layout)) {
    audit_figure_layout[[figure_id]]
  } else {
    figure_id
  }
  figure_dir <- file.path(output_dir, dirname(relative_target))
  base_id <- basename(relative_target)
  ensure_dir(figure_dir)
  temp_dir <- ensure_dir(file.path(tempdir(), "audit_figures"))

  paths <- c(
    svg = file.path(figure_dir, paste0(base_id, ".svg")),
    desktop_png = file.path(figure_dir, paste0(base_id, ".png"))
  )
  temp_paths <- file.path(
    temp_dir,
    paste0(
      "audit_figure_",
      sprintf("%02d", abs(sum(utf8ToInt(base_id)) %% 97L)),
      c(".svg", ".png")
    )
  )

  ggplot2::ggsave(
    filename = temp_paths[[1L]],
    plot = plot,
    device = grDevices::svg,
    width = report_width_mm,
    height = report_height_mm,
    units = "mm",
    bg = palette[["paper"]]
  )
  ragg::agg_png(
    filename = temp_paths[[2L]],
    width = as.integer(desktop_width_px),
    height = as.integer(desktop_height_px),
    units = "px",
    res = 144,
    background = palette[["paper"]],
    scaling = 1
  )
  print(plot)
  grDevices::dev.off()
  for (index in seq_along(paths)) {
    if (!file.copy(temp_paths[[index]], paths[[index]],
      overwrite = TRUE
    )) {
      stop("Failed to copy rendered figure: ", paths[[index]])
    }
  }
  unlink(temp_paths)

  paths
}

write_audit_figure_metadata <- function(records, path) {
  jsonlite::write_json(
    list(
      contract_version = "1.0",
      generated_on = as.character(Sys.Date()),
      figures = records
    ),
    path,
    auto_unbox = TRUE,
    pretty = TRUE
  )
  invisible(path)
}

