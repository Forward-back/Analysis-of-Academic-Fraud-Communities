project_root_for_optimization_utils <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

test_that("optimization E-values are vectorized and monotone", {
  project_root <- project_root_for_optimization_utils()
  source(
    file.path(project_root, "R", "lib", "paper_model_utils.R"),
    local = TRUE
  )
  source(
    file.path(project_root, "R", "lib", "optimization_analysis.R"),
    local = TRUE
  )

  values <- optimization_evalue_or(c(0.5, 1, 2, NA))
  expect_length(values, 4L)
  expect_equal(values[[2L]], 1)
  expect_equal(values[[1L]], values[[3L]], tolerance = 1e-12)
  expect_true(is.na(values[[4L]]))
  expect_gt(values[[3L]], values[[2L]])
})

test_that("Newcombe difference interval keeps coverage difference", {
  project_root <- project_root_for_optimization_utils()
  source(
    file.path(project_root, "R", "lib", "paper_model_utils.R"),
    local = TRUE
  )
  source(
    file.path(project_root, "R", "lib", "optimization_analysis.R"),
    local = TRUE
  )

  interval <- optimization_newcombe_difference_interval(
    163,
    250,
    338,
    494
  )
  expect_lt(interval[["low"]], interval[["high"]])
  expect_lt(interval[["low"]], -0.0322)
  expect_gt(interval[["high"]], -0.0322)
})
