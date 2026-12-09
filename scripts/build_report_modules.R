#!/usr/bin/env Rscript

# Builds reports/assets/html-report/module-data.js from frozen audit tables.
# Run through scripts/run_in_ascii_stage.ps1 -IncludeOutputs so output syncs back.

root <- normalizePath(".", winslash = "/", mustWork = TRUE)
outputs_dir <- file.path(root, "data", "outputs")
audit_dir <- file.path(outputs_dir, "audits", "tables")
final_dir <- file.path(outputs_dir, "final", "tables")
out_path <- file.path(root, "reports", "assets", "html-report", "module-data.js")

read_table <- function(name, dir = audit_dir) {
  utils::read.csv(file.path(dir, name), check.names = FALSE, stringsAsFactors = FALSE)
}

normalize_lf <- function(bytes) {
  if (length(bytes) < 2L) return(bytes)
  crlf <- bytes[-length(bytes)] == as.raw(0x0D) & bytes[-1L] == as.raw(0x0A)
  drop <- logical(length(bytes))
  drop[which(crlf)] <- TRUE
  bytes[!drop]
}

sha256 <- function(path) {
  if (!file.exists(path)) return(NA_character_)
  # .gitattributes fixes text files to LF; normalize so Windows checkouts hash the same.
  bytes <- readBin(path, what = "raw", n = file.info(path)$size)
  digest::digest(normalize_lf(bytes), algo = "sha256", serialize = FALSE)
}

family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)
outcome_labels <- c(
  cross_tier = "跨层级合作",
  domestic_cross_province = "国内跨省合作",
  international = "国际合作",
  positive_distance = "正距离概率"
)

# ---- sample flow ----
sample_flow <- list(
  pipeline = list(
    list(id = "notifications", label = "原始通知", value = 73597,
      detail = "Retraction Watch/Crossref 原始通知记录。", source = "docs 计数"),
    list(id = "retractions", label = "撤稿主事件", value = 68155,
      detail = "类型为 Retraction 的通知。", source = "docs 计数"),
    list(id = "core_records", label = "核心窗口记录", value = 52638,
      detail = "2012–2025 核心窗口内的有效记录。", source = "docs 计数"),
    list(id = "core_valid_records", label = "核心有效 DOI 记录", value = 49453,
      detail = "核心窗口内有有效 DOI 的记录。", source = "p0_sample_flow.csv"),
    list(id = "unique_doi", label = "唯一有效 DOI", value = 49294,
      detail = "同一 DOI 的多条记录折叠后。", source = "docs 计数"),
    list(id = "linkable", label = "可链接论文", value = 49291,
      detail = "可用于 OpenAlex 链接的论文。", source = "p0_sample_flow.csv"),
    list(id = "mainland_candidates", label = "中国大陆候选", value = 26526,
      detail = "国家字段初筛后的候选唯一 DOI。", source = "p0_openalex_sample_flow.csv"),
    list(id = "exact_matches", label = "单一精确匹配", value = 26497,
      detail = "OpenAlex DOI 单一精确匹配。", source = "p0_openalex_sample_flow.csv"),
    list(id = "confirmed_mainland", label = "确认大陆机构", value = 24978,
      detail = "至少一位作者机构国家为 CN。", source = "p0_openalex_sample_flow.csv"),
    list(id = "main_sample", label = "主分析样本", value = 24974,
      detail = "确认大陆并排除标题严重冲突后。", source = "analysis_sample_registry.csv")
  ),
  branches = list(
    list(id = "matched", label = "有匹配对照", value = 22198,
      detail = "获得 1–2 篇非撤稿对照；44,287 篇对照。", source = "analysis_sample_registry.csv"),
    list(id = "zero_control", label = "零对照", value = 2776,
      detail = "无匹配层或层内未获得对照。", source = "analysis_sample_registry.csv"),
    list(id = "network", label = "网络完整子集", value = 14827,
      detail = "全部作者至少有一个机构 ID。", source = "analysis_sample_registry.csv"),
    list(id = "batches", label = "同社同日批次", value = 6794,
      detail = "24,974 篇主样本的批次定义结果。", source = "batch_typology_type_summary.csv"),
    list(id = "within", label = "出版社内主样本", value = 2280,
      detail = "10 个出版社×通知年支持层、611 个批次。", source = "batch_within_publisher_year_support.csv")
  )
)

# ---- 2023 event ----
event_monthly <- read_table("event_2023_monthly.csv")
monthly <- lapply(seq_len(nrow(event_monthly)), function(i) {
  list(
    month = event_monthly$month[[i]],
    label = paste0(as.integer(sub("^2023-", "", event_monthly$month[[i]])), "月"),
    papers = event_monthly$papers[[i]],
    publishers = event_monthly$publishers[[i]],
    journals = event_monthly$journals[[i]]
  )
})

event_batches <- read_table("event_2023_same_day_batches.csv")
event_batches <- event_batches[order(event_batches$retraction_date), ]
daily_batches <- lapply(seq_len(nrow(event_batches)), function(i) {
  list(
    date = event_batches$retraction_date[[i]],
    publisher = event_batches$publisher[[i]],
    papers = event_batches$papers[[i]],
    journals = event_batches$journals[[i]]
  )
})

event_publishers <- read_table("event_2023_publisher.csv")
event_publishers <- event_publishers[order(-event_publishers$papers), ]
publishers <- lapply(seq_len(min(12, nrow(event_publishers))), function(i) {
  list(
    publisher = event_publishers$publisher[[i]],
    papers = event_publishers$papers[[i]],
    share = round(event_publishers$paper_share[[i]], 4),
    journals = event_publishers$journals[[i]]
  )
})

external <- read_table("event_2023_external_evidence.csv")
external <- external[order(external$claim_date), ]
claims <- lapply(seq_len(nrow(external)), function(i) {
  list(
    id = external$claim_id[[i]],
    date = external$claim_date[[i]],
    org = external$organization[[i]],
    summary = external$claim_summary_zh[[i]],
    tier = external$trust_tier[[i]],
    sourceType = external$source_type[[i]],
    alignment = external$local_alignment[[i]],
    limit = external$interpretation_limit[[i]]
  )
})

# ---- threshold lab ----
typology_sensitivity <- read_table("batch_typology_sensitivity.csv")
thresholds <- lapply(seq_len(nrow(typology_sensitivity)), function(i) {
  row <- typology_sensitivity[i, ]
  list(
    id = row$scenario[[1]],
    label = row$label[[1]],
    windowDays = row$window_days[[1]],
    threshold = row$megathreshold[[1]],
    isPrimary = row$scenario[[1]] == "same_day_t10",
    batches = row$batches[[1]],
    megaBatches = row$mega_batches[[1]],
    megaPapers = row$mega_papers[[1]],
    megaShare = round(row$mega_paper_share[[1]], 4),
    medianLag = row$mega_median_lag_days[[1]],
    medianTeam = row$mega_median_team_size[[1]],
    publicationShare = round(row$mega_share_publication_process[[1]], 4),
    imageShare = round(row$mega_share_image_integrity[[1]], 4)
  )
})

batch_definitions <- read_table("batch_within_publisher_batch_definitions.csv")
within_defs <- lapply(seq_len(nrow(batch_definitions)), function(i) {
  row <- batch_definitions[i, ]
  list(
    id = row$definition[[1]],
    label = row$definition_label[[1]],
    family = row$family[[1]],
    familyLabel = unname(family_labels[row$family[[1]]]),
    estimate = round(row$estimate_pp[[1]], 1),
    lo = round(row$ci_low_pp[[1]], 1),
    hi = round(row$ci_high_pp[[1]], 1),
    papers = row$n_papers[[1]],
    batches = row$n_batches[[1]],
    megaPapers = row$mega_papers[[1]],
    singletonPapers = row$singleton_papers[[1]]
  )
})

# ---- within-publisher support ----
support <- read_table("batch_within_publisher_year_support.csv")
strata <- lapply(seq_len(nrow(support)), function(i) {
  row <- support[i, ]
  list(
    publisher = row$publisher[[1]],
    year = row$retraction_year[[1]],
    papersMega = row$papers_mega[[1]],
    papersSingleton = row$papers_singleton[[1]],
    batchesMega = row$batches_mega[[1]],
    batchesSingleton = row$batches_singleton[[1]],
    papersTotal = row$papers_total[[1]],
    megaShare = round(row$mega_share[[1]], 4),
    primary = isTRUE(row$eligible_primary[[1]]),
    sensitivity = isTRUE(row$eligible_sensitivity[[1]])
  )
})
support_status <- read_table("batch_within_publisher_support_status.csv")
support_counts <- setNames(as.list(support_status$value), support_status$metric)

has_both <- support[support$has_mega == "TRUE" & support$has_singleton == "TRUE", ]
papers_ok <- has_both[has_both$papers_mega >= 20 & has_both$papers_singleton >= 20, ]
primary_ok <- papers_ok[papers_ok$batches_mega >= 5 & papers_ok$batches_singleton >= 5, ]
relaxed_ok <- has_both[has_both$papers_mega >= 10 & has_both$papers_singleton >= 10 &
  has_both$batches_mega >= 3 & has_both$batches_singleton >= 3, ]
support_stages <- list(
  list(label = "全部层", n = nrow(support), note = "出版社×撤稿通知年层"),
  list(label = "两类齐全", n = nrow(has_both), note = "缺一类排除 696（92.2%）"),
  list(label = "论文达标", n = nrow(papers_ok), note = "论文未过排除 34"),
  list(label = "主样本", n = nrow(primary_ok), note = "批次未过排除 15"),
  list(label = "敏感性", n = nrow(relaxed_ok), note = "放宽门槛后的补充层")
)

within_models <- read_table("batch_within_publisher_models.csv")
within_models <- within_models[
  within_models$scenario == "primary" &
    within_models$model == "lpm_publisher_year_fe" &
    within_models$term == "mega",
]
within_models_out <- lapply(seq_len(nrow(within_models)), function(i) {
  row <- within_models[i, ]
  list(
    family = row$family[[1]],
    label = unname(family_labels[row$family[[1]]]),
    estimate = round(row$estimate_per100[[1]], 1),
    lo = round(row$ci_low_per100[[1]], 1),
    hi = round(row$ci_high_per100[[1]], 1),
    p = signif(row$p_value[[1]], 4),
    papers = row$n_papers[[1]],
    megaPapers = row$n_mega_papers[[1]],
    singletonPapers = row$n_singleton_papers[[1]],
    batches = row$n_batches[[1]],
    publishers = row$n_publishers[[1]],
    strata = row$n_strata[[1]]
  )
})

by_publisher <- read_table("batch_within_publisher_by_publisher.csv")
by_publisher <- by_publisher[
  by_publisher$scenario == "primary_by_publisher" &
    by_publisher$model == "lpm_year_fe" &
    by_publisher$term == "mega",
]
by_publisher_out <- lapply(seq_len(nrow(by_publisher)), function(i) {
  row <- by_publisher[i, ]
  list(
    publisher = row$publisher[[1]],
    family = row$family[[1]],
    label = unname(family_labels[row$family[[1]]]),
    estimate = round(row$estimate[[1]] * 100, 1),
    lo = round(row$ci_low[[1]] * 100, 1),
    hi = round(row$ci_high[[1]] * 100, 1),
    papers = row$n_papers[[1]],
    megaPapers = row$n_mega_papers[[1]],
    singletonPapers = row$n_singleton_papers[[1]],
    batches = row$n_batches[[1]],
    status = row$status[[1]]
  )
})

journal <- read_table("batch_within_publisher_journal_decomposition.csv")
journal_out <- lapply(seq_len(nrow(journal)), function(i) {
  row <- journal[i, ]
  list(
    scenario = row$scenario[[1]],
    label = row$label[[1]],
    family = row$family[[1]],
    familyLabel = unname(family_labels[row$family[[1]]]),
    estimate = round(row$estimate_pp[[1]], 1),
    lo = round(row$ci_low_pp[[1]], 1),
    hi = round(row$ci_high_pp[[1]], 1),
    papers = row$n_papers[[1]],
    journals = row$n_journals[[1]],
    megaPapers = row$mega_papers[[1]],
    singletonPapers = row$singleton_papers[[1]]
  )
})

# ---- network ----
network_table <- read_table("control_network_comparison.csv")
network_metrics <- lapply(seq_len(nrow(network_table)), function(i) {
  row <- network_table[i, ]
  list(
    metric = row$metric[[1]],
    case = row$case_value[[1]],
    control = row$control_value[[1]],
    ratio = row$control_to_case_ratio[[1]]
  )
})

clusters <- read_table("audit_clusters_final_25.csv")
clusters_out <- lapply(seq_len(nrow(clusters)), function(i) {
  row <- clusters[i, ]
  list(
    id = row$audit_cluster_id[[1]],
    rank = row$candidate_rank[[1]],
    authors = row$authors[[1]],
    papers = row$papers_with_two_members[[1]],
    years = row$years[[1]],
    firstYear = row$first_year[[1]],
    lastYear = row$last_year[[1]],
    repeated = row$repeated_internal_edges[[1]],
    multiYear = row$multi_year_repeated_internal_edges[[1]],
    publishers = row$publisher_count[[1]],
    papers2023 = row$papers_2023[[1]],
    share2023 = round(row$share_2023[[1]], 4),
    stability = round(row$bootstrap_stability_mean[[1]], 3),
    stabilityMin = round(row$bootstrap_stability_min[[1]], 3),
    excluding2023 = round(row$excluding_2023_stability[[1]], 3),
    families = list(
      publication = row$papers_family_publication_process[[1]],
      image = row$papers_family_image_integrity[[1]],
      plagiarism = row$papers_family_plagiarism_authorship[[1]],
      data = row$papers_family_data_integrity[[1]],
      ethics = row$papers_family_research_ethics_compliance[[1]],
      materials = row$papers_family_materials_methods_integrity[[1]],
      error = row$papers_family_error_control[[1]],
      unclassified = row$papers_family_unclassified[[1]]
    )
  )
})

cluster_scenarios <- read_table("audit_cluster_scenario_summary.csv")
cluster_scenario_out <- lapply(seq_len(nrow(cluster_scenarios)), function(i) {
  row <- cluster_scenarios[i, ]
  list(
    scenario = row$scenario[[1]],
    clusters = row$clusters[[1]],
    withRepeatEdges = row$clusters_with_repeat_edges[[1]],
    enriched = row$clusters_enriched[[1]],
    medianEnrichment = round(row$median_enrichment_ratio[[1]], 3),
    multiYearEdges = row$multi_year_repeat_edges[[1]]
  )
})

# ---- paper layer ----
effects <- read_table("primary_effects_frozen.csv", final_dir)
effects_out <- lapply(seq_len(nrow(effects)), function(i) {
  row <- effects[i, ]
  list(
    family = row$analysis_family[[1]],
    familyLabel = unname(family_labels[row$analysis_family[[1]]]),
    outcome = row$outcome[[1]],
    outcomeLabel = unname(outcome_labels[row$outcome[[1]]]),
    model = row$primary_model[[1]],
    or = round(row$primary_or[[1]], 3),
    lo = round(row$primary_ci_low[[1]], 3),
    hi = round(row$primary_ci_high[[1]], 3),
    p = signif(row$primary_p_value[[1]], 4),
    fdr = signif(row$primary_bh_fdr[[1]], 4),
    decision = row$decision[[1]],
    tier = row$inference_tier[[1]],
    cases = row$primary_sample_cases[[1]],
    denominator = row$primary_sample_denominator[[1]],
    share = round(row$primary_sample_share[[1]], 4),
    gate = row$gate_note[[1]]
  )
})

specs <- read_table("specification_curve_specs.csv")
specs_out <- lapply(seq_len(nrow(specs)), function(i) {
  row <- specs[i, ]
  list(
    family = row$analysis_family[[1]],
    familyLabel = row$analysis_family_zh[[1]],
    outcome = row$outcome[[1]],
    outcomeLabel = row$outcome_zh[[1]],
    model = row$model_group[[1]],
    spec = row$specification[[1]],
    source = row$source[[1]],
    estimate = round(row$estimate[[1]], 3),
    lo = round(row$ci_low[[1]], 3),
    hi = round(row$ci_high[[1]], 3)
  )
})

spec_summary <- read_table("specification_curve_summary.csv")
spec_summary_out <- lapply(seq_len(nrow(spec_summary)), function(i) {
  row <- spec_summary[i, ]
  list(
    family = row$analysis_family[[1]],
    familyLabel = row$analysis_family_zh[[1]],
    outcome = row$outcome[[1]],
    outcomeLabel = row$outcome_zh[[1]],
    specifications = row$specifications[[1]],
    median = round(row$median_or[[1]], 3),
    min = round(row$min_or[[1]], 3),
    max = round(row$max_or[[1]], 3),
    below = round(row$share_ci_below_1[[1]], 4),
    above = round(row$share_ci_above_1[[1]], 4),
    crossing = round(row$share_ci_crossing_1[[1]], 4)
  )
})

# ---- decisions, triggers, evidence ----
decisions <- list(
  list(id = "D1", level = "main", claim = "2023 峰值是出版社批次治理事件，不是国家不端率上升",
    evidence = "84.2% 来自大规模批次；Hindawi 占 80.1%；大规模批次图像族约 1/8,441",
    verdict = "支持", failure = "若大规模批次份额低于 60% 或图像族占比回到单篇水平，事件解释失效",
    evidenceIds = c("E02", "E03", "E04")),
  list(id = "D2", level = "main", claim = "撤稿网络的跨年重复合作不是撤稿特异信号",
    evidence = "每千作者对超额 15.71 对 16.25；对照倍数 170.7 高于撤稿 8.1",
    verdict = "负结果成立", failure = "若撤稿每千作者对超额显著高于对照 20% 以上，H3 需重估",
    evidenceIds = c("E11", "E12")),
  list(id = "D3", level = "main", claim = "控制出版社与通知年后，批次类型仍保留方向一致的条件关联",
    evidence = "出版流程 +56.3、图像 −22.0、剽窃/署名 −20.6 个百分点；6 家出版社方向一致",
    verdict = "条件关联", failure = "若期刊 FE 后区间跨 0，或 3 日窗口翻转三族方向，降级为描述",
    evidenceIds = c("E07", "E08", "E09", "E10")),
  list(id = "D4", level = "secondary", claim = "图像完整性族更地方化",
    evidence = "主模型方向弱且不稳健；国际合作反向；3 日窗口翻正",
    verdict = "弱且不稳健", failure = "若跨省与正距离区间稳定不含 0，才可升级为次要结论",
    evidenceIds = c("E13", "E14")),
  list(id = "D5", level = "secondary", claim = "审计簇资助覆盖低于匹配对照",
    evidence = "审计簇 65.2%、对照 68.4%；差值 95% 区间跨 0",
    verdict = "保留为区间", failure = "若同源差值区间稳定不含 0，才可写成方向性差异",
    evidenceIds = c("E16")),
  list(id = "D6", level = "boundary", claim = "因果、责任排名与国家不端率不可由本数据回答",
    evidence = "批次与出版社共线；零对照选择；网络完整率 59.4%",
    verdict = "不回答", failure = "任何把这些结果写成因果或排名的表述都超出证据",
    evidenceIds = c("E01", "E15"))
)

triggers <- list(
  list(id = "T1", name = "2023 大规模批次份额", current = "84.2%", threshold = "< 60%",
    meaning = "低于阈值时，2023 事件叙述需改写为混合到达机制", status = "normal",
    source = "batch_typology_summary.csv"),
  list(id = "T2", name = "出版社内主支持层数", current = "10", threshold = "< 6",
    meaning = "层数过少时，条件关联不可外推", status = "normal",
    source = "batch_within_publisher_support_status.csv"),
  list(id = "T3", name = "出版流程风险差 95% CI", current = "49.8–62.9", threshold = "跨 0",
    meaning = "区间跨 0 时，主条件关联失效", status = "normal",
    source = "batch_within_publisher_models.csv"),
  list(id = "T4", name = "图像完整性 3 日窗口风险差", current = "+2.6", threshold = "> 0 持续",
    meaning = "方向翻正时，图像族结论降级为定义依赖", status = "watch",
    source = "batch_within_publisher_batch_definitions.csv"),
  list(id = "T5", name = "网络每千作者对超额", current = "15.71 vs 16.25", threshold = "撤稿 > 对照 20%",
    meaning = "撤稿显著更高时，H3 需重估", status = "normal",
    source = "control_network_comparison.csv"),
  list(id = "T6", name = "零对照比例", current = "11.1%", threshold = "> 20%",
    meaning = "选择风险上升时，论文层结果只保留探索性", status = "watch",
    source = "zero_control_mechanism_by_family.csv")
)

evidence_paths <- list(
  E01 = c("data/outputs/audits/tables/analysis_sample_registry.csv", "R/08a_freeze_analysis_samples.R"),
  E02 = c("data/outputs/audits/tables/event_2023_monthly.csv", "R/13_event_2023.R"),
  E03 = c("data/outputs/audits/tables/event_2023_same_day_batches.csv", "R/13_event_2023.R"),
  E04 = c("data/outputs/audits/tables/event_2023_external_evidence.csv", "R/15a_event_2023_external_evidence.R"),
  E05 = c("data/outputs/audits/tables/batch_typology_type_summary.csv", "R/29_batch_typology.R"),
  E06 = c("data/outputs/audits/tables/batch_typology_family_composition.csv", "R/29_batch_typology.R"),
  E07 = c("data/outputs/audits/tables/batch_within_publisher_year_support.csv", "R/35_batch_within_publisher_support.R"),
  E08 = c("data/outputs/audits/tables/batch_within_publisher_models.csv", "R/36_batch_within_publisher_models.R"),
  E09 = c("data/outputs/audits/tables/batch_within_publisher_by_publisher.csv", "R/36_batch_within_publisher_models.R"),
  E10 = c("data/outputs/audits/tables/batch_within_publisher_journal_decomposition.csv", "R/38_batch_within_publisher_deep_models.R"),
  E11 = c("data/outputs/audits/tables/control_network_comparison.csv", "R/28_control_network.R"),
  E12 = c("data/outputs/audits/tables/audit_clusters_final_25.csv", "R/12b_select_audit_clusters.R"),
  E13 = c("data/outputs/final/tables/primary_effects_frozen.csv", "R/25_freeze_primary_effects.R"),
  E14 = c("data/outputs/audits/tables/specification_curve_specs.csv", "R/30_specification_curve.R"),
  E15 = c("data/outputs/audits/tables/zero_control_mechanism_by_family.csv", "R/08a_freeze_analysis_samples.R"),
  E16 = c("data/outputs/audits/tables/funding_source_symmetric_group_coverage.csv", "R/16d_source_symmetric_funding_comparison.R")
)
evidence_labels <- c(
  E01 = "主分析样本与零对照", E02 = "2023 月度通知", E03 = "2023 同日批次",
  E04 = "2023 外部治理证据", E05 = "批次类型汇总与阈值敏感性",
  E06 = "批次原因族构成", E07 = "出版社×年支持层", E08 = "社内主模型",
  E09 = "出版社级模型", E10 = "期刊构成分解", E11 = "撤稿与对照网络",
  E12 = "25 个审计簇", E13 = "论文层冻结主表", E14 = "规范曲线",
  E15 = "零对照机制", E16 = "同源资助覆盖"
)
evidence <- lapply(names(evidence_paths), function(id) {
  paths <- evidence_paths[[id]]
  table_path <- file.path(root, paths[[1]])
  script_path <- file.path(root, paths[[2]])
  list(
    id = id,
    label = unname(evidence_labels[id]),
    table = paths[[1]],
    script = paths[[2]],
    tableHash = sha256(table_path),
    scriptHash = sha256(script_path)
  )
})

module_data <- list(
  generated = as.character(Sys.Date()),
  sampleFlow = sample_flow,
  event2023 = list(
    monthly = monthly,
    dailyBatches = daily_batches,
    publishers = publishers,
    claims = claims
  ),
  thresholdLab = list(
    scenarios = thresholds,
    withinDefinitions = within_defs
  ),
  support = list(
    strata = strata,
    stages = support_stages,
    counts = support_counts,
    models = within_models_out,
    byPublisher = by_publisher_out,
    journal = journal_out
  ),
  network = list(
    metrics = network_metrics,
    clusters = clusters_out,
    scenarios = cluster_scenario_out
  ),
  paperLayer = list(
    effects = effects_out,
    specs = specs_out,
    summaries = spec_summary_out
  ),
  decisions = decisions,
  triggers = triggers,
  evidence = evidence
)

json <- jsonlite::toJSON(module_data, auto_unbox = TRUE, pretty = TRUE, na = "null", digits = NA)
header <- c(
  "/* Generated by scripts/build_report_modules.R from frozen audit tables.",
  "   Do not edit by hand. Run the script after changing frozen outputs. */",
  "window.MODULE_DATA ="
)
writeLines(c(header, json, ";"), out_path, useBytes = TRUE)
message("Wrote ", out_path)
