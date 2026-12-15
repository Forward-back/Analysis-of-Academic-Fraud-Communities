#!/usr/bin/env Rscript

# Deep robustness analyses for the within-publisher/year batch contrast:
# alternative batch definitions, publisher leave-one-out, batch-size
# dose-response, and journal composition decomposition. Tables only.

source("R/00_setup.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(data.table)
  library(lmtest)
  library(sandwich)
})

panel_path <- file.path(
  processed_dir,
  "p0",
  "openalex_mainland_accepted_paper_panel.rds"
)
labels_path <- file.path(
  audit_table_dir,
  "batch_typology_paper_labels.csv"
)
if (!file.exists(panel_path) || !file.exists(labels_path)) {
  stop("Missing panel or batch labels.")
}

panel <- data.table::as.data.table(readRDS(panel_path))
labels <- data.table::fread(labels_path, encoding = "UTF-8")

assert_columns(
  panel,
  c(
    "paper_key",
    "publisher",
    "journal",
    "retraction_first_date",
    "original_paper_date_first",
    "original_paper_year_first",
    "retraction_year_first",
    "n_notification_records",
    "n_authorships",
    "family_publication_process",
    "family_image_integrity",
    "family_plagiarism_authorship"
  ),
  "mainland paper panel"
)
assert_columns(
  labels,
  c("paper_key", "batch_key", "batch_papers", "batch_type"),
  "batch typology labels"
)

family_columns <- c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)
family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)

papers <- panel[, c(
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
  publisher = data.table::fifelse(
    is.na(publisher) | publisher == "",
    "出版社未知",
    publisher
  ),
  journal = data.table::fifelse(
    is.na(journal) | journal == "",
    "期刊未知",
    journal
  ),
  retraction_date = as.Date(retraction_first_date),
  original_date = as.Date(original_paper_date_first),
  retraction_year = as.integer(retraction_year_first),
  team_size = as.integer(n_authorships)
)]
papers[, lag_days := as.numeric(retraction_date - original_date)]
papers[, (family_columns) := lapply(
  .SD,
  function(value) as.integer(value %in% TRUE)
), .SDcols = family_columns]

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
  working[, batch_year := as.integer(format(
    min(retraction_date),
    "%Y"
  )), by = batch_key]
  working[, batch_type := data.table::fcase(
    batch_papers >= mega_threshold, "mega",
    batch_papers >= 2L, "small",
    default = "singleton"
  )]
  working
}

build_support <- function(batched) {
  paper_counts <- batched[, .(
    papers = data.table::uniqueN(paper_key)
  ), by = .(publisher, batch_year, batch_type)]
  batch_counts <- unique(batched[, .(
    publisher,
    batch_year,
    batch_type,
    batch_key
  )])[, .(
    batches = .N
  ), by = .(publisher, batch_year, batch_type)]
  counts <- merge(
    paper_counts,
    batch_counts,
    by = c("publisher", "batch_year", "batch_type"),
    all = TRUE
  )
  counts[is.na(counts)] <- 0L
  wide <- data.table::dcast(
    counts,
    publisher + batch_year ~ batch_type,
    value.var = c("papers", "batches"),
    fill = 0L
  )
  for (column in c(
    "papers_mega",
    "papers_small",
    "papers_singleton",
    "batches_mega",
    "batches_small",
    "batches_singleton"
  )) {
    if (!column %in% names(wide)) {
      wide[, (column) := 0L]
    }
  }
  wide[, eligible_primary :=
    publisher != "出版社未知" &
      papers_mega >= 20L &
      papers_singleton >= 20L &
      batches_mega >= 5L &
      batches_singleton >= 5L]
  wide
}

attach_support <- function(batched, support) {
  merged <- merge(
    batched,
    support[, .(publisher, batch_year, eligible_primary)],
    by = c("publisher", "batch_year"),
    all.x = TRUE,
    sort = FALSE
  )
  merged[is.na(eligible_primary), eligible_primary := FALSE]
  merged
}

fit_lpm_row <- function(
    data,
    outcome,
    rhs,
    term,
    scenario,
    model = "lpm",
    label = NA_character_) {
  if (nrow(data) < 20L ||
      data.table::uniqueN(data[[outcome]]) < 2L) {
    return(NULL)
  }
  formula <- stats::as.formula(paste(
    outcome,
    "~",
    paste(rhs, collapse = " + ")
  ))
  fit <- tryCatch(
    stats::lm(formula, data = data),
    error = function(error) NULL
  )
  if (is.null(fit)) {
    return(NULL)
  }
  vc <- tryCatch(
    sandwich::vcovCL(fit, cluster = data$batch_key, type = "HC1"),
    error = function(error) NULL
  )
  if (is.null(vc)) {
    return(NULL)
  }
  coefficient_table <- lmtest::coeftest(fit, vcov. = vc)
  if (!term %in% rownames(coefficient_table)) {
    return(NULL)
  }
  estimate <- coefficient_table[term, 1L]
  standard_error <- coefficient_table[term, 2L]
  data.table::data.table(
    scenario = scenario,
    model = model,
    label = label,
    family = outcome,
    term = term,
    estimate_pp = estimate * 100,
    ci_low_pp = (estimate - 1.959964 * standard_error) * 100,
    ci_high_pp = (estimate + 1.959964 * standard_error) * 100,
    p_value = coefficient_table[term, 4L],
    n_papers = nrow(data),
    n_batches = data.table::uniqueN(data$batch_key),
    n_publishers = data.table::uniqueN(data$publisher),
    n_strata = data.table::uniqueN(data$stratum),
    n_journals = data.table::uniqueN(data$journal),
    mega_papers = sum(data$mega == 1L),
    singleton_papers = sum(data$mega == 0L),
    events_mega = sum(data[[outcome]][data$mega == 1L], na.rm = TRUE),
    events_singleton =
      sum(data[[outcome]][data$mega == 0L], na.rm = TRUE)
  )
}

# 1. Alternative batch definitions -------------------------------------------

definitions <- list(
  same_day_t10 = list(
    window = 1L,
    threshold = 10L,
    label = "同日，阈值 10（主口径）"
  ),
  same_day_t5 = list(
    window = 1L,
    threshold = 5L,
    label = "同日，阈值 5"
  ),
  same_day_t20 = list(
    window = 1L,
    threshold = 20L,
    label = "同日，阈值 20"
  ),
  window3_t10 = list(
    window = 3L,
    threshold = 10L,
    label = "同社 3 日窗口，阈值 10"
  )
)

definition_rows <- list()
definition_samples <- list()
for (definition_id in names(definitions)) {
  definition <- definitions[[definition_id]]
  batched <- classify_batches(
    papers,
    definition$window,
    definition$threshold
  )
  support <- build_support(batched)
  batched <- attach_support(batched, support)
  sample <- batched[
    eligible_primary %in% TRUE &
      batch_type %in% c("mega", "singleton")
  ]
  sample[, `:=`(
    mega = as.integer(batch_type == "mega"),
    small = 0L,
    stratum = paste(publisher, batch_year, sep = "|")
  )]
  definition_samples[[definition_id]] <- sample
  if (definition_id == "same_day_t10") {
    if (nrow(sample) != 2280L ||
        data.table::uniqueN(sample$batch_key) != 611L ||
        data.table::uniqueN(sample$stratum) != 10L) {
      stop("Main batch definition does not reproduce the frozen sample.")
    }
  }
  for (family in family_columns) {
    row <- fit_lpm_row(
      data = sample,
      outcome = family,
      rhs = c("mega", "factor(stratum)"),
      term = "mega",
      scenario = definition_id,
      model = "lpm_publisher_year_fe",
      label = definition$label
    )
    if (!is.null(row)) {
      row$definition = definition_id
      row$definition_label = definition$label
      row$window_days = definition$window
      row$mega_threshold = definition$threshold
      row$eligible_strata = sum(support$eligible_primary)
      row$all_strata = nrow(support)
      definition_rows[[length(definition_rows) + 1L]] <- row
    }
  }
}
definition_summary <- data.table::rbindlist(
  definition_rows,
  fill = TRUE
)
data.table::setcolorder(
  definition_summary,
  c(
    "definition",
    "definition_label",
    "family",
    "estimate_pp",
    "ci_low_pp",
    "ci_high_pp",
    "p_value",
    "n_papers",
    "n_batches",
    "n_publishers",
    "n_strata",
    "eligible_strata",
    "all_strata",
    "window_days",
    "mega_threshold",
    "model",
    "term"
  )
)
write_csv_utf8(
  as.data.frame(definition_summary),
  file.path(
    audit_table_dir,
    "batch_within_publisher_batch_definitions.csv"
  )
)

primary <- definition_samples[["same_day_t10"]]
primary <- merge(
  primary,
  labels[, .(paper_key, main_batch_key = batch_key)],
  by = "paper_key",
  all.x = TRUE,
  sort = FALSE
)

# 2. Publisher leave-one-out -------------------------------------------------

loo_rows <- list()
publishers <- sort(unique(primary$publisher), method = "radix")
for (excluded in c("全样本", publishers)) {
  loo_data <- if (excluded == "全样本") {
    primary
  } else {
    primary[publisher != excluded]
  }
  if (data.table::uniqueN(loo_data$mega) < 2L) {
    next
  }
  for (family in family_columns) {
    row <- fit_lpm_row(
      data = loo_data,
      outcome = family,
      rhs = c("mega", "factor(stratum)"),
      term = "mega",
      scenario = "leave_one_publisher_out",
      model = "lpm_publisher_year_fe",
      label = excluded
    )
    if (!is.null(row)) {
      row$publisher_excluded = excluded
      row$remaining_publishers = data.table::uniqueN(
        loo_data$publisher
      )
      loo_rows[[length(loo_rows) + 1L]] <- row
    }
  }
}
loo_summary <- data.table::rbindlist(loo_rows, fill = TRUE)
data.table::setcolorder(
  loo_summary,
  c(
    "publisher_excluded",
    "family",
    "estimate_pp",
    "ci_low_pp",
    "ci_high_pp",
    "p_value",
    "n_papers",
    "n_batches",
    "n_publishers",
    "remaining_publishers",
    "n_strata",
    "mega_papers",
    "singleton_papers",
    "model"
  )
)
write_csv_utf8(
  as.data.frame(loo_summary),
  file.path(
    audit_table_dir,
    "batch_within_publisher_leave_one_publisher_out.csv"
  )
)

# 3. Batch-size dose-response ------------------------------------------------

dose_data <- definition_samples[["same_day_t10"]]
support_main <- build_support(
  classify_batches(papers, 1L, 10L)
)
dose_data <- attach_support(
  classify_batches(papers, 1L, 10L),
  support_main
)
dose_data <- dose_data[
  eligible_primary %in% TRUE &
    batch_type %in% c("mega", "small", "singleton")
]
dose_data[, `:=`(
  mega = as.integer(batch_type == "mega"),
  small = as.integer(batch_type == "small"),
  stratum = paste(publisher, batch_year, sep = "|"),
  size_cat = data.table::fcase(
    batch_papers == 1L, "1",
    batch_papers <= 4L, "2-4",
    batch_papers <= 9L, "5-9",
    batch_papers <= 19L, "10-19",
    default = "20+"
  ),
  log2_batch = log2(batch_papers)
)]
size_levels <- c("1", "2-4", "5-9", "10-19", "20+")
dose_data[, size_cat := factor(size_cat, levels = size_levels)]
dose_dummies <- c(
  "2-4" = "size_2_4",
  "5-9" = "size_5_9",
  "10-19" = "size_10_19",
  "20+" = "size_20plus"
)
for (level in names(dose_dummies)) {
  dose_data[, (dose_dummies[[level]]) := as.integer(size_cat == level)]
}

dose_rows <- list()
for (family in family_columns) {
  category_rhs <- c(unname(dose_dummies), "factor(stratum)")
  for (level in names(dose_dummies)) {
    row <- fit_lpm_row(
      data = dose_data,
      outcome = family,
      rhs = category_rhs,
      term = dose_dummies[[level]],
      scenario = "dose_category",
      model = "lpm_size_category",
      label = level
    )
    if (!is.null(row)) {
      row$size_category = level
      dose_rows[[length(dose_rows) + 1L]] <- row
    }
  }
  trend_row <- fit_lpm_row(
    data = dose_data,
    outcome = family,
    rhs = c("log2_batch", "factor(stratum)"),
    term = "log2_batch",
    scenario = "dose_trend",
    model = "lpm_log2_batch_size",
    label = "每翻倍"
  )
  if (!is.null(trend_row)) {
    trend_row$size_category = "trend"
    dose_rows[[length(dose_rows) + 1L]] <- trend_row
  }
}
dose_summary <- data.table::rbindlist(dose_rows, fill = TRUE)
data.table::setcolorder(
  dose_summary,
  c(
    "scenario",
    "size_category",
    "family",
    "estimate_pp",
    "ci_low_pp",
    "ci_high_pp",
    "p_value",
    "n_papers",
    "n_batches",
    "n_publishers",
    "n_strata",
    "mega_papers",
    "singleton_papers",
    "model",
    "term"
  )
)
write_csv_utf8(
  as.data.frame(dose_summary),
  file.path(
    audit_table_dir,
    "batch_within_publisher_dose_response.csv"
  )
)

# 4. Journal composition decomposition --------------------------------------

primary_journal <- primary
journal_flags <- primary_journal[, .(
  has_mega = any(mega == 1L),
  has_singleton = any(mega == 0L)
), by = journal][has_mega & has_singleton]
journal_data <- primary_journal[journal %in% journal_flags$journal]

journal_rows <- list()
for (family in family_columns) {
  full_row <- fit_lpm_row(
    data = primary_journal,
    outcome = family,
    rhs = c("mega", "factor(stratum)"),
    term = "mega",
    scenario = "full_primary",
    model = "lpm_publisher_year_fe",
    label = "全样本，出版社×年 FE"
  )
  subset_row <- fit_lpm_row(
    data = journal_data,
    outcome = family,
    rhs = c("mega", "factor(stratum)"),
    term = "mega",
    scenario = "journal_overlap_subset",
    model = "lpm_publisher_year_fe",
    label = "期刊重叠子集，出版社×年 FE"
  )
  journal_fe_row <- fit_lpm_row(
    data = journal_data,
    outcome = family,
    rhs = c("mega", "factor(journal)", "factor(retraction_year)"),
    term = "mega",
    scenario = "journal_overlap_fe",
    model = "lpm_journal_fe",
    label = "期刊重叠子集，期刊 FE + 年 FE"
  )
  journal_rows <- c(
    journal_rows,
    list(full_row, subset_row, journal_fe_row)
  )
}
journal_summary <- data.table::rbindlist(
  Filter(Negate(is.null), journal_rows),
  fill = TRUE
)
journal_summary[, `:=`(
  change_from_full_pp = estimate_pp - estimate_pp[
    scenario == "full_primary"
  ][1L],
  change_from_subset_pp = estimate_pp - estimate_pp[
    scenario == "journal_overlap_subset"
  ][1L]
), by = family]
data.table::setcolorder(
  journal_summary,
  c(
    "scenario",
    "label",
    "family",
    "estimate_pp",
    "ci_low_pp",
    "ci_high_pp",
    "p_value",
    "change_from_full_pp",
    "change_from_subset_pp",
    "n_papers",
    "n_batches",
    "n_publishers",
    "n_strata",
    "n_journals",
    "mega_papers",
    "singleton_papers",
    "model",
    "term"
  )
)
write_csv_utf8(
  as.data.frame(journal_summary),
  file.path(
    audit_table_dir,
    "batch_within_publisher_journal_decomposition.csv"
  )
)

journal_counts <- primary_journal[
  journal %in% journal_flags$journal,
  .(
    papers = .N,
    mega_papers = sum(mega == 1L),
    singleton_papers = sum(mega == 0L),
    batches = data.table::uniqueN(batch_key)
  ),
  by = journal
][order(-papers)]
write_csv_utf8(
  as.data.frame(journal_counts),
  file.path(
    audit_table_dir,
    "batch_within_publisher_journal_overlap_counts.csv"
  )
)

write_audit_manifest()
message(
  "Deep within-publisher models completed: ",
  nrow(definition_summary),
  " definition rows, ",
  nrow(loo_summary),
  " leave-one-out rows, ",
  nrow(dose_summary),
  " dose rows, ",
  nrow(journal_summary),
  " journal rows."
)
