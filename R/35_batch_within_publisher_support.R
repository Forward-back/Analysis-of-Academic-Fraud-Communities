#!/usr/bin/env Rscript

# Support matrix for within-publisher/year batch contrasts.
# This script intentionally does not estimate outcome models. It only reports
# how many papers and batches support the pre-specified mega vs singleton
# contrast in each publisher-year stratum.

source("R/00_setup.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(data.table)
})

paper_labels_path <- file.path(
  audit_table_dir,
  "batch_typology_paper_labels.csv"
)
if (!file.exists(paper_labels_path)) {
  stop("Missing batch typology paper labels: ", paper_labels_path)
}

papers <- data.table::fread(
  paper_labels_path,
  encoding = "UTF-8",
  data.table = FALSE
)
assert_columns(
  papers,
  c(
    "paper_key",
    "publisher",
    "retraction_year",
    "batch_key",
    "batch_papers",
    "batch_type"
  ),
  "batch typology paper labels"
)

papers <- data.table::as.data.table(papers)
papers[, batch_type := factor(batch_type, levels = c("mega", "small", "singleton"))]
papers[, publisher := ifelse(
  is.na(publisher) | publisher == "",
  "出版社未知",
  publisher
)]
papers[, retraction_year := as.integer(retraction_year)]
papers <- papers[!is.na(retraction_year)]

# Frozen support thresholds. These are deliberately stated here and in ADR 0012
# before outcome estimation. The sensitivity rule is reported alongside the
# primary rule; the primary rule is used for the main model.
primary_min_papers <- 20L
primary_min_batches <- 5L
sensitivity_min_papers <- 10L
sensitivity_min_batches <- 3L

paper_counts <- papers[, .(
  papers = data.table::uniqueN(paper_key)
), by = .(publisher, retraction_year, batch_type)]

batch_counts <- unique(papers[, .(
  publisher,
  retraction_year,
  batch_type,
  batch_key
)])[, .(
  batches = .N
), by = .(publisher, retraction_year, batch_type)]

counts <- merge(
  paper_counts,
  batch_counts,
  by = c("publisher", "retraction_year", "batch_type"),
  all = TRUE
)
counts[is.na(counts)] <- 0L

wide <- data.table::dcast(
  counts,
  publisher + retraction_year ~ batch_type,
  value.var = c("papers", "batches"),
  fill = 0L
)

expected_columns <- c(
  "publisher",
  "retraction_year",
  "papers_mega",
  "papers_small",
  "papers_singleton",
  "batches_mega",
  "batches_small",
  "batches_singleton"
)
missing_columns <- setdiff(expected_columns, names(wide))
if (length(missing_columns) > 0L) {
  stop(
    "Support matrix is missing columns: ",
    paste(missing_columns, collapse = ", ")
  )
}
data.table::setcolorder(wide, expected_columns)
data.table::setorder(wide, -papers_mega, -papers_singleton, publisher)

wide[, papers_total := papers_mega + papers_small + papers_singleton]
wide[, mega_share := data.table::fifelse(
  papers_total > 0L,
  papers_mega / papers_total,
  NA_real_
)]
wide[, singleton_share := data.table::fifelse(
  papers_total > 0L,
  papers_singleton / papers_total,
  NA_real_
)]
wide[, `:=`(
  has_mega = papers_mega > 0L,
  has_small = papers_small > 0L,
  has_singleton = papers_singleton > 0L
)]
wide[, eligible_primary :=
  publisher != "出版社未知" &
    papers_mega >= primary_min_papers &
    papers_singleton >= primary_min_papers &
    batches_mega >= primary_min_batches &
    batches_singleton >= primary_min_batches]
wide[, eligible_sensitivity :=
  publisher != "出版社未知" &
    papers_mega >= sensitivity_min_papers &
    papers_singleton >= sensitivity_min_papers &
    batches_mega >= sensitivity_min_batches &
    batches_singleton >= sensitivity_min_batches]

write_csv_utf8(
  as.data.frame(wide),
  file.path(audit_table_dir, "batch_within_publisher_year_support.csv")
)

publisher_summary <- wide[, .(
  years = .N,
  eligible_primary_years = sum(eligible_primary),
  eligible_sensitivity_years = sum(eligible_sensitivity),
  papers = sum(papers_total),
  papers_mega = sum(papers_mega),
  papers_small = sum(papers_small),
  papers_singleton = sum(papers_singleton),
  batches_mega = sum(batches_mega),
  batches_small = sum(batches_small),
  batches_singleton = sum(batches_singleton)
), by = publisher]
publisher_summary[, mega_share := data.table::fifelse(
  papers > 0L,
  papers_mega / papers,
  NA_real_
)]
publisher_summary[, singleton_share := data.table::fifelse(
  papers > 0L,
  papers_singleton / papers,
  NA_real_
)]
data.table::setorder(
  publisher_summary,
  -eligible_primary_years,
  -papers_mega,
  -papers_singleton
)
write_csv_utf8(
  as.data.frame(publisher_summary),
  file.path(audit_table_dir, "batch_within_publisher_support_summary.csv")
)

status <- data.table(
  metric = c(
    "publisher_year_strata",
    "eligible_primary_strata",
    "eligible_sensitivity_strata",
    "eligible_primary_publishers",
    "eligible_primary_papers",
    "eligible_primary_mega_papers",
    "eligible_primary_singleton_papers",
    "eligible_primary_mega_batches",
    "eligible_primary_singleton_batches",
    "primary_min_papers_per_type",
    "primary_min_batches_per_type",
    "sensitivity_min_papers_per_type",
    "sensitivity_min_batches_per_type"
  ),
  value = c(
    nrow(wide),
    sum(wide$eligible_primary),
    sum(wide$eligible_sensitivity),
    data.table::uniqueN(wide$publisher[wide$eligible_primary]),
    sum(wide$papers_mega[wide$eligible_primary]) +
      sum(wide$papers_singleton[wide$eligible_primary]),
    sum(wide$papers_mega[wide$eligible_primary]),
    sum(wide$papers_singleton[wide$eligible_primary]),
    sum(wide$batches_mega[wide$eligible_primary]),
    sum(wide$batches_singleton[wide$eligible_primary]),
    primary_min_papers,
    primary_min_batches,
    sensitivity_min_papers,
    sensitivity_min_batches
  )
)
write_csv_utf8(
  as.data.frame(status),
  file.path(audit_table_dir, "batch_within_publisher_support_status.csv")
)

write_audit_manifest()

message(
  "Within-publisher support matrix: ",
  nrow(wide),
  " publisher-year strata; ",
  sum(wide$eligible_primary),
  " meet the primary rule; ",
  data.table::uniqueN(wide$publisher[wide$eligible_primary]),
  " publishers covered."
)
