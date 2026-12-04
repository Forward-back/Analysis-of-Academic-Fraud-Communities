#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")

family_columns <- c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)
seed <- as.integer(project_config$project$random_seed)
bootstrap_iterations <- 1000L
null_iterations <- 200L

edge_summary <- readRDS(file.path(
  processed_dir,
  "p1",
  "network_edge_summary.rds"
))
authorships <- readRDS(file.path(
  processed_dir,
  "p0",
  "mainland_authorships_long.rds"
))
network_panel <- readRDS(file.path(
  processed_dir,
  "p0",
  "openalex_mainland_network_complete_paper_panel.rds"
))
cluster_membership <- utils::read.csv(
  file.path(audit_table_dir, "p2_audit_cluster_paper_membership.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE
)
cluster_profiles <- utils::read.csv(
  file.path(audit_table_dir, "p2_audit_cluster_profiles.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE
)

assert_columns(
  edge_summary,
  c(
    "author_lo",
    "author_hi",
    "paper_count",
    "year_span",
    family_columns
  ),
  "network edge summary"
)
assert_columns(
  cluster_membership,
  c(
    "audit_cluster_id",
    "paper_key",
    "retraction_year_first",
    "publisher"
  ),
  "audit cluster membership"
)
assert_columns(
  authorships,
  c("paper_key", "author_id"),
  "case authorships"
)

count_repeat_edges <- function(first, second, author_count) {
  keep <- first != second
  first <- first[keep]
  second <- second[keep]
  if (length(first) == 0L) {
    return(0L)
  }
  pair_key <- pmin(first, second) * (author_count + 1L) +
    pmax(first, second)
  sorted <- sort.int(pair_key, method = "radix")
  sum(rle(sorted)$lengths >= 2L)
}

edge_count <- nrow(edge_summary)
set.seed(seed + 71000L)
bootstrap_rows <- vector("list", bootstrap_iterations)
for (iteration in seq_len(bootstrap_iterations)) {
  sampled <- sample.int(edge_count, edge_count, replace = TRUE)
  repeated <- edge_summary$paper_count[sampled] >= 2L
  bootstrap_rows[[iteration]] <- data.frame(
    iteration = iteration,
    repeat_edges = sum(repeated),
    multi_year_repeat_edges = sum(
      repeated & edge_summary$year_span[sampled] >= 1L
    ),
    stringsAsFactors = FALSE
  )
}
edge_bootstrap <- data.table::rbindlist(bootstrap_rows)
observed_edge_bootstrap <- data.frame(
  statistic = c("repeat_edges", "multi_year_repeat_edges"),
  observed = c(
    sum(edge_summary$paper_count >= 2L),
    sum(
      edge_summary$paper_count >= 2L &
        edge_summary$year_span >= 1L
    )
  ),
  bootstrap_mean = c(
    mean(edge_bootstrap$repeat_edges),
    mean(edge_bootstrap$multi_year_repeat_edges)
  ),
  ci_low = c(
    unname(stats::quantile(edge_bootstrap$repeat_edges, 0.025)),
    unname(stats::quantile(
      edge_bootstrap$multi_year_repeat_edges,
      0.025
    ))
  ),
  ci_high = c(
    unname(stats::quantile(edge_bootstrap$repeat_edges, 0.975)),
    unname(stats::quantile(
      edge_bootstrap$multi_year_repeat_edges,
      0.975
    ))
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  observed_edge_bootstrap,
  file.path(audit_table_dir, "network_edge_bootstrap_summary.csv")
)
write_csv_utf8(
  as.data.frame(edge_bootstrap),
  file.path(audit_table_dir, "network_edge_bootstrap_iterations.csv")
)

family_degree_rows <- list()
family_degree_iterations <- list()
network_paper_family <- unique(data.table::data.table(
  paper_key = network_panel$paper_key
))
for (family in family_columns) {
  network_paper_family[[family]] <-
    network_panel[[family]][match(
      network_paper_family$paper_key,
      network_panel$paper_key
    )] %in% TRUE
}
case_authorship_pairs <- unique(data.table::data.table(
  paper_key = authorships$paper_key,
  author_id = authorships$author_id
))
case_authorship_pairs <- case_authorship_pairs[
  !is.na(author_id) & author_id != ""
]
for (family in family_columns) {
  family_papers <- network_paper_family$paper_key[
    network_paper_family[[family]]
  ]
  family_authorships <- case_authorship_pairs[
    paper_key %in% family_papers
  ]
  author_ids <- sort(unique(family_authorships$author_id))
  author_count <- length(author_ids)
  family_authorships$author_int <- match(
    family_authorships$author_id,
    author_ids
  )
  data.table::setorder(family_authorships, paper_key, author_int)
  paper_pairs <- family_authorships[
    ,
    {
      if (.N < 2L) {
        NULL
      } else {
        pair_matrix <- utils::combn(author_int, 2L)
        list(
          first = pair_matrix[1L, ],
          second = pair_matrix[2L, ]
        )
      }
    },
    by = paper_key
  ]
  first <- paper_pairs$first
  second <- paper_pairs$second
  endpoint_pair <- c(first, second)
  occurrence_count <- length(first)
  observed_repeat <- count_repeat_edges(
    first,
    second,
    author_count
  )
  iteration_rows <- vector("list", null_iterations)
  for (iteration in seq_len(null_iterations)) {
    set.seed(seed + 72000L + match(family, family_columns) * 1000L +
      iteration)
    shuffled <- endpoint_pair[sample.int(length(endpoint_pair))]
    null_repeat <- count_repeat_edges(
      shuffled[seq_len(occurrence_count)],
      shuffled[occurrence_count + seq_len(occurrence_count)],
      author_count
    )
    iteration_rows[[iteration]] <- data.frame(
      analysis_family = family,
      iteration = iteration,
      repeat_edges = null_repeat,
      stringsAsFactors = FALSE
    )
  }
  family_iterations <- data.table::rbindlist(iteration_rows)
  family_degree_iterations[[length(family_degree_iterations) + 1L]] <-
    family_iterations
  null_mean <- mean(family_iterations$repeat_edges)
  family_degree_rows[[length(family_degree_rows) + 1L]] <- data.frame(
    analysis_family = family,
    edge_occurrences = occurrence_count,
    authors = author_count,
    observed_repeat_edges = observed_repeat,
    null_repeat_mean = null_mean,
    null_repeat_q025 = unname(stats::quantile(
      family_iterations$repeat_edges,
      0.025
    )),
    null_repeat_q975 = unname(stats::quantile(
      family_iterations$repeat_edges,
      0.975
    )),
    excess = observed_repeat - null_mean,
    observed_null_ratio = if (null_mean > 0) {
      observed_repeat / null_mean
    } else {
      NA_real_
    },
    p_one_sided = (1 + sum(
      family_iterations$repeat_edges >= observed_repeat
    )) / (null_iterations + 1),
    stringsAsFactors = FALSE
  )
}
family_degree_null <- data.table::rbindlist(family_degree_rows)
family_degree_null$p_fdr <- stats::p.adjust(
  family_degree_null$p_one_sided,
  method = "BH"
)
write_csv_utf8(
  as.data.frame(family_degree_null),
  file.path(audit_table_dir, "network_family_degree_null_summary.csv")
)
write_csv_utf8(
  as.data.frame(data.table::rbindlist(
    family_degree_iterations,
    fill = TRUE
  )),
  file.path(audit_table_dir, "network_family_degree_null_iterations.csv")
)

authorships <- unique(data.table::as.data.table(authorships)[
  ,
  .(paper_key, author_id)
])
authorships <- authorships[
  !is.na(author_id) &
    author_id != "" &
    paper_key %in% cluster_membership$paper_key
]

cluster_rows <- list()
permutations_per_scenario <- 100L
for (cluster_id in unique(cluster_membership$audit_cluster_id)) {
  cluster_papers <- cluster_membership[
    cluster_membership$audit_cluster_id == cluster_id,
    ,
    drop = FALSE
  ]
  cluster_authors <- unique(authorships$author_id[
    authorships$paper_key %in% cluster_papers$paper_key
  ])
  if (length(cluster_authors) < 2L) {
    next
  }
  top_publisher <- names(sort(
    table(cluster_papers$publisher),
    decreasing = TRUE
  ))[[1L]]
  author_ids <- sort(cluster_authors)
  author_count <- length(author_ids)
  scenarios <- list(
    all_papers = rep(TRUE, nrow(cluster_papers)),
    exclude_top_publisher =
      is.na(cluster_papers$publisher) |
      cluster_papers$publisher != top_publisher,
    exclude_2023 = cluster_papers$retraction_year_first != 2023L,
    exclude_top_publisher_and_2023 =
      (is.na(cluster_papers$publisher) |
        cluster_papers$publisher != top_publisher) &
      cluster_papers$retraction_year_first != 2023L
  )
  for (scenario in names(scenarios)) {
    selected_papers <- cluster_papers[
      scenarios[[scenario]],
      ,
      drop = FALSE
    ]
    if (nrow(selected_papers) == 0L) {
      cluster_rows[[length(cluster_rows) + 1L]] <- data.frame(
        audit_cluster_id = cluster_id,
        scenario = scenario,
        papers = 0L,
        edge_occurrences = 0L,
        repeat_edges = 0L,
        multi_year_repeat_edges = 0L,
        null_repeat_mean = NA_real_,
        enrichment_ratio = NA_real_,
        p_one_sided = NA_real_,
        stringsAsFactors = FALSE
      )
      next
    }
    paper_edge_rows <- list()
    for (paper_index in seq_len(nrow(selected_papers))) {
      paper_key <- selected_papers$paper_key[[paper_index]]
      paper_authors <- intersect(
        unique(authorships$author_id[authorships$paper_key == paper_key]),
        author_ids
      )
      if (length(paper_authors) < 2L) {
        next
      }
      pairs <- utils::combn(sort(paper_authors), 2L)
      paper_edge_rows[[length(paper_edge_rows) + 1L]] <- data.frame(
        author_lo = pairs[1L, ],
        author_hi = pairs[2L, ],
        year = selected_papers$retraction_year_first[[paper_index]],
        stringsAsFactors = FALSE
      )
    }
    paper_edges <- data.table::rbindlist(paper_edge_rows, fill = TRUE)
    if (nrow(paper_edges) == 0L) {
      next
    }
    first <- match(paper_edges$author_lo, author_ids)
    second <- match(paper_edges$author_hi, author_ids)
    pair_key <- pmin(first, second) * (author_count + 1L) +
      pmax(first, second)
    pair_counts <- table(pair_key)
    repeat_edges <- sum(pair_counts >= 2L)
    year_pair <- unique(data.frame(
      pair_key = pair_key,
      year = paper_edges$year
    ))
    year_counts <- table(year_pair$pair_key)
    multi_year_repeat_edges <- sum(year_counts >= 2L)
    endpoints <- c(first, second)
    occurrence_count <- length(first)
    null_repeats <- numeric(permutations_per_scenario)
    for (iteration in seq_len(permutations_per_scenario)) {
      set.seed(
        seed + 73000L +
          match(cluster_id, unique(cluster_membership$audit_cluster_id)) *
            1000L +
          match(scenario, names(scenarios)) * 100L +
          iteration
      )
      shuffled <- endpoints[sample.int(length(endpoints))]
      null_repeats[[iteration]] <- count_repeat_edges(
        shuffled[seq_len(occurrence_count)],
        shuffled[occurrence_count + seq_len(occurrence_count)],
        author_count
      )
    }
    null_mean <- mean(null_repeats)
    cluster_rows[[length(cluster_rows) + 1L]] <- data.frame(
      audit_cluster_id = cluster_id,
      scenario = scenario,
      top_publisher = top_publisher,
      papers = nrow(selected_papers),
      edge_occurrences = occurrence_count,
      repeat_edges = repeat_edges,
      multi_year_repeat_edges = multi_year_repeat_edges,
      null_repeat_mean = null_mean,
      enrichment_ratio = if (null_mean > 0) {
        repeat_edges / null_mean
      } else {
        NA_real_
      },
      excess = repeat_edges - null_mean,
      p_one_sided = (1 + sum(null_repeats >= repeat_edges)) /
        (permutations_per_scenario + 1),
      stringsAsFactors = FALSE
    )
  }
}
cluster_decomposition <- data.table::rbindlist(cluster_rows, fill = TRUE)
cluster_decomposition$p_fdr <- ave(
  cluster_decomposition$p_one_sided,
  cluster_decomposition$scenario,
  FUN = function(values) stats::p.adjust(values, method = "BH")
)
write_csv_utf8(
  as.data.frame(cluster_decomposition),
  file.path(audit_table_dir, "audit_cluster_batch_decomposition.csv")
)

cluster_scenario_summary <- cluster_decomposition[
  ,
  .(
    clusters = .N,
    clusters_with_repeat_edges = sum(repeat_edges > 0L),
    clusters_enriched = sum(enrichment_ratio > 1, na.rm = TRUE),
    median_enrichment_ratio = stats::median(
      enrichment_ratio,
      na.rm = TRUE
    ),
    multi_year_repeat_edges = sum(multi_year_repeat_edges)
  ),
  by = scenario
]
write_csv_utf8(
  as.data.frame(cluster_scenario_summary),
  file.path(audit_table_dir, "audit_cluster_scenario_summary.csv")
)

network_primary_signal <- data.frame(
  hypothesis = "H3",
  status = "primary_signal_cross_year_repeat_coauthorship",
  primary_statistic = "multi_year_repeat_edges",
  observed = observed_edge_bootstrap$observed[
    observed_edge_bootstrap$statistic == "multi_year_repeat_edges"
  ],
  bootstrap_ci_low = observed_edge_bootstrap$ci_low[
    observed_edge_bootstrap$statistic == "multi_year_repeat_edges"
  ],
  bootstrap_ci_high = observed_edge_bootstrap$ci_high[
    observed_edge_bootstrap$statistic == "multi_year_repeat_edges"
  ],
  null_mean = 261.09,
  null_multiplier = observed_edge_bootstrap$observed[
    observed_edge_bootstrap$statistic == "multi_year_repeat_edges"
  ] / 261.09,
  interpretation = paste(
    "Cross-year repeat cooperation is the prespecified network signal.",
    "Raw repeat-edge excess and per-pair excess remain auxiliary",
    "because they depend on family size and edge occurrence."
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  network_primary_signal,
  file.path(audit_table_dir, "network_primary_signal.csv")
)

write_audit_manifest()
message("Network optimization sensitivities completed.")
