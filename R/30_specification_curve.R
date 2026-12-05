#!/usr/bin/env Rscript

# Specification curve for the frozen paper-level effects.
# Uses only frozen outputs; no new models. Joint-family and team-size
# interaction models target different estimands and are excluded.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/morandi_visuals.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)
outcome_labels <- c(
  cross_tier = "跨层级合作",
  domestic_cross_province = "国内跨省合作",
  international = "国际合作",
  positive_distance = "正距离概率"
)
family_levels <- unname(family_labels)
outcome_levels <- unname(outcome_labels)
color_map <- c(
  "出版流程" = morandi_three[["mega"]],
  "图像完整性" = morandi_three[["small"]],
  "剽窃/署名" = morandi_three[["singleton"]]
)
shape_map <- c("条件 logistic" = 16, "混合模型" = 17)
distribution_title <- "主效应的跨规格分布"
distribution_subtitle <- "每个点为一种冻结规格的点估计与 95% 区间；虚线为 OR = 1"
distribution_x <- "比值比（对数刻度）"
distribution_caption <- paste(
  "规格：主模型、7 个匹配层、作者去重叠、主机构、前五批次剔除、",
  "机构/国家字段恢复、固定 985/211 与剔除 2023 Hindawi。",
  "联合族模型与团队规模交互层估计目标不同，未纳入。"
)
ranking_title <- "跨层级合作的规范曲线"
ranking_subtitle <- "按点估计排序的 21 种冻结规格；颜色区分原因族，形状区分模型"
ranking_x <- "规格排序"
ranking_y <- "比值比（对数刻度）"
ranking_caption <- paste(
  "所有规格均针对跨层级合作同一结局；虚线为 OR = 1。",
  "结果只描述估计对分析选择的敏感性，不改变主模型裁决。"
)

spec_rows <- list()

add_rows <- function(
    data,
    source_label,
    spec_label,
    model_label,
    outcome_map = NULL) {
  if (nrow(data) == 0L) {
    return(invisible(NULL))
  }
  point_estimate <- if ("effect_ratio" %in% names(data)) {
    data$effect_ratio
  } else {
    data$estimate
  }
  frame <- data.frame(
    analysis_family = data$analysis_family,
    outcome_raw = data$outcome,
    model_group = model_label,
    specification = spec_label,
    source = source_label,
    estimate = as.numeric(point_estimate),
    ci_low = as.numeric(data$ci_low),
    ci_high = as.numeric(data$ci_high),
    stringsAsFactors = FALSE
  )
  frame <- frame[
    !is.na(frame$estimate) & !is.na(frame$ci_low) & !is.na(frame$ci_high),
    ,
    drop = FALSE
  ]
  spec_rows[[length(spec_rows) + 1L]] <<- frame
  invisible(NULL)
}

primary <- utils::read.csv(
  file.path(outputs_dir, "final", "tables", "primary_effects_frozen.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE
)
primary_conditional <- data.frame(
  analysis_family = primary$analysis_family,
  outcome = primary$outcome,
  estimate = primary$primary_or,
  ci_low = primary$primary_ci_low,
  ci_high = primary$primary_ci_high,
  stringsAsFactors = FALSE
)
primary_mixed <- data.frame(
  analysis_family = primary$analysis_family,
  outcome = primary$outcome,
  estimate = primary$auxiliary_or,
  ci_low = primary$mixed_ci_low,
  ci_high = primary$mixed_ci_high,
  stringsAsFactors = FALSE
)
add_rows(primary_conditional, "P5 主结果表", "主模型", "条件 logistic")
add_rows(primary_mixed, "P5 主结果表", "主模型", "混合模型")

match_layer <- utils::read.csv(
  file.path(audit_table_dir, "match_layer_sensitivity_effects.csv"),
  stringsAsFactors = FALSE
)
match_layer_map <- c(
  group_match_layer_primary_topic = "匹配层：主题",
  group_match_layer_subfield = "匹配层：子领域",
  group_match_layer_field = "匹配层：学科",
  group_match_layer_domain = "匹配层：领域",
  group_match_layer_mixed = "匹配层：混合",
  group_match_layer_publisher_fallback = "匹配层：出版社 fallback",
  group_match_layer_source_only = "匹配层：仅来源"
)
match_layer <- match_layer[
  match_layer$effect_scale == "odds_ratio" &
    match_layer$analysis_set %in% names(match_layer_map),
]
match_layer$specification <- unname(
  match_layer_map[match_layer$analysis_set]
)
add_rows(match_layer, "匹配层敏感性", match_layer$specification, "条件 logistic")

p1c <- utils::read.csv(
  file.path(audit_table_dir, "p1c_sensitivity_effects.csv"),
  stringsAsFactors = FALSE
)
p1c_map <- c(
  author_overlap_excluded = "作者去重叠",
  primary_institution = "主机构口径",
  top5_batch_excluded = "前五批次剔除"
)
p1c <- p1c[
  p1c$effect_scale == "odds_ratio" &
    p1c$analysis_set %in% names(p1c_map),
]
for (set_name in names(p1c_map)) {
  for (model in c("matched_conditional", "primary_mixed")) {
    subset <- p1c[p1c$analysis_set == set_name & p1c$model_type == model, ]
    add_rows(
      subset,
      "论文层稳健性",
      unname(p1c_map[[set_name]]),
      if (model == "matched_conditional") "条件 logistic" else "混合模型"
    )
  }
}

hindawi <- utils::read.csv(
  file.path(audit_table_dir, "hindawi_2023_exclusion_effects.csv"),
  stringsAsFactors = FALSE
)
hindawi <- hindawi[hindawi$effect_scale == "odds_ratio", ]
for (model in c("matched_conditional", "adjusted_mixed")) {
  subset <- hindawi[hindawi$model_type == model, ]
  add_rows(
    subset,
    "剔除 2023 Hindawi",
    "剔除 2023 Hindawi",
    if (model == "matched_conditional") "条件 logistic" else "混合模型"
  )
}

tier_recovery <- utils::read.csv(
  file.path(audit_table_dir, "institution_tier_recovery_effects.csv"),
  stringsAsFactors = FALSE
)
for (model in c("matched_conditional", "adjusted_mixed")) {
  subset <- tier_recovery[tier_recovery$model_type == model, ]
  add_rows(
    subset,
    "机构层级恢复",
    "机构层级恢复",
    if (model == "matched_conditional") "条件 logistic" else "混合模型"
  )
}

country_recovery <- utils::read.csv(
  file.path(audit_table_dir, "institution_country_recovery_effects.csv"),
  stringsAsFactors = FALSE
)
country_recovery$outcome <- "international"
for (model in c("matched_conditional", "adjusted_mixed")) {
  subset <- country_recovery[country_recovery$model_type == model, ]
  add_rows(
    subset,
    "国家字段恢复",
    "国家字段恢复",
    if (model == "matched_conditional") "条件 logistic" else "混合模型"
  )
}

fixed_tier <- utils::read.csv(
  file.path(audit_table_dir, "p1c_fixed_tier_effects.csv"),
  stringsAsFactors = FALSE
)
fixed_tier$outcome <- "cross_tier"
for (model in c("matched_conditional", "primary_mixed")) {
  subset <- fixed_tier[fixed_tier$model_type == model, ]
  add_rows(
    subset,
    "固定层级名单",
    "固定 985/211 名单",
    if (model == "matched_conditional") "条件 logistic" else "混合模型"
  )
}

specifications <- data.table::rbindlist(spec_rows)
specifications[, outcome := outcome_raw]
specifications[, analysis_family_zh := family_labels[analysis_family]]
specifications[, outcome_zh := outcome_labels[outcome]]
specifications <- specifications[
  analysis_family %in% names(family_labels) &
    outcome %in% names(outcome_labels)
]
separated <- specifications[
  !is.finite(estimate) |
    !is.finite(ci_low) |
    !is.finite(ci_high) |
    estimate <= 0 |
    ci_low <= 0 |
    ci_high <= 0
]
if (nrow(separated) > 0L) {
  write_csv_utf8(
    as.data.frame(separated),
    file.path(audit_table_dir, "specification_curve_excluded.csv")
  )
}
specifications <- specifications[
  is.finite(estimate) &
    is.finite(ci_low) &
    is.finite(ci_high) &
    estimate > 0 &
    ci_low > 0 &
    ci_high > 0
]
specifications[, analysis_family_zh := factor(
  analysis_family_zh,
  levels = family_levels
)]
specifications[, outcome_zh := factor(outcome_zh, levels = outcome_levels)]
specifications[, model_group := factor(
  model_group,
  levels = c("条件 logistic", "混合模型")
)]
data.table::setorder(
  specifications,
  outcome_zh,
  analysis_family_zh,
  estimate
)
write_csv_utf8(
  as.data.frame(specifications),
  file.path(audit_table_dir, "specification_curve_specs.csv")
)

summary_table <- specifications[, .(
  specifications = .N,
  median_or = stats::median(estimate),
  min_or = min(estimate),
  max_or = max(estimate),
  share_ci_below_1 = mean(ci_high < 1),
  share_ci_above_1 = mean(ci_low > 1),
  share_ci_crossing_1 = mean(ci_low <= 1 & ci_high >= 1)
), by = .(analysis_family, analysis_family_zh, outcome, outcome_zh)]
write_csv_utf8(
  as.data.frame(summary_table),
  file.path(audit_table_dir, "specification_curve_summary.csv")
)

plot_data <- data.table::copy(specifications)
plot_data[, family_index := as.integer(analysis_family_zh)]
data.table::setorder(
  plot_data,
  outcome_zh,
  analysis_family_zh,
  estimate
)
plot_data[, y_offset := seq(
  -0.2,
  0.2,
  length.out = .N
), by = .(outcome_zh, analysis_family_zh)]
plot_data[, y_position := family_index + y_offset]

spec_counts <- plot_data[, .(specs = .N), by = outcome_zh]
spec_counts[, spec_note := sprintf("规格数 %d（3 个原因族）", specs)]
distribution_data_path <- file.path(
  audit_table_dir,
  "规范曲线_主效应分布_data.csv"
)
write_csv_utf8(
  as.data.frame(plot_data[, .(
    analysis_family_zh,
    outcome_zh,
    specification,
    model_group,
    estimate,
    ci_low,
    ci_high
  )]),
  distribution_data_path
)

ridge_rows <- list()
median_rows <- list()
for (outcome_name in unique(plot_data$outcome_zh)) {
  for (family_index in seq_along(family_levels)) {
    family_name <- family_levels[[family_index]]
    values <- plot_data[
      outcome_zh == outcome_name &
        analysis_family_zh == family_name,
      estimate
    ]
    if (length(values) < 3L) {
      next
    }
    density_object <- stats::density(
      log10(values),
      adjust = 1.05,
      n = 256
    )
    scaled <- density_object$y /
      max(density_object$y) * 0.78
    ridge_rows[[length(ridge_rows) + 1L]] <- data.table::data.table(
      outcome_zh = outcome_name,
      family = family_name,
      x = 10^density_object$x,
      y = family_index + scaled
    )
    median_rows[[length(median_rows) + 1L]] <- data.table::data.table(
      outcome_zh = outcome_name,
      family = family_name,
      x = stats::median(values),
      y = family_index
    )
  }
}
ridge_data <- data.table::rbindlist(ridge_rows, use.names = TRUE)
median_data <- data.table::rbindlist(median_rows, use.names = TRUE)

distribution_plot <- ggplot() +
  geom_polygon(
    data = ridge_data,
    aes(x = x, y = y, group = family, fill = family),
    alpha = 0.8,
    color = NA
  ) +
  geom_vline(
    xintercept = 1,
    color = morandi_neutral,
    linewidth = 0.45,
    linetype = "22"
  ) +
  geom_segment(
    data = median_data,
    aes(x = x, xend = x, y = y, yend = y + 0.34),
    color = morandi_ink,
    linewidth = 0.55
  ) +
  geom_point(
    data = median_data,
    aes(x = x, y = y),
    shape = 21,
    size = 2.0,
    fill = morandi_paper,
    color = morandi_ink,
    stroke = 0.4
  ) +
  geom_text(
    data = spec_counts,
    aes(x = 0.28, y = 3.62, label = spec_note),
    inherit.aes = FALSE,
    hjust = 0,
    size = 2.3,
    family = "SimHei",
    color = morandi_ink
  ) +
  facet_wrap(~outcome_zh, nrow = 2, scales = "free_y") +
  scale_x_log10(
    limits = c(0.25, 4.2),
    breaks = c(0.5, 0.75, 1, 1.5, 2, 3),
    labels = label_number(accuracy = 0.01),
    expand = expansion(mult = c(0.02, 0.04))
  ) +
  scale_y_continuous(
    breaks = seq_along(family_levels),
    labels = family_levels,
    limits = c(0.35, 3.78),
    expand = c(0, 0)
  ) +
  scale_fill_manual(values = color_map) +
  labs(
    title = distribution_title,
    subtitle = "密度按规格点估计分布；点为族内中位数，虚线为 OR = 1",
    x = distribution_x,
    y = NULL,
    fill = NULL,
    caption = distribution_caption
  ) +
  morandi_theme() +
  theme(
    strip.text = element_text(
      family = "SimHei",
      color = morandi_ink,
      face = "bold",
      size = 8
    ),
    panel.grid.major.y = element_blank()
  )
distribution_paths <- save_morandi_figure(
  distribution_plot,
  file.path(audit_figure_dir, "规范曲线"),
  "01_主效应跨规格分布",
  height_mm = 120
)

cross_tier <- data.table::copy(specifications[outcome == "cross_tier"])
data.table::setorder(cross_tier, estimate)
cross_tier[, specification_rank := seq_len(.N)]
ranking_subtitle <- sprintf(
  "按点估计排序的 %d 种冻结规格；颜色区分原因族，形状区分模型",
  nrow(cross_tier)
)
cross_tier[, label := paste0(
  analysis_family_zh,
  " · ",
  specification,
  " · ",
  model_group
)]
ranking_data_path <- file.path(
  audit_table_dir,
  "规范曲线_跨层级排序_data.csv"
)
write_csv_utf8(
  as.data.frame(cross_tier[, .(
    specification_rank,
    label,
    analysis_family_zh,
    specification,
    model_group,
    estimate,
    ci_low,
    ci_high
  )]),
  ranking_data_path
)
cross_tier[, ci_state := ifelse(
  ci_high < 1,
  "CI 低于 1",
  ifelse(ci_low > 1, "CI 高于 1", "CI 跨 1")
)]
ci_state_counts <- cross_tier[, .N, by = ci_state]
annotation_text <- paste(
  sprintf("%s：%d", ci_state_counts$ci_state, ci_state_counts$N),
  collapse = "；"
)
ranking_plot <- ggplot(
  cross_tier,
  aes(
    x = specification_rank,
    y = estimate,
    color = analysis_family_zh,
    shape = model_group
  )
) +
  geom_hline(
    yintercept = 1,
    color = morandi_neutral,
    linewidth = 0.45,
    linetype = "22"
  ) +
  geom_linerange(
    aes(ymin = ci_low, ymax = ci_high),
    linewidth = 0.5,
    alpha = 0.8
  ) +
  geom_point(size = 1.9) +
  annotate(
    "text",
    x = 1,
    y = max(cross_tier$ci_high) * 1.08,
    label = annotation_text,
    hjust = 0,
    size = 3,
    family = "SimHei",
    color = morandi_ink
  ) +
  scale_y_log10(
    breaks = c(0.5, 0.75, 1, 1.5, 2, 3),
    labels = label_number(accuracy = 0.01)
  ) +
  scale_x_continuous(
    breaks = pretty_breaks(),
    expand = expansion(mult = c(0.01, 0.02))
  ) +
  scale_color_manual(values = color_map) +
  scale_shape_manual(values = shape_map) +
  labs(
    title = ranking_title,
    subtitle = ranking_subtitle,
    x = ranking_x,
    y = ranking_y,
    caption = ranking_caption
  ) +
  morandi_theme() +
  guides(color = guide_legend(order = 1), shape = guide_legend(order = 2))
ranking_paths <- save_morandi_figure(
  ranking_plot,
  file.path(audit_figure_dir, "规范曲线"),
  "02_跨层级合作规范曲线",
  height_mm = 95
)

figure_records <- list(
  list(
    figure_id = "01_主效应跨规格分布",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
    question = "主效应在冻结模型与敏感性规格之间如何变化？",
    denominator = sprintf("%d 个规格点", nrow(plot_data)),
    source_tables = c(
      "data/outputs/final/tables/primary_effects_frozen.csv",
      "data/outputs/audits/tables/match_layer_sensitivity_effects.csv",
      "data/outputs/audits/tables/p1c_sensitivity_effects.csv",
      "data/outputs/audits/tables/hindawi_2023_exclusion_effects.csv",
      "data/outputs/audits/tables/institution_tier_recovery_effects.csv",
      "data/outputs/audits/tables/institution_country_recovery_effects.csv",
      "data/outputs/audits/tables/p1c_fixed_tier_effects.csv"
    ),
    missing_rule = "任一估计或区间缺失的规格不进入图。",
    script = "R/30_specification_curve.R",
    table_fallback = project_relative_path(distribution_data_path),
    data_sha256 = sha256_canonical_file(distribution_data_path),
    alt_text = "四面板密度图：四个结局下三族规格点估计的密度分布与族内中位数。",
    outputs = lapply(distribution_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "02_跨层级合作规范曲线",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
    question = "跨层级合作的主效应排序后落在什么范围？",
    denominator = sprintf("%d 种冻结规格", nrow(cross_tier)),
    source_tables = c(
      "data/outputs/audits/tables/specification_curve_specs.csv"
    ),
    missing_rule = "仅跨层级结局；其他结局见分布图。",
    script = "R/30_specification_curve.R",
    table_fallback = project_relative_path(ranking_data_path),
    data_sha256 = sha256_canonical_file(ranking_data_path),
    alt_text = "排序点区间图：跨层级合作 62 种规格的比值比及区间，标注 CI 方向计数。",
    outputs = lapply(ranking_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "specification_curve_figures_metadata.json")
)
write_audit_manifest()
message("Specification curve completed.")
