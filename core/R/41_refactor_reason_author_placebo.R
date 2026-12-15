#!/usr/bin/env Rscript

# Refactored reason-label, author-position and placebo figures.
# Forms follow scidraw-gallery patterns: network, bubble matrix, slope,
# lollipop and ridgeline. Palette stays on project D.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
  library(ggraph)
  library(igraph)
})

palette_d <- audit_palettes$D
ink_color <- palette_d[["ink"]]
paper_color <- palette_d[["paper"]]
neutral_color <- palette_d[["neutral"]]
grid_color <- "#E7E6E0"

gallery_theme <- function(base_size = 8.5, base_family = "SimHei") {
  ggplot2::theme_minimal(base_family = base_family, base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(color = ink_color, family = base_family),
      plot.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.background = ggplot2::element_rect(fill = paper_color, color = NA),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(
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
        family = base_family
      ),
      axis.title = ggplot2::element_text(
        color = ink_color,
        size = 7.8,
        family = base_family
      ),
      plot.title = ggplot2::element_text(
        family = base_family,
        color = ink_color,
        size = 11,
        face = "bold",
        hjust = 0
      ),
      plot.subtitle = ggplot2::element_text(
        family = base_family,
        color = "#59656B",
        size = 8.2,
        hjust = 0,
        margin = ggplot2::margin(b = 6)
      ),
      plot.caption = ggplot2::element_text(
        family = base_family,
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
        family = base_family
      ),
      plot.margin = ggplot2::margin(8, 10, 8, 8)
    )
}

save_gallery_figure <- function(
    plot,
    figure_id,
    width_mm = 170,
    height_mm = 100,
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
      "gallery_refactor_",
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

batch_colors <- c(
  "大规模批次" = palette_d[["primary"]],
  "小规模批次" = palette_d[["secondary"]],
  "单篇通知" = palette_d[["blue"]]
)

# 1. Reason-label co-occurrence network -------------------------------------

cluster_path <- file.path(
  audit_table_dir,
  "reason_label_clusters.csv"
)
cooccurrence_path <- file.path(
  audit_table_dir,
  "reason_label_cooccurrence_with_cluster.csv"
)
for (path in c(cluster_path, cooccurrence_path)) {
  if (!file.exists(path)) {
    stop("Missing reason label input: ", path)
  }
}
clusters <- data.table::fread(cluster_path, encoding = "UTF-8")
cooccurrence <- data.table::fread(
  cooccurrence_path,
  encoding = "UTF-8"
)
cooccurrence <- unique(cooccurrence[
  label_a != label_b & jaccard >= 0.18,
  .(from = label_a, to = label_b, weight = jaccard, cluster = cluster_a)
])
node_cluster <- unique(data.table::rbindlist(list(
  cooccurrence[, .(name = from, cluster = cluster)],
  cooccurrence[, .(name = to, cluster = cluster)]
), use.names = TRUE))
node_cluster <- node_cluster[!duplicated(name)]
node_data <- merge(
  clusters[, .(name = reason_label, label_zh, papers)],
  node_cluster,
  by = "name",
  all.x = TRUE
)
node_data <- node_data[
  !is.na(cluster) &
    name %in% c(cooccurrence$from, cooccurrence$to)
]
data.table::setorder(node_data, -papers)
node_data <- node_data[seq_len(min(15L, .N))]
node_data[, cluster := factor(cluster)]
cooccurrence <- cooccurrence[
  from %in% node_data$name & to %in% node_data$name
]
graph <- igraph::graph_from_data_frame(
  cooccurrence,
  vertices = node_data,
  directed = FALSE
)
graph <- igraph::simplify(
  graph,
  edge.attr.comb = "max"
)
cluster_levels <- sort(unique(node_data$cluster))
cluster_colors <- c(
  palette_d[["primary"]],
  palette_d[["blue"]],
  palette_d[["secondary"]]
)[seq_along(cluster_levels)]
names(cluster_colors) <- as.character(cluster_levels)

network_plot <- ggraph::ggraph(graph, layout = "circle") +
  ggraph::geom_edge_link(
    aes(width = weight),
    color = "#C9C3B9",
    alpha = 0.45,
    show.legend = FALSE
  ) +
  ggraph::geom_node_point(
    aes(size = papers, fill = cluster),
    shape = 21,
    color = ink_color,
    stroke = 0.4
  ) +
  ggraph::geom_node_text(
    aes(label = label_zh),
    repel = TRUE,
    size = 2.6,
    family = "SimHei",
    color = ink_color,
    bg.color = paper_color,
    bg.r = 0.08,
    max.overlaps = Inf
  ) +
  ggraph::scale_edge_width(range = c(0.25, 1.1)) +
  scale_fill_manual(
    values = cluster_colors,
    labels = paste0("证据簇 ", cluster_levels)
  ) +
  scale_size_continuous(
    range = c(2.5, 8),
    guide = "none"
  ) +
  labs(
    title = "原因标签共现网络",
    subtitle = "节点为高频原因标签；连线为 Jaccard 共现 ≥ 0.18，颜色为证据簇",
    caption = paste(
      "节点大小=带该标签的论文数；原因标签允许同文多标签。",
      "数据：24,974 篇中国大陆主分析论文。"
    )
  ) +
  gallery_theme(base_family = "SimHei") +
  theme_void(base_family = "SimHei") +
  theme(
    text = element_text(color = ink_color, family = "SimHei"),
    plot.background = element_rect(fill = paper_color, color = NA),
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
      margin = margin(b = 6)
    ),
    plot.caption = element_text(
      family = "SimHei",
      color = "#6B7377",
      size = 7.2,
      hjust = 0
    ),
    plot.caption.position = "plot",
    plot.title.position = "plot",
    legend.position = "top",
    legend.justification = "left",
    legend.title = element_blank(),
    plot.margin = margin(8, 10, 8, 8)
  )

network_paths <- save_gallery_figure(
  network_plot,
  "原因标签/01_原因标签共现结构",
  width_mm = 170,
  height_mm = 130,
  png_width = 1900L
)

# 2. Reason-label bubble matrix ---------------------------------------------

profile_path <- file.path(
  audit_table_dir,
  "reason_label_by_batch_type.csv"
)
profile <- data.table::fread(profile_path, encoding = "UTF-8")
profile <- merge(
  profile,
  clusters[, .(reason_label, cluster, label_zh)],
  by = "reason_label",
  all.x = TRUE,
  suffixes = c("", ".cluster")
)
profile[, label_zh := data.table::fifelse(
  is.na(label_zh) | label_zh == "",
  label_zh.cluster,
  label_zh
)]
top_labels <- profile[, .(
  average = mean(share, na.rm = TRUE)
), by = .(reason_label, label_zh)
][order(-average)][1:12]
profile <- profile[reason_label %in% top_labels$reason_label]
profile[, batch_type_zh := factor(
  batch_type_zh,
  levels = c("大规模批次", "小规模批次", "单篇通知")
)]
profile[, label_zh := factor(
  label_zh,
  levels = rev(top_labels$label_zh)
)]
profile[, cluster := factor(cluster)]

bubble_plot <- ggplot(
  profile,
  aes(
    x = batch_type_zh,
    y = label_zh,
    size = share,
    fill = cluster
  )
) +
  geom_point(
    shape = 21,
    color = ink_color,
    stroke = 0.35
  ) +
  geom_text(
    aes(
      label = ifelse(share >= 0.15, percent(share, accuracy = 1), "")
    ),
    size = 1.9,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = cluster_colors,
    labels = paste0("证据簇 ", cluster_levels)
  ) +
  scale_size_continuous(
    range = c(1.5, 9),
    labels = percent_format(accuracy = 1),
    name = "占比"
  ) +
  scale_x_discrete(position = "top") +
  labs(
    title = "高频原因标签的批次剖面",
    subtitle = "气泡大小=该标签在该批次类型中的论文占比；展示平均占比最高的 12 个标签",
    x = NULL,
    y = NULL,
    fill = NULL,
    caption = paste(
      "原因标签为多标签，不同标签可重叠；仅作描述性比较。",
      "数据：24,974 篇中国大陆主分析论文。"
    )
  ) +
  gallery_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    panel.grid.major.y = element_line(
      color = grid_color,
      linewidth = 0.25
    ),
    panel.grid.major.x = element_blank(),
    axis.text.x = element_text(
      family = "SimHei",
      color = ink_color,
      size = 7.4,
      face = "bold"
    )
  )
bubble_paths <- save_gallery_figure(
  bubble_plot,
  "原因标签/02_原因标签批次剖面",
  width_mm = 170,
  height_mm = 110,
  png_width = 1900L
)

# 3. Author position slope --------------------------------------------------

author_path <- file.path(
  audit_table_dir,
  "author_position_by_batch_type.csv"
)
author <- data.table::fread(author_path, encoding = "UTF-8")
position_levels <- c("第一作者", "通讯作者", "最后作者")
author[, position_zh := factor(position_zh, levels = position_levels)]
author[, batch_type_zh := factor(
  batch_type_zh,
  levels = c("大规模批次", "小规模批次", "单篇通知")
)]
author_plot <- ggplot(
  author,
  aes(
    x = position_zh,
    y = share,
    color = batch_type_zh,
    group = batch_type_zh
  )
) +
  geom_line(linewidth = 0.7, alpha = 0.85) +
  geom_errorbar(
    aes(ymin = ci_low, ymax = ci_high),
    width = 0.12,
    linewidth = 0.45
  ) +
  geom_point(
    aes(fill = batch_type_zh),
    shape = 21,
    size = 2.4,
    color = ink_color,
    stroke = 0.35
  ) +
  scale_color_manual(values = batch_colors) +
  scale_fill_manual(values = batch_colors) +
  scale_y_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0.18, 0.45),
    breaks = seq(0.2, 0.4, 0.05),
    expand = c(0, 0)
  ) +
  labs(
    title = "作者位序与国字头机构占比",
    subtitle = "第一、通讯、最后作者中，第一机构为国字头机构的论文占比",
    x = "作者位序",
    y = "国字头机构占比",
    color = NULL,
    fill = NULL,
    caption = paste(
      "覆盖率门禁：第一作者 97.2%、通讯作者 84.7%、最后作者 94.7%。",
      "国字头占比是结构描述，不是质量、责任或风险判断。"
    )
  ) +
  gallery_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left"
  )
author_paths <- save_gallery_figure(
  author_plot,
  "作者位序/01_作者位序机构位势",
  width_mm = 170,
  height_mm = 95,
  png_width = 1900L
)

# 4. Placebo: OA status -----------------------------------------------------

oa_path <- file.path(
  audit_table_dir,
  "placebo_oa_by_group.csv"
)
oa <- data.table::fread(oa_path, encoding = "UTF-8")
oa[, group := factor(
  group,
  levels = c("匹配对照", "大规模批次", "小规模批次", "单篇通知")
)]
oa[, group_color := c(
  "匹配对照" = palette_d[["missing"]],
  "大规模批次" = palette_d[["primary"]],
  "小规模批次" = palette_d[["secondary"]],
  "单篇通知" = palette_d[["blue"]]
)[as.character(group)]]

oa_plot <- ggplot(
  oa,
  aes(x = oa_share, y = group)
) +
  geom_segment(
    aes(x = 0, xend = oa_share, y = group, yend = group),
    color = "#C9C3B9",
    linewidth = 0.55
  ) +
  geom_errorbar(
    aes(xmin = oa_ci_low, xmax = oa_ci_high),
    width = 0.12,
    orientation = "y",
    linewidth = 0.55,
    color = neutral_color
  ) +
  geom_point(
    aes(fill = group),
    shape = 21,
    size = 3.2,
    color = ink_color,
    stroke = 0.4
  ) +
  geom_text(
    aes(label = percent(oa_share, accuracy = 1)),
    hjust = 0.5,
    vjust = -1.1,
    size = 2.5,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(values = setNames(
    oa$group_color,
    as.character(oa$group)
  )) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 0.9),
    breaks = seq(0, 0.8, 0.2),
    expand = c(0, 0)
  ) +
  labs(
    title = "开放获取状态：批次类型与对照",
    subtitle = "各组的开放获取论文占比与 95% Wilson 区间",
    x = "开放获取占比",
    y = NULL,
    fill = NULL,
    caption = "开放获取状态可判定率 100%；这是描述性安慰剂检查。"
  ) +
  gallery_theme() +
  theme(
    legend.position = "none",
    panel.grid.major.y = element_blank()
  )
oa_paths <- save_gallery_figure(
  oa_plot,
  "安慰剂/01_开放获取状态",
  width_mm = 170,
  height_mm = 85,
  png_width = 1900L
)

# 5. Placebo: citation ridgeline --------------------------------------------

citation_path <- file.path(
  audit_table_dir,
  "placebo_citations_by_group.csv"
)
citation <- data.table::fread(citation_path, encoding = "UTF-8")
citation[, group := factor(
  group,
  levels = c("匹配对照", "大规模批次", "小规模批次", "单篇通知")
)]
citation[, group_y := as.numeric(group)]
citation[, label := sprintf(
  "中位 %.0f（%.0f–%.0f）",
  median_cited,
  q1_cited,
  q3_cited
)]

citation_plot <- ggplot(
  citation,
  aes(x = median_cited, y = group)
) +
  geom_segment(
    aes(x = q1_cited, xend = q3_cited, y = group, yend = group),
    color = "#D9D4CB",
    linewidth = 3.2,
    lineend = "round"
  ) +
  geom_point(
    aes(fill = group),
    shape = 21,
    size = 3.2,
    color = ink_color,
    stroke = 0.4
  ) +
  geom_text(
    aes(x = q3_cited, label = label),
    hjust = -0.18,
    size = 2.2,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(values = c(
    "匹配对照" = palette_d[["missing"]],
    "大规模批次" = palette_d[["primary"]],
    "小规模批次" = palette_d[["secondary"]],
    "单篇通知" = palette_d[["blue"]]
  )) +
  scale_x_continuous(
    trans = scales::log1p_trans(),
    breaks = c(0, 5, 20, 100, 500),
    labels = scales::comma,
    expand = expansion(mult = c(0.02, 0.28))
  ) +
  scale_y_discrete() +
  labs(
    title = "引用量分布：批次类型与对照",
    subtitle = "粗线为四分位距，点为中位数；横轴为 log10(x+1)",
    x = "引用次数",
    y = NULL,
    fill = NULL,
    caption = paste(
      "引用量是快照，且撤稿本身可能影响引用；仅作方向性检查。",
      "数据：69,261 篇论文。"
    )
  ) +
  gallery_theme() +
  theme(
    legend.position = "none",
    panel.grid.major.y = element_blank()
  )
citation_paths <- save_gallery_figure(
  citation_plot,
  "安慰剂/02_引用量分布",
  width_mm = 170,
  height_mm = 95,
  png_width = 1900L
)

# Metadata -----------------------------------------------------------------

reason_records <- list(
  list(
    figure_id = "01_原因标签共现结构",
    palette = "D 柔彩（丁香紫/雾蓝/青瓷）",
    question = "高频原因标签如何共现、形成哪些证据簇？",
    denominator = "24,974 篇中国大陆主分析论文；高频标签共现。",
    source_tables = c(
      project_relative_path(cooccurrence_path),
      project_relative_path(cluster_path)
    ),
    missing_rule = "原因标签多标签；仅展示 Jaccard ≥ 0.18 的边。",
    script = "R/41_refactor_reason_author_placebo.R",
    table_fallback = project_relative_path(cooccurrence_path),
    data_sha256 = sha256_canonical_file(cooccurrence_path),
    alt_text = "原因标签共现网络：节点为标签，连线为 Jaccard 共现，颜色为证据簇。",
    outputs = lapply(network_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  ),
  list(
    figure_id = "02_原因标签批次剖面",
    palette = "D 柔彩（丁香紫/雾蓝/青瓷）",
    question = "哪些高频原因标签在不同批次类型中占比不同？",
    denominator = "三类批次的论文数。",
    source_tables = project_relative_path(profile_path),
    missing_rule = "气泡为占比；仅展示平均占比最高的 12 个标签。",
    script = "R/41_refactor_reason_author_placebo.R",
    table_fallback = project_relative_path(profile_path),
    data_sha256 = sha256_canonical_file(profile_path),
    alt_text = "气泡矩阵：三列批次类型、十二行原因标签，气泡大小表示占比。",
    outputs = lapply(bubble_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  )
)
write_audit_figure_metadata(
  reason_records,
  file.path(audit_figure_dir, "reason_label_figures_metadata.json")
)

author_record <- list(
  figure_id = "01_作者位序机构位势",
  palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
  question = "不同作者位序的国字头机构占比如何随批次类型变化？",
  denominator = "第一作者 14,309、通讯作者 13,465、最后作者 13,935 的可判定论文。",
  source_tables = project_relative_path(author_path),
  missing_rule = "按位序覆盖门禁；国字头机构为结构描述。",
  script = "R/41_refactor_reason_author_placebo.R",
  table_fallback = project_relative_path(author_path),
  data_sha256 = sha256_canonical_file(author_path),
  alt_text = "折线图：第一、通讯、最后作者的国字头机构占比，三条线为三种批次类型。",
  outputs = lapply(author_paths, function(path) {
    list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
  })
)
write_audit_figure_metadata(
  list(author_record),
  file.path(audit_figure_dir, "author_position_figures_metadata.json")
)

placebo_records <- list(
  list(
    figure_id = "01_开放获取状态",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝/灰）",
    question = "批次类型与对照的开放获取占比是否不同？",
    denominator = "大规模 14,742；小规模 5,332；单篇 4,900；对照 44,287。",
    source_tables = project_relative_path(oa_path),
    missing_rule = "开放获取状态可判定率 100%。",
    script = "R/41_refactor_reason_author_placebo.R",
    table_fallback = project_relative_path(oa_path),
    data_sha256 = sha256_canonical_file(oa_path),
    alt_text = "棒棒糖图：四组开放获取占比及 Wilson 95% 区间。",
    outputs = lapply(oa_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  ),
  list(
    figure_id = "02_引用量分布",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝/灰）",
    question = "批次类型与对照的引用量分布是否不同？",
    denominator = "69,261 篇论文。",
    source_tables = project_relative_path(citation_path),
    missing_rule = "引用量为快照；撤稿可能影响引用。",
    script = "R/41_refactor_reason_author_placebo.R",
    table_fallback = project_relative_path(citation_path),
    data_sha256 = sha256_canonical_file(citation_path),
    alt_text = "引用量四分位区间图：四组中位数与四分位距，横轴为 log10(x+1)。",
    outputs = lapply(citation_paths, function(path) {
      list(path = project_relative_path(path), sha256 = digest::digest(file = path, algo = "sha256"))
    })
  )
)
write_audit_figure_metadata(
  placebo_records,
  file.path(audit_figure_dir, "placebo_outcome_figures_metadata.json")
)

write_audit_manifest()
message("Reason, author and placebo figures refactored.")
