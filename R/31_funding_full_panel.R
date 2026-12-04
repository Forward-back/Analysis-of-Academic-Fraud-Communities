#!/usr/bin/env Rscript

# Full-sample funding coverage by batch type and reason family.
# Coverage-only description: OpenAlex funders/awards presence in frozen
# panels. No record is not evidence of no funding; no direction claims.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/morandi_visuals.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

type_labels <- c(
  mega = "大规模批次",
  small = "小规模批次",
  singleton = "单篇通知",
  controls = "匹配对照"
)
type_levels <- c(
  type_labels[["mega"]],
  type_labels[["small"]],
  type_labels[["singleton"]],
  type_labels[["controls"]]
)
group_colors <- c(
  "大规模批次" = morandi_three[["mega"]],
  "小规模批次" = morandi_three[["small"]],
  "单篇通知" = morandi_three[["singleton"]],
  "匹配对照" = morandi_four[["pink"]]
)
family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)

case_panel <- readRDS(file.path(
  processed_dir,
  "p0",
  "openalex_mainland_accepted_paper_panel.rds"
))
control_works <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_works_full.rds"
))
paper_labels <- utils::read.csv(
  file.path(audit_table_dir, "batch_typology_paper_labels.csv"),
  stringsAsFactors = FALSE
)

case_funding <- data.frame(
  paper_key = case_panel$paper_key,
  funders_present = case_panel$funders_present %in% TRUE,
  awards_present = case_panel$awards_present %in% TRUE,
  n_funders = vapply(case_panel$funder_ids, function(ids) {
    length(unique(ids[!is.na(ids) & ids != ""]))
  }, integer(1)),
  stringsAsFactors = FALSE
)
case_funding <- merge(
  case_funding,
  paper_labels[, c("paper_key", "batch_type")],
  by = "paper_key",
  all.x = TRUE
)
case_funding$group <- ifelse(
  is.na(case_funding$batch_type),
  NA_character_,
  type_labels[case_funding$batch_type]
)
case_funding$analysis_group <- "cases"

control_funding <- data.frame(
  paper_key = control_works$openalex_work_id,
  funders_present = control_works$funders_present %in% TRUE,
  awards_present = control_works$awards_present %in% TRUE,
  n_funders = vapply(control_works$funder_ids, function(ids) {
    length(unique(ids[!is.na(ids) & ids != ""]))
  }, integer(1)),
  group = type_labels[["controls"]],
  analysis_group = "controls",
  stringsAsFactors = FALSE
)

group_frame <- data.table::rbindlist(
  list(case_funding, control_funding),
  fill = TRUE
)
group_frame <- group_frame[!is.na(group)]

coverage_rows <- lapply(type_levels, function(type_group) {
  subset <- group_frame[group_frame$group == type_group]
  funder_hits <- sum(subset$funders_present)
  award_hits <- sum(subset$awards_present)
  funder_ci <- wilson_ci(funder_hits, nrow(subset))
  award_ci <- wilson_ci(award_hits, nrow(subset))
  funded <- subset[subset$funders_present, ]
  data.frame(
    group = type_group,
    papers = nrow(subset),
    funder_papers = funder_hits,
    funder_share = funder_hits / nrow(subset),
    funder_ci_low = funder_ci[[1L]],
    funder_ci_high = funder_ci[[2L]],
    award_papers = award_hits,
    award_share = award_hits / nrow(subset),
    award_ci_low = award_ci[[1L]],
    award_ci_high = award_ci[[2L]],
    funded_papers_with_2plus = sum(funded$n_funders >= 2L),
    funded_share_with_2plus = if (nrow(funded) > 0L) {
      mean(funded$n_funders >= 2L)
    } else {
      NA_real_
    },
    median_funders_per_funded = if (nrow(funded) > 0L) {
      stats::median(funded$n_funders)
    } else {
      NA_real_
    },
    stringsAsFactors = FALSE
  )
})
group_coverage <- data.table::rbindlist(coverage_rows)
write_csv_utf8(
  as.data.frame(group_coverage),
  file.path(audit_table_dir, "funding_full_panel_group_coverage.csv")
)

family_coverage_rows <- list()
for (family in names(family_labels)) {
  family_papers <- case_funding[
    case_panel[[family]][match(
      case_funding$paper_key,
      case_panel$paper_key
    )] %in% TRUE,
  ]
  for (group in type_levels[type_levels != type_labels[["controls"]]]) {
    subset <- family_papers[family_papers$group == group, , drop = FALSE]
    if (nrow(subset) == 0L) {
      next
    }
    hits <- sum(subset$funders_present)
    ci <- wilson_ci(hits, nrow(subset))
    family_coverage_rows[[length(family_coverage_rows) + 1L]] <- data.frame(
      analysis_family = family,
      family_zh = family_labels[[family]],
      group = group,
      papers = nrow(subset),
      funder_papers = hits,
      funder_share = hits / nrow(subset),
      funder_ci_low = ci[[1L]],
      funder_ci_high = ci[[2L]],
      stringsAsFactors = FALSE
    )
  }
}
family_coverage <- data.table::rbindlist(family_coverage_rows)
write_csv_utf8(
  as.data.frame(family_coverage),
  file.path(audit_table_dir, "funding_full_panel_family_coverage.csv")
)

plot_data <- data.table::melt(
  data.table::as.data.table(group_coverage),
  id.vars = c("group", "papers"),
  measure.vars = list(
    share = c("funder_share", "award_share"),
    ci_low = c("funder_ci_low", "award_ci_low"),
    ci_high = c("funder_ci_high", "award_ci_high")
  ),
  variable.name = "metric"
)
plot_data[, metric := factor(
  metric,
  levels = c(1L, 2L),
  labels = c("任一资助记录", "项目编号记录")
)]
plot_data[, group := factor(group, levels = type_levels)]
plot_data[, n_label := sprintf("%s (n=%s)", group, comma(papers))]
plot_data[, n_label := factor(n_label, levels = rev(unique(n_label)))]
metric_labels <- c("任一资助记录", "项目编号记录")
plot_title <- "全样本资助记录的覆盖"
plot_subtitle <- "按批次类型与匹配对照；点为覆盖率，误差线为 95% Wilson 区间"
plot_x <- "论文占比"
plot_caption <- paste(
  "来源：OpenAlex 冻结资助字段；无记录不等于无资助，覆盖率不能解释为真实资助概率。",
  "匹配对照为 44,287 篇非撤稿论文；案例按同社同日批次类型分组。"
)
coverage_data_path <- file.path(
  audit_table_dir,
  "资助覆盖_批次类型_data.csv"
)
write_csv_utf8(as.data.frame(plot_data), coverage_data_path)
coverage_plot <- ggplot(
  plot_data,
  aes(
    x = share,
    y = n_label,
    color = group,
    shape = metric
  )
) +
  geom_linerange(
    aes(xmin = ci_low, xmax = ci_high),
    linewidth = 0.55
  ) +
  geom_point(size = 2) +
  facet_wrap(~metric, ncol = 1) +
  scale_color_manual(values = group_colors, drop = FALSE) +
  scale_shape_manual(values = c(16, 17)) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    expand = expansion(mult = c(0.02, 0.12))
  ) +
  labs(
    title = plot_title,
    subtitle = plot_subtitle,
    x = plot_x,
    y = NULL,
    caption = plot_caption
  ) +
  morandi_theme() +
  guides(
    color = guide_legend(order = 1, nrow = 1),
    shape = "none"
  )
coverage_paths <- save_morandi_figure(
  coverage_plot,
  file.path(audit_figure_dir, "资助审计"),
  "04_全样本资助记录覆盖",
  height_mm = 105
)

figure_records <- list(
  list(
    figure_id = "04_全样本资助记录覆盖",
    palette = "Morandi 低饱和（蓝/橙/绿/粉）",
    question = "全样本中不同批次类型与匹配对照的资助记录覆盖如何？",
    denominator = "24,974 篇案例 + 44,287 篇匹配对照",
    source_tables = c(
      "data/outputs/audits/tables/funding_full_panel_group_coverage.csv"
    ),
    missing_rule = "无资助记录保留为未覆盖，不插补为无资助。",
    script = "R/31_funding_full_panel.R",
    table_fallback = project_relative_path(coverage_data_path),
    data_sha256 = sha256_canonical_file(coverage_data_path),
    alt_text = "点区间图：四组论文的任一资助与项目编号覆盖率。",
    outputs = lapply(coverage_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "funding_full_panel_figures_metadata.json")
)
write_audit_manifest()
message("Full-panel funding coverage completed.")
