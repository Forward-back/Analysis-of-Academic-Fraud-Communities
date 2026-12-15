#!/usr/bin/env Rscript

# Figures for the within-publisher/year batch contrast (ADR 0012).
# Figure 01 documents the support gate; no outcome estimates appear here.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
  library(patchwork)
  library(ggrepel)
})

if (!requireNamespace("ragg", quietly = TRUE)) {
  stop("Package 'ragg' is required for PNG previews.")
}

palette_d <- audit_palettes$D
ink_color <- palette_d[["ink"]]
paper_color <- palette_d[["paper"]]
grid_color <- "#DCDCD6"
neutral_color <- palette_d[["neutral"]]

support_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_year_support.csv"
)
summary_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_support_summary.csv"
)
status_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_support_status.csv"
)
for (path in c(support_path, summary_path, status_path)) {
  if (!file.exists(path)) {
    stop("Missing support table: ", path)
  }
}

support <- data.table::fread(support_path, encoding = "UTF-8")
support[, retraction_year := as.integer(retraction_year)]
support[, `:=`(
  papers_mega = as.integer(papers_mega),
  papers_singleton = as.integer(papers_singleton),
  papers_total = as.integer(papers_total),
  batches_mega = as.integer(batches_mega),
  batches_singleton = as.integer(batches_singleton)
)]

primary_papers <- 20L
primary_batches <- 5L
sensitivity_papers <- 10L
sensitivity_batches <- 3L

support[, papers_gate :=
  papers_mega >= primary_papers & papers_singleton >= primary_papers]
support[, batches_gate :=
  batches_mega >= primary_batches & batches_singleton >= primary_batches]
support[, both_types := papers_mega > 0L & papers_singleton > 0L]

n_primary <- support[eligible_primary %in% TRUE, .N]
n_sensitivity_only <- support[
  eligible_sensitivity %in% TRUE & !(eligible_primary %in% TRUE),
  .N
]
n_paper_ok_batch_fail <- support[
  both_types & papers_gate & !batches_gate &
    !(eligible_sensitivity %in% TRUE) &
    !(eligible_primary %in% TRUE),
  .N
]
n_paper_fail <- support[
  both_types & !papers_gate &
    !(eligible_sensitivity %in% TRUE) &
    !(eligible_primary %in% TRUE),
  .N
]
n_missing_type <- support[both_types == FALSE, .N]

funnel_order <- c(
  "missing_type",
  "paper_fail",
  "paper_ok_batch_fail",
  "sensitivity_only",
  "primary"
)
group_short <- c(
  missing_type = "缺一类",
  paper_fail = "论文未过",
  paper_ok_batch_fail = "论文过、批次未过",
  sensitivity_only = "放宽",
  primary = "主样本"
)
group_counts <- c(
  missing_type = n_missing_type,
  paper_fail = n_paper_fail,
  paper_ok_batch_fail = n_paper_ok_batch_fail,
  sensitivity_only = n_sensitivity_only,
  primary = n_primary
)
group_levels <- stats::setNames(
  sprintf("%s %d", group_short[funnel_order], group_counts[funnel_order]),
  funnel_order
)
group_style <- data.table::data.table(
  group_key = funnel_order,
  fill = c(
    palette_d[["missing"]],
    palette_d[["uncertain"]],
    palette_d[["blue"]],
    palette_d[["accent"]],
    palette_d[["primary"]]
  ),
  shape = c(21L, 22L, 24L, 21L, 21L),
  size = c(1.15, 2.0, 2.1, 2.1, 2.6),
  alpha = c(0.55, 0.92, 0.95, 0.95, 0.98)
)
group_style[, label := unname(group_levels[group_key])]
group_fill <- stats::setNames(group_style$fill, group_style$label)
group_shape <- stats::setNames(group_style$shape, group_style$label)
group_size <- stats::setNames(group_style$size, group_style$label)
group_alpha <- stats::setNames(group_style$alpha, group_style$label)

support[, eligibility_key := data.table::fcase(
  eligible_primary %in% TRUE, "primary",
  eligible_sensitivity %in% TRUE, "sensitivity_only",
  both_types & papers_gate & !batches_gate, "paper_ok_batch_fail",
  both_types & !papers_gate, "paper_fail",
  default = "missing_type"
)]
support[, eligibility_group := factor(
  unname(group_levels[eligibility_key]),
  levels = unname(group_levels[funnel_order])
)]
support <- support[order(as.integer(eligibility_group))]

short_publisher <- c(
  "Elsevier" = "Elsevier",
  "Elsevier - Cell Press" = "Cell Press",
  "PLoS" = "PLoS",
  "Springer" = "Springer",
  "Springer - Nature Publishing Group" = "Nature 集团",
  "Wiley" = "Wiley",
  "Hindawi" = "Hindawi"
)
support[, publisher_short := short_publisher[publisher]]
support[is.na(publisher_short), publisher_short := publisher]
support[, label_text := NA_character_]
support[
  publisher == "Hindawi" & retraction_year == 2023L,
  label_text := "Hindawi 2023\n单篇 17"
]

support_plot_data <- support[, .(
  publisher,
  publisher_short,
  retraction_year,
  papers_mega,
  papers_singleton,
  papers_total,
  batches_mega,
  batches_singleton,
  eligible_primary,
  eligible_sensitivity,
  eligibility_group,
  label_text
)]
support_data_path <- file.path(
  audit_table_dir,
  "批次内出版社对比支持图_data.csv"
)
write_csv_utf8(as.data.frame(support_plot_data), support_data_path)

status <- data.table::fread(status_path, encoding = "UTF-8")
status_value <- function(name) {
  value <- status[metric == name, value]
  if (length(value) != 1L) {
    stop("Support status metric is missing or duplicated: ", name)
  }
  as.integer(value)
}
n_strata <- status_value("publisher_year_strata")
n_sensitivity_strata <- status_value("eligible_sensitivity_strata")
n_primary_publishers <- status_value("eligible_primary_publishers")
n_primary_paper_count <- status_value("eligible_primary_papers")
n_primary_batches <- status_value("eligible_primary_mega_batches") +
  status_value("eligible_primary_singleton_batches")

n_both_types <- support[both_types == TRUE, .N]
n_papers_gate <- support[both_types & papers_gate, .N]

waterfall_all <- data.table::data.table(
  stage = c("全部", "缺一类", "两类齐全"),
  xmin = c(0, n_both_types, 0),
  xmax = c(n_strata, n_strata, n_both_types),
  bar_type = c("total", "loss", "total")
)
waterfall_all[, value_label := data.table::fcase(
  bar_type == "loss",
  sprintf(
    "-%s (%.1f%%)",
    scales::comma(xmax - xmin),
    100 * (xmax - xmin) / n_strata
  ),
  default = scales::comma(xmax)
)]
waterfall_all[, stage := factor(stage, levels = rev(stage))]

waterfall_tail <- data.table::data.table(
  stage = c(
    "两类齐全",
    "论文未过",
    "论文达标",
    "批次未过",
    "主样本",
    "敏感性"
  ),
  xmin = c(0, n_papers_gate, 0, n_primary, 0, 0),
  xmax = c(
    n_both_types,
    n_both_types,
    n_papers_gate,
    n_papers_gate,
    n_primary,
    n_sensitivity_strata
  ),
  bar_type = c("total", "loss", "total", "loss", "primary", "sensitivity")
)
waterfall_tail[, value_label := data.table::fcase(
  bar_type == "loss", paste0("-", scales::comma(xmax - xmin)),
  default = scales::comma(xmax)
)]
waterfall_tail[, stage := factor(stage, levels = rev(stage))]

connectors_all <- data.table::data.table(
  x = c(n_strata, n_both_types),
  y = c(2.3, 1.3),
  yend = c(2.7, 1.7)
)
connectors_tail <- data.table::data.table(
  x = c(n_both_types, n_papers_gate, n_papers_gate, n_primary),
  y = c(5.3, 4.3, 3.3, 2.3),
  yend = c(5.7, 4.7, 3.7, 2.7)
)
waterfall_colors <- c(
  total = palette_d[["missing"]],
  loss = palette_d[["secondary"]],
  primary = palette_d[["primary"]],
  sensitivity = palette_d[["accent"]]
)

batch_theme <- function(base_size = 8.5) {
  ggplot2::theme_minimal(base_family = "SimHei", base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(color = ink_color, family = "SimHei"),
      plot.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        color = grid_color,
        linewidth = 0.3
      ),
      axis.line = ggplot2::element_line(
        color = neutral_color,
        linewidth = 0.6
      ),
      axis.ticks = ggplot2::element_line(
        color = neutral_color,
        linewidth = 0.6
      ),
      axis.ticks.length = grid::unit(4, "pt"),
      axis.text = ggplot2::element_text(
        color = ink_color,
        size = 7.8,
        family = "SimHei"
      ),
      axis.text.y = ggplot2::element_text(
        color = ink_color,
        size = 7.8,
        family = "SimHei",
        margin = ggplot2::margin(r = 3)
      ),
      axis.title = ggplot2::element_text(
        color = ink_color,
        size = 8.2,
        family = "SimHei"
      ),
      plot.title = ggplot2::element_text(
        family = "SimHei",
        color = ink_color,
        size = 9.2,
        face = "bold",
        hjust = 0
      ),
      plot.subtitle = ggplot2::element_text(
        family = "SimHei",
        color = "#59656B",
        size = 7.6,
        hjust = 0,
        margin = ggplot2::margin(b = 4)
      ),
      plot.caption = ggplot2::element_text(
        family = "SimHei",
        color = "#6B7377",
        size = 7.2,
        hjust = 0
      ),
      plot.caption.position = "plot",
      plot.title.position = "plot",
      legend.position = "bottom",
      legend.justification = "left",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(
        size = 7.2,
        family = "SimHei"
      ),
      legend.key.width = grid::unit(7, "mm"),
      legend.key.height = grid::unit(4, "mm"),
      plot.margin = ggplot2::margin(4, 8, 4, 4)
    )
}

p_left <- ggplot(
  support,
  aes(x = papers_singleton, y = papers_mega)
) +
  annotate(
    "rect",
    xmin = primary_papers,
    xmax = 92,
    ymin = primary_papers,
    ymax = 10500,
    fill = palette_d[["tertiary"]],
    alpha = 0.45,
    color = NA
  ) +
  geom_vline(
    xintercept = primary_papers,
    linetype = "dashed",
    color = neutral_color,
    linewidth = 0.4
  ) +
  geom_hline(
    yintercept = primary_papers,
    linetype = "dashed",
    color = neutral_color,
    linewidth = 0.4
  ) +
  geom_point(
    aes(
      fill = eligibility_group,
      shape = eligibility_group,
      size = eligibility_group,
      alpha = eligibility_group
    ),
    color = ink_color,
    stroke = 0.32
  ) +
  annotate(
    "text",
    x = 30,
    y = 6200,
    label = "论文各 ≥20",
    hjust = 0,
    vjust = 1,
    size = 2.2,
    family = "SimHei",
    color = "#6B7377"
  ) +
  geom_text_repel(
    data = support[!is.na(label_text)],
    aes(label = label_text),
    size = 2.2,
    family = "SimHei",
    color = "#35424A",
    min.segment.length = 0,
    segment.color = "#7D898D",
    segment.size = 0.3,
    box.padding = 0.25,
    point.padding = 0.12,
    max.overlaps = Inf,
    seed = 20261205,
    show.legend = FALSE
  ) +
  scale_fill_manual(values = group_fill, drop = FALSE) +
  scale_shape_manual(values = group_shape, drop = FALSE) +
  scale_size_manual(values = group_size, drop = FALSE, guide = "none") +
  scale_alpha_manual(values = group_alpha, drop = FALSE, guide = "none") +
  scale_x_continuous(
    trans = scales::log1p_trans(),
    breaks = c(0, 1, 2, 5, 10, 20, 50, 100),
    labels = scales::comma,
    expand = expansion(mult = c(0.02, 0.08))
  ) +
  scale_y_continuous(
    trans = scales::log1p_trans(),
    breaks = c(0, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000),
    labels = scales::comma,
    expand = expansion(mult = c(0.02, 0.08))
  ) +
  labs(
    title = "A 支持状态",
    x = "单篇通知论文数（log10(x+1)）",
    y = "大规模批次论文数（log10(x+1)）",
    fill = "筛选结果",
    shape = "筛选结果"
  ) +
  batch_theme() +
  theme(
    legend.position = "bottom",
    legend.title = element_text(
      size = 7.4,
      family = "SimHei",
      color = ink_color,
      margin = ggplot2::margin(r = 5)
    )
  ) +
  guides(
    fill = guide_legend(
      nrow = 3,
      byrow = TRUE,
      override.aes = list(
        size = 3,
        alpha = 1,
        color = ink_color,
        stroke = 0.4
      )
    )
  )

p_all <- ggplot(waterfall_all) +
  geom_segment(
    data = connectors_all,
    aes(x = x, xend = x, y = y, yend = yend),
    color = neutral_color,
    linetype = "dotted",
    linewidth = 0.35
  ) +
  geom_rect(
    aes(
      xmin = xmin,
      xmax = xmax,
      ymin = as.numeric(stage) - 0.3,
      ymax = as.numeric(stage) + 0.3,
      fill = bar_type
    ),
    color = ink_color,
    linewidth = 0.3
  ) +
  geom_text(
    aes(
      x = xmax,
      y = as.numeric(stage),
      label = value_label
    ),
    hjust = -0.15,
    size = 2.5,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(values = waterfall_colors, drop = FALSE) +
  scale_x_continuous(
    labels = scales::comma,
    breaks = c(0, 250, 500, 750),
    expand = expansion(mult = c(0, 0.35))
  ) +
  scale_y_continuous(
    breaks = seq_along(levels(waterfall_all$stage)),
    labels = levels(waterfall_all$stage),
    expand = expansion(add = 0.45)
  ) +
  coord_cartesian(clip = "off") +
  labs(
    title = "B 全量筛选",
    x = NULL,
    y = NULL
  ) +
  batch_theme() +
  theme(
    legend.position = "none",
    plot.margin = ggplot2::margin(4, 20, 4, 4),
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(
      color = grid_color,
      linewidth = 0.3
    )
  )

p_tail <- ggplot(waterfall_tail) +
  geom_segment(
    data = connectors_tail,
    aes(x = x, xend = x, y = y, yend = yend),
    color = neutral_color,
    linetype = "dotted",
    linewidth = 0.35
  ) +
  geom_rect(
    aes(
      xmin = xmin,
      xmax = xmax,
      ymin = as.numeric(stage) - 0.3,
      ymax = as.numeric(stage) + 0.3,
      fill = bar_type
    ),
    color = ink_color,
    linewidth = 0.3
  ) +
  geom_text(
    aes(
      x = xmax,
      y = as.numeric(stage),
      label = value_label
    ),
    hjust = -0.15,
    size = 2.6,
    family = "SimHei",
    color = ink_color
  ) +
  geom_hline(
    yintercept = 1.5,
    linetype = "dotted",
    color = neutral_color,
    linewidth = 0.35
  ) +
  scale_fill_manual(values = waterfall_colors, drop = FALSE) +
  scale_x_continuous(
    labels = scales::comma,
    breaks = seq(0, 60, 10),
    expand = expansion(mult = c(0, 0.18))
  ) +
  scale_y_continuous(
    breaks = seq_along(levels(waterfall_tail$stage)),
    labels = levels(waterfall_tail$stage),
    expand = expansion(add = 0.45)
  ) +
  labs(
    title = "C 尾部放大",
    x = "层数",
    y = NULL
  ) +
  batch_theme() +
  theme(
    legend.position = "none",
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(
      color = grid_color,
      linewidth = 0.3
    )
  )

caption_text <- paste(
  "坐标轴为 log10(x+1)；",
  "Hindawi 2023 单篇 17 篇，未达门槛。"
)
subtitle_text <- paste(
  "虚线为两类论文各 ≥20 的门槛；",
  "敏感性 16 层 = 主样本 10 + 放宽 6。"
)

right_stack <- patchwork::wrap_plots(
  p_all,
  p_tail,
  ncol = 1,
  heights = c(0.85, 1.35)
)
combined_plot <- patchwork::wrap_plots(
  p_left,
  right_stack,
  ncol = 2,
  widths = c(2.0, 1)
) +
  patchwork::plot_annotation(
    title = "出版社内批次对比：755 层中 10 层双达标（1.3%）",
    subtitle = subtitle_text,
    caption = caption_text,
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
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
  )

figure_id <- "01_支持门槛"
figure_dir <- file.path(audit_figure_dir, "批次出版社内对比")
ensure_dir(figure_dir)
final_paths <- c(
  svg = file.path(figure_dir, paste0(figure_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(figure_id, ".png"))
)
temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_publisher_figure_",
    sprintf("%02d", abs(sum(utf8ToInt(figure_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(temp_paths) <- names(final_paths)
on.exit(unlink(temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = temp_paths[["svg"]],
  plot = combined_plot,
  device = grDevices::svg,
  width = 170,
  height = 112,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1290L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(combined_plot)
grDevices::dev.off()

for (name in names(final_paths)) {
  if (!file.copy(temp_paths[[name]], final_paths[[name]], overwrite = TRUE)) {
    stop("Failed to copy rendered figure: ", final_paths[[name]])
  }
}

figure_records <- list(
  list(
    figure_id = figure_id,
    palette = "D 柔彩（丁香紫/柠檬黄/藕粉/雾蓝/青瓷）",
    question = "主对比的出版社×年层如何筛选，是否存在挑层？",
    denominator = sprintf(
      "%s 个出版社×撤稿通知年层；主样本 %d 层、%d 个出版社、%s 篇论文、%s 个批次。",
      scales::comma(n_strata),
      n_primary,
      n_primary_publishers,
      scales::comma(n_primary_paper_count),
      scales::comma(n_primary_batches)
    ),
    source_tables = c(
      project_relative_path(support_path),
      project_relative_path(summary_path),
      project_relative_path(status_path)
    ),
    missing_rule = "出版社未知排除；未同时满足论文与批次门槛的层不进入主样本。",
    script = "R/37_batch_within_publisher_figures.R",
    table_fallback = project_relative_path(support_data_path),
    data_sha256 = sha256_canonical_file(support_data_path),
    alt_text = paste(
      "三面板图：左侧散点展示 755 个出版社×年层的两类论文数、log1p 坐标、",
      "20 篇门槛线与五类支持状态；右上全量瀑布展示 755 到 59 的排除（缺一类",
      "696，占 92.2%），右下放大展示 59 到 25 到 10 的尾部筛选，敏感性 16",
      "层单列，主样本为 10 层。"
    ),
    outputs = lapply(final_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

# Figure 02: main forest plot ------------------------------------------------

models_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_models.csv"
)
by_publisher_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_by_publisher.csv"
)
for (path in c(models_path, by_publisher_path)) {
  if (!file.exists(path)) {
    stop("Missing model table: ", path)
  }
}

main_models <- data.table::fread(models_path, encoding = "UTF-8")
publisher_models <- data.table::fread(by_publisher_path, encoding = "UTF-8")

family_order <- c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)
family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)
family_fills <- c(
  family_publication_process = palette_d[["primary"]],
  family_image_integrity = palette_d[["blue"]],
  family_plagiarism_authorship = palette_d[["uncertain"]]
)

pooled_rows <- main_models[
  scenario == "primary" &
    model == "lpm_publisher_year_fe" &
    term == "mega"
]
if (nrow(pooled_rows) != 3L) {
  stop("Expected three pooled primary rows.")
}
pooled_rows[, family := factor(family, levels = family_order)]

publisher_short_map <- c(
  "Elsevier" = "Elsevier",
  "Elsevier - Cell Press" = "Cell Press",
  "PLoS" = "PLoS",
  "Springer" = "Springer",
  "Springer - Nature Publishing Group" = "Nature 集团",
  "Wiley" = "Wiley"
)
publisher_rows <- publisher_models[
  scenario == "primary_by_publisher" &
    model == "lpm_year_fe" &
    term == "mega"
]
publisher_rows[, publisher_short := publisher_short_map[publisher]]
if (anyNA(publisher_rows$publisher_short)) {
  stop("Unmapped publisher in by-publisher table.")
}
publisher_rows[, family := factor(family, levels = family_order)]

publisher_levels <- sort(
  unique(publisher_rows$publisher_short),
  method = "radix"
)
publisher_n <- unique(publisher_rows[, .(
  publisher_short,
  n_papers,
  n_batches
)])
if (nrow(publisher_n) != length(publisher_levels)) {
  stop("Publisher sample sizes are not unique across families.")
}
publisher_n <- publisher_n[match(publisher_levels, publisher_short)]
publisher_n[, row_label := sprintf(
  "%s  %s/%s",
  publisher_short,
  scales::comma(n_papers),
  scales::comma(n_batches)
)]
publisher_label_map <- stats::setNames(
  publisher_n$row_label,
  publisher_n$publisher_short
)
pooled_label <- sprintf(
  "合并  %s/%s",
  scales::comma(pooled_rows$n_papers[[1L]]),
  scales::comma(pooled_rows$n_batches[[1L]])
)
forest_levels <- rev(c(
  pooled_label,
  unname(publisher_label_map[publisher_levels])
))

forest_plot_data <- data.table::rbindlist(list(
  data.table::data.table(
    family = pooled_rows$family,
    family_label = unname(
      family_labels[as.character(pooled_rows$family)]
    ),
    row = rep(pooled_label, nrow(pooled_rows)),
    estimate = pooled_rows$estimate * 100,
    ci_low = pooled_rows$ci_low * 100,
    ci_high = pooled_rows$ci_high * 100,
    is_pooled = TRUE,
    n_papers = pooled_rows$n_papers,
    n_batches = pooled_rows$n_batches
  ),
  data.table::data.table(
    family = publisher_rows$family,
    family_label = unname(
      family_labels[as.character(publisher_rows$family)]
    ),
    row = unname(publisher_label_map[publisher_rows$publisher_short]),
    estimate = publisher_rows$estimate * 100,
    ci_low = publisher_rows$ci_low * 100,
    ci_high = publisher_rows$ci_high * 100,
    is_pooled = FALSE,
    n_papers = publisher_rows$n_papers,
    n_batches = publisher_rows$n_batches
  )
), use.names = TRUE)
forest_plot_data[, row := factor(row, levels = forest_levels)]
forest_plot_data[, excludes_zero := ci_low > 0 | ci_high < 0]
forest_plot_data[, family := factor(family, levels = family_order)]

forest_data_path <- file.path(
  audit_table_dir,
  "批次内出版社对比主效应森林图_data.csv"
)
write_csv_utf8(
  as.data.frame(forest_plot_data[, .(
    family,
    family_label,
    row,
    estimate,
    ci_low,
    ci_high,
    is_pooled,
    excludes_zero,
    n_papers,
    n_batches
  )]),
  forest_data_path
)

forest_panel <- function(family_id, show_y = FALSE) {
  panel_data <- forest_plot_data[family == family_id]
  pooled <- panel_data[is_pooled == TRUE]
  publisher_data <- panel_data[is_pooled == FALSE]
  fill_color <- family_fills[[family_id]]
  publisher_span <- range(publisher_data$estimate)
  subtitle_text <- sprintf(
    "合并 %+.1f（%.1f 至 %.1f）\n社级 %+.1f 至 %+.1f",
    pooled$estimate,
    pooled$ci_low,
    pooled$ci_high,
    publisher_span[[1L]],
    publisher_span[[2L]]
  )
  p <- ggplot(panel_data, aes(y = row)) +
    geom_hline(
      yintercept = 6.5,
      color = "#B9B3A9",
      linetype = "dashed",
      linewidth = 0.35
    ) +
    geom_vline(
      xintercept = 0,
      color = "#4F5A5F",
      linewidth = 0.7
    ) +
    geom_vline(
      xintercept = pooled$estimate,
      color = fill_color,
      linetype = "dashed",
      linewidth = 0.35,
      alpha = 0.85
    ) +
    geom_errorbar(
      data = publisher_data,
      aes(xmin = ci_low, xmax = ci_high, y = row),
      orientation = "y",
      width = 0.16,
      color = fill_color,
      linewidth = 0.55,
      alpha = 0.8
    ) +
    geom_point(
      data = publisher_data,
      aes(x = estimate, fill = excludes_zero),
      shape = 21,
      size = 2.15,
      color = ink_color,
      stroke = 0.45
    ) +
    scale_fill_manual(
      values = c(
        `TRUE` = palette_d[["neutral"]],
        `FALSE` = palette_d[["missing"]]
      ),
      guide = "none"
    ) +
    geom_errorbar(
      data = pooled,
      aes(xmin = ci_low, xmax = ci_high, y = row),
      orientation = "y",
      width = 0.22,
      color = fill_color,
      linewidth = 1.0
    ) +
    geom_point(
      data = pooled,
      aes(x = estimate),
      shape = 23,
      size = 3.4,
      fill = fill_color,
      color = ink_color,
      stroke = 0.5
    ) +
    scale_x_continuous(
      limits = c(-78, 95),
      breaks = seq(-60, 80, 20),
      labels = scales::comma,
      expand = expansion(mult = c(0.02, 0.02))
    ) +
    scale_y_discrete(limits = forest_levels, drop = FALSE) +
    labs(
      title = unname(family_labels[[family_id]]),
      subtitle = subtitle_text,
      x = "风险差（百分点）",
      y = NULL
    ) +
    batch_theme() +
    theme(
      legend.position = "none",
      panel.grid.major.y = element_blank(),
      panel.grid.major.x = element_line(
        color = "#E5E4DE",
        linewidth = 0.25
      ),
      axis.ticks.y = element_blank(),
      axis.title.x = element_text(
        family = "SimHei",
        color = ink_color,
        size = 7.4
      ),
      plot.title = element_text(
        family = "SimHei",
        color = ink_color,
        size = 9.2,
        face = "bold",
        hjust = 0
      ),
      plot.subtitle = element_text(
        family = "SimHei",
        color = "#59656B",
        size = 7.0,
        hjust = 0,
        lineheight = 1.05,
        margin = ggplot2::margin(b = 3)
      )
    )
  if (show_y) {
    p <- p + theme(
      axis.text.y = element_text(
        color = ink_color,
        size = 7.2,
        family = "SimHei",
        margin = ggplot2::margin(r = 3)
      )
    )
  } else {
    p <- p + theme(axis.text.y = element_blank())
  }
  p
}

p_forest_process <- forest_panel(
  "family_publication_process",
  show_y = TRUE
)
p_forest_image <- forest_panel("family_image_integrity")
p_forest_plagiarism <- forest_panel(
  "family_plagiarism_authorship"
)

forest_subtitle <- sprintf(
  paste0(
    "基准设定：出版社×通知年固定效应；按批次聚类 95%% CI。\n",
    "%s 篇论文、%s 批次、%d 出版社、%d 个出版社×通知年层。"
  ),
  scales::comma(pooled_rows$n_papers[[1L]]),
  scales::comma(pooled_rows$n_batches[[1L]]),
  pooled_rows$n_publishers[[1L]],
  pooled_rows$n_strata[[1L]]
)
forest_caption <- paste(
  "负值=该结果类别比例更低；出版流程不作好坏判断。",
  "菱形=合并（仅供参照）；深色点=区间不含 0，浅色点=含 0；未做多重比较校正。",
  "行标签后为论文数/批次数；出版社按字母序；完整数值见附表。",
  sep = "\n"
)
forest_plot <- patchwork::wrap_plots(
  p_forest_process,
  p_forest_image,
  p_forest_plagiarism,
  nrow = 1
) +
  patchwork::plot_annotation(
    title = "出版社内批次对比：三个结果类别的风险差",
    subtitle = forest_subtitle,
    caption = forest_caption,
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
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
  )

forest_id <- "02_主效应森林图"
forest_paths <- c(
  svg = file.path(figure_dir, paste0(forest_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(forest_id, ".png"))
)
forest_temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_publisher_forest_",
    sprintf("%02d", abs(sum(utf8ToInt(forest_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(forest_temp_paths) <- names(forest_paths)
on.exit(unlink(forest_temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = forest_temp_paths[["svg"]],
  plot = forest_plot,
  device = grDevices::svg,
  width = 170,
  height = 104,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = forest_temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1200L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(forest_plot)
grDevices::dev.off()

for (name in names(forest_paths)) {
  if (!file.copy(
    forest_temp_paths[[name]],
    forest_paths[[name]],
    overwrite = TRUE
  )) {
    stop("Failed to copy rendered figure: ", forest_paths[[name]])
  }
}

forest_record <- list(
  figure_id = forest_id,
  palette = "D 柔彩（丁香紫/雾蓝/藕粉）",
  question = paste(
    "出版社内、通知年内，大规模批次与单篇通知在三个结果类别上的",
    "风险差如何，是否只在单一出版社出现？"
  ),
  denominator = sprintf(
    "%s 篇论文、%s 个批次、%d 个出版社、%d 个出版社×通知年层。",
    scales::comma(pooled_rows$n_papers[[1L]]),
    scales::comma(pooled_rows$n_batches[[1L]]),
    pooled_rows$n_publishers[[1L]],
    pooled_rows$n_strata[[1L]]
  ),
  source_tables = c(
    project_relative_path(models_path),
    project_relative_path(by_publisher_path)
  ),
  missing_rule = paste(
    "仅纳入主支持层；出版社未知排除；",
    "未调整团队人数、期刊和原论文发表年。"
  ),
  script = "R/37_batch_within_publisher_figures.R",
  table_fallback = project_relative_path(forest_data_path),
  data_sha256 = sha256_canonical_file(forest_data_path),
  alt_text = paste(
    "三分面森林图：出版流程、图像完整性、剽窃/署名三个结果类别；",
    "每面板顶部为合并风险差，下面六行为六家出版社的估计；",
    "行标签后为论文数和批次数；横轴为百分点，零线与合并参考线标出方向，",
    "线段为按批次聚类的 95% 区间。"
  ),
  outputs = lapply(forest_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

# Figure 03: specification trajectory ---------------------------------------

batch_model_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_batch_level_models.csv"
)
if (!file.exists(batch_model_path)) {
  stop("Missing batch-level model table: ", batch_model_path)
}
batch_models <- data.table::fread(batch_model_path, encoding = "UTF-8")

spec_order <- c(
  "primary",
  "primary_original_year_fe",
  "exclude_2023",
  "exclude_2025",
  "relaxed_support",
  "journal_overlap_fe",
  "include_small",
  "batch_equal_weight"
)
spec_labels <- c(
  primary = "主设定",
  primary_original_year_fe = "发表年 FE",
  exclude_2023 = "剔 2023",
  exclude_2025 = "剔 2025",
  relaxed_support = "放宽门槛",
  journal_overlap_fe = "期刊 FE",
  include_small = "含小规模",
  batch_equal_weight = "批次等权"
)
spec_model_filter <- c(
  primary = "lpm_publisher_year_fe",
  primary_original_year_fe = "lpm_original_year_fe",
  exclude_2023 = "lpm_publisher_year_fe",
  exclude_2025 = "lpm_publisher_year_fe",
  relaxed_support = "lpm_publisher_year_fe",
  journal_overlap_fe = "lpm_journal_fe",
  include_small = "lpm_three_level"
)

main_spec <- data.table::rbindlist(lapply(
  names(spec_model_filter),
  function(scenario_id) {
    main_models[
      scenario == scenario_id &
        model == spec_model_filter[[scenario_id]] &
        term == "mega",
      .(
        spec_key = scenario_id,
        family,
        estimate = estimate_per100,
        ci_low = ci_low_per100,
        ci_high = ci_high_per100,
        n_papers,
        n_batches
      )
    ]
  }
), use.names = TRUE)

batch_family_map <- c(
  share_publication_process = "family_publication_process",
  share_image_integrity = "family_image_integrity",
  share_plagiarism_authorship = "family_plagiarism_authorship"
)
batch_spec <- batch_models[
  model == "batch_level_equal_weight",
  .(
    spec_key = "batch_equal_weight",
    family = batch_family_map[outcome],
    estimate = estimate_per100,
    ci_low = ci_low_per100,
    ci_high = ci_high_per100,
    n_papers = NA_integer_,
    n_batches = batches
  )
]

spec_data <- data.table::rbindlist(
  list(main_spec, batch_spec),
  use.names = TRUE
)
if (nrow(spec_data) != 24L) {
  stop("Expected 24 specification-by-family rows.")
}
spec_data[, spec_key := factor(spec_key, levels = spec_order)]
spec_data[, family := factor(family, levels = family_order)]
spec_data[, spec_label := unname(spec_labels[as.character(spec_key)])]
spec_data[, family_label := unname(
  family_labels[as.character(family)]
)]

spec_data_path <- file.path(
  audit_table_dir,
  "批次内出版社对比稳健性设定_data.csv"
)
write_csv_utf8(
  as.data.frame(spec_data[, .(
    spec_key,
    spec_label,
    family,
    family_label,
    estimate,
    ci_low,
    ci_high,
    n_papers,
    n_batches
  )]),
  spec_data_path
)

spec_n <- unique(spec_data[, .(spec_key, n_papers, n_batches)])
spec_n[, spec_x := as.integer(spec_key)]
spec_n[, label := data.table::fifelse(
  is.na(n_papers),
  sprintf("%s 批", scales::comma(n_batches)),
  sprintf("%s/%s", scales::comma(n_papers), scales::comma(n_batches))
)]

spec_plot_data <- data.table::copy(spec_data)
spec_plot_data[, spec_x := as.integer(spec_key)]
spec_plot_data[, family_plot := factor(
  family_label,
  levels = unname(family_labels[family_order])
)]

family_shapes <- c(
  family_publication_process = 21L,
  family_image_integrity = 24L,
  family_plagiarism_authorship = 22L
)
family_fill_display <- stats::setNames(
  unname(family_fills[family_order]),
  unname(family_labels[family_order])
)
family_shape_display <- stats::setNames(
  unname(family_shapes[family_order]),
  unname(family_labels[family_order])
)

spec_plot <- ggplot(
  spec_plot_data,
  aes(
    x = spec_x,
    y = estimate,
    color = family_plot,
    fill = family_plot,
    shape = family_plot
  )
) +
  annotate(
    "rect",
    xmin = 0.5,
    xmax = 1.5,
    ymin = -42,
    ymax = 84,
    fill = palette_d[["missing"]],
    alpha = 0.28,
    color = NA
  ) +
  geom_hline(
    yintercept = 0,
    color = "#4F5A5F",
    linewidth = 0.6
  ) +
  geom_text(
    data = spec_n,
    aes(x = spec_x, y = 76, label = label),
    inherit.aes = FALSE,
    size = 1.95,
    family = "SimHei",
    color = "#6B7377"
  ) +
  geom_errorbar(
    aes(ymin = ci_low, ymax = ci_high),
    width = 0.12,
    linewidth = 0.55,
    position = position_dodge(width = 0.55)
  ) +
  geom_point(
    size = 2.3,
    stroke = 0.4,
    color = ink_color,
    position = position_dodge(width = 0.55)
  ) +
  scale_color_manual(
    values = family_fill_display,
    drop = FALSE,
    guide = "none"
  ) +
  scale_fill_manual(values = family_fill_display, drop = FALSE) +
  scale_shape_manual(values = family_shape_display, drop = FALSE) +
  scale_x_continuous(
    breaks = seq_along(spec_order),
    labels = unname(spec_labels[spec_order]),
    expand = expansion(add = 0.5)
  ) +
  scale_y_continuous(
    limits = c(-42, 84),
    breaks = seq(-40, 80, 20),
    labels = scales::comma,
    expand = expansion(mult = c(0.02, 0.02))
  ) +
  labs(
    title = "出版社内批次对比：稳健性设定",
    subtitle = "八项预设设定；浅灰带为主设定。",
    x = "预设设定顺序",
    y = "风险差（百分点）",
    color = NULL,
    fill = NULL,
    shape = NULL
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    legend.text = element_text(size = 7.2, family = "SimHei"),
    legend.key.width = grid::unit(5, "mm"),
    panel.grid.major.x = element_line(
      color = "#E7E6E0",
      linewidth = 0.25
    ),
    panel.grid.major.y = element_line(
      color = "#E7E6E0",
      linewidth = 0.25
    ),
    axis.title.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.6
    ),
    axis.title.y = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.6
    ),
    axis.text.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.2,
      margin = ggplot2::margin(t = 3)
    )
  ) +
  guides(
    fill = guide_legend(
      nrow = 1,
      override.aes = list(size = 3, stroke = 0.4)
    )
  )

spec_subtitle <- paste(
  "八项预设设定；浅灰带为主设定；点为风险差，线段为按批次聚类 95% CI。"
)
spec_caption <- paste(
  "负值=该结果类别比例更低；出版流程不作好坏判断。",
  "发表年 FE=原论文发表年固定效应；含小规模=三分类模型的大规模项；批次等权以批次为单位。",
  "顶行数字为论文数/批次数；未做多重比较校正；完整数值见附表。",
  sep = "\n"
)
spec_plot <- spec_plot +
  labs(
    subtitle = spec_subtitle,
    caption = spec_caption
  ) +
  theme(
    plot.title = element_text(
      family = "SimHei",
      color = ink_color,
      size = 11,
      face = "bold",
      hjust = 0
    ),
    plot.subtitle = element_text(
      family = "SimHei",
      color = "#59656B",
      size = 8.2,
      hjust = 0,
      margin = ggplot2::margin(b = 6)
    ),
    plot.caption = element_text(
      family = "SimHei",
      color = "#6B7377",
      size = 7.2,
      hjust = 0,
      margin = ggplot2::margin(t = 4)
    )
  )

spec_id <- "03_稳健性设定"
spec_paths <- c(
  svg = file.path(figure_dir, paste0(spec_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(spec_id, ".png"))
)
spec_temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_publisher_spec_",
    sprintf("%02d", abs(sum(utf8ToInt(spec_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(spec_temp_paths) <- names(spec_paths)
on.exit(unlink(spec_temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = spec_temp_paths[["svg"]],
  plot = spec_plot,
  device = grDevices::svg,
  width = 170,
  height = 100,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = spec_temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1150L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(spec_plot)
grDevices::dev.off()

for (name in names(spec_paths)) {
  if (!file.copy(
    spec_temp_paths[[name]],
    spec_paths[[name]],
    overwrite = TRUE
  )) {
    stop("Failed to copy rendered figure: ", spec_paths[[name]])
  }
}

spec_record <- list(
  figure_id = spec_id,
  palette = "D 柔彩（丁香紫/雾蓝/藕粉）",
  question = "三个结果类别的风险差在预设设定之间是否保持方向与量级？",
  denominator = sprintf(
    "主设定 %s 篇论文、%s 个批次；设定样本量见图顶行。",
    scales::comma(pooled_rows$n_papers[[1L]]),
    scales::comma(pooled_rows$n_batches[[1L]])
  ),
  source_tables = c(
    project_relative_path(models_path),
    project_relative_path(batch_model_path)
  ),
  missing_rule = paste(
    "各设定按原模型口径；批次等权以批次为单位；",
    "未纳入 logit（OR 尺度不同）和未冻结的替代批次定义。"
  ),
  script = "R/37_batch_within_publisher_figures.R",
  table_fallback = project_relative_path(spec_data_path),
  data_sha256 = sha256_canonical_file(spec_data_path),
  alt_text = paste(
    "单面板规范轨迹图：横轴八项预设设定，纵轴风险差百分点；",
    "三个结果类别以不同颜色和形状错位绘制，点带按批次聚类的 95% 区间；",
    "主设定浅灰带高亮，顶行为样本量。"
  ),
  outputs = lapply(spec_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

# Figure 04: batch composition and features --------------------------------

batch_level_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_batch_level.csv"
)
if (!file.exists(batch_level_path)) {
  stop("Missing batch-level table: ", batch_level_path)
}
batch_level <- data.table::fread(batch_level_path, encoding = "UTF-8")
batch_level[, batch_group := factor(
  batch_type,
  levels = c("mega", "singleton"),
  labels = c("大规模", "单篇")
)]

batch_colors <- c(
  "大规模" = palette_d[["primary"]],
  "单篇" = palette_d[["secondary"]]
)
batch_shapes <- c("大规模" = 21L, "单篇" = 24L)

reason_data <- batch_level[, .(
  publication = sum(papers * share_publication_process) / sum(papers),
  image = sum(papers * share_image_integrity) / sum(papers),
  plagiarism = sum(papers * share_plagiarism_authorship) / sum(papers),
  papers = sum(papers),
  batches = .N
), by = batch_group]
reason_long <- data.table::melt(
  reason_data,
  id.vars = c("batch_group", "papers", "batches"),
  measure.vars = c("publication", "image", "plagiarism"),
  variable.name = "family_key",
  value.name = "share"
)
reason_long[, share_pct := share * 100]
reason_long[, family := factor(
  unname(c(
    publication = "出版流程",
    image = "图像完整性",
    plagiarism = "剽窃/署名"
  )[as.character(family_key)]),
  levels = c("剽窃/署名", "图像完整性", "出版流程")
)]
reason_long[, label_y := as.numeric(family) + 0.18]

p_batch_reason <- ggplot(
  reason_long,
  aes(x = share_pct, y = family)
) +
  geom_line(
    aes(group = family),
    color = "#C9C3B9",
    linewidth = 0.7
  ) +
  geom_point(
    aes(fill = batch_group, shape = batch_group),
    size = 2.8,
    color = ink_color,
    stroke = 0.45
  ) +
  geom_text(
    aes(y = label_y, label = sprintf("%.1f%%", share_pct)),
    size = 2.2,
    family = "SimHei",
    color = ink_color,
    vjust = 0
  ) +
  scale_fill_manual(values = batch_colors, drop = FALSE) +
  scale_shape_manual(values = batch_shapes, drop = FALSE) +
  scale_x_continuous(
    limits = c(0, 100),
    breaks = seq(0, 100, 25),
    labels = scales::comma,
    expand = expansion(mult = c(0.01, 0.02))
  ) +
  scale_y_discrete(drop = FALSE) +
  labs(
    title = "A 原因族占比",
    subtitle = "论文加权；多标签",
    x = "论文占比（%）",
    y = NULL,
    fill = NULL,
    shape = NULL
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    panel.grid.major.x = element_line(
      color = "#E7E6E0",
      linewidth = 0.25
    ),
    axis.title.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.4
    ),
    plot.title = element_text(
      family = "SimHei",
      color = ink_color,
      size = 9.2,
      face = "bold",
      hjust = 0
    ),
    plot.subtitle = element_text(
      family = "SimHei",
      color = "#59656B",
      size = 7.0,
      hjust = 0,
      margin = ggplot2::margin(b = 3)
    )
  )

raincloud_polygon <- function(values, group_y, group_id) {
  z <- log1p(values)
  density_object <- stats::density(z, adjust = 1.2, n = 256)
  keep <- density_object$x >= 0
  density_x <- density_object$x[keep]
  density_y <- density_object$y[keep]
  height <- 0.42
  scaled <- density_y / max(density_y) * height
  data.table::data.table(
    group = group_id,
    x = c(expm1(density_x), rev(expm1(density_x))),
    y = c(group_y + scaled, rep(group_y, length(density_x)))
  )
}

make_rain_polygons <- function(dt) {
  data.table::rbindlist(lapply(
    levels(dt$batch_group),
    function(group_name) {
      group_y <- data.table::fifelse(
        group_name == "大规模", 2, 1
      )
      raincloud_polygon(
        dt[batch_group == group_name, value],
        group_y,
        group_name
      )
    }
  ), use.names = TRUE)
}

make_box_stats <- function(dt) {
  data.table::rbindlist(lapply(
    levels(dt$batch_group),
    function(group_name) {
      values <- dt[batch_group == group_name, value]
      quartiles <- stats::quantile(
        values,
        c(0.25, 0.5, 0.75),
        na.rm = TRUE
      )
      iqr <- quartiles[[3L]] - quartiles[[1L]]
      lo <- min(values[values >= quartiles[[1L]] - 1.5 * iqr])
      hi <- max(values[values <= quartiles[[3L]] + 1.5 * iqr])
      data.table::data.table(
        group = group_name,
        y = data.table::fifelse(group_name == "大规模", 2, 1),
        q1 = quartiles[[1L]],
        med = quartiles[[2L]],
        q3 = quartiles[[3L]],
        lo = lo,
        hi = hi
      )
    }
  ), use.names = TRUE)
}

make_rain_panel <- function(
    dt,
    title,
    subtitle,
    x_title,
    x_breaks,
    show_y = FALSE) {
  polygons <- make_rain_polygons(dt)
  polygons[, group := factor(group, levels = names(batch_colors))]
  boxes <- make_box_stats(dt)
  boxes[, group := factor(group, levels = names(batch_colors))]
  points <- data.table::copy(dt)
  points[, y := data.table::fifelse(
    batch_group == "大规模", 2, 1
  ) - 0.18]
  # Fixed seed keeps jitter positions stable across reruns.
  set.seed(20261206)
  ggplot() +
    geom_polygon(
      data = polygons,
      aes(x = x, y = y, group = group, fill = group),
      alpha = 0.55,
      color = NA
    ) +
    geom_segment(
      data = boxes,
      aes(x = lo, xend = hi, y = y, yend = y),
      color = "#6B6F6A",
      linewidth = 0.35
    ) +
    geom_segment(
      data = boxes,
      aes(x = q1, xend = q3, y = y, yend = y),
      color = "#B9B3A9",
      linewidth = 2.6
    ) +
    geom_segment(
      data = boxes,
      aes(x = med, xend = med, y = y - 0.08, yend = y + 0.08),
      color = ink_color,
      linewidth = 0.55
    ) +
    geom_jitter(
      data = points,
      aes(x = value, y = y, color = batch_group),
      height = 0.07,
      width = 0,
      size = 0.55,
      alpha = 0.28,
      show.legend = FALSE
    ) +
    scale_fill_manual(values = batch_colors, drop = FALSE, guide = "none") +
    scale_color_manual(values = batch_colors, drop = FALSE, guide = "none") +
    scale_x_continuous(
      trans = scales::log1p_trans(),
      breaks = x_breaks,
      labels = scales::comma,
      expand = expansion(mult = c(0.02, 0.08))
    ) +
    scale_y_continuous(
      limits = c(0.45, 2.65),
      breaks = c(1, 2),
      labels = c("单篇", "大规模"),
      expand = c(0, 0)
    ) +
    labs(
      title = title,
      subtitle = subtitle,
      x = x_title,
      y = NULL
    ) +
    batch_theme() +
    theme(
      legend.position = "none",
      panel.grid.major.y = element_blank(),
      panel.grid.major.x = element_line(
        color = "#E7E6E0",
        linewidth = 0.25
      ),
      axis.ticks.y = element_blank(),
      axis.text.y = if (show_y) {
        element_text(
          family = "SimHei",
          color = ink_color,
          size = 7.4,
          margin = ggplot2::margin(r = 3)
        )
      } else {
        element_blank()
      },
      axis.title.x = element_text(
        family = "SimHei",
        color = ink_color,
        size = 7.4
      ),
      plot.title = element_text(
        family = "SimHei",
        color = ink_color,
        size = 9.2,
        face = "bold",
        hjust = 0
      ),
      plot.subtitle = element_text(
        family = "SimHei",
        color = "#59656B",
        size = 7.0,
        hjust = 0,
        margin = ggplot2::margin(b = 3)
      )
    )
}

team_data <- batch_level[, .(
  batch_group,
  value = median_team_size
)]
lag_data <- batch_level[, .(
  batch_group,
  value = median_lag_days
)]
team_medians <- batch_level[, .(
  med = stats::median(median_team_size, na.rm = TRUE)
), by = batch_group]
lag_medians <- batch_level[, .(
  med = stats::median(median_lag_days, na.rm = TRUE)
), by = batch_group]
team_mega <- team_medians[batch_group == "大规模", med]
team_single <- team_medians[batch_group == "单篇", med]
lag_mega <- lag_medians[batch_group == "大规模", med]
lag_single <- lag_medians[batch_group == "单篇", med]

p_batch_team <- make_rain_panel(
  team_data,
  title = "B 团队规模",
  subtitle = sprintf(
    "中位数 %.0f vs %.0f 人",
    team_mega,
    team_single
  ),
  x_title = "团队规模（人）",
  x_breaks = c(1, 10, 50),
  show_y = TRUE
)
p_batch_lag <- make_rain_panel(
  lag_data,
  title = "C 撤稿时滞",
  subtitle = sprintf(
    "中位数 %.0f vs %.0f 天",
    lag_mega,
    lag_single
  ),
  x_title = "撤稿时滞（天）",
  x_breaks = c(0, 100, 1000)
)

batch_counts <- batch_level[, .(
  batches = .N,
  papers = sum(papers)
), by = batch_group]
mega_counts <- batch_counts[batch_group == "大规模"]
single_counts <- batch_counts[batch_group == "单篇"]
batch_subtitle <- sprintf(
  "大规模 %s 批 / %s 篇；单篇 %s 批 / %s 篇。",
  scales::comma(mega_counts$batches),
  scales::comma(mega_counts$papers),
  scales::comma(single_counts$batches),
  scales::comma(single_counts$papers)
)
batch_caption <- paste(
  "原因族为多标签，占比分母为各类型论文数，合计不等于 100%。",
  "团队规模与时滞为逐批中位数；点为批次，密度为核密度，横轴为 log10(x+1)。",
  "描述性结果，不作因果解释。",
  sep = "\n"
)
batch_plot <- patchwork::wrap_plots(
  p_batch_reason,
  p_batch_team,
  p_batch_lag,
  nrow = 1,
  widths = c(1.1, 1, 1)
) +
  patchwork::plot_layout(guides = "collect") &
  ggplot2::theme(
    legend.position = "top",
    legend.justification = "left",
    legend.text = element_text(size = 7.2, family = "SimHei")
  )
batch_plot <- batch_plot +
  patchwork::plot_annotation(
    title = "出版社内批次对比：批次构成与特征",
    subtitle = batch_subtitle,
    caption = batch_caption,
    theme = ggplot2::theme(
      text = ggplot2::element_text(family = "SimHei", color = ink_color),
      plot.background = ggplot2::element_rect(fill = paper_color, color = NA),
      legend.position = "top",
      legend.justification = "left",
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
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
  )

batch_fallback <- data.table::rbindlist(list(
  reason_long[, .(
    panel = "reason",
    group = as.character(batch_group),
    family = as.character(family),
    value = share_pct,
    n_papers = papers,
    n_batches = batches
  )],
  batch_level[, .(
    panel = "team",
    group = as.character(batch_group),
    family = NA_character_,
    value = median_team_size,
    n_papers = papers,
    n_batches = 1L
  )],
  batch_level[, .(
    panel = "lag",
    group = as.character(batch_group),
    family = NA_character_,
    value = median_lag_days,
    n_papers = papers,
    n_batches = 1L
  )]
), use.names = TRUE)
batch_data_path <- file.path(
  audit_table_dir,
  "批次内出版社对比批次构成_data.csv"
)
write_csv_utf8(as.data.frame(batch_fallback), batch_data_path)

batch_id <- "04_批次构成"
batch_paths <- c(
  svg = file.path(figure_dir, paste0(batch_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(batch_id, ".png"))
)
batch_temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_publisher_composition_",
    sprintf("%02d", abs(sum(utf8ToInt(batch_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(batch_temp_paths) <- names(batch_paths)
on.exit(unlink(batch_temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = batch_temp_paths[["svg"]],
  plot = batch_plot,
  device = grDevices::svg,
  width = 170,
  height = 105,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = batch_temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1200L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(batch_plot)
grDevices::dev.off()

for (name in names(batch_paths)) {
  if (!file.copy(
    batch_temp_paths[[name]],
    batch_paths[[name]],
    overwrite = TRUE
  )) {
    stop("Failed to copy rendered figure: ", batch_paths[[name]])
  }
}

batch_record <- list(
  figure_id = batch_id,
  palette = "D 柔彩（丁香紫/青瓷）",
  question = paste(
    "大规模批次与单篇通知在原因族构成、团队规模和",
    "撤稿时滞上有何描述性差异？"
  ),
  denominator = batch_subtitle,
  source_tables = project_relative_path(batch_level_path),
  missing_rule = paste(
    "仅主支持样本；原因族为多标签，占比分母为各类型论文数；",
    "团队规模和时滞为逐批中位数。"
  ),
  script = "R/37_batch_within_publisher_figures.R",
  table_fallback = project_relative_path(batch_data_path),
  data_sha256 = sha256_canonical_file(batch_data_path),
  alt_text = paste(
    "三分面批次画像：左侧哑铃图展示大规模与单篇的原因族论文占比；",
    "中面板和右面板用云雨图展示团队规模与撤稿时滞的批次分布，",
    "横向为 log1p 刻度，箱线和点分别标出分位数与批次值。"
  ),
  outputs = lapply(batch_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

figure_records <- c(
  figure_records,
  list(forest_record, spec_record, batch_record)
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "batch_within_publisher_figures_metadata.json")
)
write_audit_manifest()
message("Within-publisher batch figures completed.")
