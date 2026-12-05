#!/usr/bin/env Rscript

# Within-publisher/year batch contrasts under ADR 0012.
# Tables only; figures are generated only after a separate alignment step.

source("R/00_setup.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(data.table)
  library(lmtest)
  library(MASS)
  library(quantreg)
  library(sandwich)
})

support_path <- file.path(
  audit_table_dir,
  "batch_within_publisher_year_support.csv"
)
labels_path <- file.path(
  audit_table_dir,
  "batch_typology_paper_labels.csv"
)
panel_path <- file.path(
  processed_dir,
  "p0",
  "openalex_mainland_accepted_paper_panel.rds"
)
for (path in c(support_path, labels_path, panel_path)) {
  if (!file.exists(path)) {
    stop("Missing input: ", path)
  }
}

support <- data.table::fread(support_path, encoding = "UTF-8")
labels <- data.table::fread(labels_path, encoding = "UTF-8")
panel <- data.table::as.data.table(readRDS(panel_path))

assert_columns(
  support,
  c(
    "publisher",
    "retraction_year",
    "eligible_primary",
    "eligible_sensitivity"
  ),
  "within-publisher support matrix"
)
assert_columns(
  labels,
  c(
    "paper_key",
    "publisher",
    "retraction_date",
    "retraction_year",
    "batch_key",
    "batch_papers",
    "batch_type"
  ),
  "batch typology paper labels"
)
assert_columns(
  panel,
  c(
    "paper_key",
    "journal",
    "n_authorships",
    "original_paper_date_first",
    "original_paper_year_first",
    "funders_present",
    "awards_present",
    "family_publication_process",
    "family_image_integrity",
    "family_plagiarism_authorship"
  ),
  "mainland paper panel"
)

panel_columns <- c(
  "paper_key",
  "journal",
  "n_authorships",
  "original_paper_date_first",
  "original_paper_year_first",
  "funders_present",
  "awards_present",
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)
panel_small <- panel[, panel_columns, with = FALSE]
if (anyDuplicated(panel_small$paper_key)) {
  stop("Paper panel has duplicate paper_key values.")
}
if (anyDuplicated(labels$paper_key)) {
  stop("Batch labels have duplicate paper_key values.")
}

papers <- merge(
  labels,
  panel_small,
  by = "paper_key",
  all.x = TRUE,
  sort = FALSE
)
if (nrow(papers) != nrow(labels)) {
  stop("Paper label merge changed the row count.")
}

papers[, `:=`(
  publisher = ifelse(
    is.na(publisher) | publisher == "",
    "出版社未知",
    publisher
  ),
  batch_type = factor(batch_type, levels = c("mega", "small", "singleton")),
  retraction_year = as.integer(retraction_year),
  team_size = as.integer(n_authorships),
  lag_days = as.numeric(
    as.Date(retraction_date) - as.Date(original_paper_date_first)
  ),
  funder_any = as.integer(funders_present %in% TRUE),
  award_any = as.integer(awards_present %in% TRUE),
  family_publication_process = as.integer(family_publication_process %in% TRUE),
  family_image_integrity = as.integer(family_image_integrity %in% TRUE),
  family_plagiarism_authorship =
    as.integer(family_plagiarism_authorship %in% TRUE)
)]
papers[, mega := as.integer(batch_type == "mega")]
papers[, small := as.integer(batch_type == "small")]
papers[, stratum := paste(publisher, retraction_year, sep = "|")]

papers <- merge(
  papers,
  support[, .(
    publisher,
    retraction_year,
    eligible_primary,
    eligible_sensitivity
  )],
  by = c("publisher", "retraction_year"),
  all.x = TRUE,
  sort = FALSE
)
papers[is.na(eligible_primary), eligible_primary := FALSE]
papers[is.na(eligible_sensitivity), eligible_sensitivity := FALSE]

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

primary <- papers[
  eligible_primary %in% TRUE & batch_type %in% c("mega", "singleton")
]

if (nrow(primary) == 0L) {
  stop("No papers meet the primary support rule.")
}

cluster_count <- function(data) {
  data.table::uniqueN(data$batch_key)
}

extract_model_row <- function(
    fit,
    term,
    data,
    outcome,
    scenario,
    model,
    status = "estimated") {
  vc <- tryCatch(
    sandwich::vcovCL(fit, cluster = data$batch_key, type = "HC1"),
    error = function(error) NULL
  )
  if (is.null(vc)) {
    return(data.frame(
      scenario = scenario,
      model = model,
      family = outcome,
      term = term,
      estimate = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      n_papers = nrow(data),
      n_mega_papers = sum(data$mega == 1L),
      n_singleton_papers = sum(data$mega == 0L),
      n_batches = cluster_count(data),
      n_mega_batches = data.table::uniqueN(data$batch_key[data$mega == 1L]),
      n_singleton_batches =
        data.table::uniqueN(data$batch_key[data$mega == 0L]),
      n_publishers = data.table::uniqueN(data$publisher),
      n_strata = data.table::uniqueN(data$stratum),
      events_mega = sum(data[[outcome]][data$mega == 1L], na.rm = TRUE),
      events_singleton = sum(data[[outcome]][data$mega == 0L], na.rm = TRUE),
      status = status,
      stringsAsFactors = FALSE
    ))
  }
  coefficient_table <- lmtest::coeftest(fit, vcov. = vc)
  if (!term %in% rownames(coefficient_table)) {
    return(data.frame(
      scenario = scenario,
      model = model,
      family = outcome,
      term = term,
      estimate = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      n_papers = nrow(data),
      n_mega_papers = sum(data$mega == 1L),
      n_singleton_papers = sum(data$mega == 0L),
      n_batches = cluster_count(data),
      n_mega_batches = data.table::uniqueN(data$batch_key[data$mega == 1L]),
      n_singleton_batches =
        data.table::uniqueN(data$batch_key[data$mega == 0L]),
      n_publishers = data.table::uniqueN(data$publisher),
      n_strata = data.table::uniqueN(data$stratum),
      events_mega = sum(data[[outcome]][data$mega == 1L], na.rm = TRUE),
      events_singleton = sum(data[[outcome]][data$mega == 0L], na.rm = TRUE),
      status = "term_not_estimable",
      stringsAsFactors = FALSE
    ))
  }
  estimate <- coefficient_table[term, 1L]
  standard_error <- coefficient_table[term, 2L]
  p_value <- coefficient_table[term, 4L]
  data.frame(
    scenario = scenario,
    model = model,
    family = outcome,
    term = term,
    estimate = estimate,
    ci_low = estimate - 1.959964 * standard_error,
    ci_high = estimate + 1.959964 * standard_error,
    p_value = p_value,
    n_papers = nrow(data),
    n_mega_papers = sum(data$mega == 1L),
    n_singleton_papers = sum(data$mega == 0L),
    n_batches = cluster_count(data),
    n_mega_batches = data.table::uniqueN(data$batch_key[data$mega == 1L]),
    n_singleton_batches =
      data.table::uniqueN(data$batch_key[data$mega == 0L]),
    n_publishers = data.table::uniqueN(data$publisher),
    n_strata = data.table::uniqueN(data$stratum),
    events_mega = sum(data[[outcome]][data$mega == 1L], na.rm = TRUE),
    events_singleton = sum(data[[outcome]][data$mega == 0L], na.rm = TRUE),
    status = status,
    stringsAsFactors = FALSE
  )
}

fit_lpm <- function(
    data,
    outcome,
    scenario,
    model = "lpm_publisher_year_fe",
    extra_rhs = NULL,
    fe = "stratum") {
  if (nrow(data) < 20L || data.table::uniqueN(data[[outcome]]) < 2L) {
    return(NULL)
  }
  rhs_parts <- c("mega", extra_rhs)
  if (!is.null(fe) && data.table::uniqueN(data[[fe]]) > 1L) {
    rhs_parts <- c(rhs_parts, paste0("factor(", fe, ")"))
  }
  formula <- stats::as.formula(
    paste(outcome, "~", paste(rhs_parts, collapse = " + "))
  )
  fit <- tryCatch(
    stats::lm(formula, data = data),
    error = function(error) NULL
  )
  if (is.null(fit)) {
    return(data.frame(
      scenario = scenario,
      model = model,
      family = outcome,
      term = "mega",
      estimate = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      n_papers = nrow(data),
      n_mega_papers = sum(data$mega == 1L),
      n_singleton_papers = sum(data$mega == 0L),
      n_batches = cluster_count(data),
      n_mega_batches = data.table::uniqueN(data$batch_key[data$mega == 1L]),
      n_singleton_batches =
        data.table::uniqueN(data$batch_key[data$mega == 0L]),
      n_publishers = data.table::uniqueN(data$publisher),
      n_strata = data.table::uniqueN(data$stratum),
      events_mega = sum(data[[outcome]][data$mega == 1L], na.rm = TRUE),
      events_singleton = sum(data[[outcome]][data$mega == 0L], na.rm = TRUE),
      status = "model_failed",
      stringsAsFactors = FALSE
    ))
  }
  extract_model_row(
    fit = fit,
    term = "mega",
    data = data,
    outcome = outcome,
    scenario = scenario,
    model = model
  )
}

model_rows <- list()
logit_rows <- list()
for (family in family_columns) {
  model_rows[[length(model_rows) + 1L]] <- fit_lpm(
    data = primary,
    outcome = family,
    scenario = "primary"
  )
  model_rows[[length(model_rows) + 1L]] <- fit_lpm(
    data = primary,
    outcome = family,
    scenario = "primary_original_year_fe",
    model = "lpm_original_year_fe",
    extra_rhs = "factor(original_paper_year_first)",
    fe = "stratum"
  )
  logit_fit <- tryCatch(
    stats::glm(
      stats::as.formula(paste0(family, " ~ mega + factor(stratum)")),
      data = primary,
      family = stats::binomial()
    ),
    error = function(error) NULL,
    warning = function(warning) NULL
  )
  if (!is.null(logit_fit)) {
    logit_row <- extract_model_row(
      fit = logit_fit,
      term = "mega",
      data = primary,
      outcome = family,
      scenario = "primary",
      model = "logit_publisher_year_fe"
    )
    logit_row$estimate <- exp(logit_row$estimate)
    logit_row$ci_low <- exp(logit_row$ci_low)
    logit_row$ci_high <- exp(logit_row$ci_high)
    logit_row$separation_flag <- !is.na(logit_row$estimate) &
      (logit_row$estimate > 10 | logit_row$estimate < 0.1)
    logit_rows[[length(logit_rows) + 1L]] <- logit_row
  }
}

relaxed <- papers[
  eligible_sensitivity %in% TRUE & batch_type %in% c("mega", "singleton")
]
exclude_2023 <- primary[retraction_year != 2023L]
exclude_2025 <- primary[retraction_year != 2025L]
include_small <- papers[
  eligible_primary %in% TRUE & batch_type %in% c("mega", "small", "singleton")
]

for (scenario in c("relaxed_support", "exclude_2023", "exclude_2025")) {
  scenario_data <- switch(
    scenario,
    relaxed_support = relaxed,
    exclude_2023 = exclude_2023,
    exclude_2025 = exclude_2025
  )
  for (family in family_columns) {
    model_rows[[length(model_rows) + 1L]] <- fit_lpm(
      data = scenario_data,
      outcome = family,
      scenario = scenario
    )
  }
}

for (family in family_columns) {
  include_data <- include_small
  if (nrow(include_data) == 0L ||
      data.table::uniqueN(include_data[[family]]) < 2L) {
    next
  }
  fit <- tryCatch(
    stats::lm(
      stats::as.formula(
        paste0(
          family,
          " ~ mega + small + factor(stratum)"
        )
      ),
      data = include_data
    ),
    error = function(error) NULL
  )
  if (is.null(fit)) {
    next
  }
  for (term in c("mega", "small")) {
    model_rows[[length(model_rows) + 1L]] <- extract_model_row(
      fit = fit,
      term = term,
      data = include_data,
      outcome = family,
      scenario = "include_small",
      model = "lpm_three_level"
    )
  }
}

journal_overlap <- primary[, .(
  has_mega = any(mega == 1L),
  has_singleton = any(mega == 0L)
), by = journal][has_mega & has_singleton]
journal_primary <- primary[journal %in% journal_overlap$journal]
for (family in family_columns) {
  model_rows[[length(model_rows) + 1L]] <- fit_lpm(
    data = journal_primary,
    outcome = family,
    scenario = "journal_overlap_fe",
    model = "lpm_journal_fe",
    extra_rhs = "factor(journal) + factor(retraction_year)",
    fe = NULL
  )
}

model_summary <- data.table::rbindlist(
  Filter(Negate(is.null), model_rows),
  fill = TRUE
)
if (nrow(model_summary) == 0L) {
  stop("No estimable within-publisher models.")
}
model_summary[, estimate_per100 := estimate * 100]
model_summary[, ci_low_per100 := ci_low * 100]
model_summary[, ci_high_per100 := ci_high * 100]
data.table::setorder(
  model_summary,
  scenario,
  family,
  model
)
write_csv_utf8(
  as.data.frame(model_summary),
  file.path(audit_table_dir, "batch_within_publisher_models.csv")
)

logit_summary <- data.table::rbindlist(
  Filter(Negate(is.null), logit_rows),
  fill = TRUE
)
if (nrow(logit_summary) > 0L) {
  data.table::setorder(logit_summary, family)
}
write_csv_utf8(
  as.data.frame(logit_summary),
  file.path(audit_table_dir, "batch_within_publisher_logit.csv")
)

publisher_rows <- list()
for (publisher_name in sort(unique(primary$publisher))) {
  publisher_data <- primary[publisher == publisher_name]
  if (nrow(publisher_data) < 40L) {
    next
  }
  for (family in family_columns) {
    row <- fit_lpm(
      data = publisher_data,
      outcome = family,
      scenario = "primary_by_publisher",
      model = "lpm_year_fe",
      fe = "retraction_year"
    )
    if (!is.null(row)) {
      row$publisher <- publisher_name
      publisher_rows[[length(publisher_rows) + 1L]] <- row
    }
  }
}
publisher_summary <- data.table::rbindlist(
  Filter(Negate(is.null), publisher_rows),
  fill = TRUE
)
if (nrow(publisher_summary) > 0L) {
  data.table::setcolorder(
    publisher_summary,
    c("publisher", setdiff(names(publisher_summary), "publisher"))
  )
  data.table::setorder(publisher_summary, family, publisher)
}
write_csv_utf8(
  as.data.frame(publisher_summary),
  file.path(audit_table_dir, "batch_within_publisher_by_publisher.csv")
)

batch_level <- primary[, .(
  publisher = publisher[[1L]],
  retraction_year = retraction_year[[1L]],
  batch_type = as.character(batch_type[[1L]]),
  papers = .N,
  share_publication_process = mean(family_publication_process),
  share_image_integrity = mean(family_image_integrity),
  share_plagiarism_authorship = mean(family_plagiarism_authorship),
  median_team_size = as.numeric(stats::median(team_size, na.rm = TRUE)),
  median_lag_days = as.numeric(stats::median(
    lag_days[lag_days >= 0],
    na.rm = TRUE
  )),
  share_funder_any = mean(funder_any, na.rm = TRUE),
  share_award_any = mean(award_any, na.rm = TRUE)
), by = batch_key]
data.table::setorder(batch_level, batch_type, -papers, publisher)
write_csv_utf8(
  as.data.frame(batch_level),
  file.path(audit_table_dir, "batch_within_publisher_batch_level.csv")
)

batch_type_summary <- batch_level[, .(
  batches = .N,
  papers = sum(papers),
  median_batch_papers = as.numeric(stats::median(papers)),
  batch_equal_share_publication_process =
    mean(share_publication_process, na.rm = TRUE),
  batch_equal_share_image_integrity =
    mean(share_image_integrity, na.rm = TRUE),
  batch_equal_share_plagiarism_authorship =
    mean(share_plagiarism_authorship, na.rm = TRUE),
  paper_weighted_share_publication_process =
    stats::weighted.mean(share_publication_process, papers, na.rm = TRUE),
  paper_weighted_share_image_integrity =
    stats::weighted.mean(share_image_integrity, papers, na.rm = TRUE),
  paper_weighted_share_plagiarism_authorship =
    stats::weighted.mean(share_plagiarism_authorship, papers, na.rm = TRUE),
  median_team_size = as.numeric(stats::median(median_team_size, na.rm = TRUE)),
  median_lag_days = as.numeric(stats::median(median_lag_days, na.rm = TRUE))
), by = batch_type]
write_csv_utf8(
  as.data.frame(batch_type_summary),
  file.path(audit_table_dir, "batch_within_publisher_batch_type_summary.csv")
)

batch_model_data <- batch_level[batch_type %in% c("mega", "singleton")]
batch_model_data[, mega := as.integer(batch_type == "mega")]
batch_model_data[, stratum := paste(publisher, retraction_year, sep = "|")]

batch_model_rows <- list()
for (outcome in c(
  "share_publication_process",
  "share_image_integrity",
  "share_plagiarism_authorship"
)) {
  if (nrow(batch_model_data) < 20L ||
      data.table::uniqueN(batch_model_data[[outcome]]) < 2L) {
    next
  }
  fit <- tryCatch(
    stats::lm(
      stats::as.formula(paste0(outcome, " ~ mega + factor(stratum)")),
      data = batch_model_data
    ),
    error = function(error) NULL
  )
  if (is.null(fit)) {
    next
  }
  vc <- tryCatch(
    sandwich::vcovHC(fit, type = "HC1"),
    error = function(error) NULL
  )
  if (is.null(vc)) {
    next
  }
  coefficient_table <- lmtest::coeftest(fit, vcov. = vc)
  estimate <- coefficient_table["mega", 1L]
  standard_error <- coefficient_table["mega", 2L]
  batch_model_rows[[length(batch_model_rows) + 1L]] <- data.frame(
    outcome = outcome,
    model = "batch_level_equal_weight",
    estimate = estimate,
    ci_low = estimate - 1.959964 * standard_error,
    ci_high = estimate + 1.959964 * standard_error,
    p_value = coefficient_table["mega", 4L],
    batches = nrow(batch_model_data),
    mega_batches = sum(batch_model_data$mega == 1L),
    singleton_batches = sum(batch_model_data$mega == 0L),
    n_publishers = data.table::uniqueN(batch_model_data$publisher),
    n_strata = data.table::uniqueN(batch_model_data$stratum),
    stringsAsFactors = FALSE
  )
}
batch_model_summary <- data.table::rbindlist(batch_model_rows, fill = TRUE)
if (nrow(batch_model_summary) > 0L) {
  batch_model_summary[, estimate_per100 := estimate * 100]
  batch_model_summary[, ci_low_per100 := ci_low * 100]
  batch_model_summary[, ci_high_per100 := ci_high * 100]
  data.table::setorder(batch_model_summary, outcome)
}
write_csv_utf8(
  as.data.frame(batch_model_summary),
  file.path(audit_table_dir, "batch_within_publisher_batch_level_models.csv")
)

secondary_rows <- list()
for (outcome in c("team_size", "lag_days", "funder_any", "award_any")) {
  if (outcome == "lag_days") {
    valid <- primary[!is.na(lag_days) & lag_days >= 0]
    if (nrow(valid) < 20L) next
    fit <- tryCatch(
      quantreg::rq(
        lag_days ~ mega + factor(stratum),
        data = valid,
        tau = 0.5
      ),
      error = function(error) NULL
    )
    if (is.null(fit)) next
    coefficient_table <- summary(fit, se = "nid")$coefficients
    estimate <- coefficient_table["mega", "Value"]
    standard_error <- coefficient_table["mega", "Std. Error"]
    secondary_rows[[length(secondary_rows) + 1L]] <- data.frame(
      outcome = outcome,
      model = "median_regression",
      estimate = estimate,
      ci_low = estimate - 1.959964 * standard_error,
      ci_high = estimate + 1.959964 * standard_error,
      p_value = coefficient_table["mega", "Pr(>|t|)"],
      n_papers = nrow(valid),
      n_batches = cluster_count(valid),
      n_publishers = data.table::uniqueN(valid$publisher),
      n_strata = data.table::uniqueN(valid$stratum),
      status = "estimated",
      stringsAsFactors = FALSE
    )
  } else {
    valid <- primary[!is.na(primary[[outcome]])]
    if (nrow(valid) < 20L) next
    if (outcome == "team_size") {
      fit <- tryCatch(
        MASS::glm.nb(
          team_size ~ mega + factor(stratum),
          data = valid
        ),
        error = function(error) NULL,
        warning = function(warning) NULL
      )
      if (is.null(fit)) next
      vc <- tryCatch(
        sandwich::vcovCL(fit, cluster = valid$batch_key, type = "HC1"),
        error = function(error) NULL
      )
      if (is.null(vc)) next
      coefficient_table <- lmtest::coeftest(fit, vcov. = vc)
      estimate <- coefficient_table["mega", 1L]
      standard_error <- coefficient_table["mega", 2L]
      secondary_rows[[length(secondary_rows) + 1L]] <- data.frame(
        outcome = outcome,
        model = "negative_binomial_irr",
        estimate = exp(estimate),
        ci_low = exp(estimate - 1.959964 * standard_error),
        ci_high = exp(estimate + 1.959964 * standard_error),
        p_value = coefficient_table["mega", 4L],
        n_papers = nrow(valid),
        n_batches = cluster_count(valid),
        n_publishers = data.table::uniqueN(valid$publisher),
        n_strata = data.table::uniqueN(valid$stratum),
        status = "estimated",
        stringsAsFactors = FALSE
      )
    } else {
      row <- fit_lpm(
        data = valid,
        outcome = outcome,
        scenario = "primary_secondary",
        model = "lpm_publisher_year_fe"
      )
      if (!is.null(row)) {
        row$outcome <- outcome
        secondary_rows[[length(secondary_rows) + 1L]] <- row
      }
    }
  }
}
secondary_summary <- data.table::rbindlist(
  Filter(Negate(is.null), secondary_rows),
  fill = TRUE
)
if (nrow(secondary_summary) > 0L) {
  secondary_summary[, effect_scale := data.table::fcase(
    model == "negative_binomial_irr", "ratio",
    model == "median_regression", "days",
    default = "risk_difference"
  )]
  secondary_summary[, estimate_per100 := data.table::fifelse(
    effect_scale == "risk_difference",
    estimate * 100,
    NA_real_
  )]
  secondary_summary[, ci_low_per100 := data.table::fifelse(
    effect_scale == "risk_difference",
    ci_low * 100,
    NA_real_
  )]
  secondary_summary[, ci_high_per100 := data.table::fifelse(
    effect_scale == "risk_difference",
    ci_high * 100,
    NA_real_
  )]
  data.table::setorder(secondary_summary, outcome, model)
}
write_csv_utf8(
  as.data.frame(secondary_summary),
  file.path(audit_table_dir, "batch_within_publisher_secondary.csv")
)

decision_rows <- list()
for (family_name in family_columns) {
  pooled <- model_summary[
    scenario == "primary" &
      model == "lpm_publisher_year_fe" &
      family == family_name &
      term == "mega"
  ]
  by_publisher <- publisher_summary[publisher_summary$family == family_name]
  if (nrow(pooled) == 0L) {
    decision_rows[[length(decision_rows) + 1L]] <- data.frame(
      family = family_name,
      pooled_estimate = NA_real_,
      pooled_ci_low = NA_real_,
      pooled_ci_high = NA_real_,
      pooled_ci_excludes_zero = FALSE,
      publisher_estimates = 0L,
      same_direction_publishers = 0L,
      same_direction_ci_publishers = 0L,
      decision = "support_failure",
      stringsAsFactors = FALSE
    )
    next
  }
  direction <- sign(pooled$estimate)
  same_direction <- by_publisher[
    sign(estimate) == direction & !is.na(estimate)
  ]
  same_direction_ci <- same_direction[
    (ci_low > 0 & ci_high > 0) | (ci_low < 0 & ci_high < 0)
  ]
  decision_rows[[length(decision_rows) + 1L]] <- data.frame(
    family = family_name,
    pooled_estimate = pooled$estimate,
    pooled_ci_low = pooled$ci_low,
    pooled_ci_high = pooled$ci_high,
    pooled_ci_excludes_zero =
      (pooled$ci_low > 0 & pooled$ci_high > 0) |
        (pooled$ci_low < 0 & pooled$ci_high < 0),
    publisher_estimates = nrow(by_publisher),
    same_direction_publishers = nrow(same_direction),
    same_direction_ci_publishers = nrow(same_direction_ci),
    decision = ifelse(
      ((pooled$ci_low > 0 & pooled$ci_high > 0) |
        (pooled$ci_low < 0 & pooled$ci_high < 0)) &
        nrow(same_direction_ci) >= 2L,
      "conditional_association_supported",
      "publisher_arrival_regime_not_distinguished"
    ),
    stringsAsFactors = FALSE
  )
}
decision <- data.table::rbindlist(decision_rows, fill = TRUE)
write_csv_utf8(
  as.data.frame(decision),
  file.path(audit_table_dir, "batch_within_publisher_decision.csv")
)

write_audit_manifest()

message(
  "Within-publisher models: ",
  nrow(primary),
  " papers, ",
  data.table::uniqueN(primary$batch_key),
  " batches, ",
  data.table::uniqueN(primary$publisher),
  " publishers."
)
