#!/usr/bin/env Rscript

# Batch typology of retraction notifications.
# Frozen rules (docs/05_运维与复现/02_深度探索方向.md, 2026-12-04):
# same-day, same-publisher notifications with >= 10 papers are mega-batches,
# 2-9 small-batches, 1 singleton. Sensitivity: 3-day within-publisher window
# and thresholds 5/20. Figures use a Morandi low-saturation palette, SimHei,
# Chinese figure names and professional Chinese labels per user request.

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
grid_color <- "#E7E6E0"
neutral_color <- palette_d[["neutral"]]

batch_type_labels <- c(
  mega = "大规模批次",
  small = "小规模批次",
  singleton = "单篇通知"
)
batch_type_levels <- unname(batch_type_labels[c("mega", "small", "singleton")])
batch_type_colors <- c(
  "大规模批次" = palette_d[["primary"]],
  "小规模批次" = palette_d[["secondary"]],
  "单篇通知" = palette_d[["blue"]]
)
team_levels <- c("1 人", "2–3 人", "4–6 人", "7 人及以上")
team_colors <- c(
  "1 人" = palette_d[["uncertain"]],
  "2–3 人" = palette_d[["blue"]],
  "4–6 人" = palette_d[["secondary"]],
  "7 人及以上" = palette_d[["primary"]]
)
family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名",
  family_data_integrity = "数据与结果完整性",
  family_research_ethics_compliance = "研究伦理",
  family_materials_methods_integrity = "材料与方法",
  family_error_control = "错误控制",
  family_unclassified = "未分类"
)
main_family_columns <- c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)

batch_theme <- function(base_size = 8.5) {
  ggplot2::theme_minimal(
    base_family = "SimHei",
    base_size = base_size
  ) +
    ggplot2::theme(
      text = ggplot2::element_text(color = ink_color, family = "SimHei"),
      plot.background = ggplot2::element_rect(
        fill = paper_color,
        color = NA
      ),
      panel.background = ggplot2::element_rect(
        fill = paper_color,
        color = NA
      ),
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
      axis.text = ggplot2::element_text(
        color = ink_color,
        size = 8,
        family = "SimHei"
      ),
      axis.title = ggplot2::element_text(
        color = ink_color,
        size = 8.5,
        family = "SimHei"
      ),
      plot.title = ggplot2::element_text(
        family = "SimHei",
        color = ink_color,
        size = 10.5,
        face = "bold",
        hjust = 0.5
      ),
      plot.subtitle = ggplot2::element_text(
        family = "SimHei",
        color = ink_color,
        size = 8.5,
        hjust = 0.5,
        margin = ggplot2::margin(b = 6)
      ),
      plot.caption = ggplot2::element_text(
        family = "SimHei",
        color = "#6B7377",
        size = 7.5,
        hjust = 0
      ),
      plot.caption.position = "plot",
      plot.title.position = "plot",
      legend.position = "top",
      legend.justification = "center",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(size = 8, family = "SimHei"),
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
}

# Chinese file names are requested, but some graphics devices are unreliable
# with non-ASCII paths. Render to an ASCII temp file, then copy into place.
save_batch_figure <- function(
    plot,
    figure_id,
    width_mm = 165,
    height_mm = 95,
    desktop_width_px = 1600L,
    desktop_height_px = 1000L,
    mobile_width_px = 800L,
    mobile_height_px = 1200L) {
  ensure_dir(audit_figure_dir)
  final_paths <- c(
    svg = file.path(audit_figure_dir, paste0(figure_id, ".svg")),
    desktop_png = file.path(audit_figure_dir, paste0(figure_id, ".png"))
  )
  ensure_dir(dirname(final_paths[[1L]]))
  temp_paths <- file.path(
    tempdir(),
    paste0(
      "batch_figure_",
      sprintf("%02d", abs(sum(utf8ToInt(figure_id)) %% 97L)),
      c(".svg", ".png")
    )
  )
  names(temp_paths) <- names(final_paths)
  on.exit(unlink(temp_paths), add = TRUE)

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
    width = as.integer(desktop_width_px),
    height = as.integer(desktop_height_px),
    units = "px",
    res = 144,
    background = paper_color,
    scaling = 1
  )
  print(plot)
  grDevices::dev.off()

  for (name in names(final_paths)) {
    if (!file.copy(temp_paths[[name]], final_paths[[name]], overwrite = TRUE)) {
      stop("Failed to copy rendered figure: ", final_paths[[name]])
    }
  }
  final_paths
}

wilson_ci <- function(k, n, z = 1.959964) {
  if (n <= 0L) {
    return(c(NA_real_, NA_real_))
  }
  p <- k / n
  denominator <- 1 + z^2 / n
  center <- (p + z^2 / (2 * n)) / denominator
  half <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / denominator
  c(max(0, center - half), min(1, center + half))
}

case_panel <- readRDS(file.path(
  processed_dir,
  "p0",
  "openalex_mainland_accepted_paper_panel.rds"
))

family_columns <- names(family_labels)
assert_columns(
  case_panel,
  c(
    "paper_key",
    "publisher",
    "journal",
    "retraction_first_date",
    "original_paper_date_first",
    "retraction_year_first",
    "n_notification_records",
    "n_authorships",
    family_columns
  ),
  "mainland accepted paper panel"
)

papers <- data.table::as.data.table(case_panel)[, c(
  "paper_key",
  "publisher",
  "journal",
  "retraction_first_date",
  "original_paper_date_first",
  "original_paper_year_first",
  "retraction_year_first",
  "n_notification_records",
  "n_authorships",
  family_columns
), with = FALSE]
papers[, `:=`(
  retraction_date = as.Date(retraction_first_date),
  original_date = as.Date(original_paper_date_first),
  publisher = ifelse(
    is.na(publisher) | publisher == "",
    "出版社未知",
    publisher
  ),
  journal = ifelse(is.na(journal) | journal == "", "期刊未知", journal)
)]
papers[, lag_days := as.numeric(retraction_date - original_date)]
papers[, lag_years := lag_days / 365.25]
papers[, team_size := as.integer(n_authorships)]

missing_retraction_dates <- sum(is.na(papers$retraction_date))
missing_original_dates <- sum(is.na(papers$original_date))
missing_team <- sum(is.na(papers$team_size))

classify_batches <- function(data, window_days, mega_threshold) {
  working <- data.table::copy(data)[!is.na(retraction_date)]
  data.table::setorder(working, publisher, retraction_date)
  if (window_days > 1L) {
    working[, window_group := cumsum(c(
      TRUE,
      diff(as.numeric(retraction_date)) > (window_days - 1L)
    )), by = publisher]
    working[, batch_key := paste(publisher, window_group, sep = "|")]
  } else {
    working[, batch_key := paste(publisher, retraction_date, sep = "|")]
  }
  working[, batch_papers := .N, by = batch_key]
  working[, batch_notifications := sum(n_notification_records, na.rm = TRUE),
    by = batch_key
  ]
  working[, batch_type := data.table::fcase(
    batch_papers >= mega_threshold, "mega",
    batch_papers >= 2L, "small",
    default = "singleton"
  )]
  working
}

papers_batched <- classify_batches(papers, 1L, 10L)

batch_level <- papers_batched[, .(
  publisher = publisher[[1L]],
  retraction_date = min(retraction_date),
  batch_type = batch_type[[1L]],
  papers = data.table::uniqueN(paper_key),
  notification_records = sum(n_notification_records, na.rm = TRUE),
  journals = data.table::uniqueN(journal[journal != "期刊未知"]),
  median_lag_days = as.numeric(stats::median(
    lag_days[lag_days >= 0],
    na.rm = TRUE
  )),
  median_team_size = as.numeric(stats::median(team_size, na.rm = TRUE)),
  share_publication_process = mean(family_publication_process %in% TRUE),
  share_image_integrity = mean(family_image_integrity %in% TRUE),
  share_plagiarism_authorship = mean(family_plagiarism_authorship %in% TRUE)
), by = batch_key]
data.table::setorder(batch_level, -papers, retraction_date, publisher)
write_csv_utf8(
  as.data.frame(batch_level),
  file.path(audit_table_dir, "batch_typology_batches.csv")
)

type_order <- c("mega", "small", "singleton")
papers_batched[, batch_type := factor(batch_type, levels = type_order)]
batch_level[, batch_type := factor(batch_type, levels = type_order)]

paper_labels <- papers_batched[, .(
  paper_key,
  publisher,
  retraction_date,
  retraction_year = retraction_year_first,
  batch_key,
  batch_papers,
  batch_type = as.character(batch_type)
)]
write_csv_utf8(
  as.data.frame(paper_labels),
  file.path(audit_table_dir, "batch_typology_paper_labels.csv")
)

type_summary <- data.table::rbindlist(lapply(type_order, function(type) {
  subset <- papers_batched[batch_type == type]
  batches <- batch_level[batch_type == type]
  data.frame(
    batch_type = type,
    batch_type_zh = batch_type_labels[[type]],
    batches = nrow(batches),
    papers = nrow(subset),
    paper_share = nrow(subset) / nrow(papers_batched),
    notification_records = sum(
      subset$n_notification_records,
      na.rm = TRUE
    ),
    median_batch_papers = stats::median(batches$papers),
    max_batch_papers = max(batches$papers),
    publishers = data.table::uniqueN(subset$publisher),
    journals = data.table::uniqueN(
      subset$journal[subset$journal != "期刊未知"]
    ),
    first_year = min(subset$retraction_year_first, na.rm = TRUE),
    last_year = max(subset$retraction_year_first, na.rm = TRUE),
    stringsAsFactors = FALSE
  )
}))
write_csv_utf8(
  as.data.frame(type_summary),
  file.path(audit_table_dir, "batch_typology_type_summary.csv")
)

overall_summary <- data.frame(
  metric = c(
    "analysis_papers",
    "papers_with_retraction_date",
    "papers_missing_retraction_date",
    "papers_missing_original_date",
    "papers_missing_team_size",
    "batches",
    "mega_batches",
    "small_batches",
    "singleton_batches",
    "mega_papers",
    "small_papers",
    "singleton_papers",
    "mega_paper_share",
    "papers_retracted_2023",
    "mega_papers_retracted_2023"
  ),
  value = c(
    nrow(papers),
    nrow(papers_batched),
    missing_retraction_dates,
    missing_original_dates,
    missing_team,
    nrow(batch_level),
    type_summary$batches[type_summary$batch_type == "mega"],
    type_summary$batches[type_summary$batch_type == "small"],
    type_summary$batches[type_summary$batch_type == "singleton"],
    type_summary$papers[type_summary$batch_type == "mega"],
    type_summary$papers[type_summary$batch_type == "small"],
    type_summary$papers[type_summary$batch_type == "singleton"],
    type_summary$paper_share[type_summary$batch_type == "mega"],
    sum(papers_batched$retraction_year_first == 2023L, na.rm = TRUE),
    sum(
      papers_batched$retraction_year_first == 2023L &
        papers_batched$batch_type == "mega",
      na.rm = TRUE
    )
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  overall_summary,
  file.path(audit_table_dir, "batch_typology_summary.csv")
)

family_rows <- list()
for (type in type_order) {
  subset <- papers_batched[batch_type == type]
  for (family in family_columns) {
    hits <- sum(subset[[family]] %in% TRUE)
    ci <- wilson_ci(hits, nrow(subset))
    family_rows[[length(family_rows) + 1L]] <- data.frame(
      batch_type = type,
      batch_type_zh = batch_type_labels[[type]],
      analysis_family = family,
      family_zh = family_labels[[family]],
      main_family = family %in% main_family_columns,
      papers = nrow(subset),
      papers_with_family = hits,
      share = hits / nrow(subset),
      ci_low = ci[[1L]],
      ci_high = ci[[2L]],
      stringsAsFactors = FALSE
    )
  }
}
family_composition <- data.table::rbindlist(family_rows)
write_csv_utf8(
  as.data.frame(family_composition),
  file.path(audit_table_dir, "batch_typology_family_composition.csv")
)

lag_rows <- lapply(type_order, function(type) {
  subset <- papers_batched[batch_type == type]
  valid <- subset$lag_days[
    !is.na(subset$lag_days) & subset$lag_days >= 0
  ]
  data.frame(
    batch_type = type,
    batch_type_zh = batch_type_labels[[type]],
    papers = nrow(subset),
    valid_lag = length(valid),
    negative_lag = sum(subset$lag_days < 0, na.rm = TRUE),
    missing_lag = sum(is.na(subset$lag_days)),
    median_days = stats::median(valid),
    q1_days = unname(stats::quantile(valid, 0.25)),
    q3_days = unname(stats::quantile(valid, 0.75)),
    p90_days = unname(stats::quantile(valid, 0.90)),
    share_within_1y = mean(valid <= 365.25),
    share_over_3y = mean(valid > 3 * 365.25),
    stringsAsFactors = FALSE
  )
})
lag_summary <- data.table::rbindlist(lag_rows)
write_csv_utf8(
  as.data.frame(lag_summary),
  file.path(audit_table_dir, "batch_typology_lag_summary.csv")
)

papers_batched[, team_category := cut(
  team_size,
  breaks = c(0L, 1L, 3L, 6L, Inf),
  labels = team_levels,
  right = TRUE
)]
team_distribution <- papers_batched[
  !is.na(team_category),
  .(papers = .N),
  by = .(batch_type, team_category)
]
team_distribution[, share := papers / sum(papers), by = batch_type]
team_distribution[, batch_type_zh := batch_type_labels[as.character(batch_type)]]
write_csv_utf8(
  as.data.frame(team_distribution),
  file.path(audit_table_dir, "batch_typology_team_distribution.csv")
)

team_summary <- papers_batched[
  !is.na(team_size),
  .(
    papers = .N,
    median_team_size = as.numeric(stats::median(team_size)),
    mean_team_size = mean(team_size),
    share_single_author = mean(team_size == 1L),
    share_team_7plus = mean(team_size >= 7L)
  ),
  by = batch_type
]
team_summary[, batch_type_zh := batch_type_labels[as.character(batch_type)]]
write_csv_utf8(
  as.data.frame(team_summary),
  file.path(audit_table_dir, "batch_typology_team_summary.csv")
)

publisher_rows <- lapply(type_order, function(type) {
  subset <- papers_batched[batch_type == type]
  shares <- sort(
    table(subset$publisher) / nrow(subset),
    decreasing = TRUE
  )
  data.frame(
    batch_type = type,
    batch_type_zh = batch_type_labels[[type]],
    papers = nrow(subset),
    publishers = length(shares),
    top_publisher = names(shares)[[1L]],
    top_publisher_share = unname(shares[[1L]]),
    top3_share = sum(unname(shares[seq_len(min(3L, length(shares)))])),
    hhi = sum(unname(shares)^2),
    stringsAsFactors = FALSE
  )
})
publisher_structure <- data.table::rbindlist(publisher_rows)
write_csv_utf8(
  as.data.frame(publisher_structure),
  file.path(audit_table_dir, "batch_typology_publisher_structure.csv")
)

top_publishers <- papers_batched[
  ,
  .(
    papers = .N,
    mega_papers = sum(batch_type == "mega"),
    mega_share = mean(batch_type == "mega")
  ),
  by = publisher
]
data.table::setorder(top_publishers, -mega_papers, -papers)
top_publishers <- top_publishers[seq_len(min(15L, nrow(top_publishers)))]
write_csv_utf8(
  as.data.frame(top_publishers),
  file.path(audit_table_dir, "batch_typology_publisher_top.csv")
)

year_type <- papers_batched[, .(papers = .N), by = .(
  retraction_year = retraction_year_first,
  batch_type
)]
year_type <- year_type[!is.na(retraction_year)]
data.table::setorder(year_type, retraction_year, batch_type)
write_csv_utf8(
  as.data.frame(year_type),
  file.path(audit_table_dir, "batch_typology_year_composition.csv")
)

test_rows <- list()
for (family in main_family_columns) {
  contingency <- table(
    papers_batched$batch_type,
    papers_batched[[family]] %in% TRUE
  )
  suppressWarnings({
    test <- stats::chisq.test(contingency)
  })
  test_rows[[length(test_rows) + 1L]] <- data.frame(
    test = paste0("chisq_", family),
    statistic = unname(test$statistic),
    df = unname(test$parameter),
    p_value = test$p.value,
    note = "批次类型与该原因族标记的独立性；描述性检验，未校正。",
    stringsAsFactors = FALSE
  )
}
valid_lag <- papers_batched[!is.na(lag_days) & lag_days >= 0]
lag_test <- stats::kruskal.test(lag_days ~ batch_type, data = valid_lag)
test_rows[[length(test_rows) + 1L]] <- data.frame(
  test = "kruskal_lag_days",
  statistic = unname(lag_test$statistic),
  df = unname(lag_test$parameter),
  p_value = lag_test$p.value,
  note = "撤稿时滞（非负有效值）的批次类型差异；描述性检验。",
  stringsAsFactors = FALSE
)
valid_team <- papers_batched[!is.na(team_size)]
team_test <- stats::kruskal.test(team_size ~ batch_type, data = valid_team)
test_rows[[length(test_rows) + 1L]] <- data.frame(
  test = "kruskal_team_size",
  statistic = unname(team_test$statistic),
  df = unname(team_test$parameter),
  p_value = team_test$p.value,
  note = "团队人数的批次类型差异；描述性检验。",
  stringsAsFactors = FALSE
)
tests_table <- data.table::rbindlist(test_rows)
write_csv_utf8(
  as.data.frame(tests_table),
  file.path(audit_table_dir, "batch_typology_tests.csv")
)

sensitivity_rows <- list()
scenarios <- list(
  same_day_t10 = list(window = 1L, threshold = 10L, label = "同日，阈值 10（主口径）"),
  same_day_t5 = list(window = 1L, threshold = 5L, label = "同日，阈值 5"),
  same_day_t20 = list(window = 1L, threshold = 20L, label = "同日，阈值 20"),
  window3_t10 = list(window = 3L, threshold = 10L, label = "3 日窗口，阈值 10")
)
for (scenario in names(scenarios)) {
  spec <- scenarios[[scenario]]
  result <- classify_batches(papers, spec$window, spec$threshold)
  result[, batch_type := factor(batch_type, levels = type_order)]
  mega <- result[batch_type == "mega"]
  mega_lag <- mega$lag_days[!is.na(mega$lag_days) & mega$lag_days >= 0]
  sensitivity_rows[[scenario]] <- data.frame(
    scenario = scenario,
    label = spec$label,
    window_days = spec$window,
    megathreshold = spec$threshold,
    batches = data.table::uniqueN(result$batch_key),
    mega_batches = data.table::uniqueN(
      result$batch_key[result$batch_type == "mega"]
    ),
    mega_papers = nrow(mega),
    mega_paper_share = nrow(mega) / nrow(result),
    mega_median_lag_days = if (length(mega_lag) > 0L) {
      stats::median(mega_lag)
    } else {
      NA_real_
    },
    mega_median_team_size = stats::median(mega$team_size, na.rm = TRUE),
    mega_share_publication_process = mean(
      mega$family_publication_process %in% TRUE
    ),
    mega_share_image_integrity = mean(
      mega$family_image_integrity %in% TRUE
    ),
    stringsAsFactors = FALSE
  )
}
sensitivity_table <- data.table::rbindlist(sensitivity_rows)
write_csv_utf8(
  as.data.frame(sensitivity_table),
  file.path(audit_table_dir, "batch_typology_sensitivity.csv")
)

period_rows <- list()
periods <- list(
  excluding_2023 = papers_batched[retraction_year_first != 2023L],
  only_2023 = papers_batched[retraction_year_first == 2023L]
)
for (period in names(periods)) {
  period_papers <- periods[[period]]
  for (type in type_order) {
    subset <- period_papers[batch_type == type]
    valid <- subset$lag_days[
      !is.na(subset$lag_days) & subset$lag_days >= 0
    ]
    period_rows[[length(period_rows) + 1L]] <- data.frame(
      period = period,
      batch_type = type,
      batch_type_zh = batch_type_labels[[type]],
      papers = nrow(subset),
      share_publication_process = mean(
        subset$family_publication_process %in% TRUE
      ),
      share_image_integrity = mean(
        subset$family_image_integrity %in% TRUE
      ),
      share_plagiarism_authorship = mean(
        subset$family_plagiarism_authorship %in% TRUE
      ),
      median_lag_days = if (length(valid) > 0L) {
        as.numeric(stats::median(valid))
      } else {
        NA_real_
      },
      median_team_size = as.numeric(stats::median(
        subset$team_size,
        na.rm = TRUE
      )),
      publishers = data.table::uniqueN(subset$publisher),
      stringsAsFactors = FALSE
    )
  }
}
period_table <- data.table::rbindlist(period_rows)
write_csv_utf8(
  as.data.frame(period_table),
  file.path(audit_table_dir, "batch_typology_period_comparison.csv")
)

source_caption <- paste(
  "数据：中国大陆主分析样本 24,974 篇（OpenAlex 冻结版本，2026-12-03）；",
  "批次定义为同一出版社同一撤稿通知日。描述性关联，不表示机构或个人责任。"
)

size_bins <- c("1 篇", "2–4 篇", "5–9 篇", "10–19 篇", "20–49 篇",
  "50–99 篇", "100–199 篇", "200 篇及以上")
batch_level[, size_bin := cut(
  papers,
  breaks = c(0L, 1L, 4L, 9L, 19L, 49L, 99L, 199L, Inf),
  labels = size_bins,
  right = TRUE
)]
size_counts <- batch_level[, .(batches = .N), by = size_bin]
size_counts[, size_bin := factor(size_bin, levels = size_bins)]
size_counts[, group := ifelse(
  size_bin == "1 篇",
  "单篇通知",
  ifelse(size_bin %in% c("2–4 篇", "5–9 篇"), "小规模批次", "大规模批次")
)]
size_counts[, group := factor(group, levels = batch_type_levels)]
size_papers <- batch_level[, .(
  papers = sum(papers)
), by = size_bin]
size_counts <- merge(size_counts, size_papers, by = "size_bin", all.x = TRUE)
size_counts[is.na(papers), papers := 0L]
size_counts[, `:=`(
  batch_share = batches / sum(batches),
  paper_share = papers / sum(papers)
)]
size_data_path <- file.path(
  audit_table_dir,
  "批次规模分布_data.csv"
)
write_csv_utf8(as.data.frame(size_counts), size_data_path)
size_long <- data.table::rbindlist(list(
  size_counts[, .(
    size_bin,
    series = "批次数",
    share = -batch_share
  )],
  size_counts[, .(
    size_bin,
    series = "论文数",
    share = paper_share
  )]
), use.names = TRUE)
size_long[, series := factor(series, levels = c("批次数", "论文数"))]
message("building size_plot <-"); size_series_colors <- c(
  "批次数" = palette_d[["secondary"]],
  "论文数" = palette_d[["primary"]]
)
size_title <- "批次规模：批次数与论文量反向集中"
size_subtitle <- sprintf(
  "单篇占批次的 %s，仅占论文的 %s；大规模批次相反。",
  percent(size_counts[size_bin == "1 篇", batch_share], accuracy = 1),
  percent(size_counts[size_bin == "1 篇", paper_share], accuracy = 1)
)
size_x_title <- "占比"
size_plot <- ggplot(
  size_long,
  aes(y = size_bin, x = share, fill = series)
) +
  geom_col(width = 0.62) +
  geom_vline(xintercept = 0, color = ink_color, linewidth = 0.55) +
  geom_text(
    data = size_counts,
    aes(
      y = size_bin,
      x = -batch_share - 0.012,
      label = percent(batch_share, accuracy = 1)
    ),
    inherit.aes = FALSE,
    hjust = 1,
    size = 2.3,
    family = "SimHei",
    color = ink_color
  ) +
  geom_text(
    data = size_counts,
    aes(
      y = size_bin,
      x = paper_share + 0.012,
      label = percent(paper_share, accuracy = 1)
    ),
    inherit.aes = FALSE,
    hjust = 0,
    size = 2.3,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(values = size_series_colors) +
  scale_x_continuous(
    limits = c(-0.82, 0.82),
    breaks = seq(-0.6, 0.6, 0.2),
    labels = function(x) percent(abs(x), accuracy = 1),
    expand = c(0, 0)
  ) +
  labs(
    title = size_title,
    subtitle = size_subtitle,
    x = size_x_title,
    y = NULL,
    fill = NULL,
    caption = source_caption
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    panel.grid.major.x = element_line(
      color = grid_color,
      linewidth = 0.25
    )
  )
size_paths <- save_batch_figure(
  size_plot,
  "批次类型学/01_批次规模分布",
  height_mm = 95
)

year_type[, batch_type := factor(batch_type, levels = type_order)]
year_type[, batch_type_zh := factor(
  batch_type_labels[as.character(batch_type)],
  levels = batch_type_levels
)]
year_plot_data <- year_type[retraction_year >= 2010L & retraction_year <= 2025L]
year_plot_data <- data.table::dcast(
  year_plot_data,
  retraction_year ~ batch_type_zh,
  value.var = "papers",
  fill = 0L
)
year_plot_data <- data.table::melt(
  year_plot_data,
  id.vars = "retraction_year",
  variable.name = "batch_type_zh",
  value.name = "papers"
)
year_plot_data[, batch_type_zh := factor(
  batch_type_zh,
  levels = batch_type_levels
)]
year_totals <- year_plot_data[, .(total = sum(papers)), by = retraction_year]
year_plot_data <- merge(
  year_plot_data,
  year_totals,
  by = "retraction_year",
  all.x = TRUE
)
year_plot_data[, share := papers / total]
year_data_path <- file.path(
  audit_table_dir,
  "批次类型时间构成_data.csv"
)
write_csv_utf8(as.data.frame(year_plot_data), year_data_path)
message("building year_plot <-"); year_plot <- ggplot(
  year_plot_data,
  aes(
    x = retraction_year,
    y = share,
    fill = batch_type_zh
  )
) +
  geom_area(
    aes(group = batch_type_zh),
    position = "stack",
    alpha = 0.92
  ) +
  geom_vline(
    xintercept = 2023,
    linetype = "dashed",
    color = "#7F7A73",
    linewidth = 0.4
  ) +
  geom_text(
    data = unique(year_plot_data[
      retraction_year %in% c(2014, 2018, 2023),
      .(retraction_year, total)
    ]),
    aes(x = retraction_year, y = 1.055, label = comma(total)),
    inherit.aes = FALSE,
    size = 2.5,
    family = "SimHei",
    color = ink_color
  ) +
  annotate(
    "text",
    x = 2023.2,
    y = 0.93,
    label = "2023",
    hjust = 0,
    size = 2.4,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = batch_type_colors,
    breaks = batch_type_levels,
    limits = batch_type_levels
  ) +
  scale_y_continuous(
    labels = percent_format(accuracy = 1),
    limits = c(0, 1.12),
    breaks = seq(0, 1, 0.25),
    expand = c(0, 0)
  ) +
  scale_x_continuous(
    breaks = seq(2012, 2024, 2),
    expand = c(0, 0)
  ) +
  labs(
    title = "批次类型的年度构成",
    subtitle = sprintf(
      "各撤稿通知年份的论文构成；图顶数字为该年论文数（%d–%d）",
      min(year_plot_data$retraction_year),
      max(year_plot_data$retraction_year)
    ),
    x = "撤稿通知年份",
    y = "论文占比",
    fill = NULL,
    caption = source_caption
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left"
  )
year_paths <- save_batch_figure(
  year_plot,
  "批次类型学/02_批次类型时间构成",
  height_mm = 100
)

family_plot_data <- family_composition[
  main_family == TRUE &
    batch_type %in% type_order
]
family_plot_data[, batch_type_zh := factor(
  batch_type_labels[batch_type],
  levels = batch_type_levels
)]
family_plot_data[, family_zh := factor(
  family_zh,
  levels = rev(unname(family_labels[main_family_columns]))
)]
family_span <- family_plot_data[, .(
  xmin = min(share),
  xmax = max(share)
), by = family_zh]
family_data_path <- file.path(
  audit_table_dir,
  "批次类型原因族构成_data.csv"
)
write_csv_utf8(as.data.frame(family_plot_data), family_data_path)
message("building family_plot <-"); family_plot <- ggplot(
  family_plot_data,
  aes(x = share, y = family_zh)
) +
  geom_segment(
    data = family_span,
    aes(x = xmin, xend = xmax, y = family_zh, yend = family_zh),
    inherit.aes = FALSE,
    color = "#C9C3B9",
    linewidth = 0.7
  ) +
  geom_linerange(
    aes(
      xmin = ci_low,
      xmax = ci_high,
      color = batch_type_zh
    ),
    position = position_dodge(width = 0.45),
    linewidth = 0.6
  ) +
  geom_point(
    aes(
      fill = batch_type_zh,
      color = batch_type_zh
    ),
    position = position_dodge(width = 0.45),
    shape = 21,
    size = 2.6,
    stroke = 0.4
  ) +
  scale_fill_manual(
    values = batch_type_colors,
    breaks = batch_type_levels,
    limits = batch_type_levels
  ) +
  scale_color_manual(
    values = batch_type_colors,
    breaks = batch_type_levels,
    limits = batch_type_levels
  ) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    expand = expansion(mult = c(0, 0.16))
  ) +
  labs(
    title = "批次类型的原因族构成",
    subtitle = "原因族为多标签，同一论文可计入多个族；误差线为 95% Wilson 区间",
    x = "该类型论文中带此原因族的占比",
    y = NULL,
    color = NULL,
    fill = NULL,
    caption = source_caption
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left"
  )
family_paths <- save_batch_figure(family_plot, "批次类型学/03_批次类型原因族构成", height_mm = 90)

raincloud_polygon <- function(values, group_y, group_id, height = 0.38) {
  values <- values[is.finite(values)]
  density_object <- stats::density(values, adjust = 1.1, n = 256)
  scaled <- density_object$y / max(density_object$y) * height
  data.table::data.table(
    group = group_id,
    x = c(density_object$x, rev(density_object$x)),
    y = c(group_y + scaled, rep(group_y, length(density_object$x)))
  )
}

raincloud_boxes <- function(dt, value_column) {
  data.table::rbindlist(lapply(
    levels(dt$batch_type_zh),
    function(group_name) {
      values <- dt[batch_type_zh == group_name, get(value_column)]
      quartiles <- stats::quantile(
        values,
        c(0.25, 0.5, 0.75),
        na.rm = TRUE
      )
      iqr <- quartiles[[3L]] - quartiles[[1L]]
      lo <- min(values[values >= quartiles[[1L]] - 1.5 * iqr])
      hi <- max(values[values <= quartiles[[3L]] + 1.5 * iqr])
      data.table::data.table(
        batch_type_zh = group_name,
        y = as.numeric(dt[batch_type_zh == group_name, batch_type_zh][[1L]]),
        q1 = quartiles[[1L]],
        med = quartiles[[2L]],
        q3 = quartiles[[3L]],
        lo = lo,
        hi = hi,
        n = length(values)
      )
    }
  ))
}

lag_plot_data <- papers_batched[
  !is.na(lag_years) & lag_years >= 0 & lag_years <= 16
]
lag_plot_data[, batch_type_zh := factor(
  batch_type_labels[as.character(batch_type)],
  levels = rev(batch_type_levels)
)]
lag_annotation <- lag_plot_data[, .(
  n = .N,
  median_years = stats::median(lag_years)
), by = batch_type_zh]
lag_annotation[, label := sprintf(
  "中位 %.1f 年（n=%s）",
  median_years,
  comma(n)
)]
lag_plot_data[, y := as.numeric(batch_type_zh)]
lag_polygons <- data.table::rbindlist(lapply(
  levels(lag_plot_data$batch_type_zh),
  function(group_name) {
    raincloud_polygon(
      lag_plot_data[batch_type_zh == group_name, lag_years],
      as.numeric(lag_plot_data[
        batch_type_zh == group_name,
        batch_type_zh
      ][[1L]]),
      group_name
    )
  }
), use.names = TRUE)
lag_boxes <- raincloud_boxes(lag_plot_data, "lag_years")
lag_data_path <- file.path(
  audit_table_dir,
  "批次类型撤稿时滞_data.csv"
)
write_csv_utf8(
  as.data.frame(lag_plot_data[, .(
    batch_type_zh,
    lag_days,
    lag_years
  )]),
  lag_data_path
)
# Fixed seed keeps jitter positions stable across reruns.
set.seed(20261206)
message("building lag_plot <-"); lag_plot <- ggplot() +
  geom_polygon(
    data = lag_polygons,
    aes(x = x, y = y, group = group, fill = group),
    alpha = 0.55,
    color = NA
  ) +
  geom_segment(
    data = lag_boxes,
    aes(x = lo, xend = hi, y = y, yend = y),
    color = "#6B6F6A",
    linewidth = 0.35
  ) +
  geom_segment(
    data = lag_boxes,
    aes(x = q1, xend = q3, y = y, yend = y),
    color = "#B9B3A9",
    linewidth = 2.8
  ) +
  geom_segment(
    data = lag_boxes,
    aes(x = med, xend = med, y = y - 0.09, yend = y + 0.09),
    color = ink_color,
    linewidth = 0.55
  ) +
  geom_jitter(
    data = lag_plot_data,
    aes(x = lag_years, y = y - 0.18, color = batch_type_zh),
    height = 0.05,
    width = 0,
    size = 0.28,
    alpha = 0.08,
    show.legend = FALSE
  ) +
  geom_text(
    data = lag_annotation,
    aes(
      x = 15.7,
      y = as.numeric(batch_type_zh),
      label = label
    ),
    inherit.aes = FALSE,
    hjust = 1,
    size = 2.2,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(
    values = batch_type_colors,
    breaks = batch_type_levels,
    limits = batch_type_levels
  ) +
  scale_color_manual(
    values = batch_type_colors,
    breaks = batch_type_levels,
    limits = batch_type_levels,
    guide = "none"
  ) +
  scale_x_continuous(
    breaks = seq(0, 15, 3),
    expand = expansion(mult = c(0, 0.01))
  ) +
  scale_y_continuous(
    limits = c(0.35, 3.65),
    breaks = seq_len(length(levels(lag_plot_data$batch_type_zh))),
    labels = levels(lag_plot_data$batch_type_zh),
    expand = c(0, 0)
  ) +
  labs(
    title = "批次类型的撤稿时滞",
    subtitle = "撤稿通知日减原论文发表日；密度、箱线与批次点同时展示",
    x = "撤稿时滞（年）",
    y = NULL,
    fill = NULL,
    caption = paste(
      "仅含非负有效时滞；长尾截断于 16 年，完整分布见后备数据。",
      source_caption
    )
  ) +
  batch_theme() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    panel.grid.major.y = element_blank()
  )
lag_paths <- save_batch_figure(
  lag_plot,
  "批次类型学/04_批次类型撤稿时滞",
  height_mm = 90
)

team_plot_data <- papers_batched[
  !is.na(team_size),
  .(
    batch_type_zh = factor(
      batch_type_labels[as.character(batch_type)],
      levels = rev(batch_type_levels)
    ),
    team_size
  )
]
team_plot_data[, `:=`(
  y = as.numeric(batch_type_zh),
  log_team = log1p(team_size)
)]
ridge_polygon <- function(values, group_y, group_id, height = 0.82) {
  density_object <- stats::density(
    log1p(values),
    adjust = 1.15,
    n = 256
  )
  scaled <- density_object$y / max(density_object$y) * height
  data.table::data.table(
    group = group_id,
    x = expm1(density_object$x),
    y = group_y + scaled
  )
}
team_polygons <- data.table::rbindlist(lapply(
  levels(team_plot_data$batch_type_zh),
  function(group_name) {
    ridge_polygon(
      team_plot_data[batch_type_zh == group_name, team_size],
      as.numeric(team_plot_data[
        batch_type_zh == group_name,
        batch_type_zh
      ][[1L]]),
      group_name
    )
  }
), use.names = TRUE)
team_medians <- team_plot_data[, .(
  med = stats::median(team_size),
  n = .N
), by = batch_type_zh]
team_medians[, `:=`(
  y = as.numeric(batch_type_zh),
  label = sprintf("中位 %.0f 人（n=%s）", med, comma(n))
)]
team_data_path <- file.path(
  audit_table_dir,
  "批次类型团队规模_分布_data.csv"
)
write_csv_utf8(
  as.data.frame(team_plot_data[, .(
    batch_type_zh,
    team_size
  )]),
  team_data_path
)
message("building team_plot <-"); team_plot <- ggplot() +
  geom_polygon(
    data = team_polygons,
    aes(x = x, y = y, group = group, fill = group),
    alpha = 0.82,
    color = NA
  ) +
  geom_segment(
    data = team_medians,
    aes(x = med, xend = med, y = y, yend = y + 0.42),
    color = ink_color,
    linewidth = 0.6
  ) +
  geom_text(
    data = team_medians,
    aes(
      x = med,
      y = y + 0.47,
      label = label
    ),
    hjust = 0,
    size = 2.2,
    family = "SimHei",
    color = ink_color
  ) +
  scale_fill_manual(values = batch_type_colors) +
  scale_x_continuous(
    trans = scales::log1p_trans(),
    breaks = c(1, 2, 5, 10, 20, 50),
    labels = scales::comma,
    expand = expansion(mult = c(0.01, 0.08))
  ) +
  scale_y_continuous(
    limits = c(0.75, 4.25),
    breaks = seq_len(length(levels(team_plot_data$batch_type_zh))),
    labels = levels(team_plot_data$batch_type_zh),
    expand = c(0, 0)
  ) +
  labs(
    title = "团队规模：大规模批次更小",
    subtitle = "逐篇团队人数；横轴为 log10(x+1)，密度按批次类型分层",
    x = "团队人数（人）",
    y = NULL,
    fill = NULL,
    caption = source_caption
  ) +
  batch_theme() +
  theme(
    legend.position = "none",
    panel.grid.major.y = element_blank()
  )
team_paths <- save_batch_figure(
  team_plot,
  "批次类型学/05_批次类型团队规模",
  height_mm = 90
)

figure_records <- list(
  list(
    figure_id = "01_批次规模分布",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
    question = "同社同日撤稿通知的批次有多大、如何分布？",
    denominator = sprintf(
      "%s 个批次、%s 篇论文",
      comma(nrow(batch_level)),
      comma(nrow(papers_batched))
    ),
    source_tables = c(
      "data/outputs/audits/tables/batch_typology_batches.csv",
      "data/outputs/audits/tables/batch_typology_type_summary.csv"
    ),
    missing_rule = sprintf(
      "%s 篇缺撤稿通知日期，未进入批次分类。",
      missing_retraction_dates
    ),
    script = "R/29_batch_typology.R",
    table_fallback = project_relative_path(size_data_path),
    data_sha256 = sha256_canonical_file(size_data_path),
    alt_text = "蝶状条形图：各规模分箱的批次数占比与论文数占比，展示单篇多批次、大规模多论文的反向集中。",
    outputs = lapply(size_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "02_批次类型时间构成",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
    question = "大规模批次在撤稿通知时间上如何变化？",
    denominator = "2010–2025 年撤稿通知的论文",
    source_tables = c(
      "data/outputs/audits/tables/batch_typology_year_composition.csv"
    ),
    missing_rule = "仅展示 2010–2025 年；其余年份保留在数据表。",
    script = "R/29_batch_typology.R",
    table_fallback = project_relative_path(year_data_path),
    data_sha256 = sha256_canonical_file(year_data_path),
    alt_text = "年度堆叠面积图：大规模批次、小规模批次与单篇通知的论文占比，2023 年用虚线标出。",
    outputs = lapply(year_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "03_批次类型原因族构成",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
    question = "不同批次类型的原因族构成是否不同？",
    denominator = "三类批次类型的论文数",
    source_tables = c(
      "data/outputs/audits/tables/batch_typology_family_composition.csv"
    ),
    missing_rule = "原因族为多标签；占比分母为该类型论文数，不作互斥份额解释。",
    script = "R/29_batch_typology.R",
    table_fallback = project_relative_path(family_data_path),
    data_sha256 = sha256_canonical_file(family_data_path),
    alt_text = "三类型点区间图：三类批次中出版流程、图像完整性与剽窃/署名的占比及 Wilson 区间。",
    outputs = lapply(family_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "04_批次类型撤稿时滞",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝）",
    question = "大规模批次是否对应更长或更短的撤稿时滞？",
    denominator = "非负有效时滞的论文",
    source_tables = c(
      "data/outputs/audits/tables/batch_typology_lag_summary.csv"
    ),
    missing_rule = "负值与缺失时滞不进入箱线；长尾截断于 16 年。",
    script = "R/29_batch_typology.R",
    table_fallback = project_relative_path(lag_data_path),
    data_sha256 = sha256_canonical_file(lag_data_path),
    alt_text = "云雨图：三类批次的撤稿时滞密度、箱线与批次点，标出中位数。",
    outputs = lapply(lag_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "05_批次类型团队规模",
    palette = "D 柔彩（丁香紫/青瓷/雾蓝/藕粉）",
    question = "不同批次类型的论文团队规模构成如何？",
    denominator = "作者人数非缺失的论文",
    source_tables = c(
      "data/outputs/audits/tables/batch_typology_team_distribution.csv"
    ),
    missing_rule = sprintf(
      "%s 篇缺作者人数，未计入占比。",
      missing_team
    ),
    script = "R/29_batch_typology.R",
    table_fallback = project_relative_path(team_data_path),
    data_sha256 = sha256_canonical_file(team_data_path),
    alt_text = "山脊图：三类批次论文的团队人数密度分层，横轴为 log1p 刻度。",
    outputs = lapply(team_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "batch_typology_figures_metadata.json")
)
write_audit_manifest()
message("Batch typology analysis completed.")
