optimization_capture_model <- function(expression) {
  model_warnings <- character()
  result <- withCallingHandlers(
    tryCatch(force(expression), error = function(error) error),
    warning = function(warning) {
      model_warnings <<- c(model_warnings, conditionMessage(warning))
      invokeRestart("muffleWarning")
    }
  )
  list(model = result, warnings = unique(model_warnings))
}

optimization_effect <- function(
    model,
    term,
    exponentiate = TRUE,
    cluster = NULL) {
  if (is.null(cluster)) {
    coefficient_matrix <- summary(model)$coefficients
    return(paper_extract_coefficient(
      coefficient_matrix,
      term,
      exponentiate = exponentiate
    ))
  }

  estimates <- stats::coef(model)
  covariance <- sandwich::vcovCL(
    model,
    cluster = cluster,
    type = "HC0"
  )
  if (!term %in% names(estimates)) {
    return(data.frame(
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      stringsAsFactors = FALSE
    ))
  }
  estimate <- unname(estimates[[term]])
  std_error <- sqrt(unname(covariance[term, term]))
  z_value <- stats::qnorm(0.975)
  data.frame(
    estimate = estimate,
    std_error = std_error,
    effect_ratio = if (exponentiate) exp(estimate) else estimate,
    ci_low = if (exponentiate) {
      exp(estimate - z_value * std_error)
    } else {
      estimate - z_value * std_error
    },
    ci_high = if (exponentiate) {
      exp(estimate + z_value * std_error)
    } else {
      estimate + z_value * std_error
    },
    p_value = 2 * stats::pnorm(
      abs(estimate / std_error),
      lower.tail = FALSE
    ),
    stringsAsFactors = FALSE
  )
}

optimization_fit_status <- function(model, data, warnings = character()) {
  status <- "ok"
  converged <- FALSE
  singular <- NA
  if (inherits(model, "error")) {
    return(data.frame(
      status = "error",
      rows = nrow(data),
      cases = sum(data$is_retraction %in% TRUE),
      controls = sum(!data$is_retraction %in% TRUE),
      match_groups = length(unique(data$match_group)),
      converged = FALSE,
      singular = NA,
      warnings = paste(
        c(warnings, conditionMessage(model)),
        collapse = " | "
      ),
      stringsAsFactors = FALSE
    ))
  }
  if (inherits(model, "merMod")) {
    converged <- isTRUE(model@optinfo$conv$opt == 0L) &&
      length(unlist(model@optinfo$conv$lme4$messages)) == 0L
    singular <- tryCatch(
      lme4::isSingular(model),
      error = function(error) NA
    )
  } else if (inherits(model, "coxph")) {
    converged <- length(stats::coef(model)) > 0L &&
      all(is.finite(stats::coef(model)))
    singular <- any(!is.finite(stats::coef(model)))
  } else if (inherits(model, "glm") || inherits(model, "negbin")) {
    converged <- isTRUE(model$converged)
    singular <- any(!is.finite(stats::coef(model)))
  }
  if (!converged || isTRUE(singular)) {
    status <- "unstable"
  }
  data.frame(
    status = status,
    rows = nrow(data),
    cases = sum(data$is_retraction %in% TRUE),
    controls = sum(!data$is_retraction %in% TRUE),
    match_groups = length(unique(data$match_group)),
    converged = converged,
    singular = singular,
    warnings = paste(warnings, collapse = " | "),
    stringsAsFactors = FALSE
  )
}

optimization_conditional_binary <- function(
    data,
    outcome,
    analysis_family,
    analysis_set,
    extra_formula = NULL,
    weights = NULL) {
  model_data <- data[!is.na(data[[outcome]]), , drop = FALSE]
  model_data$model_outcome <- as.integer(model_data[[outcome]])
  formula <- paste(
    "model_outcome ~ is_retraction + team_size_bin",
    if (!is.null(extra_formula)) paste("+", extra_formula) else "",
    "+ strata(match_group)"
  )
  captured <- optimization_capture_model(
    survival::clogit(
      stats::as.formula(formula),
      data = model_data,
      weights = weights
    )
  )
  if (inherits(captured$model, "error")) {
    effect <- data.frame(
      model_type = "matched_conditional",
      analysis_set = analysis_set,
      analysis_family = analysis_family,
      outcome = outcome,
      effect_scale = "odds_ratio",
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      stringsAsFactors = FALSE
    )
  } else {
    effect <- cbind(
      data.frame(
        model_type = "matched_conditional",
        analysis_set = analysis_set,
        analysis_family = analysis_family,
        outcome = outcome,
        effect_scale = "odds_ratio",
        stringsAsFactors = FALSE
      ),
      paper_extract_coefficient(
        summary(captured$model)$coefficients,
        "is_retractionTRUE"
      )
    )
  }
  fit <- optimization_fit_status(
    captured$model,
    model_data,
    captured$warnings
  )
  fit <- cbind(
    data.frame(
      model_type = "matched_conditional",
      analysis_set = analysis_set,
      analysis_family = analysis_family,
      outcome = outcome,
      stringsAsFactors = FALSE
    ),
    fit
  )
  list(effect = effect, fit = fit)
}

optimization_mixed_binary <- function(
    data,
    outcome,
    analysis_family,
    analysis_set,
    extra_formula = NULL) {
  model_data <- data[!is.na(data[[outcome]]), , drop = FALSE]
  model_data$model_outcome <- as.integer(model_data[[outcome]])
  formula <- paste(
    "model_outcome ~ is_retraction + team_size_bin +",
    "publication_year_c + publication_year_c2 + match_layer +",
    "field_group + openalex_type + publisher_group",
    if (!is.null(extra_formula)) paste("+", extra_formula) else "",
    "+ (1 | match_group)"
  )
  captured <- optimization_capture_model(
    lme4::glmer(
      stats::as.formula(formula),
      data = model_data,
      family = stats::binomial(),
      nAGQ = 0,
      control = lme4::glmerControl(
        optimizer = "bobyqa",
        optCtrl = list(maxfun = 30000)
      )
    )
  )
  if (inherits(captured$model, "error")) {
    effect <- data.frame(
      model_type = "adjusted_mixed",
      analysis_set = analysis_set,
      analysis_family = analysis_family,
      outcome = outcome,
      effect_scale = "odds_ratio",
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      stringsAsFactors = FALSE
    )
  } else {
    effect <- cbind(
      data.frame(
        model_type = "adjusted_mixed",
        analysis_set = analysis_set,
        analysis_family = analysis_family,
        outcome = outcome,
        effect_scale = "odds_ratio",
        stringsAsFactors = FALSE
      ),
      paper_extract_coefficient(
        summary(captured$model)$coefficients,
        "is_retractionTRUE"
      )
    )
  }
  fit <- optimization_fit_status(
    captured$model,
    model_data,
    captured$warnings
  )
  fit <- cbind(
    data.frame(
      model_type = "adjusted_mixed",
      analysis_set = analysis_set,
      analysis_family = analysis_family,
      outcome = outcome,
      stringsAsFactors = FALSE
    ),
    fit
  )
  list(effect = effect, fit = fit)
}

optimization_team_size <- function(
    data,
    analysis_family,
    analysis_set) {
  model_data <- data[
    is.finite(data$team_size) & data$team_size > 0,
    ,
    drop = FALSE
  ]
  captured <- optimization_capture_model(
    MASS::glm.nb(
      team_size ~ is_retraction + publication_year_c +
        publication_year_c2 + match_layer + field_group +
        openalex_type + publisher_group,
      data = model_data
    )
  )
  if (inherits(captured$model, "error")) {
    effect <- data.frame(
      model_type = "cluster_robust_negative_binomial",
      analysis_set = analysis_set,
      analysis_family = analysis_family,
      outcome = "team_size",
      effect_scale = "incidence_rate_ratio",
      estimate = NA_real_,
      std_error = NA_real_,
      effect_ratio = NA_real_,
      ci_low = NA_real_,
      ci_high = NA_real_,
      p_value = NA_real_,
      stringsAsFactors = FALSE
    )
  } else {
    effect <- cbind(
      data.frame(
        model_type = "cluster_robust_negative_binomial",
        analysis_set = analysis_set,
        analysis_family = analysis_family,
        outcome = "team_size",
        effect_scale = "incidence_rate_ratio",
        stringsAsFactors = FALSE
      ),
      optimization_effect(
        captured$model,
        "is_retractionTRUE",
        cluster = model_data$match_group
      )
    )
  }
  fit <- optimization_fit_status(
    captured$model,
    model_data,
    captured$warnings
  )
  fit <- cbind(
    data.frame(
      model_type = "cluster_robust_negative_binomial",
      analysis_set = analysis_set,
      analysis_family = analysis_family,
      outcome = "team_size",
      stringsAsFactors = FALSE
    ),
    fit
  )
  list(effect = effect, fit = fit)
}

optimization_prepare_family_data <- function(
    data,
    family,
    require_institution = TRUE) {
  family_case_groups <- unique(data$match_group[
    data$is_retraction & data[[family]] %in% TRUE
  ])
  model_data <- data[
    (
      data$is_retraction & data[[family]] %in% TRUE
    ) |
      (
        !data$is_retraction &
          data$match_group %in% family_case_groups
      ),
    ,
    drop = FALSE
  ]
  if (require_institution) {
    model_data <- model_data[
      model_data$analysis_institution_eligible &
        model_data$institution_observed,
      ,
      drop = FALSE
    ]
  }
  paper_prepare_covariates(model_data)
}

optimization_evalue_or <- function(effect_ratio) {
  if (length(effect_ratio) > 1L) {
    return(vapply(effect_ratio, optimization_evalue_or, numeric(1)))
  }
  if (!is.finite(effect_ratio) || effect_ratio <= 0) {
    return(NA_real_)
  }
  risk_ratio_approximation <- sqrt(
    if (effect_ratio < 1) 1 / effect_ratio else effect_ratio
  )
  risk_ratio_approximation +
    sqrt(risk_ratio_approximation * (risk_ratio_approximation - 1))
}

optimization_wilson_interval <- function(successes, total, confidence = 0.95) {
  if (!is.finite(total) || total <= 0) {
    return(c(low = NA_real_, high = NA_real_))
  }
  z_value <- stats::qnorm(1 - (1 - confidence) / 2)
  proportion <- successes / total
  denominator <- 1 + z_value^2 / total
  center <- (proportion + z_value^2 / (2 * total)) / denominator
  half_width <- z_value * sqrt(
    proportion * (1 - proportion) / total +
      z_value^2 / (4 * total^2)
  ) / denominator
  c(
    low = max(0, center - half_width),
    high = min(1, center + half_width)
  )
}

optimization_newcombe_difference_interval <- function(
    selected_successes,
    selected_total,
    comparator_successes,
    comparator_total,
    confidence = 0.95) {
  selected_interval <- optimization_wilson_interval(
    selected_successes,
    selected_total,
    confidence
  )
  comparator_interval <- optimization_wilson_interval(
    comparator_successes,
    comparator_total,
    confidence
  )
  difference <- selected_successes / selected_total -
    comparator_successes / comparator_total
  lower <- difference - sqrt(
    (selected_successes / selected_total - selected_interval[["low"]])^2 +
      (comparator_interval[["high"]] -
        comparator_successes / comparator_total)^2
  )
  upper <- difference + sqrt(
    (selected_interval[["high"]] -
      selected_successes / selected_total)^2 +
      (comparator_successes / comparator_total -
        comparator_interval[["low"]])^2
  )
  c(low = max(-1, lower), high = min(1, upper))
}
