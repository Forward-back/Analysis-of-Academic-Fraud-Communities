#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/optimization_analysis.R", encoding = "UTF-8")

coverage <- utils::read.csv(
  file.path(audit_table_dir, "funding_source_symmetric_group_coverage.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE
)
selected <- coverage[
  coverage$analysis_group == "selected_cluster_sample",
  ,
  drop = FALSE
]
controls <- coverage[
  coverage$analysis_group == "matched_controls",
  ,
  drop = FALSE
]
unselected <- coverage[
  coverage$analysis_group == "unselected_candidate_clusters",
  ,
  drop = FALSE
]

contrast_rows <- list()
for (comparison in c("matched_controls", "unselected_candidate_clusters")) {
  comparator <- if (comparison == "matched_controls") {
    controls
  } else {
    unselected
  }
  interval <- optimization_newcombe_difference_interval(
    selected$union_any_papers[[1L]],
    selected$papers[[1L]],
    comparator$union_any_papers[[1L]],
    comparator$papers[[1L]]
  )
  contrast_rows[[length(contrast_rows) + 1L]] <- data.frame(
    analysis_group = "selected_cluster_sample",
    comparison_group = comparison,
    selected_papers = selected$papers[[1L]],
    selected_funded = selected$union_any_papers[[1L]],
    comparator_papers = comparator$papers[[1L]],
    comparator_funded = comparator$union_any_papers[[1L]],
    selected_coverage = selected$union_any_coverage[[1L]],
    comparator_coverage = comparator$union_any_coverage[[1L]],
    difference = selected$union_any_coverage[[1L]] -
      comparator$union_any_coverage[[1L]],
    difference_ci_low = interval[["low"]],
    difference_ci_high = interval[["high"]],
    direction = if (
      interval[["low"]] > 0
    ) {
      "higher"
    } else if (
      interval[["high"]] < 0
    ) {
      "lower"
    } else {
      "inconclusive"
    },
    stringsAsFactors = FALSE
  )
}
coverage_contrasts <- data.table::rbindlist(contrast_rows)
write_csv_utf8(
  as.data.frame(coverage_contrasts),
  file.path(audit_table_dir, "funding_coverage_difference_intervals.csv")
)

oa_funders <- data.table::fread(
  file.path(audit_table_dir, "funding_audit_funder_papers.csv"),
  encoding = "UTF-8",
  data.table = FALSE
)
crossref_funders <- data.table::fread(
  file.path(audit_table_dir, "funding_crossref_funder_papers.csv"),
  encoding = "UTF-8",
  data.table = FALSE
)
oa_funder_long <- data.frame(
  paper_key = oa_funders$paper_key,
  funder_key = paste0("openalex:", oa_funders$funder_id),
  stringsAsFactors = FALSE
)
crossref_funder_long <- data.frame(
  paper_key = crossref_funders$paper_key,
  funder_key = paste0(
    "crossref:",
    ifelse(
      !is.na(crossref_funders$funder_doi) &
        crossref_funders$funder_doi != "",
      crossref_funders$funder_doi,
      crossref_funders$funder_name
    )
  ),
  stringsAsFactors = FALSE
)
funder_long <- unique(rbind(oa_funder_long, crossref_funder_long))
funder_long <- funder_long[
  !is.na(funder_long$funder_key) &
    funder_long$funder_key != "" &
    validUTF8(funder_long$funder_key) &
    substring(
      funder_long$funder_key,
      nchar(funder_long$funder_key)
    ) != ":",
  ,
  drop = FALSE
]

sample_papers <- unique(data.table::fread(
  file.path(audit_table_dir, "funding_audit_sample.csv"),
  encoding = "UTF-8",
  data.table = FALSE
)$paper_key)
funded_papers <- unique(funder_long$paper_key)
funder_paper_counts <- table(funder_long$funder_key)
repeat_funders <- names(funder_paper_counts)[funder_paper_counts >= 2L]
funding_diversity <- data.frame(
  metric = c(
    "sample_papers",
    "papers_with_funder_record",
    "unique_funder_keys",
    "mean_unique_funders_per_funded_paper",
    "papers_with_repeated_funder",
    "papers_with_repeated_funder_share",
    "repeat_funder_paper_share_of_sample"
  ),
  value = c(
    length(sample_papers),
    length(funded_papers),
    length(unique(funder_long$funder_key)),
    nrow(funder_long) / max(1L, length(funded_papers)),
    length(unique(funder_long$paper_key[
      funder_long$funder_key %in% repeat_funders
    ])),
    length(unique(funder_long$paper_key[
      funder_long$funder_key %in% repeat_funders
    ])) / max(1L, length(funded_papers)),
    length(unique(funder_long$paper_key[
      funder_long$funder_key %in% repeat_funders
    ])) / max(1L, length(sample_papers))
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  funding_diversity,
  file.path(audit_table_dir, "funding_diversity_supplement.csv")
)

verified <- data.table::fread(
  file.path(audit_table_dir, "funding_official_project_verification.csv"),
  encoding = "UTF-8",
  data.table = FALSE
)
verified_papers <- data.table::fread(
  file.path(audit_table_dir, "funding_project_paper_evidence.csv"),
  encoding = "UTF-8",
  data.table = FALSE
)
verified_awards <- verified[
  verified$official_verification_status ==
    "officially_verified_completion_record",
  ,
  drop = FALSE
]
verified_subset <- verified_papers[
  verified_papers$award_number %in% verified_awards$award_number,
  ,
  drop = FALSE
]
award_cluster_reuse <- data.table::as.data.table(verified_papers)[
  !is.na(verified_papers$audit_cluster_id),
  .(clusters = data.table::uniqueN(audit_cluster_id)),
  by = award_number
]
cross_cluster_awards <- award_cluster_reuse$award_number[
  award_cluster_reuse$clusters > 1L
]
final_scope <- data.frame(
  hypothesis = "H5",
  status = "restricted_to_project_award_reuse_structure",
  verified_awards = nrow(verified_awards),
  verification_queue_awards = nrow(verified),
  verified_unique_doi_papers =
    length(unique(verified_subset$doi_canonical)),
  verified_doi_clusters =
    length(unique(verified_subset$audit_cluster_id)),
  cross_cluster_award_reuse = length(cross_cluster_awards),
  selected_versus_controls_difference_ci_low =
    coverage_contrasts$difference_ci_low[
      coverage_contrasts$comparison_group == "matched_controls"
    ],
  selected_versus_controls_difference_ci_high =
    coverage_contrasts$difference_ci_high[
      coverage_contrasts$comparison_group == "matched_controls"
    ],
  conclusion = paste(
    "The defensible H5 result is within-cluster award-number reuse.",
    "The selected-cluster versus matched-control funding coverage",
    "difference is reported with an interval and is not a directional",
    "main conclusion."
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  final_scope,
  file.path(audit_table_dir, "funding_h5_scope_final.csv")
)

hypothesis_evidence <- data.frame(
  hypothesis = "H5",
  status = "restricted_to_project_award_reuse_structure",
  selected_union_any_coverage = selected$union_any_coverage[[1L]],
  matched_control_union_any_coverage =
    controls$union_any_coverage[[1L]],
  unselected_union_any_coverage =
    unselected$union_any_coverage[[1L]],
  officially_verified_awards = nrow(verified_awards),
  verification_queue_awards = nrow(verified),
  verified_unique_doi_papers =
    length(unique(verified_subset$doi_canonical)),
  verified_doi_clusters =
    length(unique(verified_subset$audit_cluster_id)),
  cross_cluster_award_reuse = length(cross_cluster_awards),
  coverage_difference_ci_low =
    final_scope$selected_versus_controls_difference_ci_low[[1L]],
  coverage_difference_ci_high =
    final_scope$selected_versus_controls_difference_ci_high[[1L]],
  evidence = paste(
    "The defensible H5 result is repeated project-award numbers within",
    "audit clusters. The selected-cluster versus matched-control",
    "funding-coverage difference is inconclusive because its interval",
    "includes zero. Repeated awards remain descriptive and are not",
    "motive, risk, or responsibility evidence."
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  hypothesis_evidence,
  file.path(audit_table_dir, "funding_h5_final_evidence.csv")
)

write_audit_manifest()
message("Funding scope optimization audit completed.")
