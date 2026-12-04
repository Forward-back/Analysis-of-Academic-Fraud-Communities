#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")

app_table_dir <- file.path(outputs_dir, "app", "tables")
ensure_dir(app_table_dir)

read_table <- function(filename) {
  utils::read.csv(
    file.path(audit_table_dir, filename),
    stringsAsFactors = FALSE,
    check.names = FALSE,
    fileEncoding = "UTF-8"
  )
}

coverage <- data.frame(
  metric = c(
    "Raw notification records",
    "Retraction primary events",
    "Core-window records",
    "Mainland candidate unique DOIs",
    "OpenAlex single exact matches",
    "Mainland main-analysis papers",
    "Matched cases",
    "Final non-retraction controls",
    "Institution/geography complete matched cases",
    "Network-complete papers",
    "2023 event sample",
    "2023 Hindawi papers",
    "Funding audit sample",
    "Audit clusters"
  ),
  value = c(
    73597,
    68155,
    52638,
    26526,
    26497,
    24974,
    22198,
    44287,
    12373,
    14827,
    10028,
    8036,
    250,
    25
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  coverage,
  file.path(app_table_dir, "coverage.csv")
)

primary <- read_table("primary_effects_optimized.csv")
write_csv_utf8(
  primary,
  file.path(app_table_dir, "primary_effects.csv")
)

network <- read_table("network_family_summary.csv")
stratified <- read_table("network_family_stratified_null_summary.csv")
network_app <- merge(
  network,
  stratified[
    ,
    c(
      "analysis_family",
      "repeat_observed",
      "repeat_null_mean",
      "repeat_observed_null_ratio",
      "repeat_p_one_sided",
      "multi_year_observed",
      "multi_year_null_mean",
      "multi_year_observed_null_ratio",
      "multi_year_p_one_sided"
    ),
    drop = FALSE
  ],
  by = "analysis_family",
  all = TRUE
)
write_csv_utf8(
  network_app,
  file.path(app_table_dir, "network_family.csv")
)

clusters <- read_table("p2_audit_cluster_profiles.csv")
write_csv_utf8(
  clusters,
  file.path(app_table_dir, "audit_clusters.csv")
)

event_summary <- read_table("event_2023_summary.csv")
event_summary$value <- suppressWarnings(as.numeric(event_summary$value))
write_csv_utf8(
  event_summary,
  file.path(app_table_dir, "event_2023_summary.csv")
)
write_csv_utf8(
  read_table("event_2023_monthly.csv"),
  file.path(app_table_dir, "event_2023_monthly.csv")
)
write_csv_utf8(
  read_table("event_2023_publisher.csv"),
  file.path(app_table_dir, "event_2023_publisher.csv")
)

funding_groups <- read_table("funding_source_symmetric_group_coverage.csv")
write_csv_utf8(
  funding_groups,
  file.path(app_table_dir, "funding_group_coverage.csv")
)
write_csv_utf8(
  read_table("funding_identity_summary.csv"),
  file.path(app_table_dir, "funding_identity_summary.csv")
)
write_csv_utf8(
  read_table("match_entry_overlap_status.csv"),
  file.path(app_table_dir, "match_entry_status.csv")
)

message("Application data tables written to data/outputs/app/tables.")
