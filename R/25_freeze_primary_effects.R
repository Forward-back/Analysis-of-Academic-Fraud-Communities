#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")

final_table_dir <- file.path(outputs_dir, "final", "tables")
ensure_dir(final_table_dir)

effects <- utils::read.csv(
  file.path(audit_table_dir, "p1b_binary_effects.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)
fits <- utils::read.csv(
  file.path(audit_table_dir, "p1b_binary_model_fit.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)
consistency <- utils::read.csv(
  file.path(audit_table_dir, "paper_model_consistency.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)
registry <- utils::read.csv(
  file.path(audit_table_dir, "analysis_sample_registry.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)

assert_columns(
  effects,
  c(
    "analysis_set",
    "analysis_family",
    "outcome",
    "model_type",
    "effect_ratio",
    "ci_low",
    "ci_high",
    "p_value",
    "bh_fdr"
  ),
  "p1b binary effects"
)
assert_columns(
  fits,
  c(
    "analysis_set",
    "analysis_family",
    "outcome",
    "model_type",
    "rows",
    "cases",
    "controls",
    "match_groups"
  ),
  "p1b binary model fit"
)
assert_columns(
  registry,
  c("sample_name", "cases"),
  "analysis sample registry"
)

registry_cases <- setNames(registry$cases, registry$sample_name)
matched_compare_cases <- unname(registry_cases[["matched_institution_compare"]])
matched_any_cases <- unname(registry_cases[["matched_any_control"]])
gate_share <- matched_compare_cases / matched_any_cases

primary <- consistency[
  order(consistency$analysis_family, consistency$outcome),
  ,
  drop = FALSE
]
primary$primary_model <- "matched_conditional"
primary$auxiliary_model <- "adjusted_mixed"
primary$primary_sample <- "matched_institution_compare"
primary$primary_sample_cases <- matched_compare_cases
primary$primary_sample_denominator <- matched_any_cases
primary$primary_sample_share <- gate_share
primary$inference_tier <- "exploratory_institution_completeness_gate"
primary$gate_note <- paste(
  "Institution/geography complete matched cases 12,373/22,198 = 55.7%;",
  "below the 70% frozen quality gate."
)

for (index in seq_len(nrow(primary))) {
  family <- primary$analysis_family[[index]]
  outcome <- primary$outcome[[index]]
  effect_row <- effects[
    effects$analysis_set == "primary" &
      effects$analysis_family == family &
      effects$outcome == outcome &
      effects$model_type == "matched_conditional",
    ,
    drop = FALSE
  ]
  fit_row <- fits[
    fits$analysis_set == "primary" &
      fits$analysis_family == family &
      fits$outcome == outcome &
      fits$model_type == "matched_conditional",
    ,
    drop = FALSE
  ]
  primary$primary_p_value[index] <- if (nrow(effect_row) == 1L) {
    effect_row$p_value[[1L]]
  } else {
    NA_real_
  }
  primary$primary_bh_fdr[index] <- if (nrow(effect_row) == 1L) {
    effect_row$bh_fdr[[1L]]
  } else {
    NA_real_
  }
  primary$primary_effect_ratio[index] <- if (nrow(effect_row) == 1L) {
    effect_row$effect_ratio[[1L]]
  } else {
    NA_real_
  }
  primary$primary_ci_low[index] <- if (nrow(effect_row) == 1L) {
    effect_row$ci_low[[1L]]
  } else {
    NA_real_
  }
  primary$primary_ci_high[index] <- if (nrow(effect_row) == 1L) {
    effect_row$ci_high[[1L]]
  } else {
    NA_real_
  }
  primary$model_rows[index] <- if (nrow(fit_row) == 1L) {
    fit_row$rows[[1L]]
  } else {
    NA_integer_
  }
  primary$model_cases[index] <- if (nrow(fit_row) == 1L) {
    fit_row$cases[[1L]]
  } else {
    NA_integer_
  }
  primary$model_controls[index] <- if (nrow(fit_row) == 1L) {
    fit_row$controls[[1L]]
  } else {
    NA_integer_
  }
  primary$model_match_groups[index] <- if (nrow(fit_row) == 1L) {
    fit_row$match_groups[[1L]]
  } else {
    NA_integer_
  }
}

primary <- primary[
  ,
  c(
    "analysis_family",
    "outcome",
    "primary_model",
    "primary_conditional_or",
    "conditional_ci_low",
    "conditional_ci_high",
    "primary_p_value",
    "primary_bh_fdr",
    "auxiliary_model",
    "auxiliary_mixed_or",
    "mixed_ci_low",
    "mixed_ci_high",
    "decision",
    "e_value_approximate",
    "primary_sample",
    "primary_sample_cases",
    "primary_sample_denominator",
    "primary_sample_share",
    "model_rows",
    "model_cases",
    "model_controls",
    "model_match_groups",
    "inference_tier",
    "gate_note"
  )
]
names(primary)[names(primary) == "primary_conditional_or"] <-
  "primary_or"
names(primary)[names(primary) == "conditional_ci_low"] <-
  "primary_ci_low"
names(primary)[names(primary) == "conditional_ci_high"] <-
  "primary_ci_high"
names(primary)[names(primary) == "auxiliary_mixed_or"] <-
  "auxiliary_or"

write_csv_utf8(
  primary,
  file.path(final_table_dir, "primary_effects_frozen.csv")
)
write_csv_utf8(
  primary,
  file.path(audit_table_dir, "primary_effects_optimized.csv")
)

write_audit_manifest()
message("P5 primary effects table frozen.")
