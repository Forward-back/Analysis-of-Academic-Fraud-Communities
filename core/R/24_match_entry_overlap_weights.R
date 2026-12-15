#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/paper_model_utils.R", encoding = "UTF-8")
source("R/lib/optimization_analysis.R", encoding = "UTF-8")

if (!requireNamespace("survival", quietly = TRUE)) {
  stop("Package 'survival' is required.")
}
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
case_audit <- readRDS(file.path(
  processed_dir,
  "p1",
  "analysis_samples.rds"
))$case_audit

case_panel <- as.data.frame(case_audit)
case_panel$paper_key <- as.character(case_panel$paper_key)
case_panel$match_group <- case_panel$paper_key
case_panel$team_size <- case_panel$n_unique_author_ids
case_panel$team_size[
  is.na(case_panel$team_size) | case_panel$team_size <= 0
] <- case_panel$n_authorships[
  is.na(case_panel$team_size) | case_panel$team_size <= 0
]
case_panel$publication_year <- case_panel$publication_year
case_panel$match_layer <- "unknown"
case_panel$is_retraction <- TRUE
case_panel$matched <- case_panel$controls_matched > 0L
case_panel <- case_panel[
  case_panel$control_eligible %in% TRUE,
  ,
  drop = FALSE
]
case_panel <- paper_prepare_covariates(case_panel)
case_panel$retraction_year <- factor(
  case_panel$retraction_year_first
)

model_columns <- c(
  "team_size_bin",
  "retraction_year",
  "publication_year_c",
  "publication_year_c2",
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship",
  "family_data_integrity",
  "family_research_ethics_compliance_narrow",
  "family_materials_methods_integrity_narrow",
  "family_error_control",
  "publisher_group",
  "field_group",
  "openalex_type"
)
model_data <- case_panel[
  stats::complete.cases(case_panel[, model_columns, drop = FALSE]),
  ,
  drop = FALSE
]
for (column in c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship",
  "family_data_integrity",
  "family_research_ethics_compliance_narrow",
  "family_materials_methods_integrity_narrow",
  "family_error_control"
)) {
  model_data[[column]] <- as.integer(model_data[[column]] %in% TRUE)
}

formula <- stats::as.formula(paste(
  "matched ~",
  paste(model_columns, collapse = " + ")
))
propensity_fit <- withCallingHandlers(
  tryCatch(
    stats::glm(
      formula,
      data = model_data,
      family = stats::binomial()
    ),
    error = function(error) error
  ),
  warning = function(warning) {
    invokeRestart("muffleWarning")
  }
)

if (inherits(propensity_fit, "error")) {
  stop(
    "Matching-entry propensity model failed: ",
    conditionMessage(propensity_fit)
  )
}

model_data$propensity <- stats::fitted(propensity_fit)
model_data$overlap_weight <- model_data$propensity *
  (1 - model_data$propensity)
model_data$iptw_weight <- ifelse(
  model_data$matched,
  1 / pmax(model_data$propensity, 1e-12),
  1 / pmax(1 - model_data$propensity, 1e-12)
)
model_data$overlap_weight_matched <- ifelse(
  model_data$matched,
  model_data$overlap_weight,
  NA_real_
)
matched_rows <- model_data[model_data$matched, , drop = FALSE]
unmatched_rows <- model_data[!model_data$matched, , drop = FALSE]

support_low <- max(
  min(matched_rows$propensity),
  min(unmatched_rows$propensity)
)
support_high <- min(
  max(matched_rows$propensity),
  max(unmatched_rows$propensity)
)
in_support <- model_data$propensity >= support_low &
  model_data$propensity <= support_high
matched_support <- matched_rows$propensity >= support_low &
  matched_rows$propensity <= support_high
unmatched_support <- unmatched_rows$propensity >= support_low &
  unmatched_rows$propensity <= support_high
overlap_weights_matched <- matched_rows$propensity *
  (1 - matched_rows$propensity)
overlap_weights_matched <- overlap_weights_matched /
  mean(overlap_weights_matched)
ess_overlap <- sum(overlap_weights_matched)^2 /
  sum(overlap_weights_matched^2)
max_weight <- max(overlap_weights_matched)
share_extreme <- mean(
  overlap_weights_matched > 10 |
    matched_rows$propensity < 0.01 |
    matched_rows$propensity > 0.99
)
positivity_ok <- mean(matched_support) >= 0.95 &&
  mean(unmatched_support) >= 0.95 &&
  ess_overlap >= 0.5 * nrow(matched_rows) &&
  max_weight <= 10 &&
  share_extreme <= 0.05

diagnostics <- data.frame(
  metric = c(
    "eligible_cases",
    "matched_cases",
    "unmatched_cases",
    "propensity_model_terms",
    "support_low",
    "support_high",
    "matched_in_support_share",
    "unmatched_in_support_share",
    "matched_propensity_min",
    "matched_propensity_max",
    "unmatched_propensity_min",
    "unmatched_propensity_max",
    "overlap_weight_ess",
    "overlap_weight_ess_share",
    "overlap_weight_max",
    "extreme_weight_share",
    "positivity_ok"
  ),
  value = c(
    nrow(model_data),
    nrow(matched_rows),
    nrow(unmatched_rows),
    length(stats::coef(propensity_fit)) - 1L,
    support_low,
    support_high,
    mean(matched_support),
    mean(unmatched_support),
    min(matched_rows$propensity),
    max(matched_rows$propensity),
    min(unmatched_rows$propensity),
    max(unmatched_rows$propensity),
    ess_overlap,
    ess_overlap / nrow(matched_rows),
    max_weight,
    share_extreme,
    as.integer(positivity_ok)
  ),
  stringsAsFactors = FALSE
)

model_summary <- data.frame(
  term = names(stats::coef(propensity_fit)),
  estimate = unname(stats::coef(propensity_fit)),
  std_error = unname(summary(propensity_fit)$coefficients[, "Std. Error"]),
  p_value = unname(summary(propensity_fit)$coefficients[, "Pr(>|z|)"]),
  stringsAsFactors = FALSE
)

weight_table <- model_data[
  ,
  c(
    "match_group",
    "paper_key",
    "matched",
    "propensity",
    "overlap_weight",
    "iptw_weight"
  ),
  drop = FALSE
]
write_csv_utf8(
  as.data.frame(weight_table),
  file.path(audit_table_dir, "match_entry_propensity_weights.csv")
)
write_csv_utf8(
  diagnostics,
  file.path(audit_table_dir, "match_entry_overlap_diagnostics.csv")
)
write_csv_utf8(
  model_summary,
  file.path(audit_table_dir, "match_entry_propensity_model.csv")
)

status_reasons <- c(
  if (mean(matched_support) < 0.95) {
    "matched common-support share below 0.95"
  },
  if (mean(unmatched_support) < 0.95) {
    "unmatched common-support share below 0.95"
  },
  if (ess_overlap < 0.5 * nrow(matched_rows)) {
    "overlap-weight effective sample size below 50%"
  },
  if (max_weight > 10) {
    "maximum normalized overlap weight above 10"
  },
  if (share_extreme > 0.05) {
    "extreme propensity/weight share above 5%"
  }
)
status_table <- data.frame(
  status = if (positivity_ok) {
    "estimated"
  } else {
    "not_estimated_positivity_failed"
  },
  effects_estimated = as.integer(positivity_ok),
  reasons = if (length(status_reasons) == 0L) {
    ""
  } else {
    paste(status_reasons, collapse = "; ")
  },
  stringsAsFactors = FALSE
)
write_csv_utf8(
  status_table,
  file.path(audit_table_dir, "match_entry_overlap_status.csv")
)

effect_rows <- list()
if (positivity_ok) {
  weight_lookup <- setNames(
    matched_rows$overlap_weight / mean(matched_rows$overlap_weight),
    as.character(matched_rows$match_group)
  )
  for (family in family_columns) {
    structural_data <- optimization_prepare_family_data(
      panel,
      family,
      require_institution = TRUE
    )
    structural_data$match_entry_weight <- weight_lookup[
      as.character(structural_data$match_group)
    ]
    for (outcome in main_outcomes) {
      model_data <- structural_data[
        !is.na(structural_data[[outcome]]) &
          !is.na(structural_data$match_entry_weight),
        ,
        drop = FALSE
      ]
      if (nrow(model_data) == 0L) {
        next
      }
      model_data$model_outcome <- as.integer(model_data[[outcome]])
      captured <- withCallingHandlers(
        tryCatch(
          survival::clogit(
            model_outcome ~ is_retraction + team_size_bin +
              strata(match_group),
            data = model_data,
            weights = model_data$match_entry_weight
          ),
          error = function(error) error
        ),
        warning = function(warning) {
          invokeRestart("muffleWarning")
        }
      )
      if (inherits(captured, "error")) {
        effect_rows[[length(effect_rows) + 1L]] <- data.frame(
          analysis_family = family,
          outcome = outcome,
          model_type = "overlap_weighted_matched_conditional",
          cases = sum(model_data$is_retraction %in% TRUE),
          controls = sum(!model_data$is_retraction %in% TRUE),
          match_groups = length(unique(model_data$match_group)),
          estimate = NA_real_,
          std_error = NA_real_,
          effect_ratio = NA_real_,
          ci_low = NA_real_,
          ci_high = NA_real_,
          p_value = NA_real_,
          status = "error",
          warnings = conditionMessage(captured),
          stringsAsFactors = FALSE
        )
      } else {
        coefficient <- paper_extract_coefficient(
          summary(captured)$coefficients,
          "is_retractionTRUE"
        )
        effect_rows[[length(effect_rows) + 1L]] <- data.frame(
          analysis_family = family,
          outcome = outcome,
          model_type = "overlap_weighted_matched_conditional",
          cases = sum(model_data$is_retraction %in% TRUE),
          controls = sum(!model_data$is_retraction %in% TRUE),
          match_groups = length(unique(model_data$match_group)),
          coefficient,
          status = "ok",
          warnings = "",
          stringsAsFactors = FALSE
        )
      }
    }
  }
}
if (length(effect_rows) > 0L) {
  effects <- data.table::rbindlist(effect_rows, fill = TRUE)
  effects$bh_fdr <- NA_real_
  for (group in split(
    seq_len(nrow(effects)),
    interaction(effects$analysis_family, effects$outcome, drop = TRUE)
  )) {
    valid <- group[is.finite(effects$p_value[group])]
    if (length(valid) > 0L) {
      effects$bh_fdr[valid] <- stats::p.adjust(
        effects$p_value[valid],
        method = "BH"
      )
    }
  }
  write_csv_utf8(
    as.data.frame(effects),
    file.path(
      audit_table_dir,
      "match_entry_overlap_weighted_effects.csv"
    )
  )
} else {
  effects <- data.frame(
    analysis_family = character(),
    outcome = character(),
    model_type = character(),
    cases = integer(),
    controls = integer(),
    match_groups = integer(),
    estimate = numeric(),
    std_error = numeric(),
    effect_ratio = numeric(),
    ci_low = numeric(),
    ci_high = numeric(),
    p_value = numeric(),
    status = character(),
    warnings = character(),
    bh_fdr = numeric()
  )
  write_csv_utf8(
    effects,
    file.path(
      audit_table_dir,
      "match_entry_overlap_weighted_effects.csv"
    )
  )
}

write_audit_manifest()
message(
  "Matching-entry propensity and overlap-weight sensitivity completed; ",
  "positivity_ok = ",
  positivity_ok,
  "."
)
