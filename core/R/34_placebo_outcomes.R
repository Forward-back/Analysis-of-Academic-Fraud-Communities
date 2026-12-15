#!/usr/bin/env Rscript

# Placebo outcomes: open-access status (primary) and citation count (secondary).
# OA flags come from the frozen OpenAlex response caches; no new requests.
# Citation snapshots were taken at different crawl dates and retraction can
# itself affect citations, so citations are descriptive only.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/morandi_visuals.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

batch_labels <- c(
  mega = "大规模批次",
  small = "小规模批次",
  singleton = "单篇通知"
)
group_levels <- c(
  unname(batch_labels),
  "匹配对照"
)
group_colors <- c(
  "大规模批次" = morandi_three[["mega"]],
  "小规模批次" = morandi_three[["small"]],
  "单篇通知" = morandi_three[["singleton"]],
  "匹配对照" = morandi_four[["pink"]]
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
case_ids <- unique(case_panel$openalex_work_id)
case_ids <- case_ids[!is.na(case_ids) & case_ids != ""]
control_ids <- unique(control_works$openalex_work_id)
control_ids <- control_ids[!is.na(control_ids) & control_ids != ""]

lookup <- new.env(hash = TRUE, parent = emptyenv())
parse_cache <- function(files) {
  parsed <- 0L
  for (file in files) {
    response <- jsonlite::read_json(file, simplifyVector = FALSE)
    works <- response$results
    if (is.null(works) || length(works) == 0L) {
      next
    }
    for (work in works) {
      work_id <- work$id
      if (is.null(work_id)) {
        next
      }
      location <- work$primary_location
      is_oa <- if (is.null(location) || is.null(location$is_oa)) {
        NA
      } else {
        isTRUE(location$is_oa)
      }
      cited <- if (is.null(work$cited_by_count)) {
        NA_real_
      } else {
        as.numeric(work$cited_by_count)
      }
      assign(
        work_id,
        list(is_oa = is_oa, cited = cited),
        envir = lookup
      )
    }
    parsed <- parsed + 1L
    if (parsed %% 50L == 0L) {
      message("parsed cache files: ", parsed, "/", length(files))
    }
  }
  parsed
}

cache_root <- file.path(project_dir, project_config$paths$cache, "openalex")
case_cache <- file.path(cache_root, "p0", "works-batches")
control_cache <- file.path(
  cache_root,
  "p1",
  "selected-control-works"
)
if (!dir.exists(case_cache) || !dir.exists(control_cache)) {
  stop(
    "OpenAlex caches are required for placebo outcomes: ",
    case_cache,
    " / ",
    control_cache
  )
}
case_files <- list.files(
  case_cache,
  pattern = "^batch_[0-9]+\\.json$",
  full.names = TRUE
)
control_files <- list.files(
  control_cache,
  pattern = "^control_works_[0-9]+\\.json$",
  full.names = TRUE
)
message("Parsing OpenAlex caches for placebo outcomes.")
parse_cache(case_files)
parse_cache(control_files)

get_field <- function(ids, field) {
  vapply(ids, function(id) {
    if (!exists(id, envir = lookup, inherits = FALSE)) {
      return(NA_real_)
    }
    entry <- get(id, envir = lookup, inherits = FALSE)
    value <- entry[[field]]
    if (is.null(value) || length(value) == 0L || is.na(value)) {
      NA_real_
    } else {
      as.numeric(value)
    }
  }, numeric(1))
}

case_oa <- get_field(case_ids, "is_oa")
case_cited <- get_field(case_ids, "cited")
control_oa <- get_field(control_ids, "is_oa")
control_cited <- get_field(control_ids, "cited")

case_frame <- data.frame(
  paper_key = case_panel$paper_key,
  openalex_work_id = case_panel$openalex_work_id,
  is_oa = case_oa[match(case_panel$openalex_work_id, case_ids)],
  cited = ifelse(
    is.na(case_cited[match(case_panel$openalex_work_id, case_ids)]),
    as.numeric(case_panel$cited_by_count),
    case_cited[match(case_panel$openalex_work_id, case_ids)]
  ),
  stringsAsFactors = FALSE
)
case_frame <- merge(
  case_frame,
  paper_labels[, c("paper_key", "batch_type")],
  by = "paper_key",
  all.x = TRUE
)
case_frame$group <- ifelse(
  is.na(case_frame$batch_type),
  NA_character_,
  batch_labels[case_frame$batch_type]
)
control_frame <- data.frame(
  paper_key = control_works$openalex_work_id,
  is_oa = control_oa[match(
    control_works$openalex_work_id,
    control_ids
  )],
  cited = control_cited[match(
    control_works$openalex_work_id,
    control_ids
  )],
  group = "匹配对照",
  stringsAsFactors = FALSE
)
group_frame <- data.table::rbindlist(
  list(case_frame[, c("paper_key", "is_oa", "cited", "group")],
    control_frame[, c("paper_key", "is_oa", "cited", "group")]),
  fill = TRUE
)
group_frame <- group_frame[!is.na(group)]

coverage_table <- data.frame(
  metric = c(
    "case_work_ids",
    "case_oa_available",
    "case_cited_available",
    "control_work_ids",
    "control_oa_available",
    "control_cited_available"
  ),
  value = c(
    length(case_ids),
    sum(!is.na(case_oa)),
    sum(!is.na(case_cited)),
    length(control_ids),
    sum(!is.na(control_oa)),
    sum(!is.na(control_cited))
  ),
  stringsAsFactors = FALSE
)
oa_gate <- min(
  coverage_table$value[coverage_table$metric == "case_oa_available"] /
    length(case_ids),
  coverage_table$value[coverage_table$metric == "control_oa_available"] /
    length(control_ids)
)
gate_status <- if (oa_gate < 0.80) {
  "below_coverage_threshold"
} else {
  "descriptive_allowed"
}
coverage_table <- rbind(
  coverage_table,
  data.frame(
    metric = c("min_oa_coverage", "gate_status"),
    value = c(oa_gate, NA_real_),
    stringsAsFactors = FALSE
  )
)
coverage_table$value <- as.character(coverage_table$value)
coverage_table$value[coverage_table$metric == "gate_status"] <- gate_status
write_csv_utf8(
  coverage_table,
  file.path(audit_table_dir, "placebo_outcome_coverage.csv")
)

oa_rows <- lapply(group_levels, function(group_label) {
  subset <- group_frame[group_frame$group == group_label]
  valid <- subset[!is.na(subset$is_oa)]
  hits <- sum(valid$is_oa)
  ci <- wilson_ci(hits, nrow(valid))
  data.frame(
    group = group_label,
    papers = nrow(subset),
    oa_known = nrow(valid),
    oa_papers = hits,
    oa_share = hits / nrow(valid),
    oa_ci_low = ci[[1L]],
    oa_ci_high = ci[[2L]],
    stringsAsFactors = FALSE
  )
})
oa_table <- data.table::rbindlist(oa_rows)
write_csv_utf8(
  as.data.frame(oa_table),
  file.path(audit_table_dir, "placebo_oa_by_group.csv")
)

citation_rows <- lapply(group_levels, function(group_label) {
  subset <- group_frame[group_frame$group == group_label]
  valid <- subset$cited[!is.na(subset$cited)]
  q <- unname(stats::quantile(valid, c(0.25, 0.5, 0.75)))
  data.frame(
    group = group_label,
    papers = nrow(subset),
    cited_known = length(valid),
    median_cited = q[[2L]],
    q1_cited = q[[1L]],
    q3_cited = q[[3L]],
    mean_log_cited = mean(log1p(valid)),
    stringsAsFactors = FALSE
  )
})
citation_table <- data.table::rbindlist(citation_rows)
write_csv_utf8(
  as.data.frame(citation_table),
  file.path(audit_table_dir, "placebo_citations_by_group.csv")
)

oa_plot_data <- data.table::copy(oa_table)
oa_plot_data[, group := factor(group, levels = rev(group_levels))]
oa_plot_data[, n_label := sprintf("%s（n=%s）", group, comma(oa_known))]
oa_plot_data[, n_label := factor(n_label, levels = unique(n_label))]
oa_data_path <- file.path(
  audit_table_dir,
  "安慰剂结局_开放获取_data.csv"
)
write_csv_utf8(as.data.frame(oa_plot_data), oa_data_path)
oa_title <- "安慰剂结局：开放获取状态"
oa_subtitle <- "按批次类型与匹配对照比较 OA 论文占比；误差线为 95% Wilson 区间"
oa_x <- "OA 论文占比"
oa_caption <- paste(
  sprintf("OA 字段可判定率下限 %.1f%%（门禁 80%%，%s）。",
    oa_gate * 100,
    gate_status),
  "OA 状态为冻结缓存快照；若分组差异明显，应视为残余混杂信号而非机制结论。"
)
oa_plot <- ggplot(
  oa_plot_data,
  aes(x = oa_share, y = n_label, color = group)
) +
  geom_linerange(aes(xmin = oa_ci_low, xmax = oa_ci_high), linewidth = 0.55) +
  geom_point(size = 2.1) +
  scale_color_manual(values = group_colors, drop = FALSE) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    expand = expansion(mult = c(0.02, 0.12))
  ) +
  labs(
    title = oa_title,
    subtitle = oa_subtitle,
    x = oa_x,
    y = NULL,
    caption = oa_caption
  ) +
  morandi_theme() +
  theme(legend.position = "none")
oa_paths <- save_morandi_figure(
  oa_plot,
  file.path(audit_figure_dir, "安慰剂"),
  "01_开放获取状态",
  height_mm = 85
)

citation_plot_data <- data.table::copy(group_frame)
citation_plot_data <- citation_plot_data[!is.na(cited)]
citation_plot_data[, group := factor(group, levels = rev(group_levels))]
citation_data_path <- file.path(
  audit_table_dir,
  "安慰剂结局_引用分布_data.csv"
)
write_csv_utf8(
  as.data.frame(citation_plot_data[, .(paper_key, group, cited)]),
  citation_data_path
)
citation_title <- "安慰剂结局：引用量分布"
citation_subtitle <- "引用量为冻结缓存快照；箱线为四分位，须线至 1.5 倍四分位距"
citation_caption <- paste(
  "案例与对照的引用快照抓取日期不同，且撤稿本身可能影响引用；",
  "本图只作残余混杂的方向性检查，不作效应估计。"
)
citation_plot <- ggplot(
  citation_plot_data,
  aes(x = cited + 1, y = group, fill = group)
) +
  geom_boxplot(
    width = 0.5,
    outlier.shape = NA,
    linewidth = 0.5,
    color = "#4F5B61"
  ) +
  scale_fill_manual(values = group_colors, drop = FALSE) +
  scale_x_log10(
    breaks = c(1, 11, 101, 1001),
    labels = label_number(accuracy = 1),
    expand = expansion(mult = c(0.02, 0.05))
  ) +
  labs(
    title = citation_title,
    subtitle = citation_subtitle,
    x = "引用量 + 1（对数刻度）",
    y = NULL,
    caption = citation_caption
  ) +
  morandi_theme() +
  theme(legend.position = "none")
citation_paths <- save_morandi_figure(
  citation_plot,
  file.path(audit_figure_dir, "安慰剂"),
  "02_引用量分布",
  height_mm = 85
)

figure_records <- list(
  list(
    figure_id = "01_开放获取状态",
    palette = "Morandi 低饱和（蓝/橙/绿/粉）",
    question = "批次类型与对照在 OA 状态上是否存在残余差异？",
    denominator = "OA 状态可判定的论文",
    source_tables = c(
      "data/outputs/audits/tables/placebo_oa_by_group.csv"
    ),
    missing_rule = "OA 不可判定不进入分母；门禁见覆盖表。",
    script = "R/34_placebo_outcomes.R",
    table_fallback = project_relative_path(oa_data_path),
    data_sha256 = sha256_canonical_file(oa_data_path),
    alt_text = "点区间图：四组论文的 OA 占比。",
    outputs = lapply(oa_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "02_引用量分布",
    palette = "Morandi 低饱和（蓝/橙/绿/粉）",
    question = "批次类型与对照的引用量是否有明显残余差异？",
    denominator = "引用量可判定的论文",
    source_tables = c(
      "data/outputs/audits/tables/placebo_citations_by_group.csv"
    ),
    missing_rule = "引用缺失不进入箱线；快照日期不同。",
    script = "R/34_placebo_outcomes.R",
    table_fallback = project_relative_path(citation_data_path),
    data_sha256 = sha256_canonical_file(citation_data_path),
    alt_text = "按组展示引用量分布的对数刻度箱线图。",
    outputs = lapply(citation_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "placebo_outcome_figures_metadata.json")
)
write_audit_manifest()
message("Placebo outcomes completed.")
