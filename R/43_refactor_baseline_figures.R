#!/usr/bin/env Rscript

# Refactored baseline EDA figures. Palette D; Chinese labels and file names.

suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(scales)
  library(patchwork)
})

if (!requireNamespace("ragg", quietly = TRUE)) {
  stop("Package 'ragg' is required for PNG previews.")
}

d_primary <- "#DCA7EB"
d_secondary <- "#A0D0D0"
d_tertiary <- "#B7F5DE"
d_accent <- "#EAE936"
d_uncertain <- "#D5AABE"
d_blue <- "#A7C0DF"
d_ink <- "#24343A"
d_paper <- "#FFFFFF"
d_neutral <- "#7F7A73"
d_missing <- "#D6D2CB"

table_dir <- file.path("data", "outputs", "baseline", "tables")
figure_dir <- file.path("data", "outputs", "baseline", "figures")
dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)

baseline_theme <- function(base_size = 8.5) {
  ggplot2::theme_minimal(base_family = "SimHei", base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(color = d_ink, family = "SimHei"),
      plot.background = ggplot2::element_rect(fill = d_paper, color = NA),
      panel.background = ggplot2::element_rect(fill = d_paper, color = NA),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
        color = "#E7E6E0",
        linewidth = 0.25
      ),
      axis.line = ggplot2::element_line(color = d_neutral, linewidth = 0.6),
      axis.ticks = ggplot2::element_line(color = d_neutral, linewidth = 0.6),
      axis.text = ggplot2::element_text(
        color = d_ink,
        size = 7.2,
        family = "SimHei"
      ),
      axis.title = ggplot2::element_text(
        color = d_ink,
        size = 7.8,
        family = "SimHei"
      ),
      plot.title = ggplot2::element_text(
        family = "SimHei",
        color = d_ink,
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
      legend.text = ggplot2::element_text(size = 7.2, family = "SimHei"),
      plot.margin = ggplot2::margin(8, 10, 8, 8)
    )
}

save_baseline_figure <- function(
    plot,
    figure_id,
    width_mm = 170,
    height_mm = 95,
    png_width = 1900L) {
  final_paths <- c(
    svg = file.path(figure_dir, paste0(figure_id, ".svg")),
    desktop_png = file.path(figure_dir, paste0(figure_id, ".png"))
  )
  temp_paths <- file.path(
    tempdir(),
    paste0(
      "baseline_refactor_",
      sprintf("%02d", abs(sum(utf8ToInt(figure_id)) %% 97L)),
      c(".svg", ".png")
    )
  )
  names(temp_paths) <- names(final_paths)
  ggsave(
    filename = temp_paths[["svg"]],
    plot = plot,
    device = grDevices::svg,
    width = width_mm,
    height = height_mm,
    units = "mm",
    bg = d_paper
  )
  ragg::agg_png(
    filename = temp_paths[["desktop_png"]],
    width = as.integer(png_width),
    height = as.integer(round(png_width * height_mm / width_mm)),
    units = "px",
    res = 160,
    background = d_paper,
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

# 1. Records by year and nature ---------------------------------------------

year_nature <- fread(
  file.path(table_dir, "year_nature_counts.csv"),
  encoding = "UTF-8"
)
nature_labels <- c(
  "Retraction" = "撤稿",
  "Expression of concern" = "关注声明",
  "Correction" = "更正",
  "Reinstatement" = "恢复"
)
nature_colors <- c(
  "撤稿" = d_primary,
  "关注声明" = d_blue,
  "更正" = d_secondary,
  "恢复" = d_uncertain
)
year_nature <- year_nature[
  retraction_year >= 2010 & retraction_year <= 2026
]
year_nature <- data.table::CJ(
  retraction_year = sort(unique(year_nature$retraction_year)),
  nature = names(nature_labels)
)[year_nature, on = c("retraction_year", "nature" = "RetractionNature")]
year_nature[is.na(records), records := 0L]
year_nature[, nature_zh := factor(
  unname(nature_labels[nature]),
  levels = unname(nature_labels)
)]

p1 <- ggplot(
  year_nature,
  aes(x = retraction_year, y = records, fill = nature_zh)
) +
  geom_area(
    aes(group = nature_zh),
    position = "stack",
    alpha = 0.92
  ) +
  geom_vline(
    xintercept = 2023,
    linetype = "dashed",
    color = d_neutral,
    linewidth = 0.4
  ) +
  scale_fill_manual(values = nature_colors) +
  scale_x_continuous(
    breaks = seq(2010, 2026, 4),
    expand = c(0, 0)
  ) +
  scale_y_continuous(
    labels = comma,
    expand = expansion(mult = c(0, 0.08))
  ) +
  labs(
    title = "通知记录年度构成",
    subtitle = "Retraction Watch 通知记录；按通知类型堆叠，2023 年虚线标出",
    x = "通知年份",
    y = "记录数",
    fill = NULL,
    caption = paste(
      "时间窗 2010–2026；数据源：Retraction Watch/Crossref 文件，",
      "观察日期 2026-11-04。"
    )
  ) +
  baseline_theme()
save_baseline_figure(p1, "01_年度记录与类型", height_mm = 95)

# 2. DOI coverage -----------------------------------------------------------

doi_by_year <- fread(
  file.path(table_dir, "doi_coverage_by_year.csv"),
  encoding = "UTF-8"
)
doi_by_year <- doi_by_year[
  retraction_year >= 2010 & retraction_year <= 2026
]
doi_by_year[, `:=`(
  missing_doi = retraction_records - valid_doi_records,
  coverage = valid_doi_records / retraction_records
)]
doi_long <- data.table::rbindlist(list(
  doi_by_year[, .(
    retraction_year,
    doi_state = "有可用 DOI",
    records = valid_doi_records
  )],
  doi_by_year[, .(
    retraction_year,
    doi_state = "无可用 DOI",
    records = missing_doi
  )]
), use.names = TRUE)
doi_long[, doi_state := factor(
  doi_state,
  levels = c("有可用 DOI", "无可用 DOI")
)]

p2_top <- ggplot(
  doi_long,
  aes(x = retraction_year, y = records, fill = doi_state)
) +
  geom_col(
    position = "stack",
    width = 0.72,
    color = d_ink,
    linewidth = 0.2
  ) +
  geom_vline(
    xintercept = 2023,
    linetype = "dashed",
    color = d_neutral,
    linewidth = 0.35
  ) +
  scale_fill_manual(values = c(
    "有可用 DOI" = d_primary,
    "无可用 DOI" = d_missing
  )) +
  scale_x_continuous(
    breaks = seq(2010, 2026, 4),
    expand = c(0, 0)
  ) +
  scale_y_continuous(labels = comma) +
  labs(
    title = "原始论文 DOI 覆盖",
    subtitle = "上：撤稿记录数；下：有可用 DOI 的记录比例",
    x = NULL,
    y = "记录数",
    fill = NULL
  ) +
  baseline_theme()

p2_bottom <- ggplot(
  doi_by_year,
  aes(x = retraction_year, y = coverage)
) +
  geom_line(color = d_primary, linewidth = 0.8) +
  geom_point(
    color = d_ink,
    fill = d_primary,
    shape = 21,
    size = 1.8
  ) +
  geom_vline(
    xintercept = 2023,
    linetype = "dashed",
    color = d_neutral,
    linewidth = 0.35
  ) +
  scale_x_continuous(
    breaks = seq(2010, 2026, 4),
    expand = c(0, 0)
  ) +
  scale_y_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 1)
  ) +
  labs(x = "通知年份", y = "DOI 覆盖率") +
  baseline_theme() +
  theme(legend.position = "none")

p2 <- p2_top / p2_bottom +
  plot_layout(heights = c(1.5, 1)) +
  plot_annotation(
    caption = "2010–2026；无可用 DOI 按原始论文标识缺失处理。",
    theme = theme(
      plot.caption = element_text(
        family = "SimHei",
        color = "#6B7377",
        size = 7.2,
        hjust = 0
      ),
      plot.margin = margin(8, 10, 8, 8)
    )
  )
save_baseline_figure(p2, "02_原始论文DOI覆盖", height_mm = 110)

# 3. Top reason labels ------------------------------------------------------

reason_counts <- fread(
  file.path(table_dir, "reason_label_counts_core.csv"),
  encoding = "UTF-8"
)
reason_map <- fread(
  file.path(
    "data",
    "outputs",
    "audits",
    "tables",
    "reason_label_clusters.csv"
  ),
  encoding = "UTF-8"
)
reason_counts <- reason_counts[order(-records)][1:20]
reason_counts <- merge(
  reason_counts,
  reason_map[, .(reason_label, label_zh)],
  by = "reason_label",
  all.x = TRUE,
  sort = FALSE
)
reason_counts[, display := data.table::fifelse(
  is.na(label_zh) | label_zh == "",
  reason_label,
  label_zh
)]
reason_counts[, display := factor(
  display,
  levels = rev(display[order(records)])
)]

p3 <- ggplot(
  reason_counts,
  aes(x = records, y = display)
) +
  geom_segment(
    aes(x = 0, xend = records, y = display, yend = display),
    color = "#C9C3B9",
    linewidth = 0.55
  ) +
  geom_point(
    fill = d_primary,
    shape = 21,
    size = 2.8,
    color = d_ink,
    stroke = 0.4
  ) +
  geom_text(
    aes(label = comma(records)),
    hjust = 0.5,
    vjust = -1.15,
    size = 2.1,
    family = "SimHei",
    color = d_ink
  ) +
  scale_x_continuous(
    labels = comma,
    expand = expansion(mult = c(0, 0.18))
  ) +
  labs(
    title = "核心窗口的高频原因标签",
    subtitle = "2012–2025 撤稿记录；原因标签允许同文多标签",
    x = "记录数",
    y = NULL,
    caption = "仅展示记录数最高的 20 个标签；完整列表见基线表。"
  ) +
  baseline_theme() +
  theme(legend.position = "none")
save_baseline_figure(p3, "03_高频原因标签", height_mm = 105)

# 4. Reason family coverage -------------------------------------------------

family_summary <- fread(
  file.path(table_dir, "reason_family_counts_core.csv"),
  encoding = "UTF-8"
)
family_labels <- c(
  publication_process = "出版流程",
  image_integrity = "图像完整性",
  plagiarism_authorship = "剽窃/署名",
  data_integrity = "数据/结果完整性",
  research_ethics_compliance = "研究伦理",
  materials_methods_integrity = "材料/方法",
  error_control = "严格错误控制",
  unclassified = "未分类"
)
family_summary[, `:=`(
  family_label = factor(
    unname(family_labels[reason_family]),
    levels = rev(unname(family_labels))
  ),
  share_label = percent(share_of_core, accuracy = 0.1)
)]

p4 <- ggplot(
  family_summary,
  aes(x = records, y = family_label)
) +
  geom_segment(
    aes(x = 0, xend = records, y = family_label, yend = family_label),
    color = "#C9C3B9",
    linewidth = 0.55
  ) +
  geom_point(
    fill = d_primary,
    shape = 21,
    size = 3.0,
    color = d_ink,
    stroke = 0.4
  ) +
  geom_text(
    aes(label = share_label),
    hjust = 0.5,
    vjust = -1.15,
    size = 2.1,
    family = "SimHei",
    color = d_ink
  ) +
  scale_x_continuous(
    labels = comma,
    expand = expansion(mult = c(0, 0.14))
  ) +
  labs(
    title = "核心窗口的原因族覆盖",
    subtitle = "原因族允许重叠；占比分母为 2012–2025 撤稿记录",
    x = "记录数",
    y = NULL,
    caption = "主原因族使用实质性发现；其余为探索族或参照。"
  ) +
  baseline_theme() +
  theme(legend.position = "none")
save_baseline_figure(p4, "04_原因族覆盖", height_mm = 85)

# 5. Author count distribution ---------------------------------------------

raw <- fread(
  file.path("data", "raw", "retractions.csv"),
  encoding = "UTF-8"
)
raw[, retraction_year := as.integer(format(
  as.Date(sub(" 0:00$", "", RetractionDate), "%m/%d/%Y"),
  "%Y"
))]
raw[, author_count := lengths(strsplit(Author, ";", fixed = TRUE))]
author_core <- raw[
  RetractionNature == "Retraction" &
    !is.na(retraction_year) &
    retraction_year >= 2012 &
    retraction_year <= 2025
]
author_core[, author_bin := data.table::fifelse(
  author_count > 15,
  "16+",
  as.character(author_count)
)]
author_dist <- author_core[, .(records = .N), by = author_bin]
author_dist[, author_bin := factor(
  author_bin,
  levels = c(as.character(0:15), "16+")
)]
author_dist <- author_dist[order(author_bin)]

p5 <- ggplot(
  author_dist,
  aes(x = author_bin, y = records, fill = records)
) +
  geom_col(width = 0.7) +
  geom_text(
    aes(label = comma(records)),
    vjust = -0.35,
    size = 2.0,
    family = "SimHei",
    color = d_ink
  ) +
  scale_fill_gradient(
    low = "#F4EAF7",
    high = d_primary,
    guide = "none"
  ) +
  scale_y_continuous(
    labels = comma,
    expand = expansion(mult = c(0, 0.12))
  ) +
  labs(
    title = "撤稿论文的作者人数分布",
    subtitle = "核心窗口；16 人及以上合并显示",
    x = "作者人数",
    y = "记录数",
    caption = "作者人数来自通知记录字段；0 表示字段为空或无法解析。"
  ) +
  baseline_theme() +
  theme(legend.position = "none")
save_baseline_figure(p5, "05_作者人数分布", height_mm = 85)

# 6. Reason-family trends ---------------------------------------------------

family_year <- fread(
  file.path(table_dir, "reason_family_counts_by_year_core.csv"),
  encoding = "UTF-8"
)
family_year <- data.table::CJ(
  retraction_year = sort(unique(family_year$retraction_year)),
  reason_family = names(family_labels)
)[family_year, on = c("retraction_year", "reason_family")]
family_year[is.na(records), records := 0L]
family_year[, family_label := factor(
  unname(family_labels[reason_family]),
  levels = unname(family_labels)
)]

p6 <- ggplot(
  family_year,
  aes(x = retraction_year, y = records)
) +
  geom_area(fill = d_primary, alpha = 0.35) +
  geom_line(color = d_primary, linewidth = 0.7) +
  geom_vline(
    xintercept = 2023,
    linetype = "dashed",
    color = d_neutral,
    linewidth = 0.3
  ) +
  facet_wrap(~family_label, ncol = 4, scales = "free_y") +
  scale_x_continuous(
    breaks = c(2012, 2018, 2024),
    expand = c(0, 0)
  ) +
  scale_y_continuous(labels = comma) +
  labs(
    title = "核心窗口的原因族年度趋势",
    subtitle = "一条记录可计入多个原因族；2023 年虚线标出",
    x = "通知年份",
    y = "记录数",
    caption = "2012–2025；原因族为多标签，不能相加为总记录数。"
  ) +
  baseline_theme() +
  theme(
    legend.position = "none",
    strip.text = element_text(
      family = "SimHei",
      color = d_ink,
      face = "bold",
      size = 7.4
    )
  )
save_baseline_figure(p6, "06_原因族年度趋势", height_mm = 105)

message("Baseline figures refactored.")
