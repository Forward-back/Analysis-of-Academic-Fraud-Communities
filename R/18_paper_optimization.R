#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/paper_model_utils.R", encoding = "UTF-8")
source("R/lib/optimization_analysis.R", encoding = "UTF-8")

if (!requireNamespace("lme4", quietly = TRUE)) {
  stop("Package 'lme4' is required.")
}
if (!requireNamespace("survival", quietly = TRUE)) {
  stop("Package 'survival' is required.")
}
if (!requireNamespace("sandwich", quietly = TRUE)) {
  stop("Package 'sandwich' is required.")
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
control_authors <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_authorships_long.rds"
))
case_authors <- readRDS(file.path(
  processed_dir,
  "p0",
  "mainland_authorships_long.rds"
))
control_links <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_links.rds"
))
case_match <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_case_match.rds"
))
control_cases <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_cases.rds"
))
control_layers <- data.table::fread(
  file.path(audit_table_dir, "p1_control_layer_plan.csv"),
  encoding = "UTF-8",
  data.table = FALSE
)

assert_columns(
  panel,
  c(
    "match_group",
    "case_paper_key",
    "is_retraction",
    "openalex_work_id",
    "publication_year",
    "retraction_year_first",
    "publisher",
    "team_size",
    "field_id",
    "openalex_type",
    "match_layer",
    "analysis_institution_eligible",
    "institution_observed",
    family_columns,
    main_outcomes[seq_len(3)]
  ),
  "paper analysis panel"
)
assert_columns(
  case_audit,
  c(
    "paper_key",
    "control_eligible",
    "controls_matched",
    "retraction_year_first",
    "publisher",
    family_columns
  ),
  "case audit"
)
assert_columns(
  control_authors,
  c("control_work_id", "case_paper_key", "author_id"),
  "control authorships"
)
assert_columns(
  case_authors,
  c("paper_key", "author_id"),
  "case authorships"
)
assert_columns(
  control_cases,
  c("paper_key", "control_stratum", "control_eligible"),
  "control cases"
)

panel$positive_distance <-
  is.finite(panel$median_domestic_geo_distance_km) &
  panel$median_domestic_geo_distance_km > 0

write_result_tables <- function(effects, fits, prefix) {
  write_csv_utf8(
    as.data.frame(effects),
    file.path(audit_table_dir, paste0(prefix, "_effects.csv"))
  )
  write_csv_utf8(
    as.data.frame(fits),
    file.path(audit_table_dir, paste0(prefix, "_model_fit.csv"))
  )
}

add_effect_fdr <- function(effects) {
  effects <- as.data.frame(effects)
  effects$bh_fdr <- rep(NA_real_, nrow(effects))
  if (nrow(effects) == 0L) {
    return(effects)
  }
  grouping <- interaction(
    effects$analysis_set,
    effects$model_type,
    effects$outcome,
    drop = TRUE
  )
  for (indices in split(seq_len(nrow(effects)), grouping)) {
    valid <- indices[is.finite(effects$p_value[indices])]
    if (length(valid) > 0L) {
      effects$bh_fdr[valid] <- stats::p.adjust(
        effects$p_value[valid],
        method = "BH"
      )
    }
  }
  effects
}

panel_groups <- data.table::as.data.table(panel)[
  ,
  .(
    group_match_layers = paste(
      sort(unique(as.character(match_layer))),
      collapse = ";"
    ),
    layer_count = data.table::uniqueN(as.character(match_layer))
  ),
  by = match_group
]
panel_groups$group_match_layer <- ifelse(
  panel_groups$layer_count == 1L,
  panel_groups$group_match_layers,
  "mixed"
)
panel$group_match_layer <- panel_groups$group_match_layer[
  match(panel$match_group, panel_groups$match_group)
]

case_author_dt <- unique(data.table::data.table(
  paper_key = case_authors$paper_key,
  author_id = case_authors$author_id
))
case_author_dt <- case_author_dt[
  !is.na(author_id) & author_id != "" &
    paper_key %in% case_audit$paper_key
]
retraction_author_ids <- unique(case_author_dt$author_id)
control_author_dt <- unique(data.table::data.table(
  case_paper_key = control_authors$case_paper_key,
  control_work_id = control_authors$control_work_id,
  author_id = control_authors$author_id
))
control_author_dt <- control_author_dt[
  !is.na(author_id) & author_id != ""
]
data.table::setkey(case_author_dt, paper_key, author_id)
case_shared_rows <- case_author_dt[
  control_author_dt,
  on = .(paper_key = case_paper_key, author_id = author_id),
  nomatch = 0L,
  allow.cartesian = TRUE
]
case_shared_by_control <- case_shared_rows[
  ,
  .(shared_author_count = data.table::uniqueN(author_id)),
  by = .(paper_key, control_work_id)
]
names(case_shared_by_control)[
  names(case_shared_by_control) == "paper_key"
] <-
  "case_paper_key"
all_controls <- unique(control_author_dt[, .(
  case_paper_key,
  control_work_id
)])
within_control_overlap <- merge(
  all_controls,
  case_shared_by_control,
  by = c("case_paper_key", "control_work_id"),
  all.x = TRUE,
  sort = FALSE
)
within_control_overlap$shared_author_count[
  is.na(within_control_overlap$shared_author_count)
] <- 0L
global_shared_rows <- control_author_dt[
  author_id %in% retraction_author_ids,
  .(
    shared_author_count = data.table::uniqueN(author_id)
  ),
  by = .(case_paper_key, control_work_id)
]
control_overlap <- merge(
  all_controls,
  global_shared_rows,
  by = c("case_paper_key", "control_work_id"),
  all.x = TRUE,
  sort = FALSE
)
control_overlap$shared_author_count[
  is.na(control_overlap$shared_author_count)
] <- 0L
group_overlap <- data.table::as.data.table(control_overlap)[
  ,
  .(
    shared_author_count = sum(shared_author_count),
    shared_control_count = sum(shared_author_count > 0L),
    controls = .N
  ),
  by = case_paper_key
]
all_panel_groups <- data.table::data.table(
  case_paper_key = unique(as.character(panel$match_group))
)
group_overlap <- merge(
  all_panel_groups,
  group_overlap,
  by = "case_paper_key",
  all.x = TRUE,
  sort = FALSE
)
for (column in c(
  "shared_author_count",
  "shared_control_count",
  "controls"
)) {
  group_overlap[[column]][is.na(group_overlap[[column]])] <- 0L
}
group_overlap$shared_author_dose <- ifelse(
  group_overlap$shared_author_count == 0L,
  "0",
  ifelse(group_overlap$shared_author_count == 1L, "1", "2+")
)

group_index <- match(
  as.character(panel$match_group),
  group_overlap$case_paper_key
)
panel$shared_author_count <- group_overlap$shared_author_count[group_index]
panel$shared_author_count[is.na(panel$shared_author_count)] <- 0L
panel$shared_control_count <- group_overlap$shared_control_count[group_index]
panel$shared_control_count[is.na(panel$shared_control_count)] <- 0L
panel$shared_author_dose <- ifelse(
  panel$shared_author_count == 0L,
  "0",
  ifelse(panel$shared_author_count == 1L, "1", "2+")
)
panel$shared_author_dose <- factor(
  panel$shared_author_dose,
  levels = c("0", "1", "2+")
)

shared_author_flow <- data.frame(
  metric = c(
    "case_author_pairs",
    "control_author_links_with_authors",
    "groups_with_shared_author",
    "controls_sharing_any_retraction_author",
    "groups_with_within_match_shared_author",
    "controls_sharing_within_match_author",
    "groups_dose_0",
    "groups_dose_1",
    "groups_dose_2plus"
  ),
  value = c(
    nrow(case_author_dt),
    nrow(control_overlap),
    sum(group_overlap$shared_author_count > 0L),
    sum(control_overlap$shared_author_count > 0L),
    length(unique(within_control_overlap$case_paper_key[
      within_control_overlap$shared_author_count > 0L
    ])),
    sum(within_control_overlap$shared_author_count > 0L),
    sum(group_overlap$shared_author_count == 0L),
    sum(group_overlap$shared_author_count == 1L),
    sum(group_overlap$shared_author_count >= 2L)
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  shared_author_flow,
  file.path(audit_table_dir, "shared_author_dose_flow.csv")
)

control_balance <- data.table::as.data.table(panel[!panel$is_retraction, ])[
  ,
  .(
    controls = .N,
    mean_team_size = mean(team_size, na.rm = TRUE),
    mean_publication_year = mean(publication_year, na.rm = TRUE),
    cross_tier_rate = mean(cross_tier %in% TRUE, na.rm = TRUE),
    international_rate = mean(international %in% TRUE, na.rm = TRUE),
    domestic_cross_province_rate = mean(
      domestic_cross_province %in% TRUE,
      na.rm = TRUE
    ),
    mean_shared_author_count = mean(shared_author_count, na.rm = TRUE)
  ),
  by = shared_author_dose
]
write_csv_utf8(
  as.data.frame(control_balance),
  file.path(audit_table_dir, "shared_author_control_balance.csv")
)

dose_effect_rows <- list()
dose_fit_rows <- list()
for (dose in levels(panel$shared_author_dose)) {
  dose_panel <- panel[
    panel$shared_author_dose == dose,
    ,
    drop = FALSE
  ]
  for (family in family_columns) {
    structural_data <- optimization_prepare_family_data(
      dose_panel,
      family,
      require_institution = TRUE
    )
    if (nrow(structural_data) > 0L) {
      for (outcome in main_outcomes) {
        conditional <- optimization_conditional_binary(
          structural_data,
          outcome,
          family,
          analysis_set = paste0("shared_author_dose_", dose)
        )
        mixed <- optimization_mixed_binary(
          structural_data,
          outcome,
          family,
          analysis_set = paste0("shared_author_dose_", dose)
        )
        dose_effect_rows[[length(dose_effect_rows) + 1L]] <-
          conditional$effect
        dose_effect_rows[[length(dose_effect_rows) + 1L]] <-
          mixed$effect
        dose_fit_rows[[length(dose_fit_rows) + 1L]] <- conditional$fit
        dose_fit_rows[[length(dose_fit_rows) + 1L]] <- mixed$fit
      }
    }
    team_data <- optimization_prepare_family_data(
      dose_panel,
      family,
      require_institution = FALSE
    )
    if (nrow(team_data) > 0L) {
      team <- optimization_team_size(
        team_data,
        family,
        analysis_set = paste0("shared_author_dose_", dose)
      )
      dose_effect_rows[[length(dose_effect_rows) + 1L]] <- team$effect
      dose_fit_rows[[length(dose_fit_rows) + 1L]] <- team$fit
    }
  }
}
dose_effects <- add_effect_fdr(data.table::rbindlist(
  dose_effect_rows,
  fill = TRUE
))
dose_fits <- data.table::rbindlist(dose_fit_rows, fill = TRUE)
dose_effects$e_value_approximate <- ifelse(
  dose_effects$outcome != "team_size",
  optimization_evalue_or(dose_effects$effect_ratio),
  NA_real_
)
write_result_tables(dose_effects, dose_fits, "shared_author_dose")

combined_primary_effects <- utils::read.csv(
  file.path(audit_table_dir, "p1b_binary_effects.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE
)
combined_primary_effects <- combined_primary_effects[
  combined_primary_effects$analysis_set == "primary",
  ,
  drop = FALSE
]
combined_primary_effects$direction <- ifelse(
  combined_primary_effects$effect_ratio < 1,
  "below_1",
  "above_1"
)
combined_primary_effects$ci_excludes_1 <-
  combined_primary_effects$ci_low > 1 |
    combined_primary_effects$ci_high < 1
combined_primary_effects$e_value_approximate <- vapply(
  combined_primary_effects$effect_ratio,
  optimization_evalue_or,
  numeric(1)
)
model_consistency <- data.frame()
for (family in family_columns) {
  for (outcome in main_outcomes) {
    conditional <- combined_primary_effects[
      combined_primary_effects$analysis_family == family &
        combined_primary_effects$outcome == outcome &
        combined_primary_effects$model_type == "matched_conditional",
      ,
      drop = FALSE
    ]
    mixed <- combined_primary_effects[
      combined_primary_effects$analysis_family == family &
        combined_primary_effects$outcome == outcome &
        combined_primary_effects$model_type == "primary_mixed",
      ,
      drop = FALSE
    ]
    if (nrow(conditional) == 0L || nrow(mixed) == 0L) {
      next
    }
    opposite <- sign(
      log(conditional$effect_ratio[[1]])
    ) != sign(log(mixed$effect_ratio[[1]]))
    decision <- if (opposite) {
      "direction_conflict"
    } else if (
      conditional$ci_excludes_1[[1]] &&
        mixed$ci_excludes_1[[1]]
    ) {
      "same_direction_both_ci_exclude_1"
    } else if (
      !conditional$ci_excludes_1[[1]] &&
        mixed$ci_excludes_1[[1]]
    ) {
      "mixed_significant_conditional_not"
    } else if (
      conditional$ci_excludes_1[[1]] &&
        !mixed$ci_excludes_1[[1]]
    ) {
      "conditional_significant_mixed_not"
    } else {
      "same_direction_both_ci_include_1"
    }
    model_consistency <- rbind(
      model_consistency,
      data.frame(
        analysis_family = family,
        outcome = outcome,
        primary_conditional_or = conditional$effect_ratio[[1]],
        conditional_ci_low = conditional$ci_low[[1]],
        conditional_ci_high = conditional$ci_high[[1]],
        conditional_p = conditional$p_value[[1]],
        auxiliary_mixed_or = mixed$effect_ratio[[1]],
        mixed_ci_low = mixed$ci_low[[1]],
        mixed_ci_high = mixed$ci_high[[1]],
        mixed_p = mixed$p_value[[1]],
        e_value_approximate = optimization_evalue_or(
          conditional$effect_ratio[[1]]
        ),
        decision = decision,
        stringsAsFactors = FALSE
      )
    )
  }
}
write_csv_utf8(
  model_consistency,
  file.path(audit_table_dir, "paper_model_consistency.csv")
)
primary_optimized <- data.frame(
  analysis_family = model_consistency$analysis_family,
  outcome = model_consistency$outcome,
  primary_model = "matched_conditional",
  primary_or = model_consistency$primary_conditional_or,
  primary_ci_low = model_consistency$conditional_ci_low,
  primary_ci_high = model_consistency$conditional_ci_high,
  auxiliary_model = "adjusted_mixed",
  auxiliary_or = model_consistency$auxiliary_mixed_or,
  auxiliary_ci_low = model_consistency$mixed_ci_low,
  auxiliary_ci_high = model_consistency$mixed_ci_high,
  decision = model_consistency$decision,
  e_value_approximate = model_consistency$e_value_approximate,
  stringsAsFactors = FALSE
)
write_csv_utf8(
  primary_optimized,
  file.path(audit_table_dir, "primary_effects_optimized.csv")
)

leave_out_rows <- list()
for (family in family_columns) {
  affected_data <- optimization_prepare_family_data(
    panel[panel$shared_author_count > 0L, , drop = FALSE],
    family,
    require_institution = TRUE
  )
  for (outcome in main_outcomes) {
    model_data <- affected_data[
      !is.na(affected_data[[outcome]]),
      ,
      drop = FALSE
    ]
    model_data$model_outcome <- as.integer(model_data[[outcome]])
    fit_fixed_model <- function(data) {
      candidate_terms <- c(
        "team_size_bin",
        "publication_year_c",
        "match_layer",
        "field_group",
        "openalex_type",
        "publisher_group"
      )
      usable_terms <- candidate_terms[vapply(
        candidate_terms,
        function(term) {
          values <- data[[term]]
          sum(!is.na(values)) > 0L &&
            length(unique(values[!is.na(values)])) > 1L
        },
        logical(1)
      )]
      fixed_formula <- stats::as.formula(paste(
        "model_outcome ~ is_retraction",
        if (length(usable_terms) > 0L) {
          paste("+", paste(usable_terms, collapse = " + "))
        } else {
          ""
        }
      ))
      stats::glm(
        fixed_formula,
        data = data,
        family = stats::binomial()
      )
    }
    fit <- fit_fixed_model(model_data)
    model_matrix <- stats::model.matrix(fit)
    coefficient <- "is_retractionTRUE"
    probabilities <- stats::fitted(fit)
    working_weights <- probabilities * (1 - probabilities)
    information <- crossprod(model_matrix, model_matrix * working_weights)
    inverse_information <- tryCatch(
      solve(information),
      error = function(error) MASS::ginv(information)
    )
    coefficient_index <- match(coefficient, colnames(model_matrix))
    group_rows <- split(
      seq_len(nrow(model_data)),
      as.character(model_data$match_group)
    )
    influence <- vapply(group_rows, function(indices) {
      scores <- model_matrix[indices, , drop = FALSE] *
        (model_data$model_outcome[indices] - probabilities[indices])
      unname(sum(scores[, coefficient_index, drop = FALSE]))
    }, numeric(1))
    shift <- vapply(
      group_rows,
      function(indices) {
        scores <- model_matrix[indices, , drop = FALSE] *
          (model_data$model_outcome[indices] - probabilities[indices])
        unname(
          inverse_information[coefficient_index, , drop = FALSE] %*%
            colSums(scores)
        )
      },
      numeric(1)
    )
    ranked <- order(abs(shift), decreasing = TRUE)
    full_effect <- unname(exp(stats::coef(fit)[[coefficient]]))
    drop_group <- function(groups) {
      keep <- !as.character(model_data$match_group) %in% groups
      if (sum(model_data$is_retraction[keep]) == 0L ||
        sum(!model_data$is_retraction[keep]) == 0L) {
        return(NA_real_)
      }
      refit <- tryCatch(
        fit_fixed_model(model_data[keep, , drop = FALSE]),
        error = function(error) NULL
      )
      if (is.null(refit) || !coefficient %in% names(stats::coef(refit))) {
        return(NA_real_)
      }
      unname(exp(stats::coef(refit)[[coefficient]]))
    }
    top_count <- max(1L, ceiling(0.01 * length(group_rows)))
    leave_out_rows[[length(leave_out_rows) + 1L]] <- data.frame(
      analysis_family = family,
      outcome = outcome,
      diagnostic_model = "fixed_effect_logistic_linearized_group_deletion",
      affected_groups = length(group_rows),
      full_effect_ratio = full_effect,
      top_group = names(group_rows)[[ranked[[1]]]],
      top_group_abs_shift = abs(shift[[ranked[[1]]]]),
      top_group_shift_share = abs(shift[[ranked[[1]]]]) /
        sum(abs(shift)),
      drop_top_1_effect_ratio = drop_group(names(group_rows)[ranked[[1]]]),
      drop_top_5_effect_ratio = drop_group(
        names(group_rows)[head(ranked, 5L)]
      ),
      drop_top_1pct_effect_ratio = drop_group(
        names(group_rows)[head(ranked, top_count)]
      ),
      stringsAsFactors = FALSE
    )
  }
}
leave_out <- data.table::rbindlist(leave_out_rows, fill = TRUE)
leave_out$e_value_approximate <- vapply(
  leave_out$full_effect_ratio,
  optimization_evalue_or,
  numeric(1)
)
write_csv_utf8(
  as.data.frame(leave_out),
  file.path(audit_table_dir, "shared_author_leave_one_out.csv")
)

case_layer_source <- merge(
  control_cases[, c("paper_key", "control_stratum", "control_eligible")],
  control_layers[, c(
    "control_stratum",
    "control_layer_id",
    "cases",
    "target_pool_size"
  )],
  by = "control_stratum",
  all.x = TRUE,
  sort = FALSE
)
case_layer_source <- merge(
  case_layer_source,
  case_match[, c(
    "paper_key",
    "controls_matched",
    "best_available_level",
    "layer_candidate_count"
  )],
  by = "paper_key",
  all.x = TRUE,
  sort = FALSE
)
case_layer_source$control_layer_id[
  !case_layer_source$control_eligible %in% TRUE
] <- "no_stratum"
case_layer_source$best_available_level[
  is.na(case_layer_source$best_available_level) |
    case_layer_source$best_available_level == ""
] <- "no_control"
case_layer_source$controls_matched[
  is.na(case_layer_source$controls_matched)
] <- 0L

zero_rows <- list()
zero_rows[[1L]] <- data.frame(
  analysis_family = "all_cases",
  cases = nrow(case_audit),
  no_stratum = sum(!case_audit$control_eligible %in% TRUE),
  stratum_no_control = sum(
    case_audit$control_eligible %in% TRUE &
      case_audit$controls_matched == 0L
  ),
  matched = sum(case_audit$controls_matched > 0L),
  zero_2023 = sum(
    case_audit$controls_matched == 0L &
      case_audit$retraction_year_first == 2023L
  ),
  stringsAsFactors = FALSE
)
for (family in family_columns) {
  family_cases <- case_audit[case_audit[[family]] %in% TRUE, , drop = FALSE]
  zero_rows[[length(zero_rows) + 1L]] <- data.frame(
    analysis_family = family,
    cases = nrow(family_cases),
    no_stratum = sum(!family_cases$control_eligible %in% TRUE),
    stratum_no_control = sum(
      family_cases$control_eligible %in% TRUE &
        family_cases$controls_matched == 0L
    ),
    matched = sum(family_cases$controls_matched > 0L),
    zero_2023 = sum(
      family_cases$controls_matched == 0L &
        family_cases$retraction_year_first == 2023L
    ),
    stringsAsFactors = FALSE
  )
}
zero_mechanism <- data.table::rbindlist(zero_rows, fill = TRUE)
zero_mechanism$zero_total <- zero_mechanism$no_stratum +
  zero_mechanism$stratum_no_control
zero_mechanism$zero_share <- zero_mechanism$zero_total /
  zero_mechanism$cases
zero_mechanism$zero_2023_share <- zero_mechanism$zero_2023 /
  zero_mechanism$zero_total
write_csv_utf8(
  as.data.frame(zero_mechanism),
  file.path(audit_table_dir, "zero_control_mechanism_by_family.csv")
)

layer_cases <- merge(
  case_layer_source,
  case_audit[, c("paper_key", family_columns), drop = FALSE],
  by = "paper_key",
  all.x = TRUE,
  sort = FALSE
)
layer_cases$expected_controls <- 2L
layer_cases$expected_controls[
  !layer_cases$control_eligible %in% TRUE
] <- 0L
layer_cases$actual_controls <- layer_cases$controls_matched
layer_cases$control_shortfall <- pmax(
  0L,
  layer_cases$expected_controls - layer_cases$actual_controls
)
layer_audit <- data.table::as.data.table(layer_cases)[
  ,
  .(
    cases = .N,
    expected_controls = sum(expected_controls),
    actual_controls = sum(actual_controls),
    control_shortfall = sum(control_shortfall),
    zero_control_cases = sum(actual_controls == 0L),
    eligible_cases = sum(control_eligible %in% TRUE),
    mean_candidate_pool = as.numeric(mean(
      layer_candidate_count,
      na.rm = TRUE
    )),
    target_pool_size = if (all(is.na(target_pool_size))) {
      NA_real_
    } else {
      as.numeric(max(target_pool_size, na.rm = TRUE))
    }
  ),
  by = control_layer_id
]
layer_audit <- layer_audit[order(-control_shortfall, -cases)]
write_csv_utf8(
  as.data.frame(layer_audit),
  file.path(audit_table_dir, "zero_control_match_layer_audit.csv")
)

layer_effect_rows <- list()
for (group_layer in unique(panel$group_match_layer)) {
  layer_panel <- panel[
    panel$group_match_layer == group_layer,
    ,
    drop = FALSE
  ]
  for (family in family_columns) {
    structural_data <- optimization_prepare_family_data(
      layer_panel,
      family,
      require_institution = TRUE
    )
    if (nrow(structural_data) == 0L) {
      next
    }
    for (outcome in main_outcomes) {
      result <- optimization_conditional_binary(
        structural_data,
        outcome,
        family,
        analysis_set = paste0("group_match_layer_", group_layer)
      )
      layer_effect_rows[[length(layer_effect_rows) + 1L]] <- result$effect
    }
  }
}
layer_effects <- add_effect_fdr(data.table::rbindlist(
  layer_effect_rows,
  fill = TRUE
))
write_csv_utf8(
  layer_effects,
  file.path(audit_table_dir, "match_layer_sensitivity_effects.csv")
)

layer_eligible_cases <- layer_cases[
  layer_cases$control_eligible %in% TRUE,
  ,
  drop = FALSE
]
weighted_rows <- list()
for (family in family_columns) {
  family_layer <- layer_eligible_cases[
    layer_eligible_cases[[family]] %in% TRUE,
    ,
    drop = FALSE
  ]
  layer_weight <- data.table::as.data.table(family_layer)[
    ,
    .(
      target_cases = .N,
      matched_cases = sum(actual_controls > 0L)
    ),
    by = control_layer_id
  ]
  layer_weight$coverage_weight <- ifelse(
    layer_weight$matched_cases > 0L,
    layer_weight$target_cases / layer_weight$matched_cases,
    1
  )
  family_panel <- panel
  family_panel$control_layer_id <- case_layer_source$control_layer_id[
    match(
      as.character(family_panel$match_group),
      case_layer_source$paper_key
    )
  ]
  family_panel$coverage_weight <- layer_weight$coverage_weight[
    match(family_panel$control_layer_id, layer_weight$control_layer_id)
  ]
  family_panel$coverage_weight[
    is.na(family_panel$coverage_weight)
  ] <- 1
  structural_data <- optimization_prepare_family_data(
    family_panel,
    family,
    require_institution = TRUE
  )
  for (outcome in main_outcomes) {
    result <- optimization_conditional_binary(
      structural_data,
      outcome,
      family,
      analysis_set = "match_layer_coverage_weighted",
      weights = structural_data$coverage_weight
    )
    weighted_rows[[length(weighted_rows) + 1L]] <- result$effect
  }
}
weighted_effects <- add_effect_fdr(data.table::rbindlist(
  weighted_rows,
  fill = TRUE
))
write_csv_utf8(
  weighted_effects,
  file.path(audit_table_dir, "match_selection_weighted_effects.csv")
)

case_meta <- unique(panel[
  panel$is_retraction,
  c(
    "case_paper_key",
    "match_group",
    "publication_year",
    "retraction_year_first",
    "publisher"
  ),
  drop = FALSE
])
case_meta$case_paper_key <- as.character(case_meta$case_paper_key)
case_meta$case_hindawi_2023 <-
  case_meta$retraction_year_first == 2023L &
  !is.na(case_meta$publisher) &
  case_meta$publisher == "Hindawi"
panel_group_index <- match(
  as.character(panel$match_group),
  case_meta$case_paper_key
)
panel$case_hindawi_2023 <- case_meta$case_hindawi_2023[panel_group_index]
panel$case_hindawi_2023[
  is.na(panel$case_hindawi_2023)
] <- FALSE
panel$case_publication_year <- case_meta$publication_year[panel_group_index]

case_layer_index <- match(
  as.character(panel$match_group),
  case_layer_source$paper_key
)
panel$control_layer_id <- case_layer_source$control_layer_id[case_layer_index]
layer_hindawi <- data.table::as.data.table(case_meta)[
  ,
  .(
    hindawi_share = mean(case_hindawi_2023),
    layer_cases = .N
  ),
  by = case_paper_key
]
layer_hindawi <- merge(
  case_layer_source[, c("paper_key", "control_layer_id")],
  layer_hindawi,
  by.x = "paper_key",
  by.y = "case_paper_key",
  all.x = TRUE,
  sort = FALSE
)
layer_hindawi_summary <- data.table::as.data.table(layer_hindawi)[
  ,
  .(
    layer_hindawi_share = weighted.mean(
      hindawi_share,
      layer_cases,
      na.rm = TRUE
    ),
    layer_cases = sum(layer_cases, na.rm = TRUE)
  ),
  by = control_layer_id
]
panel$layer_hindawi_share <- layer_hindawi_summary$layer_hindawi_share[
  match(panel$control_layer_id, layer_hindawi_summary$control_layer_id)
]
panel$layer_hindawi_share[
  is.na(panel$layer_hindawi_share)
] <- 0
panel$layer_hindawi_share_c <- panel$layer_hindawi_share -
  mean(panel$layer_hindawi_share)

hindawi_excluded_panel <- panel[
  !panel$case_hindawi_2023,
  ,
  drop = FALSE
]
hindawi_effect_rows <- list()
hindawi_fit_rows <- list()
for (family in family_columns) {
  structural_data <- optimization_prepare_family_data(
    hindawi_excluded_panel,
    family,
    require_institution = TRUE
  )
  for (outcome in main_outcomes) {
    conditional <- optimization_conditional_binary(
      structural_data,
      outcome,
      family,
      analysis_set = "exclude_all_hindawi_2023"
    )
    mixed <- optimization_mixed_binary(
      structural_data,
      outcome,
      family,
      analysis_set = "exclude_all_hindawi_2023"
    )
    hindawi_effect_rows[[length(hindawi_effect_rows) + 1L]] <-
      conditional$effect
    hindawi_effect_rows[[length(hindawi_effect_rows) + 1L]] <- mixed$effect
    hindawi_fit_rows[[length(hindawi_fit_rows) + 1L]] <- conditional$fit
    hindawi_fit_rows[[length(hindawi_fit_rows) + 1L]] <- mixed$fit
  }
  team_data <- optimization_prepare_family_data(
    hindawi_excluded_panel,
    family,
    require_institution = FALSE
  )
  team <- optimization_team_size(
    team_data,
    family,
    analysis_set = "exclude_all_hindawi_2023"
  )
  hindawi_effect_rows[[length(hindawi_effect_rows) + 1L]] <- team$effect
  hindawi_fit_rows[[length(hindawi_fit_rows) + 1L]] <- team$fit
}
hindawi_effects <- add_effect_fdr(data.table::rbindlist(
  hindawi_effect_rows,
  fill = TRUE
))
hindawi_fits <- data.table::rbindlist(hindawi_fit_rows, fill = TRUE)
write_result_tables(
  hindawi_effects,
  hindawi_fits,
  "hindawi_2023_exclusion"
)

interaction_rows <- list()
for (family in family_columns) {
  structural_data <- optimization_prepare_family_data(
    panel,
    family,
    require_institution = TRUE
  )
  for (outcome in main_outcomes) {
    model_data <- structural_data[
      !is.na(structural_data[[outcome]]),
      ,
      drop = FALSE
    ]
    model_data$model_outcome <- as.integer(model_data[[outcome]])
    captured <- optimization_capture_model(
      survival::clogit(
        model_outcome ~ is_retraction * layer_hindawi_share_c +
          team_size_bin + strata(match_group),
        data = model_data
      )
    )
    if (inherits(captured$model, "error")) {
      interaction <- data.frame(
        estimate = NA_real_,
        std_error = NA_real_,
        effect_ratio = NA_real_,
        ci_low = NA_real_,
        ci_high = NA_real_,
        p_value = NA_real_,
        stringsAsFactors = FALSE
      )
    } else {
      interaction <- paper_extract_coefficient(
        summary(captured$model)$coefficients,
        "is_retractionTRUE:layer_hindawi_share_c"
      )
    }
    interaction_rows[[length(interaction_rows) + 1L]] <- cbind(
      data.frame(
        analysis_set = "hindawi_share_interaction",
        analysis_family = family,
        outcome = outcome,
        model_type = "matched_conditional",
        stringsAsFactors = FALSE
      ),
      interaction
    )
  }
}
hindawi_interactions <- add_effect_fdr(data.table::rbindlist(
  interaction_rows,
  fill = TRUE
))
hindawi_interactions$stability <- ifelse(
  is.finite(hindawi_interactions$effect_ratio) &
    is.finite(hindawi_interactions$ci_low) &
    is.finite(hindawi_interactions$ci_high) &
    hindawi_interactions$effect_ratio > 1e-8 &
    hindawi_interactions$effect_ratio < 1e8,
  "stable_scale",
  "unstable_or_separation"
)
write_csv_utf8(
  hindawi_interactions,
  file.path(audit_table_dir, "hindawi_2023_interactions.csv")
)

slice_effect_rows <- list()
panel$case_publication_slice <- ifelse(
  is.na(panel$case_publication_year),
  "unknown",
  ifelse(
    panel$case_publication_year <= 2020L,
    "publication_2020_or_earlier",
    ifelse(
      panel$case_publication_year <= 2022L,
      "publication_2021_2022",
      "publication_2023_or_later"
    )
  )
)
for (slice in unique(panel$case_publication_slice)) {
  slice_panel <- panel[
    panel$case_publication_slice == slice,
    ,
    drop = FALSE
  ]
  for (family in family_columns) {
    structural_data <- optimization_prepare_family_data(
      slice_panel,
      family,
      require_institution = TRUE
    )
    for (outcome in main_outcomes) {
      result <- optimization_conditional_binary(
        structural_data,
        outcome,
        family,
        analysis_set = slice
      )
      slice_effect_rows[[length(slice_effect_rows) + 1L]] <-
        result$effect
    }
  }
}
slice_effects <- add_effect_fdr(data.table::rbindlist(
  slice_effect_rows,
  fill = TRUE
))
write_csv_utf8(
  slice_effects,
  file.path(audit_table_dir, "original_year_slice_effects.csv")
)

extract_paper_countries <- function(authorships, paper_column) {
  authorships_dt <- data.table::as.data.table(authorships)
  country_rows <- authorships_dt[
    ,
    .(
      countries = list(sort(unique(toupper(unlist(country_codes))))),
      all_country_known = all(has_country %in% TRUE)
    ),
    by = c(paper_column)
  ]
  as.data.frame(country_rows)
}
case_countries <- extract_paper_countries(case_authors, "paper_key")
control_countries <- extract_paper_countries(
  control_authors,
  "control_work_id"
)
names(control_countries)[[1L]] <- "openalex_work_id"
case_work_lookup <- unique(panel[
  panel$is_retraction,
  c("case_paper_key", "openalex_work_id"),
  drop = FALSE
])
case_country_work_ids <- case_work_lookup$openalex_work_id[
  match(case_countries$paper_key, case_work_lookup$case_paper_key)
]
case_country_frame <- data.table::data.table(
  openalex_work_id = case_country_work_ids,
  all_country_known = case_countries$all_country_known
)
case_country_frame$countries <- case_countries$countries
control_country_frame <- data.table::data.table(
  openalex_work_id = control_countries$openalex_work_id,
  all_country_known = control_countries$all_country_known
)
control_country_frame$countries <- control_countries$countries
all_countries <- as.data.frame(data.table::rbindlist(
  list(case_country_frame, control_country_frame),
  fill = TRUE
))
all_countries$international_by_country <- vapply(
  all_countries$countries,
  function(codes) {
    codes <- codes[!is.na(codes) & codes != ""]
    length(setdiff(codes, c("CN", "HK", "MO", "TW"))) > 0L
  },
  logical(1)
)
all_countries$international_recovered <- ifelse(
  all_countries$international_by_country,
  TRUE,
  ifelse(all_countries$all_country_known, FALSE, NA)
)
panel$international_recovered <- all_countries$international_recovered[
  match(panel$openalex_work_id, all_countries$openalex_work_id)
]

partner_detail_rows <- list()
partner_summary_rows <- list()
for (family in family_columns) {
  family_panel <- optimization_prepare_family_data(
    panel,
    family,
    require_institution = FALSE
  )
  family_panel$countries <- all_countries$countries[
    match(family_panel$openalex_work_id, all_countries$openalex_work_id)
  ]
  family_panel$group_label <- ifelse(
    family_panel$is_retraction,
    "cases",
    "matched_controls"
  )
  contribution_rows <- list()
  for (index in seq_len(nrow(family_panel))) {
    codes <- family_panel$countries[[index]]
    partners <- setdiff(
      codes[!is.na(codes) & codes != ""],
      c("CN", "HK", "MO", "TW")
    )
    if (length(partners) == 0L) {
      next
    }
    contribution_rows[[length(contribution_rows) + 1L]] <- data.frame(
      analysis_family = family,
      group_label = family_panel$group_label[[index]],
      openalex_work_id = family_panel$openalex_work_id[[index]],
      partner_country = partners,
      contribution = 1 / length(partners),
      stringsAsFactors = FALSE
    )
  }
  contributions <- data.table::rbindlist(
    contribution_rows,
    fill = TRUE
  )
  if (nrow(contributions) == 0L) {
    next
  }
  contribution_summary <- contributions[
    ,
    .(
      contributing_weight = sum(contribution),
      works = data.table::uniqueN(openalex_work_id)
    ),
    by = .(analysis_family, group_label, partner_country)
  ]
  for (group_label in unique(contribution_summary$group_label)) {
    contribution_frame <- as.data.frame(contribution_summary)
    group_countries <- contribution_frame[
      contribution_frame$group_label == group_label,
      ,
      drop = FALSE
    ]
    total_weight <- sum(group_countries$contributing_weight)
    group_countries$contribution_share <-
      group_countries$contributing_weight / total_weight
    group_countries <- group_countries[
      order(
        -group_countries$contribution_share,
        group_countries$partner_country
      ),
      ,
      drop = FALSE
    ]
    partner_detail_rows[[length(partner_detail_rows) + 1L]] <-
      as.data.frame(group_countries)
    partner_summary_rows[[length(partner_summary_rows) + 1L]] <- data.frame(
      analysis_family = family,
      group_label = group_label,
      international_works = length(unique(contributions$openalex_work_id[
        contributions$group_label == group_label
      ])),
      partner_countries = nrow(group_countries),
      hhi = sum(group_countries$contribution_share^2),
      top_country = group_countries$partner_country[[1L]],
      top_country_share = group_countries$contribution_share[[1L]],
      top5_share = sum(head(group_countries$contribution_share, 5L)),
      stringsAsFactors = FALSE
    )
  }
}
if (length(partner_detail_rows) > 0L) {
  write_csv_utf8(
    as.data.frame(data.table::rbindlist(partner_detail_rows, fill = TRUE)),
    file.path(audit_table_dir, "international_partner_country_detail.csv")
  )
  write_csv_utf8(
    as.data.frame(data.table::rbindlist(partner_summary_rows, fill = TRUE)),
    file.path(audit_table_dir, "international_partner_country_summary.csv")
  )
}

joint_rows <- list()
joint_fit_rows <- list()
single_family_rows <- list()
for (outcome in main_outcomes) {
  joint_data <- panel[
    (
      panel$is_retraction &
        rowSums(panel[, family_columns, drop = FALSE]) > 0L
    ) |
      !panel$is_retraction,
    ,
    drop = FALSE
  ]
  joint_data <- joint_data[
    !is.na(joint_data[[outcome]]),
    ,
    drop = FALSE
  ]
  joint_data$model_outcome <- as.integer(joint_data[[outcome]])
  joint_data$family_publication_process <-
    joint_data$is_retraction &
    joint_data$family_publication_process %in% TRUE
  joint_data$family_image_integrity <-
    joint_data$is_retraction &
    joint_data$family_image_integrity %in% TRUE
  joint_data$family_plagiarism_authorship <-
    joint_data$is_retraction &
    joint_data$family_plagiarism_authorship %in% TRUE
  joint_data <- paper_prepare_covariates(joint_data)
  captured <- optimization_capture_model(
    survival::clogit(
      model_outcome ~ family_publication_process +
        family_image_integrity +
        family_plagiarism_authorship +
        team_size_bin +
        strata(match_group),
      data = joint_data
    )
  )
  if (!inherits(captured$model, "error")) {
    for (family in family_columns) {
      term <- paste0(family, "TRUE")
      base_effect <- paper_extract_coefficient(
        summary(captured$model)$coefficients,
        term
      )
      base_effect$cluster_adjustment <-
        "not_required_controls_not_reused_across_groups"
      joint_rows[[length(joint_rows) + 1L]] <- cbind(
        data.frame(
          analysis_set = "joint_multi_family_conditional",
          analysis_family = family,
          outcome = outcome,
          model_type = "joint_matched_conditional",
          stringsAsFactors = FALSE
        ),
        base_effect
      )
    }
  }
  joint_fit_rows[[length(joint_fit_rows) + 1L]] <- cbind(
    data.frame(
      analysis_set = "joint_multi_family_conditional",
      outcome = outcome,
      model_type = "joint_matched_conditional",
      stringsAsFactors = FALSE
    ),
    optimization_fit_status(
      captured$model,
      joint_data,
      captured$warnings
    )
  )

  case_family_counts <- rowSums(
    joint_data[
      joint_data$is_retraction,
      family_columns,
      drop = FALSE
    ]
  )
  single_groups <- unique(
    joint_data$match_group[joint_data$is_retraction][
      case_family_counts == 1L
    ]
  )
  single_data <- joint_data[
    (
      joint_data$is_retraction &
        joint_data$match_group %in% single_groups
    ) |
      (
        !joint_data$is_retraction &
          joint_data$match_group %in% single_groups
      ),
    ,
    drop = FALSE
  ]
  if (nrow(single_data) > 0L) {
    captured_single <- optimization_capture_model(
      survival::clogit(
        model_outcome ~ family_publication_process +
          family_image_integrity +
          family_plagiarism_authorship +
          team_size_bin +
          strata(match_group),
        data = single_data
      )
    )
    if (!inherits(captured_single$model, "error")) {
      for (family in family_columns) {
        single_family_rows[[length(single_family_rows) + 1L]] <- cbind(
          data.frame(
            analysis_set = "single_main_family_cases_only",
            analysis_family = family,
            outcome = outcome,
            model_type = "joint_matched_conditional",
            stringsAsFactors = FALSE
          ),
          paper_extract_coefficient(
            summary(captured_single$model)$coefficients,
            paste0(family, "TRUE")
          )
        )
      }
    }
  }
}
joint_effects <- add_effect_fdr(data.table::rbindlist(
  c(joint_rows, single_family_rows),
  fill = TRUE
))
joint_fits <- data.table::rbindlist(joint_fit_rows, fill = TRUE)
write_result_tables(joint_effects, joint_fits, "joint_family")

vif_rows <- list()
case_indicators <- panel[
  panel$is_retraction &
    rowSums(panel[, family_columns, drop = FALSE]) > 0L,
  family_columns,
  drop = FALSE
]
for (family in family_columns) {
  response_values <- as.integer(case_indicators[[family]] %in% TRUE)
  other_columns <- setdiff(family_columns, family)
  predictors <- as.data.frame(case_indicators[, other_columns, drop = FALSE])
  fit <- stats::lm(response_values ~ ., data = predictors)
  r_squared <- summary(fit)$r.squared
  vif_rows[[length(vif_rows) + 1L]] <- data.frame(
    analysis_set = "multi_family_cases",
    term = family,
    vif = 1 / max(1e-12, 1 - r_squared),
    stringsAsFactors = FALSE
  )
}
controls_per_group <- data.table::as.data.table(panel)[
  is_retraction == FALSE,
  .(groups = data.table::uniqueN(match_group)),
  by = openalex_work_id
]
reuse_audit <- data.frame(
  unique_controls = nrow(controls_per_group),
  controls_reused_across_groups = sum(controls_per_group$groups > 1L),
  max_groups_per_control = max(controls_per_group$groups),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  as.data.frame(data.table::rbindlist(vif_rows, fill = TRUE)),
  file.path(audit_table_dir, "joint_family_collinearity.csv")
)
write_csv_utf8(
  reuse_audit,
  file.path(audit_table_dir, "joint_family_control_reuse_audit.csv")
)

institutions <- readRDS(file.path(
  processed_dir,
  "p1",
  "institutions_enriched.rds"
))
tier_registry <- data.table::fread(
  file.path(
    project_dir,
    "data",
    "reference",
    "mappings",
    "institution_tier_registry_v1.csv"
  ),
  encoding = "UTF-8",
  data.table = FALSE
)
registry_flags <- data.table::as.data.table(tier_registry)[
  ,
  .(
    registry_985 = any(tier_name == "985"),
    registry_211 = any(tier_name == "211"),
    registry_double_first_class_2017 = any(
      tier_name == "double_first_class_2017"
    ),
    registry_double_first_class_2022 = any(
      tier_name == "double_first_class_2022"
    )
  ),
  by = openalex_institution_id
]

expand_institution_links <- function(data, work_column) {
  rows <- vector("list", nrow(data))
  for (index in seq_len(nrow(data))) {
    institution_ids <- data$institution_ids[[index]]
    if (is.null(institution_ids) || length(institution_ids) == 0L) {
      next
    }
    countries <- unique(toupper(unlist(data$country_codes[[index]])))
    countries <- countries[
      !is.na(countries) & countries != ""
    ]
    rows[[index]] <- data.frame(
      work_id = data[[work_column]][[index]],
      author_id = data$author_id[[index]],
      institution_id = institution_ids,
      inferred_country = if (length(countries) == 1L) {
        countries[[1L]]
      } else {
        NA_character_
      },
      stringsAsFactors = FALSE
    )
  }
  unique(data.table::rbindlist(rows, fill = TRUE))
}

institution_links <- data.table::rbindlist(
  list(
    expand_institution_links(case_authors, "openalex_work_id"),
    expand_institution_links(control_authors, "control_work_id")
  ),
  fill = TRUE
)
institution_links <- merge(
  institution_links,
  institutions[, c(
    "institution_id",
    "country_code",
    "tier_985",
    "tier_211",
    "tier_double_first_class_2017",
    "tier_double_first_class_2022"
  ), drop = FALSE],
  by = "institution_id",
  all.x = TRUE,
  sort = FALSE
)
institution_links <- merge(
  institution_links,
  registry_flags,
  by.x = "institution_id",
  by.y = "openalex_institution_id",
  all.x = TRUE,
  sort = FALSE
)
institution_links$effective_country <- ifelse(
  !is.na(institution_links$country_code) &
    institution_links$country_code != "",
  toupper(institution_links$country_code),
  institution_links$inferred_country
)
institution_links$tier_985 <-
  institution_links$tier_985 %in% TRUE |
  institution_links$registry_985 %in% TRUE
institution_links$tier_211 <-
  institution_links$tier_211 %in% TRUE |
  institution_links$registry_211 %in% TRUE
institution_links$tier_double_first_class_2017 <-
  institution_links$tier_double_first_class_2017 %in% TRUE |
  institution_links$registry_double_first_class_2017 %in% TRUE
institution_links$tier_double_first_class_2022 <-
  institution_links$tier_double_first_class_2022 %in% TRUE |
  institution_links$registry_double_first_class_2022 %in% TRUE
work_year <- unique(panel[, c("openalex_work_id", "publication_year")])
institution_links$publication_year <- work_year$publication_year[
  match(institution_links$work_id, work_year$openalex_work_id)
]
institution_links$is_mainland <-
  institution_links$effective_country == "CN"
institution_links$tier_rule <- ifelse(
  is.na(institution_links$publication_year),
  "unknown",
  ifelse(
    institution_links$publication_year <= 2016L,
    "985_211",
    ifelse(
      institution_links$publication_year <= 2021L,
      "double_first_class_2017",
      "double_first_class_2022"
    )
  )
)
institution_links$national_key_institution <- ifelse(
  !institution_links$is_mainland,
  FALSE,
  ifelse(
    institution_links$tier_rule == "985_211",
    institution_links$tier_985 | institution_links$tier_211,
    ifelse(
      institution_links$tier_rule == "double_first_class_2017",
      institution_links$tier_double_first_class_2017,
      institution_links$tier_double_first_class_2022
    )
  )
)
institution_structure <- data.table::as.data.table(institution_links)[
  ,
  .(
    institution_links = .N,
    all_country_known = all(
      !is.na(effective_country) & effective_country != ""
    ),
    mainland_links = sum(is_mainland),
    national_key_mainland_links = sum(
      is_mainland & national_key_institution
    ),
    nonnational_mainland_links = sum(
      is_mainland & !national_key_institution
    )
  ),
  by = work_id
]
institution_structure$cross_tier_recovered <- ifelse(
  !institution_structure$all_country_known,
  NA,
  institution_structure$national_key_mainland_links > 0L &
    institution_structure$nonnational_mainland_links > 0L
)
panel$cross_tier_recovered <- institution_structure$cross_tier_recovered[
  match(panel$openalex_work_id, institution_structure$work_id)
]
panel$cross_tier_recovered_observed <- !is.na(panel$cross_tier_recovered)
case_group_cross_tier_complete <- tapply(
  panel$cross_tier_recovered_observed[panel$is_retraction],
  panel$match_group[panel$is_retraction],
  all
)
control_group_cross_tier_complete <- tapply(
  panel$cross_tier_recovered_observed[!panel$is_retraction],
  panel$match_group[!panel$is_retraction],
  all
)
cross_tier_complete_groups <- names(case_group_cross_tier_complete)[
  case_group_cross_tier_complete &
    control_group_cross_tier_complete[
      names(case_group_cross_tier_complete)
    ]
]
cross_tier_complete_groups <- cross_tier_complete_groups[
  !is.na(cross_tier_complete_groups)
]
panel$cross_tier_recovered_group_complete <-
  as.character(panel$match_group) %in% cross_tier_complete_groups

cross_tier_recovery_rows <- list()
for (family in family_columns) {
  recovery_panel <- panel
  recovery_panel$cross_tier <- recovery_panel$cross_tier_recovered
  recovery_panel$institution_observed <-
    recovery_panel$cross_tier_recovered_observed
  recovery_panel$analysis_institution_eligible <-
    recovery_panel$cross_tier_recovered_group_complete
  recovery_data <- optimization_prepare_family_data(
    recovery_panel,
    family,
    require_institution = TRUE
  )
  conditional <- optimization_conditional_binary(
    recovery_data,
    "cross_tier",
    family,
    analysis_set = "country_and_registry_tier_recovery"
  )
  mixed <- optimization_mixed_binary(
    recovery_data,
    "cross_tier",
    family,
    analysis_set = "country_and_registry_tier_recovery"
  )
  cross_tier_recovery_rows[[length(cross_tier_recovery_rows) + 1L]] <-
    conditional$effect
  cross_tier_recovery_rows[[length(cross_tier_recovery_rows) + 1L]] <-
    mixed$effect
}
cross_tier_recovery_effects <- add_effect_fdr(data.table::rbindlist(
  cross_tier_recovery_rows,
  fill = TRUE
))
write_csv_utf8(
  cross_tier_recovery_effects,
  file.path(audit_table_dir, "institution_tier_recovery_effects.csv")
)
institution_tier_recovery_flow <- data.frame(
  metric = c(
    "works_with_deterministic_tier",
    "works_without_deterministic_tier",
    "cross_tier_groups_recovered_complete",
    "original_institution_complete_groups"
  ),
  value = c(
    sum(panel$cross_tier_recovered_observed),
    sum(!panel$cross_tier_recovered_observed),
    length(cross_tier_complete_groups),
    length(unique(panel$match_group[
      panel$analysis_institution_eligible %in% TRUE
    ]))
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  institution_tier_recovery_flow,
  file.path(audit_table_dir, "institution_tier_recovery_flow.csv")
)

recovery_effect_rows <- list()
recovery_fit_rows <- list()
panel$institution_observed_original <- panel$institution_observed
panel$institution_observed <- !is.na(panel$international_recovered)
panel$analysis_institution_eligible <-
  !is.na(panel$international_recovered)
for (family in family_columns) {
  recovery_data <- optimization_prepare_family_data(
    panel,
    family,
    require_institution = TRUE
  )
  for (model_type in c("conditional", "mixed")) {
    result <- if (model_type == "conditional") {
      optimization_conditional_binary(
        recovery_data,
        "international_recovered",
        family,
        analysis_set = "country_field_recovery"
      )
    } else {
      optimization_mixed_binary(
        recovery_data,
        "international_recovered",
        family,
        analysis_set = "country_field_recovery"
      )
    }
    recovery_effect_rows[[length(recovery_effect_rows) + 1L]] <-
      result$effect
    recovery_fit_rows[[length(recovery_fit_rows) + 1L]] <- result$fit
  }
}
recovery_effects <- add_effect_fdr(data.table::rbindlist(
  recovery_effect_rows,
  fill = TRUE
))
recovery_fits <- data.table::rbindlist(recovery_fit_rows, fill = TRUE)
write_result_tables(
  recovery_effects,
  recovery_fits,
  "institution_country_recovery"
)

recovery_flow <- data.frame(
  metric = c(
    "works_with_country_known",
    "works_international_recovered",
    "works_country_unknown",
    "rows_in_original_institution_complete",
    "rows_recovered_outside_original_complete",
    "original_complete_rows_with_international"
  ),
  value = c(
    sum(!is.na(panel$international_recovered)),
    sum(panel$international_recovered %in% TRUE),
    sum(is.na(panel$international_recovered)),
    sum(panel$institution_observed_original %in% TRUE),
    sum(
      !panel$institution_observed_original %in% TRUE &
        !is.na(panel$international_recovered)
    ),
    sum(
      panel$institution_observed_original %in% TRUE &
        panel$international_recovered %in% TRUE
    )
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  recovery_flow,
  file.path(audit_table_dir, "institution_country_recovery_flow.csv")
)

write_audit_manifest()
message("Paper-level optimization sensitivities completed.")
