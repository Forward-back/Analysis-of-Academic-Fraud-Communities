#!/usr/bin/env Rscript

# Author-position institutional profile by batch type.
# Uses the frozen author-institution long table (year-versioned tier registry).
# Coverage gate: if first/last/corresponding author institution status is known
# for less than 70% of papers, results stay exploratory-only.

source("R/00_setup.R", encoding = "UTF-8")
source("R/lib/morandi_visuals.R", encoding = "UTF-8")
source("R/lib/visualization.R", encoding = "UTF-8")

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
})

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
position_labels <- c(
  first_author = "第一作者",
  last_author = "最后作者",
  corresponding_author = "通讯作者"
)
position_levels <- unname(position_labels)
family_labels <- c(
  family_publication_process = "出版流程",
  family_image_integrity = "图像完整性",
  family_plagiarism_authorship = "剽窃/署名"
)
coverage_threshold <- 0.70

case_panel <- readRDS(file.path(
  processed_dir,
  "p0",
  "openalex_mainland_accepted_paper_panel.rds"
))
authorships <- readRDS(file.path(
  processed_dir,
  "p0",
  "mainland_authorships_long.rds"
))
author_institutions <- readRDS(file.path(
  processed_dir,
  "p1",
  "author_institution_long.rds"
))
paper_labels <- utils::read.csv(
  file.path(audit_table_dir, "batch_typology_paper_labels.csv"),
  stringsAsFactors = FALSE
)

authorship_frame <- data.frame(
  paper_key = authorships$paper_key,
  author_order = as.integer(authorships$author_order),
  author_id = authorships$author_id,
  is_corresponding = authorships$is_corresponding %in% TRUE,
  stringsAsFactors = FALSE
)
authorship_frame <- unique(authorship_frame)

institution_frame <- data.frame(
  paper_key = author_institutions$paper_key,
  author_order = as.integer(author_institutions$author_order),
  author_id = author_institutions$author_id,
  national_key = author_institutions$national_key_institution %in% TRUE,
  tier_level = author_institutions$tier_level,
  stringsAsFactors = FALSE
)
institution_frame <- unique(institution_frame)
institution_frame$known <- !is.na(institution_frame$tier_level)
institution_agg <- data.table::as.data.table(institution_frame)[
  known == TRUE,
  .(
    national_key = any(national_key),
    tier_level = tier_level[[1L]]
  ),
  by = .(paper_key, author_order, author_id)
]
authorship_frame <- merge(
  data.table::as.data.table(authorship_frame),
  institution_agg,
  by = c("paper_key", "author_order", "author_id"),
  all.x = TRUE
)
authorship_frame[, position_known := !is.na(tier_level)]

position_rows <- authorship_frame[, {
  order_values <- author_order
  first_order <- min(order_values, na.rm = TRUE)
  last_order <- max(order_values, na.rm = TRUE)
  corresponding_rows <- .SD[is_corresponding %in% TRUE]
  list(
    first_known = any(position_known[author_order == first_order]),
    first_national = any(
      national_key[author_order == first_order] %in% TRUE
    ),
    last_known = any(position_known[author_order == last_order]),
    last_national = any(
      national_key[author_order == last_order] %in% TRUE
    ),
    corresponding_known = nrow(corresponding_rows) > 0L &&
      any(corresponding_rows$position_known),
    corresponding_national = nrow(corresponding_rows) > 0L &&
      any(corresponding_rows$national_key %in% TRUE)
  )
}, by = paper_key]

paper_positions <- merge(
  paper_labels[, c("paper_key", "batch_type")],
  position_rows,
  by = "paper_key",
  all.x = TRUE
)
paper_positions$batch_type_zh <- ifelse(
  is.na(paper_positions$batch_type),
  NA_character_,
  batch_labels[paper_positions$batch_type]
)
for (family in names(family_labels)) {
  paper_positions[[family]] <- case_panel[[family]][match(
    paper_positions$paper_key,
    case_panel$paper_key
  )] %in% TRUE
}

coverage_metrics <- data.frame(
  metric = c(
    "papers",
    "first_author_known",
    "last_author_known",
    "corresponding_author_known"
  ),
  value = c(
    nrow(paper_positions),
    mean(paper_positions$first_known),
    mean(paper_positions$last_known),
    mean(paper_positions$corresponding_known)
  ),
  stringsAsFactors = FALSE
)
coverage_value <- mean(paper_positions$first_known, na.rm = TRUE)
gate_status <- if (coverage_value < coverage_threshold) {
  "below_coverage_threshold"
} else {
  "descriptive_allowed"
}
coverage_metrics <- rbind(
  coverage_metrics,
  data.frame(
    metric = "first_author_coverage_gate",
    value = coverage_value,
    stringsAsFactors = FALSE
  ),
  data.frame(
    metric = "gate_status",
    value = NA_real_,
    stringsAsFactors = FALSE
  )
)
coverage_metrics$value <- as.character(coverage_metrics$value)
coverage_metrics$value[
  coverage_metrics$metric == "gate_status"
] <- gate_status
write_csv_utf8(
  coverage_metrics,
  file.path(audit_table_dir, "author_position_coverage.csv")
)

summary_rows <- list()
for (batch in names(batch_labels)) {
  subset <- paper_positions[
    !is.na(paper_positions$batch_type) &
      paper_positions$batch_type == batch,
    ,
    drop = FALSE
  ]
  for (position in names(position_labels)) {
    known_column <- paste0(
      switch(position,
        first_author = "first",
        last_author = "last",
        corresponding_author = "corresponding"
      ),
      "_known"
    )
    national_column <- paste0(
      switch(position,
        first_author = "first",
        last_author = "last",
        corresponding_author = "corresponding"
      ),
      "_national"
    )
    known <- subset[[known_column]]
    national <- subset[[national_column]]
    denominator <- sum(known, na.rm = TRUE)
    hits <- sum(national[known], na.rm = TRUE)
    ci <- wilson_ci(hits, denominator)
    summary_rows[[length(summary_rows) + 1L]] <- data.frame(
      batch_type = batch,
      batch_type_zh = batch_labels[[batch]],
      position = position,
      position_zh = position_labels[[position]],
      papers = nrow(subset),
      known_denominator = denominator,
      national_key_papers = hits,
      share = hits / denominator,
      ci_low = ci[[1L]],
      ci_high = ci[[2L]],
      stringsAsFactors = FALSE
    )
  }
}
position_summary <- data.table::rbindlist(summary_rows)
write_csv_utf8(
  as.data.frame(position_summary),
  file.path(audit_table_dir, "author_position_by_batch_type.csv")
)

family_rows <- list()
for (family in names(family_labels)) {
  family_papers <- paper_positions[paper_positions[[family]], , drop = FALSE]
  for (batch in names(batch_labels)) {
    subset <- family_papers[
      !is.na(family_papers$batch_type) &
        family_papers$batch_type == batch,
      ,
      drop = FALSE
    ]
    denominator <- sum(subset$first_known, na.rm = TRUE)
    hits <- sum(subset$first_national[subset$first_known], na.rm = TRUE)
    if (denominator == 0L) {
      next
    }
    ci <- wilson_ci(hits, denominator)
    family_rows[[length(family_rows) + 1L]] <- data.frame(
      analysis_family = family,
      family_zh = family_labels[[family]],
      batch_type = batch,
      batch_type_zh = batch_labels[[batch]],
      papers = nrow(subset),
      known_denominator = denominator,
      national_key_papers = hits,
      share = hits / denominator,
      ci_low = ci[[1L]],
      ci_high = ci[[2L]],
      stringsAsFactors = FALSE
    )
  }
}
family_position <- data.table::rbindlist(family_rows)
write_csv_utf8(
  as.data.frame(family_position),
  file.path(audit_table_dir, "author_position_by_family.csv")
)

plot_data <- data.table::copy(position_summary)
plot_data[, position_zh := factor(position_zh, levels = position_levels)]
plot_data[, batch_type_zh := factor(
  batch_type_zh,
  levels = rev(batch_levels)
)]
plot_data[, n_text := sprintf("n=%s", comma(known_denominator))]
position_data_path <- file.path(
  audit_table_dir,
  "作者位序机构位势_data.csv"
)
write_csv_utf8(as.data.frame(plot_data), position_data_path)
plot_title <- "作者位序上的国字头机构占比"
plot_subtitle <- "按批次类型比较第一、最后与通讯作者来自国字头机构的论文占比"
plot_x <- "国字头机构作者占比"
plot_caption <- paste(
  sprintf(
    "第一作者机构状态可判定率 %.1f%%（门禁 %.0f%%，%s）。",
    coverage_value * 100,
    coverage_threshold * 100,
    gate_status
  ),
  "国字头按论文发表年份的 985/211/双一流名单判定；误差线为 95% Wilson 区间。"
)
position_plot <- ggplot(
  plot_data,
  aes(
    x = share,
    y = batch_type_zh,
    color = batch_type_zh
  )
) +
  geom_linerange(
    aes(xmin = ci_low, xmax = ci_high),
    linewidth = 0.55
  ) +
  geom_point(size = 2.1) +
  geom_text(
    aes(x = ci_high, label = n_text),
    hjust = -0.18,
    size = 2.8,
    family = "SimHei",
    color = morandi_ink
  ) +
  facet_wrap(
    ~position_zh,
    ncol = 1,
    labeller = ggplot2::labeller(
      position_zh = function(value) value
    )
  ) +
  scale_color_manual(values = batch_colors, drop = FALSE) +
  scale_x_continuous(
    labels = percent_format(accuracy = 1),
    expand = expansion(mult = c(0.02, 0.16))
  ) +
  labs(
    title = plot_title,
    subtitle = plot_subtitle,
    x = plot_x,
    y = NULL,
    caption = plot_caption
  ) +
  morandi_theme() +
  theme(legend.position = "none")
position_paths <- save_morandi_figure(
  position_plot,
  file.path(audit_figure_dir, "作者位序"),
  "01_作者位序机构位势",
  height_mm = 115
)

figure_records <- list(
  list(
    figure_id = "01_作者位序机构位势",
    palette = "Morandi 低饱和（蓝/橙/绿）",
    question = "批次类型在第一、最后与通讯作者的机构层级上是否不同？",
    denominator = "机构状态可判定的论文",
    source_tables = c(
      "data/outputs/audits/tables/author_position_by_batch_type.csv",
      "data/outputs/audits/tables/author_position_coverage.csv"
    ),
    missing_rule = "机构状态不可判定的论文不进入分母；覆盖率决定是否作描述性结论。",
    script = "R/33_author_position.R",
    table_fallback = project_relative_path(position_data_path),
    data_sha256 = sha256_canonical_file(position_data_path),
    alt_text = "分组点区间图：三类批次在三种作者位序上的国字头机构占比。",
    outputs = lapply(position_paths, function(path) {
      list(
        path = project_relative_path(path),
        sha256 = digest::digest(file = path, algo = "sha256")
      )
    })
  )
)

write_audit_figure_metadata(
  figure_records,
  file.path(audit_figure_dir, "author_position_figures_metadata.json")
)
write_audit_manifest()
message("Author-position analysis completed.")
