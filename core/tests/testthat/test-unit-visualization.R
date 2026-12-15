project_root_for_visualization <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

read_visualization_config <- function(project_root) {
  yaml::read_yaml(file.path(
    project_root,
    "config",
    "visualization.yml"
  ))
}

read_visualization_review_config <- function(project_root) {
  yaml::read_yaml(file.path(
    project_root,
    "config",
    "visualization-review.yml"
  ))
}

test_that("project palettes preserve approved values", {
  config <- read_visualization_config(project_root_for_visualization())

  expect_equal(
    unlist(config$palettes$D[c(
      "primary",
      "secondary",
      "tertiary",
      "accent",
      "uncertain",
      "blue",
      "paper"
    )]),
    c(
      primary = "#DCA7EB",
      secondary = "#A0D0D0",
      tertiary = "#B7F5DE",
      accent = "#EAE936",
      uncertain = "#D5AABE",
      blue = "#A7C0DF",
      paper = "#FFFFFF"
    )
  )
  expect_equal(
    unlist(config$palettes$B[c(
      "primary",
      "secondary",
      "tertiary",
      "paper"
    )]),
    c(
      primary = "#2F8F9D",
      secondary = "#D96C62",
      tertiary = "#86B86E",
      paper = "#FFFFFF"
    )
  )
  expect_equal(
    unlist(config$palettes$C[c(
      "primary",
      "secondary",
      "tertiary",
      "paper"
    )]),
    c(
      primary = "#6FA35B",
      secondary = "#DE765B",
      tertiary = "#479DB5",
      paper = "#FFFFFF"
    )
  )
})

test_that("canonical visualization config keeps a short palette set", {
  config <- read_visualization_config(project_root_for_visualization())

  expect_setequal(names(config$palettes), c("D", "B", "C"))
  expect_setequal(
    names(config$auxiliary_palettes),
    c("viridis", "rdbu_r", "okabe_ito")
  )
  expect_null(config$review_palettes)
})

test_that("review palettes preserve the proposed color values", {
  config <- read_visualization_review_config(
    project_root_for_visualization()
  )

  expect_equal(
    unlist(config$review_palettes$tableau10),
    c(
      "#4E79A7",
      "#F28E2B",
      "#E15759",
      "#76B7B2",
      "#59A14F",
      "#EDC948",
      "#B07AA1",
      "#FF9DA7",
      "#9C755F",
      "#BAB0AC"
    )
  )
  expect_equal(
    unlist(config$review_palettes$viridis),
    c(
      "#440154",
      "#482878",
      "#3E4A89",
      "#31688E",
      "#26828E",
      "#1F9E89",
      "#35B779",
      "#6DCD59",
      "#B4DE2C",
      "#FDE725"
    )
  )
  expect_equal(
    unlist(config$review_palettes$okabe_ito),
    c(
      "#E69F00",
      "#56B4E9",
      "#009E73",
      "#F0E442",
      "#0072B2",
      "#D55E00",
      "#CC79A7"
    )
  )
})

test_that("palette review metrics cover every proposed palette", {
  metrics <- data.table::fread(
    file.path(
      project_root_for_visualization(),
      "data",
      "outputs",
      "audits",
      "tables",
      "palette_review_metrics.csv"
    ),
    encoding = "UTF-8",
    data.table = FALSE
  )

  expect_equal(nrow(metrics), 9L)
  expect_setequal(
    metrics$palette_id,
    c(
      "tableau10",
      "viridis",
      "rdbu",
      "bloomberg",
      "signed_pair",
      "tab10_soft",
      "gray_accent",
      "morandi_report",
      "okabe_ito"
    )
  )
  expect_equal(metrics$palette_id[[1]], "tableau10")
  expect_true(all(is.finite(metrics$minimum_contrast_vs_paper)))
  expect_lt(
    metrics$minimum_ciede2000_deutan[
      metrics$palette_id == "tableau10"
    ],
    2
  )
  expect_gt(
    metrics$minimum_ciede2000_test_subset_deutan[
      metrics$palette_id == "tableau10"
    ],
    10
  )
})

