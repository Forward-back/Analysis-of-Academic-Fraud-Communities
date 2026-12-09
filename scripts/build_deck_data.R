#!/usr/bin/env Rscript

# Builds reports/assets/presentation/deck-data.{js,json} from frozen tables.
# Deterministic: sorted keys, fixed rounding, no timestamps or locale-dependent output.
# Usage: Rscript scripts/build_deck_data.R [--root=<project root>] [--out=<output dir>]

arg_value <- function(name) {
  args <- commandArgs(trailingOnly = TRUE)
  prefix <- paste0("--", name, "=")
  hit <- args[startsWith(args, prefix)]
  if (length(hit) == 0L) return(NULL)
  sub(prefix, "", hit[[1]], fixed = TRUE)
}

root_arg <- arg_value("root")
root <- normalizePath(if (is.null(root_arg)) "." else root_arg, winslash = "/", mustWork = TRUE)
out_arg <- arg_value("out")
out_dir <- if (is.null(out_arg)) file.path(root, "reports", "assets", "presentation") else out_arg
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

T_COVERAGE <- "data/outputs/app/tables/coverage.csv"
T_INGEST <- "data/outputs/audits/tables/p0_ingest_summary.csv"
T_DOI_FOLD <- "data/outputs/audits/tables/p0_doi_fold_summary.csv"
T_OPENALEX_FLOW <- "data/outputs/audits/tables/p0_openalex_sample_flow.csv"
T_REGISTRY <- "data/outputs/audits/tables/analysis_sample_registry.csv"
T_EVENT_SUMMARY <- "data/outputs/audits/tables/event_2023_summary.csv"
T_EVENT_PUBLISHER <- "data/outputs/audits/tables/event_2023_publisher.csv"
T_EVENT_MONTHLY <- "data/outputs/audits/tables/event_2023_monthly.csv"
T_EVENT_EXTERNAL <- "data/outputs/audits/tables/event_2023_external_evidence.csv"
T_TYPOLOGY_SUMMARY <- "data/outputs/audits/tables/batch_typology_summary.csv"
T_TYPOLOGY_TYPE <- "data/outputs/audits/tables/batch_typology_type_summary.csv"
T_TYPOLOGY_SENSITIVITY <- "data/outputs/audits/tables/batch_typology_sensitivity.csv"
T_TYPOLOGY_LAG <- "data/outputs/audits/tables/batch_typology_lag_summary.csv"
T_WITHIN_MODELS <- "data/outputs/audits/tables/batch_within_publisher_models.csv"
T_WITHIN_DEFS <- "data/outputs/audits/tables/batch_within_publisher_batch_definitions.csv"
T_WITHIN_JOURNAL <- "data/outputs/audits/tables/batch_within_publisher_journal_decomposition.csv"
T_WITHIN_STATUS <- "data/outputs/audits/tables/batch_within_publisher_support_status.csv"
T_NETWORK <- "data/outputs/audits/tables/control_network_comparison.csv"
T_EFFECTS <- "data/outputs/final/tables/primary_effects_frozen.csv"
T_FUNDING <- "data/outputs/audits/tables/funding_coverage_difference_intervals.csv"
T_SPECS <- "data/outputs/audits/tables/specification_curve_specs.csv"
T_CLUSTERS <- "data/outputs/audits/tables/audit_clusters_final_25.csv"
T_PLAN <- "docs/10_优化审阅/04_课堂汇报与HTML重构方案.md"

read_frozen <- function(relative_path) {
  full_path <- file.path(root, relative_path)
  if (!file.exists(full_path)) {
    stop("Missing frozen table: ", relative_path, call. = FALSE)
  }
  utils::read.csv(full_path, check.names = FALSE, stringsAsFactors = FALSE)
}

round_half_up <- function(x, digits = 0) {
  factor <- 10^digits
  floor(x * factor + 0.5) / factor
}
round1 <- function(x) round_half_up(x, 1)
round2 <- function(x) round_half_up(x, 2)

metric_value <- function(df, key, table) {
  values <- df$value[df$metric == key]
  if (length(values) != 1L || is.na(values[[1]])) {
    stop("Expected one row for metric '", key, "' in ", table, call. = FALSE)
  }
  value <- suppressWarnings(as.numeric(values[[1]]))
  if (is.na(value)) {
    stop("Metric '", key, "' in ", table, " is not numeric", call. = FALSE)
  }
  value
}

stage_value <- function(df, key, column, table) {
  values <- df[[column]][df$stage == key]
  if (length(values) != 1L || is.na(values[[1]])) {
    stop("Expected one row for stage '", key, "' in ", table, call. = FALSE)
  }
  values[[1]]
}

sample_value <- function(df, key, table) {
  values <- df$cases[df$sample_name == key]
  if (length(values) != 1L || is.na(values[[1]])) {
    stop("Expected one row for sample '", key, "' in ", table, call. = FALSE)
  }
  values[[1]]
}

one_row <- function(df, keep, table, label) {
  rows <- df[keep, , drop = FALSE]
  if (nrow(rows) != 1L) {
    stop("Expected one row for ", label, " in ", table, ", found ", nrow(rows), call. = FALSE)
  }
  rows
}

coverage <- read_frozen(T_COVERAGE)
ingest <- read_frozen(T_INGEST)
doi_fold <- read_frozen(T_DOI_FOLD)
openalex_flow <- read_frozen(T_OPENALEX_FLOW)
registry <- read_frozen(T_REGISTRY)
event_summary <- read_frozen(T_EVENT_SUMMARY)
event_publisher <- read_frozen(T_EVENT_PUBLISHER)
event_monthly <- read_frozen(T_EVENT_MONTHLY)
event_external <- read_frozen(T_EVENT_EXTERNAL)
typology_summary <- read_frozen(T_TYPOLOGY_SUMMARY)
typology_type <- read_frozen(T_TYPOLOGY_TYPE)
typology_sensitivity <- read_frozen(T_TYPOLOGY_SENSITIVITY)
typology_lag <- read_frozen(T_TYPOLOGY_LAG)
within_models <- read_frozen(T_WITHIN_MODELS)
within_defs <- read_frozen(T_WITHIN_DEFS)
within_journal <- read_frozen(T_WITHIN_JOURNAL)
within_status <- read_frozen(T_WITHIN_STATUS)
network <- read_frozen(T_NETWORK)
effects <- read_frozen(T_EFFECTS)
funding <- read_frozen(T_FUNDING)
specs <- read_frozen(T_SPECS)
clusters <- read_frozen(T_CLUSTERS)

records <- list()
add_value <- function(key, value, table, column, filter = "—", denominator = "—", derivation) {
  if (key %in% names(records)) {
    stop("Duplicate deck key: ", key, call. = FALSE)
  }
  records[[key]] <<- list(
    value = value,
    source = list(
      table = table,
      column = column,
      filter = filter,
      denominator = denominator,
      derivation = derivation
    )
  )
}

# ---- sample flow ----
notifications <- metric_value(ingest, "notification_records", T_INGEST)
retraction_events <- metric_value(coverage, "Retraction primary events", T_COVERAGE)
core_records <- metric_value(coverage, "Core-window records", T_COVERAGE)
unique_valid_dois <- metric_value(doi_fold, "unique_valid_dois", T_DOI_FOLD)
mainland_candidates <- stage_value(openalex_flow, "china_candidate_dois", "works", T_OPENALEX_FLOW)
main_sample <- sample_value(registry, "descriptive_full", T_REGISTRY)
matched_cases <- sample_value(registry, "matched_any_control", T_REGISTRY)
controls <- metric_value(coverage, "Final non-retraction controls", T_COVERAGE)
network_complete <- sample_value(registry, "network_complete", T_REGISTRY)
batches <- metric_value(typology_summary, "batches", T_TYPOLOGY_SUMMARY)
network_complete_share <- round1(network_complete / main_sample * 100)

add_value(
  "sampleFlow.notifications", notifications, T_INGEST, "value",
  "metric == 'notification_records'", "—", "读取冻结计数"
)
add_value(
  "sampleFlow.retractionEvents", retraction_events, T_COVERAGE, "value",
  "metric == 'Retraction primary events'", "—", "读取冻结计数"
)
add_value(
  "sampleFlow.coreRecords", core_records, T_COVERAGE, "value",
  "metric == 'Core-window records'", "—", "读取冻结计数"
)
add_value(
  "sampleFlow.uniqueValidDois", unique_valid_dois, T_DOI_FOLD, "value",
  "metric == 'unique_valid_dois'", "—", "读取冻结计数"
)
add_value(
  "sampleFlow.mainlandCandidates", mainland_candidates, T_OPENALEX_FLOW, "works",
  "stage == 'china_candidate_dois'", "—", "读取冻结计数"
)
add_value(
  "sampleFlow.mainSample", main_sample, T_REGISTRY, "cases",
  "sample_name == 'descriptive_full'", "—", "读取冻结计数"
)
add_value(
  "sampleFlow.matchedCases", matched_cases, T_REGISTRY, "cases",
  "sample_name == 'matched_any_control'", "主分析样本 24,974 篇", "读取冻结计数"
)
add_value(
  "sampleFlow.controls", controls, T_COVERAGE, "value",
  "metric == 'Final non-retraction controls'", "匹配案例 22,198 篇", "读取冻结计数"
)
add_value(
  "sampleFlow.networkComplete", network_complete, T_REGISTRY, "cases",
  "sample_name == 'network_complete'", "主分析样本 24,974 篇", "读取冻结计数"
)
add_value(
  "sampleFlow.networkCompleteShare", network_complete_share, T_REGISTRY, "cases",
  "sample_name == 'network_complete' / sample_name == 'descriptive_full'",
  "24,974", "14,827 / 24,974 × 100，保留 1 位小数"
)
add_value(
  "sampleFlow.batches", batches, T_TYPOLOGY_SUMMARY, "value",
  "metric == 'batches'", "24,974 篇论文", "读取冻结计数"
)

# ---- 2023 event ----
event_total <- metric_value(event_summary, "accepted_mainland_2023_papers", T_EVENT_SUMMARY)
large_batch_papers <- metric_value(typology_summary, "mega_papers_retracted_2023", T_TYPOLOGY_SUMMARY)
large_batch_share <- round1(large_batch_papers / event_total * 100)
hindawi <- one_row(event_publisher, event_publisher$publisher == "Hindawi", T_EVENT_PUBLISHER, "Hindawi")
hindawi_papers <- hindawi$papers[[1]]
hindawi_share <- round1(hindawi$paper_share[[1]] * 100)
original_2021 <- metric_value(event_summary, "original_papers_2021", T_EVENT_SUMMARY)
original_2022 <- metric_value(event_summary, "original_papers_2022", T_EVENT_SUMMARY)
original_2021_2022_share <- round1((original_2021 + original_2022) / event_total * 100)
event_monthly <- event_monthly[order(event_monthly$month), , drop = FALSE]
monthly_papers <- as.numeric(event_monthly$papers)

add_value(
  "event2023.total", event_total, T_EVENT_SUMMARY, "value",
  "metric == 'accepted_mainland_2023_papers'", "—", "读取冻结计数"
)
add_value(
  "event2023.largeBatchPapers", large_batch_papers, T_TYPOLOGY_SUMMARY, "value",
  "metric == 'mega_papers_retracted_2023'", "2023 年主样本 10,028 篇", "读取冻结计数"
)
add_value(
  "event2023.largeBatchShare", large_batch_share, T_TYPOLOGY_SUMMARY, "value",
  "metric == 'mega_papers_retracted_2023' / event2023.total", "10,028",
  "8,441 / 10,028 × 100，保留 1 位小数"
)
add_value(
  "event2023.hindawiPapers", hindawi_papers, T_EVENT_PUBLISHER, "papers",
  "publisher == 'Hindawi'", "2023 年主样本 10,028 篇", "读取冻结计数"
)
add_value(
  "event2023.hindawiShare", hindawi_share, T_EVENT_PUBLISHER, "paper_share",
  "publisher == 'Hindawi'", "10,028", "paper_share × 100，保留 1 位小数"
)
add_value(
  "event2023.original2021To2022Share", original_2021_2022_share, T_EVENT_SUMMARY, "value",
  "metric in {'original_papers_2021', 'original_papers_2022'}", "10,028",
  "(2,124 + 6,493) / 10,028 × 100 = 85.93，保留 1 位小数"
)
add_value(
  "event2023.monthly", monthly_papers, T_EVENT_MONTHLY, "papers",
  "month 从 2023-01 到 2023-12", "2023 年 12 个月", "按 month 升序读取每月论文数"
)

# ---- external evidence ----
external_claims <- nrow(event_external)
external_sources <- length(unique(event_external$source_id))
external_primary_sources <- length(unique(event_external$source_id[event_external$trust_tier == "tier1_primary"]))

add_value(
  "externalEvidence.claims", external_claims, T_EVENT_EXTERNAL, "claim_id",
  "全部声明行", "—", "按行计数"
)
add_value(
  "externalEvidence.sources", external_sources, T_EVENT_EXTERNAL, "source_id",
  "全部来源", "—", "source_id 去重计数"
)
add_value(
  "externalEvidence.primarySources", external_primary_sources, T_EVENT_EXTERNAL, "source_id",
  "trust_tier == 'tier1_primary'", "—", "一级来源 source_id 去重计数"
)

# ---- network ----
multiplier <- one_row(
  network, network$metric == "multi_year_observed_null_multiplier",
  T_NETWORK, "multi_year_observed_null_multiplier"
)
excess <- one_row(
  network, network$metric == "multi_year_excess_per_1000_pair_occurrences",
  T_NETWORK, "multi_year_excess_per_1000_pair_occurrences"
)
cluster_count <- nrow(clusters)

add_value(
  "network.multiYearMultiplierCase", round2(multiplier$case_value[[1]]), T_NETWORK, "case_value",
  "metric == 'multi_year_observed_null_multiplier'", "撤稿网络 14,827 篇", "保留 2 位小数"
)
add_value(
  "network.multiYearMultiplierControl", round2(multiplier$control_value[[1]]), T_NETWORK, "control_value",
  "metric == 'multi_year_observed_null_multiplier'", "对照网络 44,287 篇", "保留 2 位小数"
)
add_value(
  "network.excessPer1000Case", round2(excess$case_value[[1]]), T_NETWORK, "case_value",
  "metric == 'multi_year_excess_per_1000_pair_occurrences'", "每千作者对事件", "保留 2 位小数"
)
add_value(
  "network.excessPer1000Control", round2(excess$control_value[[1]]), T_NETWORK, "control_value",
  "metric == 'multi_year_excess_per_1000_pair_occurrences'", "每千作者对事件", "保留 2 位小数"
)
add_value(
  "network.clusters", cluster_count, T_CLUSTERS, "audit_cluster_id",
  "全部审计簇", "—", "按行计数"
)

# ---- batch typology ----
mega_share <- round1(metric_value(typology_summary, "mega_paper_share", T_TYPOLOGY_SUMMARY) * 100)
small_row <- one_row(typology_type, typology_type$batch_type == "small", T_TYPOLOGY_TYPE, "small")
singleton_row <- one_row(typology_type, typology_type$batch_type == "singleton", T_TYPOLOGY_TYPE, "singleton")
small_share <- round1(small_row$paper_share[[1]] * 100)
singleton_share <- round1(singleton_row$paper_share[[1]] * 100)
lag_mega_row <- one_row(typology_lag, typology_lag$batch_type == "mega", T_TYPOLOGY_LAG, "mega lag")
lag_small_row <- one_row(typology_lag, typology_lag$batch_type == "small", T_TYPOLOGY_LAG, "small lag")
lag_singleton_row <- one_row(typology_lag, typology_lag$batch_type == "singleton", T_TYPOLOGY_LAG, "singleton lag")
lag_mega <- round_half_up(lag_mega_row$median_days[[1]], 0)
lag_small <- round_half_up(lag_small_row$median_days[[1]], 0)
lag_singleton <- round_half_up(lag_singleton_row$median_days[[1]], 0)
threshold_share_low <- round1(min(typology_sensitivity$mega_paper_share) * 100)
threshold_share_high <- round1(max(typology_sensitivity$mega_paper_share) * 100)

add_value(
  "batch.megaShare", mega_share, T_TYPOLOGY_SUMMARY, "value",
  "metric == 'mega_paper_share'", "24,974 篇论文", "paper_share × 100，保留 1 位小数"
)
add_value(
  "batch.smallShare", small_share, T_TYPOLOGY_TYPE, "paper_share",
  "batch_type == 'small'", "24,974 篇论文", "paper_share × 100，保留 1 位小数"
)
add_value(
  "batch.singletonShare", singleton_share, T_TYPOLOGY_TYPE, "paper_share",
  "batch_type == 'singleton'", "24,974 篇论文", "paper_share × 100，保留 1 位小数"
)
add_value(
  "batch.lagMega", lag_mega, T_TYPOLOGY_LAG, "median_days",
  "batch_type == 'mega'", "大规模批次 14,742 篇", "中位数四舍五入到整数天"
)
add_value(
  "batch.lagSmall", lag_small, T_TYPOLOGY_LAG, "median_days",
  "batch_type == 'small'", "小规模批次 5,332 篇", "中位数四舍五入到整数天"
)
add_value(
  "batch.lagSingleton", lag_singleton, T_TYPOLOGY_LAG, "median_days",
  "batch_type == 'singleton'", "单篇通知 4,900 篇", "中位数四舍五入到整数天"
)
add_value(
  "batch.thresholdShareLow", threshold_share_low, T_TYPOLOGY_SENSITIVITY, "mega_paper_share",
  "四组阈值敏感性情景", "24,974 篇论文", "四组 mega_paper_share 的最小值 × 100，保留 1 位小数"
)
add_value(
  "batch.thresholdShareHigh", threshold_share_high, T_TYPOLOGY_SENSITIVITY, "mega_paper_share",
  "四组阈值敏感性情景", "24,974 篇论文", "四组 mega_paper_share 的最大值 × 100，保留 1 位小数"
)

# ---- within-publisher models ----
within_primary <- within_models[
  within_models$scenario == "primary" &
    within_models$model == "lpm_publisher_year_fe" &
    within_models$term == "mega",
  ,
  drop = FALSE
]
within_family <- function(family) {
  one_row(within_primary, within_primary$family == family, T_WITHIN_MODELS, family)
}
publication_row <- within_family("family_publication_process")
image_row <- within_family("family_image_integrity")
plagiarism_row <- within_family("family_plagiarism_authorship")
within_papers <- metric_value(within_status, "eligible_primary_papers", T_WITHIN_STATUS)
within_strata <- metric_value(within_status, "eligible_primary_strata", T_WITHIN_STATUS)
within_publishers <- metric_value(within_status, "eligible_primary_publishers", T_WITHIN_STATUS)
within_batches <- publication_row$n_batches[[1]]
window3 <- one_row(
  within_defs,
  within_defs$scenario == "window3_t10" & within_defs$family == "family_image_integrity",
  T_WITHIN_DEFS, "window3_t10 image integrity"
)
journal_fe_pub <- one_row(
  within_journal,
  within_journal$scenario == "journal_overlap_fe" & within_journal$family == "family_publication_process",
  T_WITHIN_JOURNAL, "journal_overlap_fe publication process"
)
journal_fe_image <- one_row(
  within_journal,
  within_journal$scenario == "journal_overlap_fe" & within_journal$family == "family_image_integrity",
  T_WITHIN_JOURNAL, "journal_overlap_fe image integrity"
)
journal_fe_plagiarism <- one_row(
  within_journal,
  within_journal$scenario == "journal_overlap_fe" & within_journal$family == "family_plagiarism_authorship",
  T_WITHIN_JOURNAL, "journal_overlap_fe plagiarism authorship"
)
journal_fe_model <- one_row(
  within_models,
  within_models$scenario == "journal_overlap_fe" & within_models$family == "family_publication_process",
  T_WITHIN_MODELS, "journal_overlap_fe model"
)

add_value(
  "withinPublisher.papers", within_papers, T_WITHIN_STATUS, "value",
  "metric == 'eligible_primary_papers'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.batches", within_batches, T_WITHIN_MODELS, "n_batches",
  "scenario == 'primary'，model == 'lpm_publisher_year_fe'，term == 'mega'", "2,280 篇论文", "读取冻结计数"
)
add_value(
  "withinPublisher.strata", within_strata, T_WITHIN_STATUS, "value",
  "metric == 'eligible_primary_strata'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.publishers", within_publishers, T_WITHIN_STATUS, "value",
  "metric == 'eligible_primary_publishers'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.publicationEstimate", round1(publication_row$estimate_per100[[1]]), T_WITHIN_MODELS, "estimate_per100",
  "primary / lpm_publisher_year_fe / mega / family_publication_process", "2,280 篇论文，611 批，10 层",
  "风险差，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.publicationLow", round1(publication_row$ci_low_per100[[1]]), T_WITHIN_MODELS, "ci_low_per100",
  "primary / lpm_publisher_year_fe / mega / family_publication_process", "2,280 篇论文，611 批，10 层",
  "95% CI 下限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.publicationHigh", round1(publication_row$ci_high_per100[[1]]), T_WITHIN_MODELS, "ci_high_per100",
  "primary / lpm_publisher_year_fe / mega / family_publication_process", "2,280 篇论文，611 批，10 层",
  "95% CI 上限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.imageEstimate", round1(image_row$estimate_per100[[1]]), T_WITHIN_MODELS, "estimate_per100",
  "primary / lpm_publisher_year_fe / mega / family_image_integrity", "2,280 篇论文，611 批，10 层",
  "风险差，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.imageLow", round1(image_row$ci_low_per100[[1]]), T_WITHIN_MODELS, "ci_low_per100",
  "primary / lpm_publisher_year_fe / mega / family_image_integrity", "2,280 篇论文，611 批，10 层",
  "95% CI 下限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.imageHigh", round1(image_row$ci_high_per100[[1]]), T_WITHIN_MODELS, "ci_high_per100",
  "primary / lpm_publisher_year_fe / mega / family_image_integrity", "2,280 篇论文，611 批，10 层",
  "95% CI 上限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.plagiarismEstimate", round1(plagiarism_row$estimate_per100[[1]]), T_WITHIN_MODELS, "estimate_per100",
  "primary / lpm_publisher_year_fe / mega / family_plagiarism_authorship", "2,280 篇论文，611 批，10 层",
  "风险差，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.plagiarismLow", round1(plagiarism_row$ci_low_per100[[1]]), T_WITHIN_MODELS, "ci_low_per100",
  "primary / lpm_publisher_year_fe / mega / family_plagiarism_authorship", "2,280 篇论文，611 批，10 层",
  "95% CI 下限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.plagiarismHigh", round1(plagiarism_row$ci_high_per100[[1]]), T_WITHIN_MODELS, "ci_high_per100",
  "primary / lpm_publisher_year_fe / mega / family_plagiarism_authorship", "2,280 篇论文，611 批，10 层",
  "95% CI 上限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.window3ImageEstimate", round1(window3$estimate_pp[[1]]), T_WITHIN_DEFS, "estimate_pp",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "1,060 篇论文，113 批，3 家出版社，4 层",
  "风险差，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.window3ImageLow", round1(window3$ci_low_pp[[1]]), T_WITHIN_DEFS, "ci_low_pp",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "1,060 篇论文，113 批，3 家出版社，4 层",
  "95% CI 下限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.window3ImageHigh", round1(window3$ci_high_pp[[1]]), T_WITHIN_DEFS, "ci_high_pp",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "1,060 篇论文，113 批，3 家出版社，4 层",
  "95% CI 上限，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.window3Papers", window3$n_papers[[1]], T_WITHIN_DEFS, "n_papers",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.window3Batches", window3$n_batches[[1]], T_WITHIN_DEFS, "n_batches",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.window3Publishers", window3$n_publishers[[1]], T_WITHIN_DEFS, "n_publishers",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.window3Strata", window3$n_strata[[1]], T_WITHIN_DEFS, "n_strata",
  "scenario == 'window3_t10'，family == 'family_image_integrity'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.journalFePapers", journal_fe_pub$n_papers[[1]], T_WITHIN_JOURNAL, "n_papers",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.journalFeBatches", journal_fe_pub$n_batches[[1]], T_WITHIN_JOURNAL, "n_batches",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.journalFeMegaBatches", journal_fe_model$n_mega_batches[[1]], T_WITHIN_MODELS, "n_mega_batches",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'，term == 'mega'", "298 批",
  "读取冻结计数"
)
add_value(
  "withinPublisher.journalFeJournals", journal_fe_pub$n_journals[[1]], T_WITHIN_JOURNAL, "n_journals",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.journalFePublishers", journal_fe_pub$n_publishers[[1]], T_WITHIN_JOURNAL, "n_publishers",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.journalFeStrata", journal_fe_pub$n_strata[[1]], T_WITHIN_JOURNAL, "n_strata",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'", "—", "读取冻结计数"
)
add_value(
  "withinPublisher.journalFePublication", round1(journal_fe_pub$estimate_pp[[1]]), T_WITHIN_JOURNAL, "estimate_pp",
  "scenario == 'journal_overlap_fe'，family == 'family_publication_process'", "1,858 篇论文，298 批，10 层",
  "风险差，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.journalFeImage", round1(journal_fe_image$estimate_pp[[1]]), T_WITHIN_JOURNAL, "estimate_pp",
  "scenario == 'journal_overlap_fe'，family == 'family_image_integrity'", "1,858 篇论文，298 批，10 层",
  "风险差，百分点，保留 1 位小数"
)
add_value(
  "withinPublisher.journalFePlagiarism", round1(journal_fe_plagiarism$estimate_pp[[1]]), T_WITHIN_JOURNAL, "estimate_pp",
  "scenario == 'journal_overlap_fe'，family == 'family_plagiarism_authorship'", "1,858 篇论文，298 批，10 层",
  "风险差，百分点，保留 1 位小数"
)

# ---- paper layer ----
complete_cases <- metric_value(coverage, "Institution/geography complete matched cases", T_COVERAGE)
paper_completeness <- round1(complete_cases / matched_cases * 100)
effect_count <- nrow(effects)
specification_count <- nrow(specs)

add_value(
  "paperLayer.completeness", paper_completeness, T_COVERAGE, "value",
  "metric == 'Institution/geography complete matched cases' / metric == 'Matched cases'",
  "22,198", "12,373 / 22,198 × 100，保留 1 位小数"
)
add_value(
  "paperLayer.effects", effect_count, T_EFFECTS, "analysis_family",
  "全部主效应行", "—", "按行计数"
)
add_value(
  "paperLayer.specifications", specification_count, T_SPECS, "analysis_family",
  "全部规格行", "—", "按行计数"
)

# ---- funding ----
funding_row <- one_row(
  funding,
  funding$analysis_group == "selected_cluster_sample" & funding$comparison_group == "matched_controls",
  T_FUNDING, "selected_cluster_sample vs matched_controls"
)

add_value(
  "funding.coverageDifference", round1(funding_row$difference[[1]] * 100), T_FUNDING, "difference",
  "analysis_group == 'selected_cluster_sample'，comparison_group == 'matched_controls'", "250 篇 vs 494 篇",
  "覆盖率差 × 100，百分点，保留 1 位小数"
)
add_value(
  "funding.coverageDiffLow", round1(funding_row$difference_ci_low[[1]] * 100), T_FUNDING, "difference_ci_low",
  "analysis_group == 'selected_cluster_sample'，comparison_group == 'matched_controls'", "250 篇 vs 494 篇",
  "95% CI 下限 × 100，百分点，保留 1 位小数"
)
add_value(
  "funding.coverageDiffHigh", round1(funding_row$difference_ci_high[[1]] * 100), T_FUNDING, "difference_ci_high",
  "analysis_group == 'selected_cluster_sample'，comparison_group == 'matched_controls'", "250 篇 vs 494 篇",
  "95% CI 上限 × 100，百分点，保留 1 位小数"
)

# ---- management plan counts (document constants, not frozen-table statistics) ----
add_value(
  "management.computableIndicators", 4L, T_PLAN, "§2.3 第 1 条",
  "现在能算的流程指标清单", "—", "计划文档中的清单计数，不是冻结表统计"
)
add_value(
  "management.newFieldIndicators", 3L, T_PLAN, "§2.3 第 1 条",
  "需新建字段的指标清单", "—", "计划文档中的清单计数，不是冻结表统计"
)

sorted_keys <- sort(names(records))
values <- lapply(records[sorted_keys], `[[`, "value")
sources <- lapply(records[sorted_keys], `[[`, "source")

meta <- list(
  title = "撤稿数据到底度量了什么？",
  subtitle = "中国大陆撤稿论文的到达机制与核查配置",
  presenter = "",
  date = "",
  course = ""
)

payload <- list(meta = meta, values = values, sources = sources)
json <- jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = TRUE, na = "null", digits = NA)

json_path <- file.path(out_dir, "deck-data.json")
js_path <- file.path(out_dir, "deck-data.js")
writeLines(json, json_path, useBytes = TRUE)
writeLines(
  c(
    "/* Generated by scripts/build_deck_data.R from frozen tables. Do not edit by hand. */",
    "window.DECK_DATA =",
    json,
    ";"
  ),
  js_path,
  useBytes = TRUE
)
message("Wrote ", js_path, " (", length(values), " values)")
