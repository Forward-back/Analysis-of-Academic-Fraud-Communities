project_root_for_contract <- function() {
  normalizePath(file.path(testthat::test_path(), "..", ".."))
}

test_that("required repository contract files exist", {
  project_root <- project_root_for_contract()
  required <- c(
    "README.md",
    "CONTEXT.md",
    "CONTRIBUTING.md",
    ".gitattributes",
    ".github/pull_request_template.md",
    "config/project.yml",
    "config/analysis.yml",
    "data/reference/mappings/rwdb_field_dictionary_v1.csv",
    "data/reference/mappings/reason_dictionary_v1.csv",
    "data/reference/mappings/reason_label_registry_v2.csv",
    "data/reference/mappings/reason_domain_map_v2.csv",
    "data/reference/mappings/reason_context_map_v2.csv",
    "data/reference/mappings/analysis_family_domains_v2.csv",
    "data/reference/mappings/institution_tier_aliases_v1.csv",
    "data/reference/mappings/institution_tier_registry_v1.csv",
    "data/reference/mappings/china_region_codes_v1.csv",
    "data/reference/mappings/provenance.json",
    "data/outputs/audits/manifest.json",
    "data/outputs/baseline/README.md",
    "data/outputs/baseline/manifest.json",
    "data/outputs/final/README.md",
    "data/outputs/app/README.md",
    "docs/08_\u51b3\u7b56\u8bb0\u5f55/0002_\u4ed3\u5e93\u6587\u4ef6\u4e0e\u5236\u54c1\u5951\u7ea6.md",
    "docs/08_\u51b3\u7b56\u8bb0\u5f55/0007_\u673a\u6784\u5c42\u7ea7\u5e74\u4efd\u7248\u672c.md",
    "docs/08_\u51b3\u7b56\u8bb0\u5f55/0008_\u5bf9\u7167\u5339\u914d\u4e0e\u9000\u5316\u89c4\u5219.md",
    "docs/07_\u4ea4\u4ed8\u89c4\u683c/00_\u8bf4\u660e.md",
    "scripts/build_deliverables.R",
    "R/lib/file_hash.R",
    "R/lib/identity_keys.R",
    "R/00_setup.R",
    "R/01_ingest_rwdb.R",
    "R/02_build_doi_panel.R",
    "R/03_map_reasons.R",
    "R/04_screen_china.R",
    "R/05_fetch_openalex.R",
    "R/06_build_authorships.R",
    "R/06a_fetch_openalex_institutions.R",
    "R/06b_parse_openalex_institutions.R",
    "R/06c_fetch_institution_tier_sources.R",
    "R/06d_build_institution_tier_candidates.R",
    "R/06e_freeze_institution_tier_registry.R",
    "R/06f_enrich_institutions.R",
    "R/07a_build_control_strata.R",
    "R/07b_fetch_control_pools.R",
    "R/07c_parse_control_pools.R",
    "R/07d_match_controls_layer.R",
    "R/07e_fill_control_fallback.R",
    "R/07f_fetch_selected_controls.R",
    "R/07g_parse_selected_controls.R",
    "R/07h_fetch_control_institutions.R",
    "R/08_match_balance_audit.R",
    "R/08a_freeze_analysis_samples.R",
    "R/09_build_networks.R",
    "R/12_network_analysis.R",
    "R/12a_leiden_communities.R",
    "R/12b_select_audit_clusters.R",
    "R/12c_degree_preserving_null.R",
    "R/13a_crossref_denominators.R",
    "R/13a_build_paper_descriptives.R",
    "R/13_event_2023.R",
    "R/13b_paper_models.R",
    "R/13c_paper_model_robustness.R",
    "R/14a_network_conditioned_profiles.R",
    "R/15a_event_2023_external_evidence.R",
    "R/16a_funding_sample_and_coverage.R",
    "R/16b_fetch_openalex_funders.R",
    "R/16c_crossref_funding_supplement.R",
    "R/16d_source_symmetric_funding_comparison.R",
    "R/16e_funding_official_project_verification.R",
    "R/16f_funding_visualizations.R",
    "R/17a_visualization_style_tests.R",
    "R/17b_palette_review_tests.R",
    "R/18_paper_optimization.R",
    "R/19_network_optimization.R",
    "R/20_funding_scope_audit.R",
    "R/21_firth_sensitivity.R",
    "R/22_network_family_stratified_null.R",
    "R/23_funder_identity_reconciliation.R",
    "R/24_match_entry_overlap_weights.R",
    "R/25_freeze_primary_effects.R",
    "R/26_build_app_data.R",
    "R/28_control_network.R",
    "R/29_batch_typology.R",
    "R/30_specification_curve.R",
    "R/31_funding_full_panel.R",
    "R/32_reason_label_combinations.R",
    "R/33_author_position.R",
    "R/34_placebo_outcomes.R",
    "R/90_baseline_eda.R",
    "scripts/run_control_institution_fetch.R",
    "scripts/run_control_network.R",
    "scripts/run_batch_typology.R",
    "scripts/run_specification_curve.R",
    "scripts/run_funding_full_panel.R",
    "scripts/run_reason_label_combinations.R",
    "scripts/run_author_position.R",
    "scripts/run_placebo_outcomes.R",
    "scripts/run_match_balance_audit.R",
    "scripts/run_network_baseline.R",
    "scripts/run_network_null_model.R",
    "scripts/run_leiden_communities.R",
    "scripts/run_audit_clusters.R",
    "scripts/run_degree_preserving_null.R",
    "scripts/run_crossref_denominators.R",
    "scripts/run_crossref_denominators.ps1",
    "scripts/run_event_2023.R",
    "docs/02_\u6570\u636e/05_\u8d28\u91cf\u5ba1\u8ba1.md",
    "docs/05_\u8fd0\u7ef4\u4e0e\u590d\u73b0/01_\u5206\u6790\u4f18\u5148\u7ea7.md",
    "docs/04_\u5206\u6790\u7ed3\u679c/08_\u7f51\u7edc\u96f6\u6a21\u578b.md",
    "docs/04_\u5206\u6790\u7ed3\u679c/10_\u5ba1\u8ba1\u7c07\u753b\u50cf.md",
    "docs/04_\u5206\u6790\u7ed3\u679c/11_2023\u672c\u5730\u4e8b\u4ef6.md",
    "docs/04_\u5206\u6790\u7ed3\u679c/13_\u8d44\u52a9\u53ef\u8ffd\u6eaf\u6027\u5ba1\u8ba1.md",
    "docs/03_\u65b9\u6cd5/06_\u53ef\u89c6\u5316\u89c4\u8303.md",
    "docs/03_\u65b9\u6cd5/07_\u914d\u8272\u53d6\u820d\u8bb0\u5f55.md",
    "docs/08_\u51b3\u7b56\u8bb0\u5f55/0010_\u5ba1\u8ba1\u7c07\u9009\u62e9.md",
    "docs/06_\u9879\u76ee\u8fdb\u5ea6/01_\u5f53\u524d\u72b6\u6001.md"
  )

  expect_true(all(file.exists(file.path(project_root, required))))
})

test_that("superseded documentation remains removed", {
  project_root <- project_root_for_contract()
  removed <- c(
    "docs/04_\u5206\u6790\u7ed3\u679c/audit-cluster-profiles.md",
    "docs/04_\u5206\u6790\u7ed3\u679c/event-2023-crossref.md",
    "docs/04_\u5206\u6790\u7ed3\u679c/robustness.md",
    "docs/05_\u8fd0\u7ef4\u4e0e\u590d\u73b0/analysis-todo.md",
    "docs/05_\u8fd0\u7ef4\u4e0e\u590d\u73b0/roadmap.md",
    "docs/06_\u9879\u76ee\u8fdb\u5ea6/milestones.md"
  )

  expect_false(any(file.exists(file.path(project_root, removed))))
})

test_that("reason registry v2 is complete and internally consistent", {
  project_root <- project_root_for_contract()
  mapping_file <- file.path(
    project_root,
    "data/reference/mappings/reason_label_registry_v2.csv"
  )
  mapping <- utils::read.csv(
    mapping_file,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )

  allowed_statuses <- c(
    "substantive_finding",
    "concern_allegation",
    "error_unreliable",
    "insufficient_information",
    "not_applicable"
  )

  expect_equal(nrow(mapping), 112L)
  expect_equal(anyDuplicated(mapping$reason_label), 0L)
  expect_true(all(mapping$evidence_status %in% allowed_statuses))
  expect_setequal(unique(mapping$mapping_status), "reviewed")
  expect_setequal(unique(mapping$mapping_version), "2.0-frozen")
})

test_that("reason domain and context maps are valid many-to-many relations", {
  project_root <- project_root_for_contract()
  registry <- utils::read.csv(
    file.path(project_root, "data/reference/mappings/reason_label_registry_v2.csv"),
    stringsAsFactors = FALSE
  )
  domains <- utils::read.csv(
    file.path(project_root, "data/reference/mappings/reason_domain_map_v2.csv"),
    stringsAsFactors = FALSE
  )
  contexts <- utils::read.csv(
    file.path(project_root, "data/reference/mappings/reason_context_map_v2.csv"),
    stringsAsFactors = FALSE
  )
  families <- utils::read.csv(
    file.path(project_root, "data/reference/mappings/analysis_family_domains_v2.csv"),
    stringsAsFactors = FALSE
  )
  allowed_domains <- c(
    "publication_peer_review",
    "image_integrity",
    "data_results_integrity",
    "textual_reuse",
    "authorship_affiliation",
    "research_ethics_compliance",
    "materials_methods_integrity",
    "unspecified_integrity"
  )
  allowed_contexts <- c(
    "investigation",
    "legal",
    "administrative_status",
    "communication",
    "third_party",
    "external_complaint",
    "objection",
    "data_availability",
    "institutional_authorization",
    "metadata_limitation",
    "unclear"
  )

  expect_true(all(domains$reason_label %in% registry$reason_label))
  expect_true(all(domains$issue_domain %in% allowed_domains))
  expect_true(all(contexts$reason_label %in% registry$reason_label))
  expect_true(all(contexts$context_tag %in% allowed_contexts))
  expect_true(all(families$issue_domain %in% domains$issue_domain))
  expect_gt(sum(domains$reason_label == "Plagiarism of Image"), 1L)
  expect_equal(anyDuplicated(domains[c("reason_label", "issue_domain")]), 0L)
})

test_that("reference provenance hashes match frozen files", {
  project_root <- project_root_for_contract()
  source(file.path(project_root, "R/lib/file_hash.R"), encoding = "UTF-8")
  provenance_file <- file.path(
    project_root,
    "data/reference/mappings/provenance.json"
  )
  provenance <- jsonlite::read_json(provenance_file, simplifyVector = FALSE)

  for (item in provenance$files) {
    path <- file.path(project_root, item$path)
    expect_true(file.exists(path))
    expect_equal(
      sha256_canonical_file(path),
      item$sha256
    )
  }
})

test_that("canonical text hashes ignore checkout line endings", {
  project_root <- project_root_for_contract()
  source(file.path(project_root, "R/lib/file_hash.R"), encoding = "UTF-8")
  lf_file <- tempfile(fileext = ".csv")
  crlf_file <- tempfile(fileext = ".csv")

  writeBin(charToRaw("a,b\n1,2\n"), lf_file)
  writeBin(charToRaw("a,b\r\n1,2\r\n"), crlf_file)

  expect_equal(
    sha256_canonical_file(lf_file),
    sha256_canonical_file(crlf_file)
  )
  expect_false(identical(
    digest::digest(file = lf_file, algo = "sha256"),
    digest::digest(file = crlf_file, algo = "sha256")
  ))
})

test_that("outputs use phase-first structure", {
  project_root <- project_root_for_contract()
  expected_directories <- c(
    "data/outputs/audits/figures",
    "data/outputs/audits/tables",
    "data/outputs/baseline/tables",
    "data/outputs/baseline/figures",
    "data/outputs/final/tables",
    "data/outputs/final/figures",
    "data/outputs/final/models",
    "data/outputs/app",
    "data/outputs/app/tables"
  )
  legacy_directories <- c(
    "data/outputs/tables",
    "data/outputs/figures",
    "data/outputs/shiny"
  )

  expect_true(all(dir.exists(file.path(project_root, expected_directories))))
  expect_false(any(dir.exists(file.path(project_root, legacy_directories))))
})

test_that("baseline manifest uses project-relative paths", {
  project_root <- project_root_for_contract()
  manifest_file <- file.path(
    project_root,
    "data/outputs/baseline/manifest.json"
  )
  manifest <- jsonlite::read_json(manifest_file, simplifyVector = FALSE)

  expect_equal(manifest$contract_version, "1.0")
  expect_equal(manifest$mapping_version, "2.0-frozen")
  expect_equal(manifest$mapping_registry_labels, 112)
  expect_equal(manifest$mapping_unmapped_labels, 0)
  expect_equal(manifest$mapping_unmapped_core_records, 0)
  expect_equal(manifest$source_path_type, "project-relative")
  expect_equal(manifest$source_file, "data/raw/retractions.csv")
  expect_false(grepl("^([A-Za-z]:|/)", manifest$source_file))

  for (output in manifest$outputs) {
    expect_false(grepl("^([A-Za-z]:|/)", output$path))
  }
})

test_that("audit manifest hashes match frozen audit files", {
  project_root <- project_root_for_contract()
  source(file.path(project_root, "R/lib/file_hash.R"), encoding = "UTF-8")
  manifest_file <- file.path(project_root, "data/outputs/audits/manifest.json")
  manifest <- jsonlite::read_json(manifest_file, simplifyVector = FALSE)

  expect_equal(manifest$contract_version, "1.0")
  expect_equal(manifest$source_path_type, "project-relative")

  for (item in manifest$files) {
    path <- file.path(project_root, item$path)
    expect_true(file.exists(path))
    expect_equal(
      sha256_canonical_file(path),
      item$sha256
    )
  }
})

test_that("active Markdown links resolve", {
  project_root <- project_root_for_contract()
  bs <- intToUtf8(92)
  archive_label <- enc2native(intToUtf8(c(0x5f52, 0x6863)))
  to_utf8 <- function(x) x
  normalize_rel <- function(path) {
    path <- gsub(bs, "/", path, fixed = TRUE)
    parts <- strsplit(path, "/", fixed = TRUE)[[1]]
    out <- character()
    for (part in parts) {
      if (part == "" || part == ".") next
      if (part == "..") {
        if (length(out) > 0L) out <- out[-length(out)]
        next
      }
      out <- c(out, part)
    }
    paste(out, collapse = "/")
  }
  markdown_files <- list.files(
    project_root,
    pattern = "[.]md$",
    recursive = TRUE,
    full.names = TRUE
  )
  relative_files <- to_utf8(sub(
    paste0(gsub(bs, "/", project_root, fixed = TRUE), "/?"),
    "",
    gsub(bs, "/", markdown_files, fixed = TRUE)
  ))
  keep <- !grepl(paste0("^docs/09_", archive_label, "/"), relative_files)
  markdown_files <- markdown_files[keep]
  relative_files <- relative_files[keep]
  existing <- c(
    list.files(project_root, recursive = TRUE, full.names = FALSE),
    list.dirs(project_root, recursive = TRUE, full.names = FALSE)
  )
  existing <- normalize_rel(to_utf8(existing))
  link_pattern <- paste0(bs, "[[^]]+", bs, "](", bs, "([^)]+)", bs, ")")
  target_pattern <- paste0("^.*", bs, "((.*)", bs, ")$")
  replacement <- paste0(bs, "1")
  broken <- character()
  for (index in seq_along(markdown_files)) {
    lines <- readLines(markdown_files[[index]], warn = FALSE)
    text <- paste(to_utf8(lines), collapse = "
")
    matches <- regmatches(
      text,
      suppressWarnings(gregexpr(link_pattern, text, perl = TRUE))
    )[[1]]
    if (identical(matches, character(0)) || identical(matches, "-1")) {
      next
    }
    for (match in matches) {
      target <- sub(target_pattern, replacement, match)
      target <- sub("#.*$", "", target)
      if (target == "" || grepl("^(https?:|mailto:)", target)) next
      target <- to_utf8(utils::URLdecode(target))
      resolved <- normalize_rel(paste0(
        dirname(relative_files[[index]]),
        "/",
        target
      ))
      if (!(resolved %in% existing)) {
        broken <- c(
          broken,
          paste0(relative_files[[index]], ": ", target)
        )
      }
    }
  }
  expect_equal(
    broken,
    character(0),
    info = paste(head(broken, 40), collapse = " | ")
  )
})
