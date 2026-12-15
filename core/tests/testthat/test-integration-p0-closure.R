project_root_for_p0_closure <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

read_p0_closure_table <- function(project_root, filename) {
  utils::read.csv(
    file.path(project_root, "data/outputs/audits/tables", filename),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

test_that("unstable team-size strata are audited with exact and Firth methods", {
  project_root <- project_root_for_p0_closure()
  summary <- read_p0_closure_table(
    project_root,
    "p1c_unstable_strata_exact_firth_summary.csv"
  )
  values <- setNames(summary$value, summary$metric)

  expect_equal(unname(values[["unstable_strata_targets"]]), 6)
  expect_equal(unname(values[["exact_unstable"]]), 6)
  expect_true(unname(values[["firth_logistic_available"]]) %in% c(0, 1))
  expect_lte(
    unname(values[["firth_logistic_ok"]]),
    unname(values[["unstable_strata_targets"]])
  )
})

test_that("family-stratified network null distinguishes repeat and cross-year excess", {
  project_root <- project_root_for_p0_closure()
  summary <- read_p0_closure_table(
    project_root,
    "network_family_stratified_null_summary.csv"
  )

  expect_equal(nrow(summary), 3L)
  expect_true(all(summary$multi_year_observed_null_ratio > 1))
  publication <- summary[
    summary$analysis_family == "family_publication_process",
    ,
    drop = FALSE
  ]
  image <- summary[
    summary$analysis_family == "family_image_integrity",
    ,
    drop = FALSE
  ]
  expect_gt(publication$repeat_observed_null_ratio[[1L]], 1)
  expect_lt(image$repeat_observed_null_ratio[[1L]], 1)
  expect_lt(publication$repeat_p_one_sided[[1L]], 0.01)
})

test_that("funder identity reconciliation reduces duplicate labels", {
  project_root <- project_root_for_p0_closure()
  summary <- read_p0_closure_table(
    project_root,
    "funding_identity_summary.csv"
  )
  values <- setNames(
    suppressWarnings(as.numeric(summary$value)),
    summary$metric
  )

  expect_equal(unname(values[["sample_papers"]]), 250)
  expect_equal(unname(values[["papers_with_unified_funders"]]), 163)
  expect_gt(
    unname(values[["raw_labels_per_funded_paper"]]),
    unname(values[["unified_entities_per_funded_paper"]])
  )
  expect_equal(unname(values[["papers_with_reused_funder"]]), 143)
  expect_true(file.exists(file.path(
    project_root,
    "data/reference/mappings/funder_identity_crosswalk_v1.csv"
  )))
})

test_that("matching-entry overlap weights stop when positivity fails", {
  project_root <- project_root_for_p0_closure()
  diagnostics <- read_p0_closure_table(
    project_root,
    "match_entry_overlap_diagnostics.csv"
  )
  status <- read_p0_closure_table(
    project_root,
    "match_entry_overlap_status.csv"
  )
  values <- setNames(diagnostics$value, diagnostics$metric)

  expect_equal(unname(values[["eligible_cases"]]), 24660)
  expect_equal(unname(values[["matched_cases"]]), 22198)
  expect_equal(unname(values[["unmatched_cases"]]), 2462)
  expect_equal(status$effects_estimated[[1L]], 0)
  expect_match(status$status[[1L]], "positivity_failed")
})

test_that("frozen primary effects table carries sample size and FDR", {
  project_root <- project_root_for_p0_closure()
  primary <- utils::read.csv(
    file.path(
      project_root,
      "data/outputs/final/tables/primary_effects_frozen.csv"
    ),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )

  expect_equal(nrow(primary), 12L)
  expect_equal(unique(primary$primary_model), "matched_conditional")
  expect_true(all(is.finite(primary$primary_bh_fdr)))
  expect_true(all(primary$model_cases > 0))
  expect_equal(
    unique(primary$inference_tier),
    "exploratory_institution_completeness_gate"
  )
  expect_equal(primary$primary_sample_share[[1L]], 12373 / 22198,
    tolerance = 1e-12
  )
})
