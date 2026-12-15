project_root_for_optimization <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

read_optimization_table <- function(project_root, filename) {
  utils::read.csv(
    file.path(project_root, "data/outputs/audits/tables", filename),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

test_that("shared-author dose uses the frozen any-retraction definition", {
  project_root <- project_root_for_optimization()
  flow <- read_optimization_table(
    project_root,
    "shared_author_dose_flow.csv"
  )
  flow_values <- setNames(flow$value, flow$metric)

  expect_equal(unname(flow_values[["groups_with_shared_author"]]), 13260)
  expect_equal(
    unname(flow_values[["controls_sharing_any_retraction_author"]]),
    17978
  )
  expect_equal(
    unname(flow_values[["groups_with_within_match_shared_author"]]),
    189
  )
})

test_that("primary model decision table records conflicts", {
  project_root <- project_root_for_optimization()
  consistency <- read_optimization_table(
    project_root,
    "paper_model_consistency.csv"
  )

  expect_equal(nrow(consistency), 12L)
  primary <- read_optimization_table(
    project_root,
    "primary_effects_optimized.csv"
  )
  expect_equal(nrow(primary), 12L)
  expect_equal(unique(primary$primary_model), "matched_conditional")
  expect_equal(
    sum(consistency$decision == "direction_conflict"),
    1L
  )
  expect_equal(
    consistency$decision[
      consistency$analysis_family == "family_plagiarism_authorship" &
        consistency$outcome == "domestic_cross_province"
    ],
    "mixed_significant_conditional_not"
  )
})

test_that("joint family model audits control reuse instead of assuming it", {
  project_root <- project_root_for_optimization()
  reuse <- read_optimization_table(
    project_root,
    "joint_family_control_reuse_audit.csv"
  )
  effects <- read_optimization_table(
    project_root,
    "joint_family_effects.csv"
  )

  expect_equal(reuse$unique_controls[[1L]], 44287L)
  expect_equal(reuse$controls_reused_across_groups[[1L]], 0L)
  image_international <- effects[
    effects$analysis_set == "joint_multi_family_conditional" &
      effects$analysis_family == "family_image_integrity" &
      effects$outcome == "international",
    ,
    drop = FALSE
  ]
  expect_equal(
    image_international$effect_ratio,
    0.7099036,
    tolerance = 1e-6
  )
  expect_lt(image_international$ci_high, 1)
})

test_that("institution recovery restores cross-tier comparison groups", {
  project_root <- project_root_for_optimization()
  flow <- read_optimization_table(
    project_root,
    "institution_tier_recovery_flow.csv"
  )
  flow_values <- setNames(flow$value, flow$metric)
  effects <- read_optimization_table(
    project_root,
    "institution_tier_recovery_effects.csv"
  )

  expect_equal(
    unname(flow_values[["cross_tier_groups_recovered_complete"]]),
    21325
  )
  expect_true(all(effects$ci_high < 1))
})

test_that("network primary signal is cross-year repeat cooperation", {
  project_root <- project_root_for_optimization()
  primary <- read_optimization_table(
    project_root,
    "network_primary_signal.csv"
  )
  bootstrap <- read_optimization_table(
    project_root,
    "network_edge_bootstrap_summary.csv"
  )

  expect_equal(primary$primary_statistic, "multi_year_repeat_edges")
  expect_equal(primary$observed, 2123)
  expect_equal(primary$null_multiplier, 2123 / 261.09, tolerance = 1e-12)
  multi_year <- bootstrap[
    bootstrap$statistic == "multi_year_repeat_edges",
    ,
    drop = FALSE
  ]
  expect_lt(multi_year$ci_low, 2123)
  expect_gt(multi_year$ci_high, 2123)
})

test_that("cluster enrichment is reported after batch exemptions", {
  project_root <- project_root_for_optimization()
  scenario <- read_optimization_table(
    project_root,
    "audit_cluster_scenario_summary.csv"
  )
  both <- scenario[
    scenario$scenario == "exclude_top_publisher_and_2023",
    ,
    drop = FALSE
  ]

  expect_equal(nrow(scenario), 4L)
  expect_equal(both$clusters, 25L)
  expect_equal(both$clusters_enriched, 5L)
})

test_that("funding scope removes directional coverage claim", {
  project_root <- project_root_for_optimization()
  contrasts <- read_optimization_table(
    project_root,
    "funding_coverage_difference_intervals.csv"
  )
  scope <- read_optimization_table(
    project_root,
    "funding_h5_scope_final.csv"
  )

  controls <- contrasts[
    contrasts$comparison_group == "matched_controls",
    ,
    drop = FALSE
  ]
  expect_equal(controls$direction, "inconclusive")
  expect_equal(scope$verified_awards[[1L]], 10L)
  expect_equal(scope$verification_queue_awards[[1L]], 25L)
  expect_equal(scope$cross_cluster_award_reuse[[1L]], 0L)
})
