#!/usr/bin/env Rscript

# Refactored funding audit figures: slope, stacked composition, lollipop
# and dumbbell. Palette stays on project D.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

palette_d <- audit_palettes$D
ink_color <- palette_d[["ink"]]
paper_color <- palette_d[["paper"]]
neutral_color <- palette_d[["neutral"]]
grid_color <- "#E7E6E0"

gallery_theme <- function(base_size = 8.5) {
  ggplot2::theme_minimal(base_family = "SimHei", base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(color = ink_color, family = "SimHei"),
      plot.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = element_blank(),
      panel.grid.major.x = element_line(
        color = grid_color,
        linewidth = 0.25
      ),
      axis.line = ggplot2::element_line(
        color = neutral_color,
        linewidth = 0.6
      ),
      axis.ticks = ggplot2::element_line(
        color = neutral_color,
        linewidth = 0.6
      ),
      axis.text = ggplot2::element_text(
        color = ink_color,
        size = 7.2,
        family = "SimHei"
      ),
      axis.title = ggplot2::element_text(
        color = ink_color,
        size = 7.8,
        family = "SimHei"
      ),
      plot.title = ggplot2::element_text(
        family = "SimHei",
        color = ink_color,
        size = 11,
        face = "bold",
        hjust = 0
      ),
      plot.subtitle = ggplot2::element_text(
        family = "SimHei",
        color = "#59656B",
        size = 8.2,
        hjust = 0,
        margin = ggplot2::margin(b = 6)
      ),
      plot.caption = ggplot2::element_text(
        family = "SimHei",
        color = "#6B7377",
        size = 7.2,
        hjust = 0
      ),
      plot.caption.position = "plot",
      plot.title.position = "plot",
      legend.position = "top",
      legend.justification = "left",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(
        size = 7.2,
        family = "SimHei"
      ),
      plot.margin = ggplot2::margin(8, 10, 8, 8)
    )
}

save_gallery_figure <- function(
    plot,
    figure_id,
    width_mm = 170,
    height_mm = 95,
    png_width = 1900L) {
  figure_dir <- file.path(audit_figure_dir, dirname(figure_id))
  ensure_dir(figure_dir)
  base_id <- basename(figure_id)
  final_paths <- c(
    svg = file.path(figure_dir, paste0(base_id, ".svg")),
    desktop_png = file.path(figure_dir, paste0(base_id, ".png"))
  )
  temp_paths <- file.path(
    tempdir(),
    paste0(
      "gallery_funding_",
      sprintf("%02d", abs(sum(utf8ToInt(base_id)) %% 97L)),
      c(".svg", ".png")
    )
  )
  names(temp_paths) <- names(final_paths)
  ggplot2::ggsave(
    filename = temp_paths[["svg"]],
    plot = plot,
    device = grDevices::svg,
    width = width_mm,
    height = height_mm,
    units = "mm",
    bg = paper_color
  )
  ragg::agg_png(
    filename = temp_paths[["desktop_png"]],
    width = as.integer(png_width),
    height = as.integer(round(png_width * height_mm / width_mm)),
    units = "px",
    res = 160,
    background = paper_color,
    scaling = 1
  )
  print(plot)
  grDevices::dev.off()
  for (name in names(final_paths)) {
    if (!file.copy(temp_paths[[name]], final_paths[[name]],
      overwrite = TRUE
    )) {
      stop("Failed to copy rendered figure: ", final_paths[[name]])
    }
  }
  unlink(temp_paths)
  final_paths
}

group_labels <- c(
  selected_cluster_sample = "审计簇样本",
  matched_controls = "匹配非撤稿对照",
  unselected_candidate_clusters = "未入选候选论文"
)
group_levels <- unname(group_labels)
group_colors <- c(
  "审计簇样本" = palette_d[["primary"]],
  "匹配非撤稿对照" = palette_d[["blue"]],
  "未入选候选论文" = palette_d[["secondary"]]
)

# 1. Coverage slope ---------------------------------------------------------

coverage_path <- file.path(
  audit_table_dir,
  "funding_source_symmetric_group_coverage.csv"
)
coverage <- data.table::fread(coverage_path, encoding = "UTF-8")
coverage_long <- data.table::rbindlist(list(
  coverage[, .(
    analysis_group,
    source = "OpenAlex",
    coverage = oa_any_coverage
  )],
  coverage[, .(
    analysis_group,
    source = "Crossref",
    coverage = crossref_any_coverage
  )],
  coverage[, .(
    analysis_group,
    source = "合并两来源",
    coverage = union_any_coverage
  )]
), use.names = TRUE)
coverage_long[, `:=`(
  group_label = factor(
    unname(group_labels[analysis_group]),
    levels = group_levels
  ),
  source = factor(
    source,
    levels = c("OpenAlex", "Crossref", "合并两来源")
  )
)]

message("building coverage_plot <-"); coverage_plot <- ggplot(
  coverage_long,
  aes(
    x = source,
    y = coverage,
    color = group_label,
    group = group_label
  )
) +
  geom_line(linewidth = 0.8, alpha = 0.85) +
  geom_point(
    aes(fill = group_label),
    shape = 21,
    size = 2.7,
    color = ink_color,
    stroke = 0.35
  ) +
  geom_text(
    data = coverage_long[source == "合并两来源"],
    aes(
      x = source,
      y = coverage,
      label = percent(coverage, accuracy = 1)
    ),
    hjust = 0.5,
    vjust = -1.1,
    size = 2.3,
    family = "SimHei",
    show.legend = FALSE
  ) +
  scale_color_manual(values = group_colors) +
  scale_fill_manual(values = group_colors) +
  scale_y_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 0.9),
    breaks = seq(0, 0.8, 0.2),
    expand = c(0, 0)
  ) +
  labs(
    title = "同源资助覆盖：审计样本与非撤稿基线",
    subtitle = "各来源的论文层面覆盖率；合并来源为任一来源有记录",
    x = NULL,
    y = "有资助元数据的论文比例",
    color = NULL,
    fill = NULL,
    caption = paste(
      "分母：审计簇 250、匹配对照 494、未入选候选 87。",
      "无记录不等于无资助；本图不作跨来源合并。"
    )
  ) +
  gallery_theme() +
  theme(legend.position = "top")
coverage_paths <- save_gallery_figure(
  coverage_plot,
  "资助审计/01_同源资助覆盖对比",
  height_mm = 95
)

# 2. Source agreement -------------------------------------------------------

agreement_path <- file.path(
  audit_table_dir,
  "funding_source_symmetric_agreement.csv"
)
agreement <- data.table::fread(agreement_path, encoding = "UTF-8")
agreement[, group_label := factor(
  unname(group_labels[analysis_group]),
  levels = rev(group_levels)
)]
agreement_long <- data.table::rbindlist(list(
  agreement[, .(
    group_label,
    category = "两来源均有",
    papers = both_sources,
    group_papers = papers
  )],
  agreement[, .(
    group_label,
    category = "仅 OpenAlex",
    papers = openalex_only,
    group_papers = papers
  )],
  agreement[, .(
    group_label,
    category = "仅 Crossref",
    papers = crossref_only,
    group_papers = papers
  )],
  agreement[, .(
    group_label,
    category = "两来源均无记录",
    papers = neither_source,
    group_papers = papers
  )]
), use.names = TRUE)
agreement_long[, `:=`(
  share = papers / group_papers,
  category = factor(
    category,
    levels = c("两来源均有", "仅 OpenAlex", "仅 Crossref", "两来源均无记录")
  )
)]
agreement_long[, label := data.table::fifelse(
  share >= 0.08,
  percent(share, accuracy = 1),
  ""
)]

agreement_fill <- c(
  "两来源均有" = palette_d[["primary"]],
  "仅 OpenAlex" = palette_d[["blue"]],
  "仅 Crossref" = palette_d[["secondary"]],
  "两来源均无记录" = palette_d[["missing"]]
)
agreement_text <- stats::setNames(
  rep(ink_color, length(agreement_fill)),
  names(agreement_fill)
)
agreement_title <- "OpenAlex 与 Crossref 资助记录一致性"
agreement_subtitle <- "同一论文在两个来源均有记录时才计为“两来源均有”"
agreement_caption <- paste(
  "来源缺失不作零资助处理；两来源均无记录仍按无记录处理。",
  "分母：审计簇 250、匹配对照 494、未入选候选 87。"
)

message("building agreement_plot <-"); agreement_plot <- ggplot(
  agreement_long,
  aes(x = share, y = group_label, fill = category)
) +
  geom_col(
    position = position_stack(reverse = TRUE),
    width = 0.58,
    color = ink_color,
    linewidth = 0.25
  ) +
  geom_text(
    aes(
      label = label,
      color = category
    ),
    position = position_stack(vjust = 0.5, reverse = TRUE),
    size = 2.2,
    family = "SimHei",
    show.legend = FALSE
  ) +
  scale_fill_manual(values = agreement_fill) +
  scale_color_manual(values = agreement_text, guide = "none") +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2),
    expand = c(0, 0)
  ) +
  labs(
    title = agreement_title,
    subtitle = agreement_subtitle,
    x = "组内论文比例",
    y = NULL,
    fill = NULL,
    caption = agreement_caption
  ) +
  gallery_theme() +
  theme(legend.position = "top")
agreement_paths <- save_gallery_figure(
  agreement_plot,
  "资助审计/02_资助来源一致性",
  height_mm = 85
)

# 3. Official verification status ------------------------------------------

status_path <- file.path(
  audit_table_dir,
  "p4_funding_official_verification_status_data.csv"
)
status <- data.table::fread(status_path, encoding = "UTF-8")
status[, status_label := factor(
  status_label,
  levels = c(
    "官方结题记录已核验",
    "NSFC 结题库未返回",
    "其他官方项目页未找到"
  )
)]
status_colors <- c(
  "官方结题记录已核验" = palette_d[["primary"]],
  "NSFC 结题库未返回" = palette_d[["blue"]],
  "其他官方项目页未找到" = palette_d[["secondary"]]
)
message("building status_plot <-"); status_plot <- ggplot(
  status,
  aes(x = awards, y = status_label)
) +
  geom_segment(
    aes(x = 0, xend = awards, y = status_label, yend = status_label),
    color = "#C9C3B9",
    linewidth = 0.55
  ) +
  geom_point(
    aes(fill = status_label),
    shape = 21,
    size = 3.4,
    color = ink_color,
    stroke = 0.4
  ) +
  geom_text(
    aes(label = awards),
    hjust = 0.5,
    vjust = -1.1,
    size = 2.4,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(values = status_colors) +
  scale_x_continuous(
    limits = c(0, 12.5),
    breaks = seq(0, 12, 3),
    expand = c(0, 0)
  ) +
  labs(
    title = "前 25 个复用项目编号的官方核验状态",
    subtitle = "只有官方结题项目记录计为已核验；查无记录不等于项目不存在",
    x = "项目编号数",
    y = NULL,
    fill = NULL,
    caption = "冻结的 25 个高频复用项目编号；NSFC 结题库未返回 7 项，其他官方页未找到 8 项。"
  ) +
  gallery_theme() +
  theme(
    legend.position = "none",
    panel.grid.major.y = element_blank()
  )
status_paths <- save_gallery_figure(
  status_plot,
  "资助审计/03_官方核验状态",
  height_mm = 80
)

# 4. Full-panel coverage dumbbell ------------------------------------------

full_path <- file.path(
  audit_table_dir,
  "funding_full_panel_group_coverage.csv"
)
full <- data.table::fread(full_path, encoding = "UTF-8")
full[, group := factor(
  group,
  levels = rev(c("大规模批次", "小规模批次", "单篇通知", "匹配对照"))
)]
full_long <- data.table::rbindlist(list(
  full[, .(group, metric = "有资助记录", share = funder_share)],
  full[, .(group, metric = "有项目记录", share = award_share)]
), use.names = TRUE)
full_long[, metric := factor(
  metric,
  levels = c("有资助记录", "有项目记录")
)]
message("building full_plot <-"); full_plot <- ggplot(
  full_long,
  aes(x = share, y = group)
) +
  geom_line(
    aes(group = group),
    color = "#C9C3B9",
    linewidth = 0.7
  ) +
  geom_point(
    aes(fill = metric),
    shape = 21,
    size = 2.8,
    color = ink_color,
    stroke = 0.4
  ) +
  geom_text(
    aes(label = percent(share, accuracy = 1)),
    color = ink_color,
    vjust = -1.0,
    size = 2.2,
    family = "SimHei",
    show.legend = FALSE
  ) +
  scale_fill_manual(values = c(
    "有资助记录" = palette_d[["primary"]],
    "有项目记录" = palette_d[["blue"]]
  )) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 0.7),
    breaks = seq(0, 0.6, 0.2),
    expand = c(0, 0.01)
  ) +
  labs(
    title = "全样本资助记录覆盖：批次类型与对照",
    subtitle = "同一组内比较有资助记录与有项目记录的比例",
    x = "论文比例",
    y = NULL,
    fill = NULL,
    color = NULL,
    caption = "分母见图；无记录不等于无资助；该图不替代 250 篇审计样本的覆盖率。"
  ) +
  gallery_theme() +
  theme(legend.position = "top")
full_paths <- save_gallery_figure(
  full_plot,
  "资助审计/04_全样本资助记录覆盖",
  height_mm = 90
)

# Metadata -----------------------------------------------------------------

funding_records <- list(
  list(
    figure_id = "01_同源资助覆盖对比",
    palette = "D 柔彩（丁香紫/雾蓝/青瓷）",
    question = "审计样本与非撤稿基线的同源资助覆盖是否不同？",
    denominator = "审计簇 250、匹配对照 494、未入选候选 87。",
    source_tables = project_relative_path(coverage_path),
    missing_rule = "无记录不等于无资助；合并来源为任一来源有记录。",
    script = "R/42_refactor_funding_figures.R",
    table_fallback = project_relative_path(coverage_path),
    data_sha256 = sha256_canonical_file(coverage_path),
    alt_text = "斜率图：三组在 OpenAlex、Crossref 和合并来源上的资助覆盖率。",
    outputs = lapply(coverage_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  ),
  list(
    figure_id = "02_资助来源一致性",
    palette = "D 柔彩（丁香紫/雾蓝/青瓷/灰）",
    question = "OpenAlex 与 Crossref 的资助记录在组内如何一致？",
    denominator = "审计簇 250、匹配对照 494、未入选候选 87。",
    source_tables = project_relative_path(agreement_path),
    missing_rule = "两来源均无记录按无记录处理，不推定无资助。",
    script = "R/42_refactor_funding_figures.R",
    table_fallback = project_relative_path(agreement_path),
    data_sha256 = sha256_canonical_file(agreement_path),
    alt_text = "水平堆积条：三组中两来源均有、仅 OpenAlex、仅 Crossref、两来源均无记录的比例。",
    outputs = lapply(agreement_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  ),
  list(
    figure_id = "03_官方核验状态",
    palette = "D 柔彩（丁香紫/雾蓝/青瓷）",
    question = "前 25 个复用项目编号的官方核验状态如何？",
    denominator = "冻结的 25 个高频复用项目编号。",
    source_tables = project_relative_path(status_path),
    missing_rule = "查无记录不等于项目不存在。",
    script = "R/42_refactor_funding_figures.R",
    table_fallback = project_relative_path(status_path),
    data_sha256 = sha256_canonical_file(status_path),
    alt_text = "棒棒糖图：已核验、NSFC 未返回和其他官方页未找到的项目编号数。",
    outputs = lapply(status_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  )
)
write_audit_figure_metadata(
  funding_records,
  file.path(audit_figure_dir, "funding_figures_metadata.json")
)

full_record <- list(
  figure_id = "04_全样本资助记录覆盖",
  palette = "D 柔彩（丁香紫/雾蓝）",
  question = "全样本中批次类型与对照的资助记录覆盖如何？",
  denominator = "大规模 14,742；小规模 5,332；单篇 4,900；对照 44,287。",
  source_tables = project_relative_path(full_path),
  missing_rule = "无记录不等于无资助；仅描述覆盖。",
  script = "R/42_refactor_funding_figures.R",
  table_fallback = project_relative_path(full_path),
  data_sha256 = sha256_canonical_file(full_path),
  alt_text = "哑铃图：四组中有资助记录与有项目记录的覆盖率。",
  outputs = lapply(full_paths, function(path) {
    list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
  })
)
write_audit_figure_metadata(
  list(full_record),
  file.path(audit_figure_dir, "funding_full_panel_figures_metadata.json")
)

write_audit_manifest()
message("Funding figures refactored.")
