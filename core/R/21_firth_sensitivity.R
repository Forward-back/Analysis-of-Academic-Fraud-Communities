#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/paper_model_utils.R", encoding = "UTF-8")
source("R/lib/optimization_analysis.R", encoding = "UTF-8")

if (!requireNamespace("survival", quietly = TRUE)) {
  stop("Package 'survival' is required.")
}
has_firth_logistic <- requireNamespace("logistf", quietly = TRUE)
suppressPackageStartupMessages(library(survival))

family_columns <- c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)
main_outcomes <- c(
  "cross_tier",
  "domestic_cross_province",
  "international",
  "positive_distance"
)

panel <- readRDS(file.path(
  processed_dir,
  "p1",
  "analysis_paper_panel.rds"
))$paper_panel
strata_effects <- utils::read.csv(
  file.path(audit_table_dir, "p1c_team_size_strata_effects.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE
)
assert_columns(
  strata_effects,
  c(
    "model_type",
    "analysis_family",
    "outcome",
    "team_size_bin",
    "effect_stability"
  ),
  "team-size strata effects"
)

unstable <- unique(strata_effects[
  strata_effects$effect_stability != "stable",
  c("analysis_family", "outcome", "team_size_bin"),
  drop = FALSE
])
unstable <- unstable[
  unstable$analysis_family %in% family_columns &
    unstable$outcome %in% main_outcomes,
  ,
  drop = FALSE
]

extract_fit <- function(fit, method, family, outcome, level, data, warnings = "") {
  if (inherits(fit, "error")) {
    return(data.frame(
      analysis_family = family,
      outcome = outcome,
      team_size_bin = level,
      sensitivity_method = method,
      cases = sum(data$is_retraction %in% TRUE),
      controls = sum(!data$is_retraction %in% TRUE),
      match_groups = length(unique(data$match_group)),
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      status = "error",
      warnings = conditionMessage(fit),
      stringsAsFactors = FALSE
    ))
  }
  coefficient <- if ("is_retractionTRUE" %in% rownames(
    summary(fit)$coefficients
  )) {
    paper_extract_coefficient(
      summary(fit)$coefficients,
      "is_retractionTRUE"
    )
  } else {
    data.frame(
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      stringsAsFactors = FALSE
    )
  }
  warning_text <- paste(warnings, collapse = " | ")
  unstable <- !is.finite(coefficient$estimate) ||
    !is.finite(coefficient$std_error) ||
    !is.finite(coefficient$effect_ratio) ||
    !is.finite(coefficient$ci_low) ||
    !is.finite(coefficient$ci_high) ||
    coefficient$std_error >= 1 ||
    abs(coefficient$estimate) >= 5 ||
    grepl(
      "did not converge|infinite|out of iterations|ran out|singular",
      warning_text,
      ignore.case = TRUE
    )
  data.frame(
    analysis_family = family,
    outcome = outcome,
    team_size_bin = level,
    sensitivity_method = method,
    cases = sum(data$is_retraction %in% TRUE),
    controls = sum(!data$is_retraction %in% TRUE),
    match_groups = length(unique(data$match_group)),
    coefficient,
    status = if (unstable) "unstable_or_separation" else "ok",
    warnings = warning_text,
    stringsAsFactors = FALSE
  )
}

extract_firth_logistic <- function(fit, family, outcome, level, data, warnings = "") {
  if (inherits(fit, "error")) {
    return(data.frame(
      analysis_family = family,
      outcome = outcome,
      team_size_bin = level,
      sensitivity_method = "firth_logistic_match_fixed",
      cases = sum(data$is_retraction %in% TRUE),
      controls = sum(!data$is_retraction %in% TRUE),
      match_groups = length(unique(data$match_group)),
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      status = "error",
      warnings = conditionMessage(fit),
      stringsAsFactors = FALSE
    ))
  }
  coefficient_names <- names(stats::coef(fit))
  coefficient <- if ("is_retractionTRUE" %in% coefficient_names) {
    data.frame(
      estimate = unname(stats::coef(fit)[["is_retractionTRUE"]]),
      std_error = sqrt(unname(stats::vcov(fit)["is_retractionTRUE", "is_retractionTRUE"])),
      effect_ratio = exp(unname(stats::coef(fit)[["is_retractionTRUE"]])),
      ci_low = exp(unname(fit$ci.lower[["is_retractionTRUE"]])),
      ci_high = exp(unname(fit$ci.upper[["is_retractionTRUE"]])),
      p_value = unname(fit$prob[["is_retractionTRUE"]]),
      stringsAsFactors = FALSE
    )
  } else {
    data.frame(
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      stringsAsFactors = FALSE
    )
  }
  warning_text <- paste(warnings, collapse = " | ")
  data.frame(
    analysis_family = family,
    outcome = outcome,
    team_size_bin = level,
    sensitivity_method = "firth_logistic_match_fixed",
    cases = sum(data$is_retraction %in% TRUE),
    controls = sum(!data$is_retraction %in% TRUE),
    match_groups = length(unique(data$match_group)),
    coefficient,
    status = if (all(is.finite(unlist(coefficient)))) {
      "ok"
    } else {
      "unstable_or_separation"
    },
    warnings = warning_text,
    stringsAsFactors = FALSE
  )
}

fit_with_warnings <- function(expression) {
  warnings <- character()
  result <- withCallingHandlers(
    tryCatch(force(expression), error = function(error) error),
    warning = function(warning) {
      warnings <<- c(warnings, conditionMessage(warning))
      invokeRestart("muffleWarning")
    }
  )
  list(model = result, warnings = unique(warnings))
}

result_rows <- list()
for (index in seq_len(nrow(unstable))) {
  family <- unstable$analysis_family[[index]]
  outcome <- unstable$outcome[[index]]
  level <- unstable$team_size_bin[[index]]

  structural_data <- optimization_prepare_family_data(
    panel,
    family,
    require_institution = TRUE
  )
  model_data <- structural_data[
    !is.na(structural_data[[outcome]]) &
      structural_data$team_size_bin == level,
    ,
    drop = FALSE
  ]
  model_data$model_outcome <- as.integer(model_data[[outcome]])

  exact <- fit_with_warnings(
    survival::clogit(
      model_outcome ~ is_retraction + strata(match_group),
      data = model_data,
      method = "exact"
    )
  )
  exact_row <- extract_fit(
    exact$model,
    "exact_conditional",
    family,
    outcome,
    level,
    model_data,
    exact$warnings
  )
  result_rows[[length(result_rows) + 1L]] <- exact_row

  approximate <- fit_with_warnings(
    survival::clogit(
      model_outcome ~ is_retraction + strata(match_group),
      data = model_data,
      method = "efron"
    )
  )
  approximate_row <- extract_fit(
    approximate$model,
    "approximate_conditional",
    family,
    outcome,
    level,
    model_data,
    approximate$warnings
  )
  result_rows[[length(result_rows) + 1L]] <- approximate_row

  if (has_firth_logistic) {
    firth_data <- model_data
    firth_data$match_group <- factor(firth_data$match_group)
    firth <- fit_with_warnings(
      logistf::logistf(
        model_outcome ~ is_retraction + match_group,
        data = firth_data,
        pl = TRUE,
        firth = TRUE
      )
    )
    result_rows[[length(result_rows) + 1L]] <- extract_firth_logistic(
      firth$model,
      family,
      outcome,
      level,
      firth_data,
      firth$warnings
    )
  }
}

results <- data.table::rbindlist(result_rows, fill = TRUE)
results$bh_fdr <- NA_real_
for (group in split(
  seq_len(nrow(results)),
  interaction(
    results$analysis_family,
    results$outcome,
    results$sensitivity_method,
    drop = TRUE
  )
)) {
  valid <- group[is.finite(results$p_value[group])]
  if (length(valid) > 0L) {
    results$bh_fdr[valid] <- stats::p.adjust(
      results$p_value[valid],
      method = "BH"
    )
  }
}

write_csv_utf8(
  as.data.frame(results),
  file.path(audit_table_dir, "p1c_unstable_strata_exact_firth.csv")
)

summary_rows <- data.frame(
  metric = c(
    "unstable_strata_targets",
    "exact_ok",
    "exact_error",
    "exact_unstable",
    "approximate_ok",
    "approximate_unstable",
    "firth_logistic_available",
    "firth_logistic_ok",
    "firth_logistic_error",
    "firth_logistic_unstable"
  ),
  value = c(
    nrow(unstable),
    sum(results$sensitivity_method == "exact_conditional" &
      results$status == "ok"),
    sum(results$sensitivity_method == "exact_conditional" &
      results$status == "error"),
    sum(results$sensitivity_method == "exact_conditional" &
      results$status == "unstable_or_separation"),
    sum(results$sensitivity_method == "approximate_conditional" &
      results$status == "ok"),
    sum(results$sensitivity_method == "approximate_conditional" &
      results$status == "unstable_or_separation"),
    as.integer(has_firth_logistic),
    sum(results$sensitivity_method == "firth_logistic_match_fixed" &
      results$status == "ok"),
    sum(results$sensitivity_method == "firth_logistic_match_fixed" &
      results$status == "error"),
    sum(results$sensitivity_method == "firth_logistic_match_fixed" &
      results$status == "unstable_or_separation")
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  summary_rows,
  file.path(audit_table_dir, "p1c_unstable_strata_exact_firth_summary.csv")
)

write_audit_manifest()
message("Exact conditional sensitivity for unstable strata completed.")
