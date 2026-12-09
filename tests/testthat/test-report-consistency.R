project_root_for_report <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

read_text <- function(path) {
  paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

normalize_lf <- function(bytes) {
  if (length(bytes) < 2L) return(bytes)
  crlf <- bytes[-length(bytes)] == as.raw(0x0D) & bytes[-1L] == as.raw(0x0A)
  drop <- logical(length(bytes))
  drop[which(crlf)] <- TRUE
  bytes[!drop]
}

sha256_lf <- function(path) {
  bytes <- readBin(path, what = "raw", n = file.info(path)$size)
  digest::digest(normalize_lf(bytes), algo = "sha256", serialize = FALSE)
}

extract_block <- function(text, start_pattern) {
  match <- regexpr(start_pattern, text, perl = TRUE)
  if (match[1] < 0) return("")
  start <- match[1]
  end <- attr(match, "match.length") + start - 1
  substring(text, start, end)
}

test_that("report local assets resolve and images carry alt text", {
  project_root <- project_root_for_report()
  html <- read_text(file.path(project_root, "reports", "final-report.html"))
  refs <- regmatches(html, gregexpr('(?:src|href)="([^"]+)"', html, perl = TRUE))[[1]]
  refs <- sub('^(?:src|href)="', "", refs)
  refs <- sub('"$', "", refs)
  local_refs <- refs[!grepl("^(https?:|#|mailto:|data:)", refs)]
  missing <- local_refs[!file.exists(file.path(project_root, "reports", local_refs))]
  expect_equal(missing, character(0))
  expect_false(any(grepl("^https?:", refs)))

  img_tags <- regmatches(html, gregexpr("<img\\b[^>]*>", html, perl = TRUE))[[1]]
  expect_true(length(img_tags) > 0)
  expect_equal(img_tags[!grepl("\\balt=", img_tags)], character(0))

  ids <- regmatches(html, gregexpr('\\bid="([^"]+)"', html, perl = TRUE))[[1]]
  ids <- sub('^id="', "", ids)
  ids <- sub('"$', "", ids)
  expect_equal(anyDuplicated(ids), 0L)
})

test_that("report data constants match frozen tables", {
  project_root <- project_root_for_report()
  js <- read_text(file.path(project_root, "reports", "assets", "html-report", "data.js"))

  monthly_block <- extract_block(js, "(?s)const monthly2023 = \\[.*?\\];")
  monthly_tokens <- regmatches(monthly_block, gregexpr("p: [0-9]+", monthly_block, perl = TRUE))[[1]]
  monthly_values <- as.integer(sub("p: ", "", monthly_tokens))
  monthly_csv <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "event_2023_monthly.csv"),
    check.names = FALSE
  )
  expect_equal(monthly_values, monthly_csv$papers)

  network_block <- extract_block(js, "(?s)const network = \\{.*?\\};")
  raw_match <- regmatches(network_block, regexpr("raw: \\[([0-9.]+), ([0-9.]+)\\]", network_block, perl = TRUE))
  raw_values <- as.numeric(strsplit(gsub("raw: \\[|\\]", "", raw_match), ",")[[1]])
  per1000_match <- regmatches(network_block, regexpr("per1000: \\[([0-9.]+), ([0-9.]+)\\]", network_block, perl = TRUE))
  per1000_values <- as.numeric(strsplit(gsub("per1000: \\[|\\]", "", per1000_match), ",")[[1]])
  network_csv <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "control_network_comparison.csv"),
    check.names = FALSE
  )
  expect_equal(
    raw_values,
    as.numeric(round(c(
      network_csv$case_value[network_csv$metric == "multi_year_observed_null_multiplier"],
      network_csv$control_value[network_csv$metric == "multi_year_observed_null_multiplier"]
    ), 2))
  )
  expect_equal(
    per1000_values,
    as.numeric(round(c(
      network_csv$case_value[network_csv$metric == "multi_year_excess_per_1000_pair_occurrences"],
      network_csv$control_value[network_csv$metric == "multi_year_excess_per_1000_pair_occurrences"]
    ), 2))
  )

  within_block <- extract_block(js, "(?s)const within = \\[.*?\\];")
  within_tokens <- regmatches(within_block, gregexpr("est: -?[0-9.]+", within_block, perl = TRUE))[[1]]
  within_values <- as.numeric(sub("est: ", "", within_tokens))
  models_csv <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "batch_within_publisher_models.csv"),
    check.names = FALSE
  )
  primary <- models_csv[models_csv$scenario == "primary" & models_csv$model == "lpm_publisher_year_fe", ]
  expect_equal(
    within_values,
    as.numeric(round(primary$estimate_per100[match(
      c("family_publication_process", "family_image_integrity", "family_plagiarism_authorship"),
      primary$family
    )], 1))
  )

  support_block <- extract_block(js, "(?s)const supportStages = \\[.*?\\];")
  support_tokens <- regmatches(support_block, gregexpr("n: [0-9]+", support_block, perl = TRUE))[[1]]
  support_values <- as.integer(sub("n: ", "", support_tokens))
  strata <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "batch_within_publisher_year_support.csv"),
    check.names = FALSE
  )
  has_both <- strata[strata$has_mega == "TRUE" & strata$has_singleton == "TRUE", ]
  papers_ok <- has_both[has_both$papers_mega >= 20 & has_both$papers_singleton >= 20, ]
  primary_ok <- papers_ok[papers_ok$batches_mega >= 5 & papers_ok$batches_singleton >= 5, ]
  relaxed_ok <- has_both[has_both$papers_mega >= 10 & has_both$papers_singleton >= 10 &
    has_both$batches_mega >= 3 & has_both$batches_singleton >= 3, ]
  expect_equal(
    support_values,
    c(nrow(strata), nrow(has_both), nrow(papers_ok), nrow(primary_ok), nrow(relaxed_ok))
  )
})

test_that("every rendered figure has drill metadata", {
  project_root <- project_root_for_report()
  html <- read_text(file.path(project_root, "reports", "final-report.html"))
  js <- read_text(file.path(project_root, "reports", "assets", "html-report", "data.js"))
  fig_keys <- regmatches(html, gregexpr('data-figure="([^"]+)"', html, perl = TRUE))[[1]]
  fig_keys <- unique(sub('^data-figure="', "", fig_keys))
  fig_keys <- sub('"$', "", fig_keys)
  expect_true(length(fig_keys) > 0)
  missing <- fig_keys[!vapply(fig_keys, function(key) {
    grepl(paste0("\\b", key, ": \\{"), js, perl = TRUE)
  }, logical(1))]
  expect_equal(missing, character(0))
})

test_that("module data matches frozen tables", {
  project_root <- project_root_for_report()
  js <- read_text(file.path(
    project_root, "reports", "assets", "html-report", "module-data.js"
  ))
  json_text <- sub("(?s)^.*?window\\.MODULE_DATA\\s*=\\s*", "", js, perl = TRUE)
  json_text <- sub(";\\s*$", "", json_text, perl = TRUE)
  module <- jsonlite::fromJSON(json_text, simplifyVector = FALSE)

  pipeline <- module$sampleFlow$pipeline
  pipeline_values <- vapply(pipeline, function(x) x$value, numeric(1))
  registry <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "analysis_sample_registry.csv"),
    check.names = FALSE
  )
  expect_equal(
    pipeline_values[match("main_sample", vapply(pipeline, function(x) x$id, character(1)))],
    registry$cases[registry$sample_name == "descriptive_full"]
  )
  branch_ids <- vapply(module$sampleFlow$branches, function(x) x$id, character(1))
  branch_values <- vapply(module$sampleFlow$branches, function(x) x$value, numeric(1))
  expect_equal(branch_values[branch_ids == "matched"],
    registry$cases[registry$sample_name == "matched_any_control"])
  expect_equal(branch_values[branch_ids == "zero_control"], 2776)
  expect_equal(branch_values[branch_ids == "network"],
    registry$cases[registry$sample_name == "network_complete"])
  expect_equal(branch_values[branch_ids == "batches"], 6794)
  expect_equal(branch_values[branch_ids == "within"], 2280)

  monthly_values <- vapply(module$event2023$monthly, function(x) x$papers, numeric(1))
  monthly_csv <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "event_2023_monthly.csv"),
    check.names = FALSE
  )
  expect_equal(monthly_values, monthly_csv$papers)
  expect_equal(length(module$event2023$dailyBatches), nrow(read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "event_2023_same_day_batches.csv"),
    check.names = FALSE
  )))

  scenarios <- module$thresholdLab$scenarios
  scenario_values <- vapply(scenarios, function(x) x$megaPapers, numeric(1))
  sensitivity <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "batch_typology_sensitivity.csv"),
    check.names = FALSE
  )
  expect_equal(scenario_values, sensitivity$mega_papers)

  strata <- module$support$strata
  expect_equal(length(strata), 755)
  stages <- vapply(module$support$stages, function(x) x$n, numeric(1))
  support <- read.csv(
    file.path(project_root, "data", "outputs", "audits", "tables", "batch_within_publisher_year_support.csv"),
    check.names = FALSE
  )
  has_both <- support[support$has_mega == "TRUE" & support$has_singleton == "TRUE", ]
  papers_ok <- has_both[has_both$papers_mega >= 20 & has_both$papers_singleton >= 20, ]
  primary_ok <- papers_ok[papers_ok$batches_mega >= 5 & papers_ok$batches_singleton >= 5, ]
  relaxed_ok <- has_both[has_both$papers_mega >= 10 & has_both$papers_singleton >= 10 &
    has_both$batches_mega >= 3 & has_both$batches_singleton >= 3, ]
  expect_equal(
    stages,
    c(nrow(support), nrow(has_both), nrow(papers_ok), nrow(primary_ok), nrow(relaxed_ok))
  )
  expect_equal(length(module$support$models), 3)
  expect_equal(length(module$support$byPublisher), 18)

  effects <- module$paperLayer$effects
  expect_equal(length(effects), 12)
  frozen <- read.csv(
    file.path(project_root, "data", "outputs", "final", "tables", "primary_effects_frozen.csv"),
    check.names = FALSE
  )
  expect_equal(
    vapply(effects, function(x) x$or, numeric(1)),
    round(frozen$primary_or, 3)
  )
  expect_equal(length(module$paperLayer$specs), 219)
  expect_equal(length(module$network$clusters), 25)
  expect_equal(length(module$evidence), 16)
  evidence_hashes <- vapply(module$evidence, function(item) {
    sha256_lf(file.path(project_root, item$table))
  }, character(1))
  expect_equal(
    evidence_hashes,
    vapply(module$evidence, function(item) item$tableHash, character(1))
  )
})

test_that("report SVG images reserve intrinsic dimensions", {
  project_root <- project_root_for_report()
  html <- read_text(file.path(project_root, "reports", "final-report.html"))
  img_tags <- regmatches(html, gregexpr("<img\\b[^>]*>", html, perl = TRUE))[[1]]
  svg_tags <- img_tags[grepl("\\.svg", img_tags)]
  expect_true(length(svg_tags) > 0)
  expect_equal(
    svg_tags[!grepl("\\bwidth=", svg_tags) | !grepl("\\bheight=", svg_tags)],
    character(0)
  )
})

test_that("dashboard states define chapters, questions and evidence", {
  project_root <- project_root_for_report()
  js <- read_text(file.path(project_root, "reports", "assets", "html-report", "data.js"))
  dash_block <- extract_block(js, "(?s)window\\.DASH_STATES = \\{.*?\\n\\};")
  expect_true(nchar(dash_block) > 0)
  question_count <- length(regmatches(dash_block, gregexpr("question: \"", dash_block))[[1]])
  expect_true(question_count >= 13)
  expect_true(grepl('chapter: "结论"', dash_block))
  expect_true(grepl('chapter: "判断"', dash_block))
  expect_true(grepl('index: "08 / 08"', dash_block))
  expect_true(grepl("evidence:", dash_block))
  expect_false(grepl("next:", dash_block))
})

test_that("module scripts and containers are registered", {
  project_root <- project_root_for_report()
  html <- read_text(file.path(project_root, "reports", "final-report.html"))
  module_ids <- regmatches(html, gregexpr('data-module="([^"]+)"', html, perl = TRUE))[[1]]
  module_ids <- unique(sub('^data-module="', "", module_ids))
  module_ids <- sub('"$', "", module_ids)
  expect_true(length(module_ids) >= 6)
  scripts <- regmatches(html, gregexpr('src="assets/html-report/charts/[^"]+"', html, perl = TRUE))[[1]]
  scripts <- sub('^src="', "", scripts)
  scripts <- sub('"$', "", scripts)
  expect_true(length(scripts) >= 6)
  missing <- scripts[!file.exists(file.path(project_root, "reports", scripts))]
  expect_equal(missing, character(0))
})
