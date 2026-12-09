project_root_for_deck <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

read_deck_text <- function(path) {
  paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

read_deck_csv <- function(root, relative_path) {
  utils::read.csv(
    file.path(root, relative_path),
    check.names = FALSE,
    stringsAsFactors = FALSE
  )
}

round_half_up_deck <- function(x, digits = 0) {
  factor <- 10^digits
  floor(x * factor + 0.5) / factor
}

round1_deck <- function(x) round_half_up_deck(x, 1)
round2_deck <- function(x) round_half_up_deck(x, 2)

load_deck <- function(root) {
  path <- file.path(root, "reports", "assets", "presentation", "deck-data.json")
  expect_true(file.exists(path))
  jsonlite::fromJSON(read_deck_text(path), simplifyVector = FALSE)
}

deck_value <- function(deck, key) {
  expect_true(key %in% names(deck$values))
  as.numeric(deck$values[[key]])
}

metric_value_deck <- function(df, key) {
  as.numeric(df$value[df$metric == key])
}

stage_value_deck <- function(df, key) {
  as.numeric(df$works[df$stage == key])
}

sample_value_deck <- function(df, key) {
  as.numeric(df$cases[df$sample_name == key])
}

test_that("deck sample flow matches frozen tables", {
  root <- project_root_for_deck()
  deck <- load_deck(root)
  coverage <- read_deck_csv(root, "data/outputs/app/tables/coverage.csv")
  ingest <- read_deck_csv(root, "data/outputs/audits/tables/p0_ingest_summary.csv")
  doi_fold <- read_deck_csv(root, "data/outputs/audits/tables/p0_doi_fold_summary.csv")
  openalex_flow <- read_deck_csv(root, "data/outputs/audits/tables/p0_openalex_sample_flow.csv")
  registry <- read_deck_csv(root, "data/outputs/audits/tables/analysis_sample_registry.csv")
  typology <- read_deck_csv(root, "data/outputs/audits/tables/batch_typology_summary.csv")

  expect_equal(deck_value(deck, "sampleFlow.notifications"), metric_value_deck(ingest, "notification_records"))
  expect_equal(deck_value(deck, "sampleFlow.retractionEvents"), metric_value_deck(coverage, "Retraction primary events"))
  expect_equal(deck_value(deck, "sampleFlow.coreRecords"), metric_value_deck(coverage, "Core-window records"))
  expect_equal(deck_value(deck, "sampleFlow.uniqueValidDois"), metric_value_deck(doi_fold, "unique_valid_dois"))
  expect_equal(deck_value(deck, "sampleFlow.mainlandCandidates"), stage_value_deck(openalex_flow, "china_candidate_dois"))
  expect_equal(deck_value(deck, "sampleFlow.mainSample"), sample_value_deck(registry, "descriptive_full"))
  expect_equal(deck_value(deck, "sampleFlow.matchedCases"), sample_value_deck(registry, "matched_any_control"))
  expect_equal(deck_value(deck, "sampleFlow.controls"), metric_value_deck(coverage, "Final non-retraction controls"))
  expect_equal(deck_value(deck, "sampleFlow.networkComplete"), sample_value_deck(registry, "network_complete"))
  expect_equal(deck_value(deck, "sampleFlow.batches"), metric_value_deck(typology, "batches"))
  expect_equal(
    deck_value(deck, "sampleFlow.networkCompleteShare"),
    round1_deck(sample_value_deck(registry, "network_complete") /
      sample_value_deck(registry, "descriptive_full") * 100)
  )
})

test_that("deck 2023 event and external evidence match frozen tables", {
  root <- project_root_for_deck()
  deck <- load_deck(root)
  event_summary <- read_deck_csv(root, "data/outputs/audits/tables/event_2023_summary.csv")
  event_publisher <- read_deck_csv(root, "data/outputs/audits/tables/event_2023_publisher.csv")
  event_monthly <- read_deck_csv(root, "data/outputs/audits/tables/event_2023_monthly.csv")
  event_external <- read_deck_csv(root, "data/outputs/audits/tables/event_2023_external_evidence.csv")
  typology <- read_deck_csv(root, "data/outputs/audits/tables/batch_typology_summary.csv")

  total <- metric_value_deck(event_summary, "accepted_mainland_2023_papers")
  large_batch <- metric_value_deck(typology, "mega_papers_retracted_2023")
  hindawi <- event_publisher[event_publisher$publisher == "Hindawi", ]
  original_2021_2022 <- metric_value_deck(event_summary, "original_papers_2021") +
    metric_value_deck(event_summary, "original_papers_2022")

  expect_equal(deck_value(deck, "event2023.total"), total)
  expect_equal(deck_value(deck, "event2023.largeBatchPapers"), large_batch)
  expect_equal(deck_value(deck, "event2023.largeBatchShare"), round1_deck(large_batch / total * 100))
  expect_equal(deck_value(deck, "event2023.hindawiPapers"), as.numeric(hindawi$papers))
  expect_equal(deck_value(deck, "event2023.hindawiShare"), round1_deck(hindawi$paper_share * 100))
  expect_equal(
    deck_value(deck, "event2023.original2021To2022Share"),
    round1_deck(original_2021_2022 / total * 100)
  )
  expect_equal(
    as.numeric(unlist(deck$values[["event2023.monthly"]])),
    as.numeric(event_monthly$papers[order(event_monthly$month)])
  )
  expect_equal(deck_value(deck, "externalEvidence.claims"), nrow(event_external))
  expect_equal(deck_value(deck, "externalEvidence.sources"), length(unique(event_external$source_id)))
  expect_equal(
    deck_value(deck, "externalEvidence.primarySources"),
    length(unique(event_external$source_id[event_external$trust_tier == "tier1_primary"]))
  )
})

test_that("deck batch typology matches frozen tables", {
  root <- project_root_for_deck()
  deck <- load_deck(root)
  typology <- read_deck_csv(root, "data/outputs/audits/tables/batch_typology_summary.csv")
  typology_type <- read_deck_csv(root, "data/outputs/audits/tables/batch_typology_type_summary.csv")
  sensitivity <- read_deck_csv(root, "data/outputs/audits/tables/batch_typology_sensitivity.csv")
  lag <- read_deck_csv(root, "data/outputs/audits/tables/batch_typology_lag_summary.csv")

  expect_equal(
    deck_value(deck, "batch.megaShare"),
    round1_deck(metric_value_deck(typology, "mega_paper_share") * 100)
  )
  for (type in c("small", "singleton")) {
    row <- typology_type[typology_type$batch_type == type, ]
    key <- if (type == "small") "batch.smallShare" else "batch.singletonShare"
    expect_equal(deck_value(deck, key), round1_deck(row$paper_share * 100))
  }
  for (type in c("mega", "small", "singleton")) {
    row <- lag[lag$batch_type == type, ]
    key <- paste0("batch.lag", toupper(substr(type, 1, 1)), substr(type, 2, nchar(type)))
    expect_equal(deck_value(deck, key), round_half_up_deck(row$median_days, 0))
  }
  expect_equal(
    deck_value(deck, "batch.thresholdShareLow"),
    round1_deck(min(sensitivity$mega_paper_share) * 100)
  )
  expect_equal(
    deck_value(deck, "batch.thresholdShareHigh"),
    round1_deck(max(sensitivity$mega_paper_share) * 100)
  )
})

test_that("deck network and within-publisher values match frozen tables", {
  root <- project_root_for_deck()
  deck <- load_deck(root)
  network <- read_deck_csv(root, "data/outputs/audits/tables/control_network_comparison.csv")
  clusters <- read_deck_csv(root, "data/outputs/audits/tables/audit_clusters_final_25.csv")
  models <- read_deck_csv(root, "data/outputs/audits/tables/batch_within_publisher_models.csv")
  definitions <- read_deck_csv(root, "data/outputs/audits/tables/batch_within_publisher_batch_definitions.csv")
  journal <- read_deck_csv(root, "data/outputs/audits/tables/batch_within_publisher_journal_decomposition.csv")
  status <- read_deck_csv(root, "data/outputs/audits/tables/batch_within_publisher_support_status.csv")

  multiplier <- network[network$metric == "multi_year_observed_null_multiplier", ]
  excess <- network[network$metric == "multi_year_excess_per_1000_pair_occurrences", ]
  expect_equal(deck_value(deck, "network.multiYearMultiplierCase"), round2_deck(multiplier$case_value))
  expect_equal(deck_value(deck, "network.multiYearMultiplierControl"), round2_deck(multiplier$control_value))
  expect_equal(deck_value(deck, "network.excessPer1000Case"), round2_deck(excess$case_value))
  expect_equal(deck_value(deck, "network.excessPer1000Control"), round2_deck(excess$control_value))
  expect_equal(deck_value(deck, "network.clusters"), nrow(clusters))

  primary <- models[
    models$scenario == "primary" & models$model == "lpm_publisher_year_fe" & models$term == "mega",
  ]
  families <- c(
    family_publication_process = "publication",
    family_image_integrity = "image",
    family_plagiarism_authorship = "plagiarism"
  )
  for (family in names(families)) {
    row <- primary[primary$family == family, ]
    prefix <- paste0("withinPublisher.", families[[family]])
    expect_equal(deck_value(deck, paste0(prefix, "Estimate")), round1_deck(row$estimate_per100))
    expect_equal(deck_value(deck, paste0(prefix, "Low")), round1_deck(row$ci_low_per100))
    expect_equal(deck_value(deck, paste0(prefix, "High")), round1_deck(row$ci_high_per100))
  }
  expect_equal(deck_value(deck, "withinPublisher.papers"), metric_value_deck(status, "eligible_primary_papers"))
  expect_equal(deck_value(deck, "withinPublisher.batches"), as.numeric(primary$n_batches[[1]]))
  expect_equal(deck_value(deck, "withinPublisher.strata"), metric_value_deck(status, "eligible_primary_strata"))
  expect_equal(deck_value(deck, "withinPublisher.publishers"), metric_value_deck(status, "eligible_primary_publishers"))

  window3 <- definitions[
    definitions$scenario == "window3_t10" & definitions$family == "family_image_integrity",
  ]
  expect_equal(deck_value(deck, "withinPublisher.window3ImageEstimate"), round1_deck(window3$estimate_pp))
  expect_equal(deck_value(deck, "withinPublisher.window3ImageLow"), round1_deck(window3$ci_low_pp))
  expect_equal(deck_value(deck, "withinPublisher.window3ImageHigh"), round1_deck(window3$ci_high_pp))
  expect_equal(deck_value(deck, "withinPublisher.window3Papers"), as.numeric(window3$n_papers))
  expect_equal(deck_value(deck, "withinPublisher.window3Batches"), as.numeric(window3$n_batches))
  expect_equal(deck_value(deck, "withinPublisher.window3Publishers"), as.numeric(window3$n_publishers))
  expect_equal(deck_value(deck, "withinPublisher.window3Strata"), as.numeric(window3$n_strata))

  journal_fe <- journal[
    journal$scenario == "journal_overlap_fe" & journal$family == "family_publication_process",
  ]
  journal_fe_model <- models[
    models$scenario == "journal_overlap_fe" & models$family == "family_publication_process",
  ]
  expect_equal(deck_value(deck, "withinPublisher.journalFePapers"), as.numeric(journal_fe$n_papers))
  expect_equal(deck_value(deck, "withinPublisher.journalFeBatches"), as.numeric(journal_fe$n_batches))
  expect_equal(deck_value(deck, "withinPublisher.journalFeMegaBatches"), as.numeric(journal_fe_model$n_mega_batches))
  expect_equal(deck_value(deck, "withinPublisher.journalFeJournals"), as.numeric(journal_fe$n_journals))
  expect_equal(deck_value(deck, "withinPublisher.journalFePublishers"), as.numeric(journal_fe$n_publishers))
  expect_equal(deck_value(deck, "withinPublisher.journalFeStrata"), as.numeric(journal_fe$n_strata))
  for (family in names(families)) {
    row <- journal[journal$scenario == "journal_overlap_fe" & journal$family == family, ]
    key <- paste0("withinPublisher.journalFe", c(
      family_publication_process = "Publication",
      family_image_integrity = "Image",
      family_plagiarism_authorship = "Plagiarism"
    )[[family]])
    expect_equal(deck_value(deck, key), round1_deck(row$estimate_pp))
  }
})

test_that("deck paper layer and funding values match frozen tables", {
  root <- project_root_for_deck()
  deck <- load_deck(root)
  coverage <- read_deck_csv(root, "data/outputs/app/tables/coverage.csv")
  registry <- read_deck_csv(root, "data/outputs/audits/tables/analysis_sample_registry.csv")
  effects <- read_deck_csv(root, "data/outputs/final/tables/primary_effects_frozen.csv")
  specs <- read_deck_csv(root, "data/outputs/audits/tables/specification_curve_specs.csv")
  funding <- read_deck_csv(root, "data/outputs/audits/tables/funding_coverage_difference_intervals.csv")

  expect_equal(
    deck_value(deck, "paperLayer.completeness"),
    round1_deck(
      metric_value_deck(coverage, "Institution/geography complete matched cases") /
        sample_value_deck(registry, "matched_any_control") * 100
    )
  )
  expect_equal(deck_value(deck, "paperLayer.effects"), nrow(effects))
  expect_equal(deck_value(deck, "paperLayer.specifications"), nrow(specs))

  funding_row <- funding[
    funding$analysis_group == "selected_cluster_sample" & funding$comparison_group == "matched_controls",
  ]
  expect_equal(deck_value(deck, "funding.coverageDifference"), round1_deck(funding_row$difference * 100))
  expect_equal(deck_value(deck, "funding.coverageDiffLow"), round1_deck(funding_row$difference_ci_low * 100))
  expect_equal(deck_value(deck, "funding.coverageDiffHigh"), round1_deck(funding_row$difference_ci_high * 100))

  expect_equal(deck_value(deck, "management.computableIndicators"), 4)
  expect_equal(deck_value(deck, "management.newFieldIndicators"), 3)
})

test_that("every deck value carries a complete source", {
  root <- project_root_for_deck()
  deck <- load_deck(root)
  expect_equal(names(deck$values), names(deck$sources))
  required <- c("table", "column", "filter", "denominator", "derivation")
  for (key in names(deck$values)) {
    source <- deck$sources[[key]]
    expect_true(is.list(source), info = key)
    expect_true(all(required %in% names(source)), info = key)
    for (field in required) {
      expect_true(nzchar(source[[field]]), info = paste(key, field))
    }
    expect_true(file.exists(file.path(root, source$table)), info = paste(key, source$table))
  }
})

test_that("deck-data.js and deck-data.json agree", {
  root <- project_root_for_deck()
  js_path <- file.path(root, "reports", "assets", "presentation", "deck-data.js")
  json_path <- file.path(root, "reports", "assets", "presentation", "deck-data.json")
  expect_true(file.exists(js_path))
  expect_true(file.exists(json_path))
  js <- read_deck_text(js_path)
  json <- read_deck_text(json_path)
  embedded <- sub("(?s)^.*?window\\.DECK_DATA\\s*=\\s*", "", js, perl = TRUE)
  embedded <- sub("\\s*;\\s*$", "", embedded, perl = TRUE)
  expect_identical(trimws(embedded), trimws(json))
  expect_equal(
    jsonlite::fromJSON(embedded, simplifyVector = FALSE),
    jsonlite::fromJSON(json, simplifyVector = FALSE)
  )
})

test_that("deck data generation is deterministic", {
  root <- project_root_for_deck()
  script <- file.path(root, "scripts", "build_deck_data.R")
  expect_true(file.exists(script))
  out_a <- tempfile("deck-data-a")
  out_b <- tempfile("deck-data-b")
  dir.create(out_a)
  dir.create(out_b)
  on.exit(unlink(c(out_a, out_b), recursive = TRUE), add = TRUE)

  old_wd <- setwd(root)
  on.exit(setwd(old_wd), add = TRUE)
  run_build <- function(out_dir) {
    result <- system2(
      file.path(R.home("bin"), "Rscript"),
      c("scripts/build_deck_data.R", paste0("--out=", out_dir)),
      stdout = TRUE,
      stderr = TRUE
    )
    status <- attr(result, "status")
    if (!is.null(status) && status != 0) {
      stop(paste(result, collapse = "\n"), call. = FALSE)
    }
  }
  run_build(out_a)
  run_build(out_b)

  read_bytes <- function(path) readBin(path, what = "raw", n = file.info(path)$size)
  for (name in c("deck-data.json", "deck-data.js")) {
    expect_true(file.exists(file.path(out_a, name)))
    expect_true(file.exists(file.path(out_b, name)))
    expect_identical(read_bytes(file.path(out_a, name)), read_bytes(file.path(out_b, name)))
  }
})

test_that("presentation HTML binds every deck value and stays offline", {
  root <- project_root_for_deck()
  html_path <- file.path(root, "reports", "presentation.html")
  skip_if_not(file.exists(html_path), "presentation.html is not built yet (T2.1)")
  deck <- load_deck(root)
  html <- read_deck_text(html_path)

  sections <- regmatches(html, gregexpr("<section\\b[^>]*>", html, perl = TRUE))[[1]]
  slide_sections <- sections[grepl('class="[^"]*slide', sections)]
  slide_ids <- sub('.*\\bid="([^"]+)".*', "\\1", slide_sections)
  expect_equal(length(slide_sections), 16L)
  expect_equal(slide_ids, sprintf("s%02d", seq_len(16)))
  expect_equal(anyDuplicated(slide_ids), 0L)

  note_tags <- regmatches(html, gregexpr("<aside\\b[^>]*>", html, perl = TRUE))[[1]]
  expect_equal(sum(grepl('class="notes"', note_tags)), 16L)

  keys <- regmatches(html, gregexpr('data-key="([^"]+)"', html, perl = TRUE))[[1]]
  keys <- sub('^data-key="', "", keys)
  keys <- sub('"$', "", keys)
  expect_equal(setdiff(unique(keys), names(deck$values)), character(0))
  expect_equal(setdiff(names(deck$values), unique(keys)), character(0))

  refs <- regmatches(html, gregexpr('(?:src|href)="([^"]+)"', html, perl = TRUE))[[1]]
  refs <- sub('^(?:src|href)="', "", refs)
  refs <- sub('"$', "", refs)
  expect_false(any(grepl("^https?:", refs)))
  local_refs <- refs[!grepl("^(#|mailto:|data:)", refs)]
  missing_refs <- local_refs[!file.exists(file.path(root, "reports", local_refs))]
  expect_equal(missing_refs, character(0))
})

test_that("presentation HTML has no bare numeric values", {
  root <- project_root_for_deck()
  html_path <- file.path(root, "reports", "presentation.html")
  skip_if_not(file.exists(html_path), "presentation.html is not built yet (T2.1)")
  html <- read_deck_text(html_path)

  text <- gsub("(?s)<!--.*?-->", " ", html, perl = TRUE)
  text <- gsub("(?s)<head\\b.*?</head>", " ", text, perl = TRUE)
  text <- gsub("(?s)<script\\b.*?</script>", " ", text, perl = TRUE)
  text <- gsub("(?s)<style\\b.*?</style>", " ", text, perl = TRUE)
  text <- gsub("(?s)<code\\b.*?</code>", " ", text, perl = TRUE)
  text <- gsub("(?s)<pre\\b.*?</pre>", " ", text, perl = TRUE)
  text <- gsub('\\bdata-slide="[^"]*"', " ", text, perl = TRUE)
  text <- gsub('\\bdata-page="[^"]*"', " ", text, perl = TRUE)
  text <- gsub('\\bid="s[0-9]{2}"', " ", text, perl = TRUE)
  text <- gsub('\\baria-label="第\\s*[0-9]+\\s*页[^"]*"', " ", text, perl = TRUE)
  text <- gsub("<[^>]+>", " ", text, perl = TRUE)
  text <- gsub("&[a-zA-Z]+;", " ", text, perl = TRUE)

  tokens <- regmatches(text, gregexpr("[ESH]?[0-9]+", text, perl = TRUE))[[1]]
  allowed <- grepl("^(19|20)[0-9]{2}$", tokens) |
    grepl("^[ES][0-9]{2}$", tokens) |
    grepl("^H[1-5]$", tokens)
  expect_equal(tokens[!allowed], character(0))
})

test_that("presentation print styles show every slide", {
  root <- project_root_for_deck()
  css_path <- file.path(root, "reports", "assets", "presentation", "deck.css")
  skip_if_not(file.exists(css_path), "deck.css is not built yet (T2.2)")
  css <- read_deck_text(css_path)
  expect_true(grepl("@media\\s+print", css, perl = TRUE))
  expect_true(grepl("break-after\\s*:\\s*page", css, perl = TRUE))
  expect_true(grepl("\\.slide", css, perl = TRUE))
  expect_true(grepl("print-color-adjust\\s*:\\s*exact", css, perl = TRUE))
  expect_true(grepl("@page", css, perl = TRUE))
})
