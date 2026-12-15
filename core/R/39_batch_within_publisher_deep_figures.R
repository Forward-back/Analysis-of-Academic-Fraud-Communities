#!/usr/bin/env Rscript

# Deep robustness figures for the within-publisher/year batch contrast.
# Figure 05: faceted specification grid for batch definitions and
# publisher leave-one-out.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

if (!requireNamespace("ragg", quietly = TRUE)) {
  stop("Package 'ragg' is required for PNG previews.")
}

palette_d <- audit_palettes$D
ink_color <- palette_d[["ink"]]
paper_color <- palette_d[["paper"]]
neutral_color <- palette_d[["neutral"]]

definitions_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_batch_definitions.csv"
)
loo_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_leave_one_publisher_out.csv"
)
for (path in c(definitions_path, loo_path)) {
  if (!file.exists(path)) {
    stop("Missing robustness table: ", path)
  }
}

definitions <- data.table::fread(
  definitions_path,
  encoding = "UTF-8"
)
loo <- data.table::fread(loo_path, encoding = "UTF-8")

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
  "出版流程" = palette_d[["primary"]],
  "图像完整性" = palette_d[["blue"]],
  "剽窃/署名" = palette_d[["uncertain"]]
)
family_shapes <- c(
  "出版流程" = 21L,
  "图像完整性" = 24L,
  "剽窃/署名" = 22L
)

definition_short <- c(
  same_day_t10 = "同日 10（主）",
  same_day_t5 = "同日 5",
  same_day_t20 = "同日 20",
  window3_t10 = "3 日窗口 10"
)
definition_order <- c(
  "same_day_t10",
  "same_day_t5",
  "same_day_t20",
  "window3_t10"
)
definition_rows <- unique(definitions[, .(
  definition,
  family,
  n_papers,
  n_batches,
  n_strata,
  estimate_pp,
  ci_low_pp,
  ci_high_pp
)])
if (nrow(definition_rows) != 12L) {
  stop("Expected 12 definition-by-family rows.")
}
definition_rows[, `:=`(
  panel = "批次定义",
  family_label = unname(family_labels[family]),
  row_base = unname(definition_short[definition]),
  is_reference = definition == "same_day_t10",
  low_support = n_strata < 5L
)]
definition_rows[, row_label := sprintf(
  "%s\n%s/%s/%d 层%s",
  row_base,
  scales::comma(n_papers),
  scales::comma(n_batches),
  n_strata,
  data.table::fifelse(low_support, "（低支持）", "")
)]
definition_levels <- vapply(
  definition_order,
  function(definition_id) {
    definition_rows[
      definition == definition_id,
      row_label[[1L]]
    ]
  },
  character(1)
)

publisher_display <- c(
  "全样本" = "全样本",
  "Elsevier" = "Elsevier",
  "Elsevier - Cell Press" = "Cell Press",
  "PLoS" = "PLoS",
  "Springer" = "Springer",
  "Springer - Nature Publishing Group" = "Nature 集团",
  "Wiley" = "Wiley"
)
loo_order <- c(
  "全样本",
  "Elsevier",
  "Elsevier - Cell Press",
  "PLoS",
  "Springer",
  "Springer - Nature Publishing Group",
  "Wiley"
)
loo_rows <- unique(loo[, .(
  publisher_excluded,
  family,
  n_papers,
  n_batches,
  estimate_pp,
  ci_low_pp,
  ci_high_pp
)])
if (nrow(loo_rows) != 21L) {
  stop("Expected 21 leave-one-publisher rows.")
}
loo_rows[, `:=`(
  panel = "出版社留一法",
  family_label = unname(family_labels[family]),
  row_base = data.table::fifelse(
    publisher_excluded == "全样本",
    "全样本",
    paste0("剔除 ", unname(publisher_display[publisher_excluded]))
  ),
  is_reference = publisher_excluded == "全样本",
  low_support = FALSE
)]
loo_rows[, row_label := sprintf(
  "%s\n%s/%s",
  row_base,
  scales::comma(n_papers),
  scales::comma(n_batches)
)]
loo_levels <- vapply(
  loo_order,
  function(publisher_id) {
    loo_rows[
      publisher_excluded == publisher_id,
      row_label[[1L]]
    ]
  },
  character(1)
)

plot_data <- data.table::rbindlist(
  list(
    definition_rows[, .(
      panel,
      family_label,
      row_label,
      estimate_pp,
      ci_low_pp,
      ci_high_pp,
      is_reference,
      low_support
    )],
    loo_rows[, .(
      panel,
      family_label,
      row_label,
      estimate_pp,
      ci_low_pp,
      ci_high_pp,
      is_reference,
      low_support
    )]
  ),
  use.names = TRUE
)
plot_data[, `:=`(
  panel = factor(panel, levels = c("批次定义", "出版社留一法")),
  family_label = factor(
    family_label,
    levels = unname(family_labels[family_order])
  ),
  row_label = factor(
    row_label,
    levels = c(rev(definition_levels), rev(loo_levels))
  )
)]

reference_rows <- unique(plot_data[
  is_reference == TRUE,
  .(panel, family_label, row_label)
])

batch_theme <- function(base_size = 8.5) {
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
      strip.background = ggplot2::element_rect(
        fill = "#F0EDE7",
        color = NA
      ),
      strip.text = ggplot2::element_text(
        color = ink_color,
        size = 7.8,
        face = "bold",
        family = "SimHei"
      ),
      legend.position = "none",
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
      panel.spacing = grid::unit(4, "mm"),
      plot.margin = ggplot2::margin(8, 10, 8, 8)
    )
}

robustness_plot <- ggplot(
  plot_data,
  aes(
    x = estimate_pp,
    y = row_label,
    fill = family_label,
    shape = family_label
  )
) +
  geom_vline(
    xintercept = 0,
    color = "#4F5A5F",
    linewidth = 0.65
  ) +
  geom_errorbar(
    aes(xmin = ci_low_pp, xmax = ci_high_pp),
    orientation = "y",
    width = 0.14,
    linewidth = 0.55,
    color = "#7F7A73"
  ) +
  geom_point(
    aes(size = is_reference),
    color = ink_color,
    stroke = 0.45
  ) +
  scale_fill_manual(values = family_fills, drop = FALSE, guide = "none") +
  scale_shape_manual(
    values = family_shapes,
    drop = FALSE,
    guide = "none"
  ) +
  scale_size_manual(
    values = c(`TRUE` = 3.1, `FALSE` = 2.0),
    guide = "none"
  ) +
  scale_x_continuous(
    limits = c(-50, 90),
    breaks = seq(-40, 80, 20),
    labels = scales::comma,
    expand = expansion(mult = c(0.01, 0.01))
  ) +
  scale_y_discrete(drop = TRUE) +
  facet_grid(
    panel ~ family_label,
    scales = "free_y",
    space = "free_y",
    drop = TRUE
  ) +
  labs(
    title = "出版社内批次对比：定义与出版社稳健性",
    subtitle = "分面点区间图；横轴为风险差（百分点）。",
    x = "风险差（百分点）",
    y = NULL,
    caption = paste(
      "上：批次定义；下：逐家剔除出版社。",
      "行标签后为论文数/批次；定义行另标支持层数；低支持=支持层少于 5。",
      "点为风险差，线段为按批次聚类 95% CI；零线为无差异；",
      "负值=该结果类别比例更低，出版流程不作好坏判断。",
      sep = "\n"
    )
  ) +
  batch_theme() +
  theme(
    axis.text.y = element_text(
      family = "SimHei",
      color = ink_color,
      size = 6.9,
      lineheight = 0.92,
      margin = ggplot2::margin(r = 3)
    ),
    plot.caption = element_text(
      family = "SimHei",
      color = "#6B7377",
      size = 7.2,
      hjust = 0,
      margin = ggplot2::margin(t = 4)
    )
  )

figure_id <- "05_定义与留一法"
figure_dir <- file.path(audit_figure_dir, "批次出版社内对比")
ensure_dir(figure_dir)
final_paths <- c(
  svg = file.path(figure_dir, paste0(figure_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(figure_id, ".png"))
)
temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_deep_robustness_",
    sprintf("%02d", abs(sum(utf8ToInt(figure_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(temp_paths) <- names(final_paths)
on.exit(unlink(temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = temp_paths[["svg"]],
  plot = robustness_plot,
  device = grDevices::svg,
  width = 170,
  height = 128,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1470L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(robustness_plot)
grDevices::dev.off()

for (name in names(final_paths)) {
  if (!file.copy(temp_paths[[name]], final_paths[[name]], overwrite = TRUE)) {
    stop("Failed to copy rendered figure: ", final_paths[[name]])
  }
}

fallback <- plot_data[, .(
  panel,
  family = family_label,
  row_label,
  estimate = estimate_pp,
  ci_low = ci_low_pp,
  ci_high = ci_high_pp,
  is_reference,
  low_support
)]
fallback_path <- file.path(
  audit_table_dir,
  "批次内出版社对比定义留一法_data.csv"
)
write_csv_utf8(as.data.frame(fallback), fallback_path)

figure_record <- list(
  figure_id = figure_id,
  palette = "D 柔彩（丁香紫/雾蓝/藕粉）",
  question = paste(
    "批次类型与风险差的关联在替代批次定义和逐家剔除出版社后",
    "是否保持方向？"
  ),
  denominator = paste(
    "主设定 2,280 篇 / 611 批 / 10 层；替代定义与留一法样本见行标签。"
  ),
  source_tables = c(
    project_relative_path(definitions_path),
    project_relative_path(loo_path)
  ),
  missing_rule = paste(
    "定义敏感性使用同一支持规则重算；阈值 20 与 3 日窗口支持层少，",
    "图中标为低支持。"
  ),
  script = "R/39_batch_within_publisher_deep_figures.R",
  table_fallback = project_relative_path(fallback_path),
  data_sha256 = sha256_canonical_file(fallback_path),
  alt_text = paste(
    "分面点区间图：上块为四种批次定义，下块为全样本及六种出版社留一法；",
    "三列为出版流程、图像完整性和剽窃/署名；行标签含论文数、批次数和支持层数；",
    "点为风险差，线段为按批次聚类 95% 区间。"
  ),
  outputs = lapply(final_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

# Figure 06: batch-size dose-response --------------------------------------

dose_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_dose_response.csv"
)
labels_path <- file.path(
  audit_table_dir,
  "batch_typology_paper_labels.csv"
)
support_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_year_support.csv"
)
for (path in c(dose_path, labels_path, support_path)) {
  if (!file.exists(path)) {
    stop("Missing dose-response input: ", path)
  }
}
dose <- data.table::fread(dose_path, encoding = "UTF-8")
labels <- data.table::fread(labels_path, encoding = "UTF-8")
support <- data.table::fread(support_path, encoding = "UTF-8")

dose_counts_data <- merge(
  labels[, .(
    paper_key,
    publisher,
    retraction_year,
    batch_papers
  )],
  support[, .(
    publisher,
    retraction_year,
    eligible_primary
  )],
  by = c("publisher", "retraction_year"),
  all.x = TRUE,
  sort = FALSE
)
dose_counts_data <- dose_counts_data[eligible_primary %in% TRUE]
dose_counts_data[, size_cat := data.table::fcase(
  batch_papers == 1L, "1",
  batch_papers <= 4L, "2-4",
  batch_papers <= 9L, "5-9",
  batch_papers <= 19L, "10-19",
  default = "20+"
)]
dose_counts <- dose_counts_data[, .N, by = size_cat]
size_levels <- c("1", "2-4", "5-9", "10-19", "20+")
size_labels <- c(
  "1" = "单篇",
  "2-4" = "2-4",
  "5-9" = "5-9",
  "10-19" = "10-19",
  "20+" = "20+"
)
dose_counts <- dose_counts[match(size_levels, size_cat)]
if (anyNA(dose_counts$N) || sum(dose_counts$N) != 3539L) {
  stop("Dose-response category counts do not match the frozen sample.")
}
x_labels <- sprintf(
  "%s\n%s",
  unname(size_labels[size_levels]),
  scales::comma(dose_counts$N)
)

dose_category <- dose[scenario == "dose_category"]
if (nrow(dose_category) != 12L) {
  stop("Expected 12 dose-category rows.")
}
dose_category[, `:=`(
  family_label = factor(
    unname(family_labels[family]),
    levels = unname(family_labels[family_order])
  ),
  size_cat = factor(size_category, levels = size_levels)
)]
dose_category[, size_x := as.integer(size_cat)]
trend_rows <- dose[scenario == "dose_trend"]
trend_value <- function(family_id, column) {
  trend_rows[family == family_id, get(column)][[1L]]
}
trend_publication <- trend_value("family_publication_process", "estimate_pp")
trend_image <- trend_value("family_image_integrity", "estimate_pp")
trend_plagiarism <- trend_value(
  "family_plagiarism_authorship",
  "estimate_pp"
)
trend_publication_low <- trend_value(
  "family_publication_process",
  "ci_low_pp"
)
trend_publication_high <- trend_value(
  "family_publication_process",
  "ci_high_pp"
)
trend_image_low <- trend_value("family_image_integrity", "ci_low_pp")
trend_image_high <- trend_value("family_image_integrity", "ci_high_pp")
trend_plagiarism_low <- trend_value(
  "family_plagiarism_authorship",
  "ci_low_pp"
)
trend_plagiarism_high <- trend_value(
  "family_plagiarism_authorship",
  "ci_high_pp"
)

dose_caption <- paste(
  "单篇为参照；横轴为批次论文数分组，第二行为论文数。",
  sprintf(
    paste0(
      "每翻倍：出版 %+.1f（%.1f 至 %.1f）；",
      "图像 %+.1f（%.1f 至 %.1f）。"
    ),
    trend_publication,
    trend_publication_low,
    trend_publication_high,
    trend_image,
    trend_image_low,
    trend_image_high
  ),
  sprintf(
    paste0(
      "剽窃/署名 %+.1f（%.1f 至 %.1f），最高档回落；",
      "负值=该结果类别比例更低，不作因果解释。"
    ),
    trend_plagiarism,
    trend_plagiarism_low,
    trend_plagiarism_high
  ),
  sep = "\n"
)

dose_plot <- ggplot(
  dose_category,
  aes(
    x = size_x,
    y = estimate_pp,
    color = family_label,
    fill = family_label,
    shape = family_label
  )
) +
  annotate(
    "rect",
    xmin = 3.5,
    xmax = 5.45,
    ymin = -38,
    ymax = 78,
    fill = palette_d[["tertiary"]],
    alpha = 0.18,
    color = NA
  ) +
  geom_hline(
    yintercept = 0,
    color = "#4F5A5F",
    linewidth = 0.6
  ) +
  geom_vline(
    xintercept = 3.5,
    linetype = "dashed",
    color = "#B9B3A9",
    linewidth = 0.35
  ) +
  annotate(
    "text",
    x = 3.58,
    y = 74,
    label = "≥10 篇",
    hjust = 0,
    size = 2.2,
    family = "SimHei",
    color = "#6B7377"
  ) +
  geom_line(
    position = position_dodge(width = 0.6),
    linewidth = 0.75,
    show.legend = FALSE
  ) +
  geom_errorbar(
    aes(ymin = ci_low_pp, ymax = ci_high_pp),
    width = 0.12,
    linewidth = 0.45,
    position = position_dodge(width = 0.6),
    show.legend = FALSE
  ) +
  geom_point(
    size = 2.2,
    stroke = 0.4,
    color = ink_color,
    position = position_dodge(width = 0.6)
  ) +
  annotate(
    "point",
    x = 1,
    y = 0,
    shape = 23,
    size = 2.4,
    fill = paper_color,
    color = ink_color,
    stroke = 0.5
  ) +
  annotate(
    "text",
    x = 1,
    y = 3,
    label = "参照",
    size = 2.1,
    family = "SimHei",
    color = "#6B7377"
  ) +
  scale_color_manual(
    values = family_fills,
    drop = FALSE,
    guide = "none"
  ) +
  scale_fill_manual(values = family_fills, drop = FALSE) +
  scale_shape_manual(values = family_shapes, drop = FALSE) +
  scale_x_continuous(
    breaks = seq_along(size_levels),
    labels = x_labels,
    limits = c(0.55, 5.65),
    expand = expansion(mult = c(0.01, 0.01))
  ) +
  scale_y_continuous(
    limits = c(-38, 78),
    breaks = seq(-20, 60, 20),
    labels = scales::comma,
    expand = c(0, 0)
  ) +
  labs(
    title = "出版社内批次对比：批次规模剂量反应",
    subtitle = paste(
      "出版社×通知年固定效应；按批次聚类 95% CI；",
      "3,539 篇 / 957 批 / 10 层；单篇为参照。"
    ),
    x = "批次规模（篇）",
    y = "风险差（百分点）",
    color = NULL,
    fill = NULL,
    shape = NULL,
    caption = dose_caption
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    legend.text = element_text(size = 7.2, family = "SimHei"),
    panel.grid.major.x = element_line(
      color = "#E7E6E0",
      linewidth = 0.25
    ),
    panel.grid.major.y = element_line(
      color = "#E7E6E0",
      linewidth = 0.25
    ),
    axis.text.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.2,
      lineheight = 0.95,
      margin = ggplot2::margin(t = 3)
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
  ) +
  guides(
    fill = guide_legend(
      nrow = 1,
      override.aes = list(size = 3, stroke = 0.4)
    )
  )

dose_id <- "06_剂量反应"
dose_paths <- c(
  svg = file.path(figure_dir, paste0(dose_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(dose_id, ".png"))
)
dose_temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_deep_dose_",
    sprintf("%02d", abs(sum(utf8ToInt(dose_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(dose_temp_paths) <- names(dose_paths)
on.exit(unlink(dose_temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = dose_temp_paths[["svg"]],
  plot = dose_plot,
  device = grDevices::svg,
  width = 170,
  height = 100,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = dose_temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1150L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(dose_plot)
grDevices::dev.off()

for (name in names(dose_paths)) {
  if (!file.copy(
    dose_temp_paths[[name]],
    dose_paths[[name]],
    overwrite = TRUE
  )) {
    stop("Failed to copy rendered figure: ", dose_paths[[name]])
  }
}

dose_fallback <- data.table::copy(dose_category)
dose_fallback[, size_n := dose_counts$N[match(
  as.character(size_cat),
  size_levels
)]]
dose_fallback_path <- file.path(
  audit_table_dir,
  "批次内出版社对比剂量反应_data.csv"
)
write_csv_utf8(
  as.data.frame(dose_fallback[, .(
    size_category = as.character(size_cat),
    size_label = unname(size_labels[as.character(size_cat)]),
    size_n,
    family = family_label,
    estimate = estimate_pp,
    ci_low = ci_low_pp,
    ci_high = ci_high_pp
  )]),
  dose_fallback_path
)

dose_record <- list(
  figure_id = dose_id,
  palette = "D 柔彩（丁香紫/雾蓝/藕粉）",
  question = paste(
    "原因族风险差是否随批次论文数单调变化，",
    "高规模档是否回落？"
  ),
  denominator = paste(
    "主支持样本 3,539 篇、957 批、10 个出版社×通知年层；",
    "各组论文数见图轴。"
  ),
  source_tables = c(
    project_relative_path(dose_path),
    project_relative_path(labels_path),
    project_relative_path(support_path)
  ),
  missing_rule = paste(
    "单篇为参照；批次规模分组基于同社同日主口径；",
    "团队、期刊和原发表年未调整。"
  ),
  script = "R/39_batch_within_publisher_deep_figures.R",
  table_fallback = project_relative_path(dose_fallback_path),
  data_sha256 = sha256_canonical_file(dose_fallback_path),
  alt_text = paste(
    "单面板剂量反应折线图：横轴为单篇、2-4、5-9、10-19、20+ 五组，",
    "纵轴为相对单篇的风险差；三族点线带按批次聚类 95% 区间；",
    "10 篇以上区域浅色底纹，20+ 端点标数值。"
  ),
  outputs = lapply(dose_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

# Figure 07: journal composition decomposition -----------------------------

journal_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_journal_decomposition.csv"
)
if (!file.exists(journal_path)) {
  stop("Missing journal decomposition table: ", journal_path)
}
journal <- data.table::fread(journal_path, encoding = "UTF-8")

journal_stage <- data.table::dcast(
  journal,
  family ~ scenario,
  value.var = c("estimate_pp", "ci_low_pp", "ci_high_pp")
)
journal_stage[, `:=`(
  family_label = factor(
    unname(family_labels[family]),
    levels = rev(unname(family_labels[family_order]))
  ),
  sample_drop = abs(estimate_pp_full_primary) -
    abs(estimate_pp_journal_overlap_subset),
  journal_drop = abs(estimate_pp_journal_overlap_subset) -
    abs(estimate_pp_journal_overlap_fe),
  total_drop = abs(estimate_pp_full_primary) -
    abs(estimate_pp_journal_overlap_fe),
  retention = abs(estimate_pp_journal_overlap_fe) /
    abs(estimate_pp_full_primary) * 100
)]
if (nrow(journal_stage) != 3L) {
  stop("Expected three journal decomposition families.")
}

stack_data <- data.table::rbindlist(list(
  journal_stage[, .(
    family_label,
    component = factor(
      "样本限制",
      levels = c("样本限制", "期刊调整")
    ),
    value = sample_drop
  )],
  journal_stage[, .(
    family_label,
    component = factor(
      "期刊调整",
      levels = c("样本限制", "期刊调整")
    ),
    value = journal_drop
  )]
), use.names = TRUE)

segment_labels <- data.table::rbindlist(list(
  journal_stage[, .(
    family_label,
    x = sample_drop / 2,
    label = sprintf("%.1f", sample_drop)
  )],
  journal_stage[, .(
    family_label,
    x = sample_drop + journal_drop / 2,
    label = sprintf("%.1f", journal_drop)
  )]
), use.names = TRUE)

total_labels <- journal_stage[, .(
  family_label,
  x = total_drop + 0.6,
  label = sprintf(
    "%.1f · 剩 %.0f%%",
    total_drop,
    retention
  )
)]

decomposition_plot <- ggplot(
  stack_data,
  aes(
    x = value,
    y = family_label,
    fill = component
  )
) +
  geom_col(
    position = position_stack(reverse = TRUE),
    width = 0.55,
    color = ink_color,
    linewidth = 0.3
  ) +
  geom_text(
    data = segment_labels,
    aes(x = x, y = family_label, label = label),
    inherit.aes = FALSE,
    size = 2.1,
    family = "SimHei",
    color = ink_color
  ) +
  geom_text(
    data = total_labels,
    aes(x = x, y = family_label, label = label),
    inherit.aes = FALSE,
    size = 2.2,
    family = "SimHei",
    color = ink_color,
    hjust = 0
  ) +
  scale_fill_manual(
    values = c(
      "样本限制" = palette_d[["blue"]],
      "期刊调整" = palette_d[["primary"]]
    ),
    drop = FALSE
  ) +
  scale_x_continuous(
    limits = c(0, 55),
    breaks = seq(0, 40, 10),
    labels = scales::comma,
    expand = c(0, 0)
  ) +
  scale_y_discrete(drop = FALSE) +
  labs(
    title = "出版社内批次对比：期刊构成分解",
    subtitle = paste(
      "主样本 2,280 篇 / 611 批 / 282 期刊 →",
      "期刊重叠子集 1,858 篇 / 298 批 / 47 期刊。"
    ),
    x = "向零收缩的幅度（百分点）",
    y = NULL,
    fill = NULL,
    caption = paste(
      "横轴为向零收缩幅度；样本限制=全样本→期刊重叠子集；",
      "期刊调整=期刊重叠子集→期刊 FE。",
      "出版 56.3→16.4（7.4 至 25.4）；图像 -22.0→-7.5（-13.0 至 -2.0）；",
      "剽窃/署名 -20.6→-13.2（-19.1 至 -7.3）；剩=最终/主设定；不作因果解释。",
      sep = "\n"
    )
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    legend.text = element_text(size = 7.2, family = "SimHei"),
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(
      color = "#E7E6E0",
      linewidth = 0.25
    ),
    axis.text.y = element_text(
      family = "SimHei",
      color = ink_color,
      size = 8.2
    ),
    axis.title.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.6
    ),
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
  ) +
  guides(
    fill = guide_legend(
      nrow = 1,
      override.aes = list(alpha = 1)
    )
  )

journal_id <- "07_期刊构成分解"
journal_paths <- c(
  svg = file.path(figure_dir, paste0(journal_id, ".svg")),
  desktop_png = file.path(figure_dir, paste0(journal_id, ".png"))
)
journal_temp_paths <- file.path(
  tempdir(),
  paste0(
    "batch_deep_journal_",
    sprintf("%02d", abs(sum(utf8ToInt(journal_id)) %% 97L)),
    c(".svg", ".png")
  )
)
names(journal_temp_paths) <- names(journal_paths)
on.exit(unlink(journal_temp_paths), add = TRUE)

ggplot2::ggsave(
  filename = journal_temp_paths[["svg"]],
  plot = decomposition_plot,
  device = grDevices::svg,
  width = 170,
  height = 90,
  units = "mm",
  bg = paper_color
)
ragg::agg_png(
  filename = journal_temp_paths[["desktop_png"]],
  width = 1950L,
  height = 1030L,
  units = "px",
  res = 160,
  background = paper_color,
  scaling = 1
)
print(decomposition_plot)
grDevices::dev.off()

for (name in names(journal_paths)) {
  if (!file.copy(
    journal_temp_paths[[name]],
    journal_paths[[name]],
    overwrite = TRUE
  )) {
    stop("Failed to copy rendered figure: ", journal_paths[[name]])
  }
}

journal_fallback <- journal_stage[, .(
  family = family_label,
  estimate_full = estimate_pp_full_primary,
  estimate_subset = estimate_pp_journal_overlap_subset,
  estimate_journal_fe = estimate_pp_journal_overlap_fe,
  sample_drop,
  journal_drop,
  total_drop,
  retention
)]
journal_fallback_path <- file.path(
  audit_table_dir,
  "批次内出版社对比期刊分解_data.csv"
)
write_csv_utf8(
  as.data.frame(journal_fallback),
  journal_fallback_path
)

journal_record <- list(
  figure_id = journal_id,
  palette = "D 柔彩（雾蓝/丁香紫）",
  question = paste(
    "主设定的风险差有多少来自样本限制、",
    "多少来自期刊构成调整？"
  ),
  denominator = paste(
    "全样本 2,280 篇 / 611 批 / 282 期刊；",
    "重叠子集 1,858 篇 / 298 批 / 47 期刊。"
  ),
  source_tables = project_relative_path(journal_path),
  missing_rule = paste(
    "期刊重叠子集只保留同时含大规模与单篇论文的期刊；",
    "衰减分解为估计量之差，不提供差值的独立区间。"
  ),
  script = "R/39_batch_within_publisher_deep_figures.R",
  table_fallback = project_relative_path(journal_fallback_path),
  data_sha256 = sha256_canonical_file(journal_fallback_path),
  alt_text = paste(
    "水平堆叠条：三行结果类别，横轴为向零收缩幅度；",
    "两段分别为样本限制和期刊调整；行末标总收缩量与保留比例；",
    "脚注给主设定到期刊 FE 的原值和 95% 区间。"
  ),
  outputs = lapply(journal_paths, function(path) {
    list(
      path = project_relative_path(path),
      sha256 = digest::digest(file = path, algo = "sha256")
    )
  })
)

metadata_path <- file.path(
  audit_figure_dir,
  "batch_within_publisher_deep_figures_metadata.json"
)
write_audit_figure_metadata(
  list(figure_record, dose_record, journal_record),
  metadata_path
)
write_audit_manifest()
message("Deep robustness figures 05-07 completed.")
