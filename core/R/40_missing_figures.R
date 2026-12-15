#!/usr/bin/env Rscript

# Missing high-value audit figures: 2023 governance timeline, network
# specificity comparison, and zero-control selection.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
  library(patchwork)
})

if (!requireNamespace("ragg", quietly = TRUE)) {
  stop("Package 'ragg' is required for PNG previews.")
}

palette_d <- audit_palettes$D
ink_color <- palette_d[["ink"]]
paper_color <- palette_d[["paper"]]
neutral_color <- palette_d[["neutral"]]

gallery_theme <- function(base_size = 8.5) {
  ggplot2::theme_minimal(base_family = "SimHei", base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(color = ink_color, family = "SimHei"),
      plot.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        color = "#E7E6E0",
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
    height_mm = 100,
    png_width = 1950L,
    png_height = NULL) {
  figure_dir <- file.path(audit_figure_dir, dirname(figure_id))
  ensure_dir(figure_dir)
  base_id <- basename(figure_id)
  if (is.null(png_height)) {
    png_height <- as.integer(round(
      png_width * height_mm / width_mm
    ))
  }
  final_paths <- c(
    svg = file.path(figure_dir, paste0(base_id, ".svg")),
    desktop_png = file.path(figure_dir, paste0(base_id, ".png"))
  )
  temp_paths <- file.path(
    tempdir(),
    paste0(
      "gallery_figure_",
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
    height = as.integer(png_height),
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

figure_records <- list()

# 1. 2023 governance timeline -----------------------------------------------

monthly_path <- file.path(
  audit_table_dir,
  "event_2023_monthly.csv"
)
if (!file.exists(monthly_path)) {
  stop("Missing 2023 monthly table.")
}
monthly <- data.table::fread(monthly_path, encoding = "UTF-8")
monthly[, month_index := seq_len(.N)]
monthly[, month_label := sprintf("%d 月", as.integer(substr(month, 6, 7)))]
monthly[, highlight := month == "2023-06"]

event_dates <- data.table::data.table(
  date = as.Date(c(
    "2023-03-20", "2023-04-04", "2023-05-02",
    "2023-12-06", "2023-12-12", "2023-12-19"
  )),
  event_label = c(
    "Clarivate 去索引",
    "Wiley 追加撤回",
    "Hindawi 关刊",
    "Wiley 停用品牌",
    "全球撤稿破万",
    "Hindawi 逾 8,000"
  )
)
event_dates[, month_index := as.integer(format(date, "%m"))]
event_dates[, day_fraction := (
  as.integer(format(date, "%d")) - 1
) / 31]
event_dates[, x := month_index + day_fraction]
event_dates[, label_y := c(1.14, 1.26, 1.38, 1.14, 1.26, 1.38)]
event_dates[, label_hjust := c(0, 0, 0, 0, 1, 1)]

timeline_plot <- ggplot(
  monthly,
  aes(x = month_index, y = papers)
) +
  geom_col(
    aes(fill = highlight),
    width = 0.62,
    color = ink_color,
    linewidth = 0.25
  ) +
  geom_segment(
    data = event_dates,
    aes(
      x = x, xend = x,
      y = max(monthly$papers) * 1.02,
      yend = max(monthly$papers) * 1.08
    ),
    inherit.aes = FALSE,
    color = "#7F7A73",
    linewidth = 0.4
  ) +
  geom_point(
    data = event_dates,
    aes(x = x, y = max(monthly$papers) * 1.10),
    inherit.aes = FALSE,
    shape = 21,
    size = 2.0,
    fill = palette_d[["accent"]],
    color = ink_color,
    stroke = 0.35
  ) +
  geom_text(
    data = event_dates,
    aes(
      x = x,
      y = max(monthly$papers) * label_y,
      label = event_label,
      hjust = label_hjust
    ),
    inherit.aes = FALSE,
    size = 2.15,
    family = "SimHei",
    color = "#59656B"
  ) +
  annotate(
    "text",
    x = 6.55,
    y = monthly[month == "2023-06", papers] * 1.06,
    label = "6/21 Hindawi 同日 465 篇",
    hjust = 0,
    size = 2.2,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = c(
      `TRUE` = palette_d[["primary"]],
      `FALSE` = palette_d[["secondary"]]
    ),
    guide = "none"
  ) +
  scale_x_continuous(
    breaks = seq_len(12),
    labels = monthly$month_label,
    expand = expansion(add = 0.5)
  ) +
  scale_y_continuous(
    limits = c(0, max(monthly$papers) * 1.48),
    breaks = seq(0, 3000, 1000),
    labels = scales::comma,
    expand = c(0, 0)
  ) +
  labs(
    title = "2023 年撤稿与出版社治理时间线",
    subtitle = paste(
      "中国大陆候选论文月度撤稿数；",
      "6 月 21 日 Hindawi 同日批次 465 篇。"
    ),
    x = "撤稿通知月份",
    y = "撤稿论文数",
    caption = paste(
      "数据源：P3 本地 2023 事件表与外部治理证据表。",
      "月度峰值不能直接解释为国家不端率变化。"
    )
  ) +
  gallery_theme() +
  theme(
    axis.text.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.0
    ),
    legend.position = "none"
  )

timeline_paths <- save_gallery_figure(
  timeline_plot,
  "2023事件/01_月度与治理时间线",
  width_mm = 170,
  height_mm = 105,
  png_width = 1950L
)
figure_records[[length(figure_records) + 1L]] <- list(
  figure_id = "01_月度与治理时间线",
  palette = "D 柔彩（丁香紫/青瓷/柠檬黄）",
  question = "2023 撤稿峰与出版社治理事件在时间上如何对应？",
  denominator = "2023 年中国大陆候选撤稿论文 10,028 篇。",
  source_tables = c(
    project_relative_path(monthly_path),
    project_relative_path(file.path(
      audit_table_dir,
      "event_2023_external_timeline.csv"
    ))
  ),
  missing_rule = "月度表覆盖 2023 年 12 个月；外部事件按公开日期对齐。",
  script = "R/40_missing_figures.R",
  table_fallback = project_relative_path(monthly_path),
  data_sha256 = sha256_canonical_file(monthly_path),
  alt_text = paste(
    "2023 年月度撤稿柱状图；6 月高亮并标出 Hindawi 同日批次 465 篇；",
    "上方事件 lane 标出 Clarivate、Wiley、Hindawi 等治理事件。"
  ),
  outputs = lapply(timeline_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

# 2. Network specificity comparison -----------------------------------------

comparison_path <- file.path(
  audit_table_dir,
  "control_network_comparison.csv"
)
if (!file.exists(comparison_path)) {
  stop("Missing network comparison table.")
}
comparison <- data.table::fread(comparison_path, encoding = "UTF-8")
get_metric <- function(metric_name) {
  comparison[metric == metric_name, value][[1L]]
}
network_data <- data.table::data.table(
  metric = c("倍数", "倍数", "每千作者对超额", "每千作者对超额"),
  group = c("撤稿网络", "非撤稿对照", "撤稿网络", "非撤稿对照"),
  value = c(
    comparison[metric == "multi_year_observed_null_multiplier", case_value],
    comparison[
      metric == "multi_year_observed_null_multiplier",
      control_value
    ],
    comparison[
      metric == "repeat_excess_per_1000_pair_occurrences",
      case_value
    ],
    comparison[
      metric == "repeat_excess_per_1000_pair_occurrences",
      control_value
    ]
  )
)
network_data[, group := factor(group, levels = c("撤稿网络", "非撤稿对照"))]

network_multiplier <- ggplot(
  network_data[metric == "倍数"],
  aes(x = value, y = group)
) +
  geom_segment(
    aes(x = 0, xend = value, y = group, yend = group),
    color = "#C9C3B9",
    linewidth = 0.6
  ) +
  geom_point(
    aes(fill = group),
    shape = 21,
    size = 3.4,
    color = ink_color,
    stroke = 0.45
  ) +
  geom_text(
    aes(label = sprintf("%.1f×", value)),
    hjust = 0.5,
    vjust = -1.1,
    size = 2.4,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = c(
      "撤稿网络" = palette_d[["primary"]],
      "非撤稿对照" = palette_d[["blue"]]
    ),
    guide = "none"
  ) +
  scale_x_continuous(
    limits = c(0, 205),
    breaks = c(0, 50, 100, 150, 200),
    labels = scales::comma,
    expand = expansion(mult = c(0, 0.12))
  ) +
  labs(
    title = "观察 / 零模型倍数",
    x = "倍数",
    y = NULL
  ) +
  gallery_theme() +
  theme(
    legend.position = "none",
    plot.title = element_text(
      family = "SimHei",
      color = ink_color,
      size = 8.8,
      face = "bold",
      hjust = 0
    )
  )

network_excess <- ggplot(
  network_data[metric == "每千作者对超额"],
  aes(x = value, y = group)
) +
  geom_segment(
    aes(x = 0, xend = value, y = group, yend = group),
    color = "#C9C3B9",
    linewidth = 0.6
  ) +
  geom_point(
    aes(fill = group),
    shape = 21,
    size = 3.4,
    color = ink_color,
    stroke = 0.45
  ) +
  geom_text(
    aes(label = sprintf("%.1f", value)),
    hjust = 0.5,
    vjust = -1.1,
    size = 2.4,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = c(
      "撤稿网络" = palette_d[["primary"]],
      "非撤稿对照" = palette_d[["blue"]]
    ),
    guide = "none"
  ) +
  scale_x_continuous(
    limits = c(0, 8),
    breaks = seq(0, 6, 2),
    labels = scales::comma,
    expand = expansion(mult = c(0, 0.12))
  ) +
  labs(
    title = "独立于网络规模：每千作者对超额",
    x = "超额边 / 千作者对",
    y = NULL
  ) +
  gallery_theme() +
  theme(
    legend.position = "none",
    plot.title = element_text(
      family = "SimHei",
      color = ink_color,
      size = 8.8,
      face = "bold",
      hjust = 0
    )
  )

network_plot <- network_multiplier + network_excess +
  patchwork::plot_layout(ncol = 1, heights = c(1, 1)) +
  patchwork::plot_annotation(
    title = "跨年重复合作：撤稿网络并不特异",
    subtitle = paste(
      "撤稿网络 14,827 篇；非撤稿对照 44,287 篇。",
      "对照网络的观察/零模型倍数更高。"
    ),
    caption = paste(
      "倍数为跨年重复合作边观察值与零模型均值之比；",
      "超额按每千作者对归一。归一后两网络接近，不支持撤稿特异性。"
    ),
    theme = ggplot2::theme(
      text = ggplot2::element_text(family = "SimHei", color = ink_color),
      plot.background = ggplot2::element_rect(fill = paper_color, color = NA),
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
        hjust = 0,
        margin = ggplot2::margin(t = 4)
      ),
      plot.caption.position = "plot",
      plot.title.position = "plot",
      plot.margin = ggplot2::margin(8, 10, 8, 8)
    )
  )

network_paths <- save_gallery_figure(
  network_plot,
  "网络审计/01_撤稿与对照网络",
  width_mm = 170,
  height_mm = 100,
  png_width = 1950L
)
figure_records[[length(figure_records) + 1L]] <- list(
  figure_id = "01_撤稿与对照网络",
  palette = "D 柔彩（丁香紫/雾蓝）",
  question = "撤稿网络的跨年重复合作是否比普通合作网络更特异？",
  denominator = "撤稿网络 14,827 篇；非撤稿对照 44,287 篇。",
  source_tables = project_relative_path(comparison_path),
  missing_rule = "网络完整子集；零模型与对照口径见网络审计表。",
  script = "R/40_missing_figures.R",
  table_fallback = project_relative_path(comparison_path),
  data_sha256 = sha256_canonical_file(comparison_path),
  alt_text = paste(
    "双面板点图：上为跨年重复合作观察/零模型倍数，撤稿 8.1、对照 170.7；",
    "下为每千作者对超额，撤稿 4.9、对照 6.3。"
  ),
  outputs = lapply(network_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

# 3. Zero-control selection -------------------------------------------------

zero_path <- file.path(
  audit_table_dir,
  "zero_control_mechanism_by_family.csv"
)
if (!file.exists(zero_path)) {
  stop("Missing zero-control table.")
}
zero <- data.table::fread(zero_path, encoding = "UTF-8")
family_map <- c(
  all_cases = "全部",
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)
zero[, family := factor(
  unname(family_map[analysis_family]),
  levels = rev(unname(family_map))
)]
zero[, `:=`(
  matched_share = matched / cases,
  zero_2023_share_of_cases = zero_2023 / cases,
  zero_other_share_of_cases = (zero_total - zero_2023) / cases
)]
zero_long <- data.table::melt(
  zero,
  id.vars = c("family", "cases", "zero_total", "zero_share"),
  measure.vars = c(
    "matched_share",
    "zero_2023_share_of_cases",
    "zero_other_share_of_cases"
  ),
  variable.name = "component",
  value.name = "share"
)
zero_long[, component := factor(
  component,
  levels = c(
    "matched_share",
    "zero_2023_share_of_cases",
    "zero_other_share_of_cases"
  ),
  labels = c("已匹配对照", "零对照（2023）", "零对照（其他年份）")
)]
zero_labels <- zero[, .(
  family,
  x = 1.01,
  label = sprintf(
    "零对照 %.1f%%（2023 占 %.0f%%）",
    zero_share * 100,
    zero_2023_share * 100
  )
)]

zero_plot <- ggplot(
  zero_long,
  aes(x = share, y = family, fill = component)
) +
  geom_col(
    position = "fill",
    width = 0.55,
    color = ink_color,
    linewidth = 0.25
  ) +
  geom_text(
    data = zero_long[share >= 0.06],
    aes(label = percent(share, accuracy = 1)),
    position = position_stack(vjust = 0.5),
    size = 2.2,
    family = "SimHei",
    color = ink_color
  ) +
  geom_text(
    data = zero_labels,
    aes(x = x, y = family, label = label),
    inherit.aes = FALSE,
    hjust = 0,
    size = 2.2,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = c(
      "已匹配对照" = palette_d[["blue"]],
      "零对照（2023）" = palette_d[["primary"]],
      "零对照（其他年份）" = palette_d[["secondary"]]
    )
  ) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 1.34),
    breaks = seq(0, 1, 0.25),
    expand = c(0, 0)
  ) +
  labs(
    title = "零对照选择：出版流程与 2023 年集中",
    subtitle = "各原因族案例中已匹配对照与零对照的构成；右侧为零对照占比及 2023 年贡献。",
    x = "案例占比",
    y = NULL,
    caption = paste(
      "零对照=没有可用匹配对照；2023 年零对照占全部零对照的 57.4%。",
      "论文层结果只适用于获得对照的案例。"
    )
  ) +
  gallery_theme() +
  theme(
    axis.text.y = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.6
    ),
    legend.position = "top",
    legend.text = element_text(size = 7.2, family = "SimHei")
  )

zero_paths <- save_gallery_figure(
  zero_plot,
  "样本选择/01_零对照与原因族",
  width_mm = 170,
  height_mm = 90,
  png_width = 1950L
)
figure_records[[length(figure_records) + 1L]] <- list(
  figure_id = "01_零对照与原因族",
  palette = "D 柔彩（雾蓝/丁香紫/青瓷）",
  question = "哪些原因族和年份的案例缺少匹配对照？",
  denominator = "24,974 篇案例；22,198 篇有匹配对照，2,776 篇零对照。",
  source_tables = project_relative_path(zero_path),
  missing_rule = "零对照包括无匹配层与匹配层内无可用对照；不作随机缺失处理。",
  script = "R/40_missing_figures.R",
  table_fallback = project_relative_path(zero_path),
  data_sha256 = sha256_canonical_file(zero_path),
  alt_text = paste(
    "水平堆积条：四个原因族中已匹配对照、2023 零对照和其他年份零对照的占比；",
    "右侧标注零对照占比及 2023 年贡献。"
  ),
  outputs = lapply(zero_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

metadata_path <- file.path(
  audit_figure_dir,
  "missing_figures_metadata.json"
)
write_audit_figure_metadata(figure_records, metadata_path)
write_audit_manifest()
message("Missing audit figures completed.")
