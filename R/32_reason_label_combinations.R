#!/usr/bin/env Rscript

# Reason-label co-occurrence structure and batch-type profiles.
# Exploratory: labels are RWDB notification reasons (multi-label), not causal
# mechanisms. Clustering uses Jaccard distance on paper-level label presence.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/morandi_visuals.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

label_zh <- c(
  "Paper Mill" = "论文工厂",
  "Fabrication of Data" = "数据伪造",
  "Plagiarism of Text" = "文本剽窃",
  "Plagiarism of Image" = "图像剽窃",
  "Duplication of Image" = "图像重复",
  "Duplication of Text" = "文本重复",
  "Concerns/Issues about Image" = "图像疑虑",
  "Concerns/Issues about Data" = "数据疑虑",
  "Concerns/Issues about Results" = "结果疑虑",
  "Concerns/Issues about Article" = "论文整体疑虑",
  "Fake Peer Review" = "虚假同行评议",
  "Rigged Peer Review" = "操纵同行评议",
  "Concerns/Issues about Authorship" = "署名疑虑",
  "Investigation by Journal/Publisher" = "期刊/出版社调查",
  "Investigation by Company/Institution" = "机构调查",
  "Investigation by Third Party" = "第三方调查",
  "Objections by Author(s)" = "作者异议",
  "Error in Image" = "图像错误",
  "Error in Data" = "数据错误",
  "Error in Results and/or Conclusions" = "结果/结论错误",
  "Error in Text" = "文本错误",
  "Error in Methods" = "方法错误",
  "Lack of Approval from Author" = "未经作者同意",
  "Lack of Approval from Institutional Review Board (IRB)" =
    "未经伦理审批",
  "Misconduct by Author" = "作者不端",
  "Miscommunication by Author" = "作者沟通失误",
  "Author Unresponsive" = "作者未回应",
  "Euphemisms for Plagiarism" = "剽窃的委婉表述",
  "Taken from Dissertation/Thesis" = "取自学位论文",
  "Taken from Other Sources" = "取自其他来源",
  "Results Not Reproducible" = "结果不可复现",
  "No Actual Data" = "无实际数据",
  "Unreliable Data" = "数据不可靠",
  "Unreliable Results" = "结果不可靠",
  "Ethical Violations by Author" = "作者伦理违规",
  "Conflict of Interest" = "利益冲突",
  "Copyright Claims" = "版权主张",
  "Cites Retracted Work" = "引用撤稿论文",
  "Breach of Policy by Author" = "作者违反政策",
  "Bias Issues or Lack of Balance" = "偏差或失衡问题",
  "Civil Proceedings" = "民事诉讼",
  "Criminal Proceedings" = "刑事诉讼",
  "Legal Reasons/Disagreement" = "法律原因或分歧",
  "Retraction without Notice" = "未通知撤稿",
  "Withdrawal" = "撤稿撤回",
  "Temporary Removal" = "临时撤除",
  "Article Withdrawn" = "文章撤除",
  "Unreliable Results and/or Conclusions" = "结果/结论不可靠",
  "Concerns/Issues about Referencing/Attributions" = "引用/归属疑虑",
  "Concerns/Issues about Peer Review" = "同行评议疑虑",
  "Computer-Aided Content or Computer-Generated Content" =
    "计算机生成内容",
  "Concerns/Issues about Results and/or Conclusions" = "结果/结论疑虑",
  "Compromised Peer Review" = "同行评议受损",
  "Duplication of/in Image" = "图像重复",
  "Lack of IRB/IACUC Approval and/or Compliance" = "缺少伦理审批",
  "Rogue Editor" = "违规编辑",
  "Upgrade/Update of Prior Notice(s)" = "通知升级或更新",
  "Original Data and/or Images not Provided and/or not Available" =
    "原始数据或图像不可得",
  "Concerns/Issues about Authorship/Affiliation" = "署名或机构疑虑",
  "Informed/Patient Consent - None/Withdrawn" = "缺少知情同意",
  "Concerns/Issues about Third Party Involvement" = "第三方介入疑虑",
  "Plagiarism of/in Article" = "文章剽窃",
  "Investigation by Company/Institution" = "机构调查",
  "Misconduct by Author" = "作者不端",
  "Error in Results and/or Conclusions" = "结果或结论错误",
  "Error in Methods" = "方法错误",
  "Error in Text" = "文本错误",
  "Taken from Other Sources" = "取自其他来源",
  "Results Not Reproducible" = "结果不可复现",
  "No Actual Data" = "无实际数据",
  "Error by Journal/Publisher" = "期刊或出版社失误",
  "Euphemisms for Duplication" = "重复的委婉表述",
  "Duplication of/in Article" = "文章重复",
  "Manipulation of Images" = "图像操纵",
  "Error in Analyses" = "分析错误",
  "Date of Article and/or Notice Unknown" = "日期未知",
  "Notice - Limited or No Information" = "通知信息有限",
  "Removed" = "已移除",
  "Misconduct - Official Investigation(s) and/or Finding(s)" =
    "不端：官方调查或认定"
)
batch_labels <- c(
  mega = "大规模批次",
  small = "小规模批次",
  singleton = "单篇通知"
)
batch_levels <- unname(batch_labels)
batch_colors <- c(
  "大规模批次" = morandi_three[["mega"]],
  "小规模批次" = morandi_three[["small"]],
  "单篇通知" = morandi_three[["singleton"]]
)
min_label_papers <- 100L
top_labels_n <- 20L

case_panel <- readRDS(file.path(
  processed_dir,
  "p0",
  "openalex_mainland_accepted_paper_panel.rds"
))
paper_labels <- utils::read.csv(
  file.path(audit_table_dir, "batch_typology_paper_labels.csv"),
  stringsAsFactors = FALSE
)

papers <- data.frame(
  paper_key = case_panel$paper_key,
  reason_text = case_panel$reason_labels_text,
  stringsAsFactors = FALSE
)
papers <- merge(
  papers,
  paper_labels[, c("paper_key", "batch_type")],
  by = "paper_key",
  all.x = TRUE
)
papers$reason_text[is.na(papers$reason_text)] <- ""
split_labels <- strsplit(papers$reason_text, ";", fixed = TRUE)
all_labels <- sort(unique(unlist(split_labels)))
all_labels <- all_labels[all_labels != ""]

prevalence <- vapply(all_labels, function(label) {
  sum(vapply(split_labels, function(values) label %in% values, logical(1)))
}, integer(1))
prevalence <- sort(prevalence, decreasing = TRUE)
keep_labels <- names(prevalence)[
  prevalence >= min_label_papers
]
label_matrix <- vapply(keep_labels, function(label) {
  vapply(split_labels, function(values) label %in% values, logical(1))
}, logical(nrow(papers)))
dimnames(label_matrix) <- list(NULL, keep_labels)

cooccurrence <- crossprod(label_matrix)
label_totals <- diag(cooccurrence)
union_counts <- outer(label_totals, label_totals, "+") - cooccurrence
jaccard <- cooccurrence / union_counts
diag(jaccard) <- 1
jaccard <- (jaccard + t(jaccard)) / 2

distance_matrix <- stats::as.dist(1 - jaccard)
hierarchy <- stats::hclust(distance_matrix, method = "ward.D2")

silhouette_score <- function(clusters) {
  clusters <- as.character(clusters)
  unique_clusters <- unique(clusters)
  if (length(unique_clusters) < 2L) {
    return(NA_real_)
  }
  scores <- numeric(nrow(jaccard))
  for (index in seq_len(nrow(jaccard))) {
    own <- clusters[[index]]
    own_members <- setdiff(which(clusters == own), index)
    same_distance <- if (length(own_members) > 0L) {
      mean(jaccard[index, own_members])
    } else {
      NA_real_
    }
    other_means <- vapply(
      setdiff(unique_clusters, own),
      function(other) {
        members <- which(clusters == other)
        mean(jaccard[index, members])
      },
      numeric(1)
    )
    a <- if (is.na(same_distance)) 0 else 1 - same_distance
    b <- 1 - max(other_means)
    scores[[index]] <- if (max(a, b) == 0) {
      0
    } else {
      (b - a) / max(a, b)
    }
  }
  mean(scores)
}

k_candidates <- seq(3L, min(10L, length(keep_labels) - 1L))
quality_rows <- lapply(k_candidates, function(k) {
  clusters <- stats::cutree(hierarchy, k = k)
  data.frame(
    k = k,
    mean_silhouette = silhouette_score(clusters)
  )
})
quality_table <- data.table::rbindlist(quality_rows)
quality_table <- quality_table[order(-mean_silhouette)]
best_k <- quality_table$k[[1L]]
best_silhouette <- quality_table$mean_silhouette[[1L]]
gate_status <- if (!is.finite(best_silhouette) || best_silhouette < 0.10) {
  "weak_structure"
} else {
  "exploratory_supported"
}
write_csv_utf8(
  as.data.frame(quality_table),
  file.path(audit_table_dir, "reason_label_cluster_quality.csv")
)

clusters <- stats::cutree(hierarchy, k = best_k)
cluster_table <- data.frame(
  reason_label = names(clusters),
  cluster = as.integer(clusters),
  papers = as.integer(label_totals[names(clusters)]),
  share = as.numeric(label_totals[names(clusters)]) / nrow(papers),
  stringsAsFactors = FALSE
)
cluster_table$label_zh <- ifelse(
  cluster_table$reason_label %in% names(label_zh),
  label_zh[cluster_table$reason_label],
  cluster_table$reason_label
)
data.table::setorder(cluster_table, cluster, -papers)
cluster_names <- data.table::as.data.table(cluster_table)[, .(
  labels = .N,
  top_labels = paste(head(label_zh, 2L), collapse = " + "),
  papers = max(papers)
), by = cluster]
cluster_table$cluster_name <- cluster_names$top_labels[
  match(cluster_table$cluster, cluster_names$cluster)
]
write_csv_utf8(
  cluster_table,
  file.path(audit_table_dir, "reason_label_clusters.csv")
)

write_csv_utf8(
  data.frame(
    metric = c(
      "labels_total",
      "labels_kept",
      "min_label_papers",
      "best_k",
      "best_mean_silhouette",
      "gate_status"
    ),
    value = c(
      length(all_labels),
      length(keep_labels),
      min_label_papers,
      best_k,
      best_silhouette,
      gate_status
    ),
    stringsAsFactors = FALSE
  ),
  file.path(audit_table_dir, "reason_label_structure_summary.csv")
)

cooccurrence_table <- data.frame(
  label_a = rep(keep_labels, times = length(keep_labels)),
  label_b = rep(keep_labels, each = length(keep_labels)),
  jaccard = as.numeric(jaccard),
  stringsAsFactors = FALSE
)
cooccurrence_table <- cooccurrence_table[
  cooccurrence_table$label_a < cooccurrence_table$label_b &
    cooccurrence_table$jaccard > 0,
]
data.table::setorder(cooccurrence_table, -jaccard)
write_csv_utf8(
  cooccurrence_table,
  file.path(audit_table_dir, "reason_label_cooccurrence.csv")
)

top_labels <- head(keep_labels, top_labels_n)
profile_rows <- list()
for (batch in names(batch_labels)) {
  subset_index <- which(
    !is.na(papers$batch_type) & papers$batch_type == batch
  )
  for (label in top_labels) {
    hits <- sum(label_matrix[subset_index, label])
    profile_rows[[length(profile_rows) + 1L]] <- data.frame(
      batch_type = batch,
      batch_type_zh = batch_labels[[batch]],
      reason_label = label,
      label_zh = ifelse(label %in% names(label_zh), label_zh[[label]], label),
      papers = length(subset_index),
      hits = hits,
      share = hits / length(subset_index),
      stringsAsFactors = FALSE
    )
  }
}
profile_table <- data.table::rbindlist(profile_rows)
write_csv_utf8(
  as.data.frame(profile_table),
  file.path(audit_table_dir, "reason_label_by_batch_type.csv")
)

heatmap_labels <- cluster_table[
  cluster_table$reason_label %in% top_labels,
]
data.table::setorder(heatmap_labels, cluster, -papers)
label_order <- heatmap_labels$reason_label
label_display <- heatmap_labels$label_zh
names(label_display) <- heatmap_labels$reason_label

heat_data <- data.frame(
  label_a = rep(label_order, times = length(label_order)),
  label_b = rep(label_order, each = length(label_order)),
  jaccard = as.numeric(jaccard[label_order, label_order]),
  stringsAsFactors = FALSE
)
heat_data$label_a <- factor(
  heat_data$label_a,
  levels = rev(label_order)
)
heat_data$label_b <- factor(heat_data$label_b, levels = label_order)
heat_data$cluster_a <- heatmap_labels$cluster[
  match(as.character(heat_data$label_a), heatmap_labels$reason_label)
]
heatmap_data_path <- file.path(
  audit_table_dir,
  "原因标签共现结构_data.csv"
)
write_csv_utf8(heat_data, heatmap_data_path)
heatmap_title <- "原因标签的共现结构"
heatmap_subtitle <- sprintf(
  "前 %d 个高频标签的 Jaccard 相似度；按层次聚类排序（k=%d）",
  length(label_order),
  best_k
)
heatmap_caption <- paste(
  "标签为 Retraction Watch 通知理由，多标签共存，不代表责任或严重程度。",
  sprintf(
    "仅纳入 %d 篇以上论文的标签；聚类平均轮廓系数 %.2f（%s）。",
    min_label_papers,
    best_silhouette,
    gate_status
  )
)
heatmap_plot <- ggplot(
  heat_data,
  aes(x = label_b, y = label_a, fill = jaccard)
) +
  geom_tile(color = morandi_paper, linewidth = 0.3) +
  facet_grid(
    cluster_a ~ .,
    scales = "free_y",
    space = "free_y",
    labeller = ggplot2::labeller(
      cluster_a = function(value) paste("簇", value)
    )
  ) +
  scale_fill_gradient(
    low = "#F4F6F7",
    high = "#5F7F96",
    limits = c(0, 1),
    name = "Jaccard"
  ) +
  scale_x_discrete(labels = label_display) +
  scale_y_discrete(labels = label_display) +
  labs(
    title = heatmap_title,
    subtitle = heatmap_subtitle,
    x = NULL,
    y = NULL,
    caption = heatmap_caption
  ) +
  morandi_theme(base_size = 8) +
  theme(
    axis.text.x = element_text(angle = 45, hjust = 1, size = 6.8),
    axis.text.y = element_text(size = 6.8),
    panel.grid.major = element_blank(),
    strip.text.y = element_text(angle = 0, size = 7),
    legend.position = "right"
  )
heatmap_paths <- save_morandi_figure(
  heatmap_plot,
  file.path(audit_figure_dir, "原因标签"),
  "01_原因标签共现结构",
  width_mm = 185,
  height_mm = 165,
  desktop_width_px = 1700L,
  desktop_height_px = 1500L,
  mobile_width_px = 900L,
  mobile_height_px = 1500L
)

profile_plot_data <- profile_table
profile_plot_data <- profile_plot_data[
  profile_plot_data$reason_label %in% top_labels,
]
profile_plot_data$label_zh <- factor(
  profile_plot_data$label_zh,
  levels = rev(heatmap_labels$label_zh)
)
profile_plot_data$batch_type_zh <- factor(
  profile_plot_data$batch_type_zh,
  levels = batch_levels
)
profile_data_path <- file.path(
  audit_table_dir,
  "原因标签组合_批次类型_data.csv"
)
write_csv_utf8(as.data.frame(profile_plot_data), profile_data_path)
profile_title <- "原因标签组合的批次剖面"
profile_subtitle <- "每个标签在三类批次中的论文占比；标签顺序与共现聚类一致"
profile_caption <- paste(
  "原因标签为多标签，占比不可加总；批次定义见批次类型学。",
  sprintf(
    "聚类平均轮廓系数 %.2f（%s），结果只作探索性描述。",
    best_silhouette,
    gate_status
  )
)
profile_plot <- ggplot(
  profile_plot_data,
  aes(x = batch_type_zh, y = label_zh, fill = share)
) +
  geom_tile(color = morandi_paper, linewidth = 0.5) +
  geom_text(
    aes(
      label = ifelse(share >= 0.05, percent(share, accuracy = 1), "")
    ),
    size = 2.6,
    family = "SimHei",
    color = morandi_ink
  ) +
  scale_fill_gradient(
    low = "#F4F6F7",
    high = "#5F7F96",
    limits = c(0, max(profile_plot_data$share)),
    name = "占比"
  ) +
  scale_x_discrete(position = "top") +
  labs(
    title = profile_title,
    subtitle = profile_subtitle,
    x = NULL,
    y = NULL,
    caption = profile_caption
  ) +
  morandi_theme(base_size = 8) +
  theme(
    axis.text.x = element_text(size = 8),
    axis.text.y = element_text(size = 7),
    panel.grid.major = element_blank(),
    legend.position = "right"
  )
profile_paths <- save_morandi_figure(
  profile_plot,
  file.path(audit_figure_dir, "原因标签"),
  "02_原因标签批次剖面",
  width_mm = 160,
  height_mm = 125,
  desktop_width_px = 1500L,
  desktop_height_px = 1200L,
  mobile_width_px = 850L,
  mobile_height_px = 1250L
)

figure_records <- list(
  list(
    figure_id = "01_原因标签共现结构",
    palette = "Morandi 低饱和（蓝）顺序色阶",
    question = "原因标签之间是否存在稳定的共现簇？",
    denominator = sprintf("%d 个高频标签，%d 篇论文", length(label_order), nrow(papers)),
    source_tables = c(
      "data/outputs/audits/tables/reason_label_clusters.csv",
      "data/outputs/audits/tables/reason_label_cooccurrence.csv"
    ),
    missing_rule = sprintf("少于 %d 篇的标签不进入聚类。", min_label_papers),
    script = "R/32_reason_label_combinations.R",
    table_fallback = project_relative_path(heatmap_data_path),
    data_sha256 = sha256_canonical_file(heatmap_data_path),
    alt_text = "按聚类排序的标签共现热图。",
    outputs = lapply(heatmap_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  ),
  list(
    figure_id = "02_原因标签批次剖面",
    palette = "Morandi 低饱和（蓝）顺序色阶",
    question = "高频原因标签在批次类型之间如何分布？",
    denominator = "三类批次的论文数",
    source_tables = c(
      "data/outputs/audits/tables/reason_label_by_batch_type.csv"
    ),
    missing_rule = "原因标签为多标签，占比不可加总。",
    script = "R/32_reason_label_combinations.R",
    table_fallback = project_relative_path(profile_data_path),
    data_sha256 = sha256_canonical_file(profile_data_path),
    alt_text = "批次类型乘以标签的占比热图。",
    outputs = lapply(profile_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "reason_label_figures_metadata.json")
)
write_audit_manifest()
message("Reason-label combination analysis completed.")
