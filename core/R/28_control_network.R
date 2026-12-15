#!/usr/bin/env Rscript

# Control-group collaboration network.
# Reuses the frozen retraction-network conventions from R/09_build_networks.R
# and R/12_network_analysis.R: unique paper-author pairs, undirected author
# pairs, team-composition permutation null within year/field/publisher strata.
# Frozen comparison rule (docs/05_运维与复现/02_深度探索方向.md, 2026-12-04):
# if the control network's cross-year repeat multiplier is not lower than the
# retraction network's, H3 (retraction-specific repeat collaboration) is not
# supported.

source("R/00_setup.R", encoding = "UTF-8")

if (!requireNamespace("igraph", quietly = TRUE)) {
  stop("Package 'igraph' is required for the control network baseline.")
}

args <- commandArgs(trailingOnly = TRUE)
permutations <- 1000L
sensitivity_permutations <- 200L
seed <- as.integer(project_config$project$random_seed)
detected_cores <- parallel::detectCores()
workers <- if (is.na(detected_cores)) {
  1L
} else {
  min(4L, max(1L, detected_cores - 1L))
}
for (arg in args) {
  if (grepl("^--permutations=", arg)) {
    permutations <- as.integer(sub("^--permutations=", "", arg))
  } else if (grepl("^--sensitivity-permutations=", arg)) {
    sensitivity_permutations <- as.integer(
      sub("^--sensitivity-permutations=", "", arg)
    )
  } else if (grepl("^--seed=", arg)) {
    seed <- as.integer(sub("^--seed=", "", arg))
  } else if (grepl("^--workers=", arg)) {
    workers <- as.integer(sub("^--workers=", "", arg))
  } else {
    stop("Unknown argument: ", arg)
  }
}
if (is.na(permutations) || permutations < 1L) {
  stop("Permutation count must be a positive integer.")
}
if (is.na(sensitivity_permutations) || sensitivity_permutations < 1L) {
  stop("Sensitivity permutation count must be a positive integer.")
}
if (is.na(workers) || workers < 1L) {
  stop("Worker count must be a positive integer.")
}

control_works <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_works_full.rds"
))
control_authorships <- readRDS(file.path(
  processed_dir,
  "p1",
  "control_authorships_long.rds"
))

assert_columns(
  control_works,
  c("openalex_work_id", "publication_year", "field_id", "publisher_name"),
  "control works"
)
assert_columns(
  control_authorships,
  c("case_paper_key", "control_work_id", "author_id"),
  "control authorships"
)

paper_meta <- data.table::data.table(
  paper_key = control_works$openalex_work_id,
  publication_year = as.integer(control_works$publication_year),
  field_id = control_works$field_id,
  publisher = control_works$publisher_name
)
if (anyDuplicated(paper_meta$paper_key) > 0L) {
  stop("Duplicate control work ids in control works table.")
}
if (anyNA(paper_meta$publication_year)) {
  stop("Control works contain missing publication years.")
}
paper_meta[, field_id := ifelse(
  is.na(field_id) | field_id == "",
  "missing_field",
  field_id
)]
paper_meta[, publisher := ifelse(
  is.na(publisher) | publisher == "",
  "missing_publisher",
  publisher
)]
paper_meta[, stratum := paste(
  publication_year,
  field_id,
  publisher,
  sep = "|"
)]

authorships_all <- data.table::data.table(
  case_paper_key = control_authorships$case_paper_key,
  paper_key = control_authorships$control_work_id,
  author_id = control_authorships$author_id
)
authorships_all <- unique(authorships_all)
missing_author_rows <- sum(
  is.na(authorships_all$author_id) | authorships_all$author_id == ""
)
authorships <- authorships_all[
  !is.na(author_id) &
    author_id != "" &
    paper_key %in% paper_meta$paper_key
]
data.table::setorder(authorships, paper_key, author_id)

build_edge_summary <- function(authorships, paper_meta) {
  edges_by_paper <- authorships[, {
    ids <- author_id
    if (length(ids) < 2L) {
      NULL
    } else {
      pair_matrix <- utils::combn(ids, 2L)
      list(
        author_a = pair_matrix[1L, ],
        author_b = pair_matrix[2L, ]
      )
    }
  }, by = paper_key]

  edges <- merge(
    edges_by_paper,
    paper_meta[, .(paper_key, publication_year)],
    by = "paper_key",
    all.x = TRUE,
    sort = FALSE
  )
  edges[, `:=`(
    author_lo = pmin(author_a, author_b),
    author_hi = pmax(author_a, author_b)
  )]
  edge_summary <- edges[, .(
    paper_count = .N,
    first_year = min(publication_year, na.rm = TRUE),
    last_year = max(publication_year, na.rm = TRUE)
  ), by = .(author_lo, author_hi)]
  edge_summary[, year_span := last_year - first_year]
  list(edges = edges, edge_summary = edge_summary)
}

edge_objects <- build_edge_summary(authorships, paper_meta)
edges <- edge_objects$edges
edge_summary <- edge_objects$edge_summary

vertex_ids <- sort(unique(authorships$author_id))
graph <- igraph::graph_from_data_frame(
  edge_summary[, c("author_lo", "author_hi"), with = FALSE],
  directed = FALSE,
  vertices = data.frame(name = vertex_ids, stringsAsFactors = FALSE)
)
component_info <- igraph::components(graph)
degrees <- igraph::degree(graph)

repeat_edges <- sum(edge_summary$paper_count >= 2L)
multi_year_repeat_edges <- sum(
  edge_summary$paper_count >= 2L & edge_summary$year_span > 0L
)

baseline_summary <- data.frame(
  metric = c(
    "control_papers",
    "papers_with_author_ids",
    "authorships_rows",
    "authorships_missing_author_id",
    "papers_without_edges",
    "nodes",
    "pair_occurrences",
    "unique_edges",
    "repeat_edges",
    "repeat_edge_share",
    "multi_year_repeat_edges",
    "components",
    "largest_component_nodes",
    "largest_component_share",
    "isolated_nodes",
    "mean_degree",
    "median_degree",
    "degree_q95",
    "degree_q99",
    "max_degree",
    "edge_density",
    "global_transitivity"
  ),
  value = c(
    nrow(control_works),
    data.table::uniqueN(authorships$paper_key),
    nrow(control_authorships),
    missing_author_rows,
    data.table::uniqueN(authorships$paper_key) -
      data.table::uniqueN(edges$paper_key),
    length(vertex_ids),
    nrow(edges),
    nrow(edge_summary),
    repeat_edges,
    repeat_edges / nrow(edge_summary),
    multi_year_repeat_edges,
    component_info$no,
    max(component_info$csize),
    max(component_info$csize) / length(vertex_ids),
    sum(degrees == 0L),
    mean(degrees),
    stats::median(degrees),
    unname(stats::quantile(degrees, 0.95)),
    unname(stats::quantile(degrees, 0.99)),
    max(degrees),
    igraph::edge_density(graph),
    igraph::transitivity(graph, type = "global")
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  baseline_summary,
  file.path(audit_table_dir, "control_network_baseline_summary.csv")
)

repeat_distribution <- data.table::as.data.table(edge_summary)[
  ,
  .(edges = .N),
  by = paper_count
]
data.table::setorder(repeat_distribution, paper_count)
write_csv_utf8(
  as.data.frame(repeat_distribution),
  file.path(audit_table_dir, "control_network_repeat_edge_distribution.csv")
)

count_repeat_keys <- function(keys) {
  keys <- keys[!is.na(keys)]
  if (length(keys) == 0L) {
    return(0L)
  }
  sorted <- sort.int(keys, method = "radix")
  sum(rle(sorted)$lengths >= 2L)
}

count_multi_year_keys <- function(keys, paper_year_code, pair_paper_index) {
  keep <- !is.na(keys) & !is.na(paper_year_code[pair_paper_index])
  if (!any(keep)) {
    return(0L)
  }
  keys <- keys[keep]
  paper_year_code <- paper_year_code[pair_paper_index][keep]
  year_keys <- unique(sort.int(
    keys * 32 + (paper_year_code + 1L),
    method = "radix"
  ))
  sum(rle(floor(year_keys / 32))$lengths >= 2L)
}

build_state <- function(authorships, paper_meta) {
  slots <- data.table::copy(authorships)
  slots <- unique(slots[, .(paper_key, author_id)])
  author_ids <- sort(unique(slots$author_id))
  author_count <- length(author_ids)
  slots[, author_int := match(author_id, author_ids)]

  paper_keys <- sort(unique(slots$paper_key))
  meta <- paper_meta[match(paper_keys, paper_key)]
  meta[, paper_index := seq_len(.N)]
  slots[, paper_index := match(paper_key, paper_keys)]
  data.table::setorder(slots, paper_index, author_int)
  slots[, slot_id := seq_len(.N)]

  pair_slots <- slots[, {
    if (.N < 2L) {
      NULL
    } else {
      pair_matrix <- utils::combn(slot_id, 2L)
      list(
        slot_a = pair_matrix[1L, ],
        slot_b = pair_matrix[2L, ]
      )
    }
  }, by = paper_index]

  list(
    slot_count = nrow(slots),
    slot_authors = slots$author_int,
    paper_slot_indices = split(seq_len(nrow(slots)), slots$paper_index),
    paper_stratum = meta$stratum,
    stratum_pools = lapply(
      split(slots$author_int, meta$stratum[slots$paper_index]),
      function(ids) {
        frequencies <- table(ids)
        list(
          ids = as.integer(names(frequencies)),
          weights = as.numeric(frequencies)
        )
      }
    ),
    pair_slot_a = pair_slots$slot_a,
    pair_slot_b = pair_slots$slot_b,
    pair_paper_index = pair_slots$paper_index,
    paper_year_code = as.integer(meta$publication_year) - 2000L,
    author_count = author_count
  )
}

make_pair_keys <- function(slot_authors, slot_a, slot_b, author_count) {
  first <- slot_authors[slot_a]
  second <- slot_authors[slot_b]
  keys <- as.numeric(pmin(first, second)) * (author_count + 1) +
    as.numeric(pmax(first, second))
  keys[first == second] <- NA_real_
  keys
}

run_permutation <- function(iteration, overall_seed, state) {
  set.seed(overall_seed + iteration)
  null_authors <- integer(state$slot_count)
  fallback_papers <- 0L
  for (paper_index in seq_along(state$paper_slot_indices)) {
    indices <- state$paper_slot_indices[[paper_index]]
    pool <- state$stratum_pools[[state$paper_stratum[[paper_index]]]]
    if (length(pool$ids) < length(indices)) {
      selected <- sample(
        pool$ids,
        size = length(indices),
        replace = TRUE,
        prob = pool$weights
      )
      fallback_papers <- fallback_papers + 1L
    } else {
      selected <- sample.int(
        length(pool$ids),
        size = length(indices),
        replace = FALSE,
        prob = pool$weights
      )
      selected <- pool$ids[selected]
    }
    null_authors[indices] <- selected
  }

  first <- null_authors[state$pair_slot_a]
  second <- null_authors[state$pair_slot_b]
  pair_keys <- as.numeric(pmin(first, second)) * (state$author_count + 1) +
    as.numeric(pmax(first, second))
  sorted <- sort.int(pair_keys, method = "radix")
  repeat_edges <- sum(rle(sorted)$lengths >= 2L)

  year_selected <- state$paper_year_code[state$pair_paper_index] + 1L
  year_keys <- unique(sort.int(
    pair_keys * 32 + year_selected,
    method = "radix"
  ))
  multi_year_repeat_edges <- sum(
    rle(floor(year_keys / 32))$lengths >= 2L
  )

  data.frame(
    iteration = iteration,
    repeat_edges = repeat_edges,
    multi_year_repeat_edges = multi_year_repeat_edges,
    fallback_papers = fallback_papers,
    stringsAsFactors = FALSE
  )
}
environment(run_permutation) <- baseenv()

state <- build_state(authorships, paper_meta)
observed_keys <- make_pair_keys(
  state$slot_authors,
  state$pair_slot_a,
  state$pair_slot_b,
  state$author_count
)
observed_repeat <- count_repeat_keys(observed_keys)
observed_multi_year <- count_multi_year_keys(
  observed_keys,
  state$paper_year_code,
  state$pair_paper_index
)
if (observed_repeat != repeat_edges ||
    observed_multi_year != multi_year_repeat_edges) {
  stop("Observed statistics do not match the control edge summary.")
}

run_permutations <- function(iteration_ids, overall_seed, state, label) {
  if (workers == 1L) {
    lapply(iteration_ids, function(iteration) {
      if (iteration %% 50L == 0L || iteration == max(iteration_ids)) {
        message(label, " permutation ", iteration, "/", max(iteration_ids))
      }
      run_permutation(iteration, overall_seed, state)
    })
  } else {
    cluster <- parallel::makeCluster(workers)
    on.exit(parallel::stopCluster(cluster), add = TRUE)
    parallel::clusterExport(
      cluster,
      c("run_permutation"),
      envir = environment()
    )
    message(
      "Running ", length(iteration_ids), " ", label,
      " permutations on ", workers, " workers."
    )
    parallel::parLapplyLB(
      cluster,
      iteration_ids,
      run_permutation,
      overall_seed = overall_seed,
      state = state
    )
  }
}

iteration_ids <- seq_len(permutations)
null_rows <- run_permutations(iteration_ids, seed, state, "control-network")
null_iterations <- data.table::rbindlist(null_rows)
data.table::setorder(null_iterations, iteration)
write_csv_utf8(
  as.data.frame(null_iterations),
  file.path(audit_table_dir, "control_network_null_iterations.csv")
)

summarize_null <- function(observed, values, pair_occurrences) {
  values <- as.numeric(values)
  null_mean <- mean(values)
  null_sd <- stats::sd(values)
  data.frame(
    observed = observed,
    null_mean = null_mean,
    null_sd = null_sd,
    null_q025 = unname(stats::quantile(values, 0.025)),
    null_q975 = unname(stats::quantile(values, 0.975)),
    excess = observed - null_mean,
    observed_null_ratio = if (is.finite(null_mean) && null_mean > 0) {
      observed / null_mean
    } else {
      NA_real_
    },
    excess_per_1000_pair_occurrences = if (pair_occurrences > 0) {
      (observed - null_mean) / pair_occurrences * 1000
    } else {
      NA_real_
    },
    z_score = if (is.finite(null_sd) && null_sd > 0) {
      (observed - null_mean) / null_sd
    } else {
      NA_real_
    },
    p_one_sided = (1 + sum(values >= observed)) / (length(values) + 1),
    stringsAsFactors = FALSE
  )
}

pair_occurrences <- nrow(edges)
repeat_null <- summarize_null(
  observed_repeat,
  null_iterations$repeat_edges,
  pair_occurrences
)
multi_year_null <- summarize_null(
  observed_multi_year,
  null_iterations$multi_year_repeat_edges,
  pair_occurrences
)
null_summary <- data.frame(
  metric = c(
    "permutations",
    "workers",
    "seed",
    "pair_occurrences",
    "observed_repeat_edges",
    "null_repeat_mean",
    "null_repeat_q025",
    "null_repeat_q975",
    "repeat_excess",
    "repeat_observed_null_ratio",
    "repeat_excess_per_1000_pair_occurrences",
    "repeat_p_one_sided",
    "observed_multi_year_repeat_edges",
    "null_multi_year_mean",
    "null_multi_year_q025",
    "null_multi_year_q975",
    "multi_year_excess",
    "multi_year_observed_null_ratio",
    "multi_year_excess_per_1000_pair_occurrences",
    "multi_year_p_one_sided",
    "fallback_papers"
  ),
  value = c(
    permutations,
    workers,
    seed,
    pair_occurrences,
    repeat_null$observed,
    repeat_null$null_mean,
    repeat_null$null_q025,
    repeat_null$null_q975,
    repeat_null$excess,
    repeat_null$observed_null_ratio,
    repeat_null$excess_per_1000_pair_occurrences,
    repeat_null$p_one_sided,
    multi_year_null$observed,
    multi_year_null$null_mean,
    multi_year_null$null_q025,
    multi_year_null$null_q975,
    multi_year_null$excess,
    multi_year_null$observed_null_ratio,
    multi_year_null$excess_per_1000_pair_occurrences,
    multi_year_null$p_one_sided,
    sum(null_iterations$fallback_papers)
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  null_summary,
  file.path(audit_table_dir, "control_network_null_summary.csv")
)

bootstrap_iterations <- 1000L
set.seed(seed + 75000L)
edge_count <- nrow(edge_summary)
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
bootstrap_summary <- data.frame(
  statistic = c("repeat_edges", "multi_year_repeat_edges"),
  observed = c(repeat_edges, multi_year_repeat_edges),
  bootstrap_mean = c(
    mean(edge_bootstrap$repeat_edges),
    mean(edge_bootstrap$multi_year_repeat_edges)
  ),
  ci_low = c(
    unname(stats::quantile(edge_bootstrap$repeat_edges, 0.025)),
    unname(stats::quantile(edge_bootstrap$multi_year_repeat_edges, 0.025))
  ),
  ci_high = c(
    unname(stats::quantile(edge_bootstrap$repeat_edges, 0.975)),
    unname(stats::quantile(edge_bootstrap$multi_year_repeat_edges, 0.975))
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  bootstrap_summary,
  file.path(audit_table_dir, "control_network_edge_bootstrap_summary.csv")
)

case_baseline <- utils::read.csv(
  file.path(audit_table_dir, "network_baseline_summary.csv"),
  stringsAsFactors = FALSE
)
case_baseline_values <- setNames(
  case_baseline$value,
  case_baseline$metric
)
case_null <- utils::read.csv(
  file.path(audit_table_dir, "network_null_summary.csv"),
  stringsAsFactors = FALSE
)
case_null_values <- setNames(case_null$value, case_null$metric)
case_bootstrap <- utils::read.csv(
  file.path(audit_table_dir, "network_edge_bootstrap_summary.csv"),
  stringsAsFactors = FALSE
)

expected <- c(
  case_repeat_edges = 4587,
  case_multi_year_repeat_edges = 2123,
  case_null_repeat_mean = 4008.55,
  case_null_multi_year_mean = 261.09
)
observed_case <- c(
  case_repeat_edges = case_baseline_values[["repeat_edges"]],
  case_multi_year_repeat_edges =
    case_baseline_values[["multi_year_repeat_edges"]],
  case_null_repeat_mean = case_null_values[["null_repeat_mean"]],
  case_null_multi_year_mean = case_null_values[["null_multi_year_mean"]]
)
if (any(abs(observed_case - expected) > 0.01)) {
  stop(
    "Frozen case network reference values drifted: ",
    paste(
      names(expected),
      observed_case,
      sep = "=",
      collapse = ", "
    )
  )
}

case_multi_year_ratio <- observed_case[["case_multi_year_repeat_edges"]] /
  observed_case[["case_null_multi_year_mean"]]
control_multi_year_ratio <-
  multi_year_null$observed_null_ratio
case_repeat_ratio <- observed_case[["case_repeat_edges"]] /
  observed_case[["case_null_repeat_mean"]]
control_repeat_ratio <- repeat_null$observed_null_ratio
case_pair_occurrences <- case_baseline_values[["pair_occurrences"]]
case_multi_year_excess_per_1000 <-
  (observed_case[["case_multi_year_repeat_edges"]] -
    observed_case[["case_null_multi_year_mean"]]) /
  case_pair_occurrences * 1000
case_repeat_excess_per_1000 <-
  (observed_case[["case_repeat_edges"]] -
    observed_case[["case_null_repeat_mean"]]) /
  case_pair_occurrences * 1000

case_boot_multi <- case_bootstrap[
  case_bootstrap$statistic == "multi_year_repeat_edges",
]
case_boot_repeat <- case_bootstrap[
  case_bootstrap$statistic == "repeat_edges",
]
control_boot_multi <- bootstrap_summary[
  bootstrap_summary$statistic == "multi_year_repeat_edges",
]
control_boot_repeat <- bootstrap_summary[
  bootstrap_summary$statistic == "repeat_edges",
]

comparison <- data.frame(
  metric = c(
    "papers",
    "nodes",
    "pair_occurrences",
    "unique_edges",
    "repeat_edges",
    "multi_year_repeat_edges",
    "repeat_null_mean",
    "repeat_observed_null_multiplier",
    "repeat_excess_per_1000_pair_occurrences",
    "multi_year_null_mean",
    "multi_year_observed_null_multiplier",
    "multi_year_excess_per_1000_pair_occurrences"
  ),
  case_value = c(
    case_baseline_values[["network_complete_papers"]],
    case_baseline_values[["nodes"]],
    case_pair_occurrences,
    case_baseline_values[["unique_edges"]],
    observed_case[["case_repeat_edges"]],
    observed_case[["case_multi_year_repeat_edges"]],
    observed_case[["case_null_repeat_mean"]],
    case_repeat_ratio,
    case_repeat_excess_per_1000,
    observed_case[["case_null_multi_year_mean"]],
    case_multi_year_ratio,
    case_multi_year_excess_per_1000
  ),
  control_value = c(
    nrow(control_works),
    length(vertex_ids),
    pair_occurrences,
    nrow(edge_summary),
    repeat_edges,
    multi_year_repeat_edges,
    repeat_null$null_mean,
    control_repeat_ratio,
    repeat_null$excess_per_1000_pair_occurrences,
    multi_year_null$null_mean,
    control_multi_year_ratio,
    multi_year_null$excess_per_1000_pair_occurrences
  ),
  stringsAsFactors = FALSE
)
comparison$case_minus_control <- comparison$case_value -
  comparison$control_value
comparison$control_to_case_ratio <- comparison$control_value /
  comparison$case_value
write_csv_utf8(
  comparison,
  file.path(audit_table_dir, "control_network_comparison.csv")
)

control_multi_ci <- unname(c(
  control_boot_multi$ci_low[[1L]] / multi_year_null$null_mean,
  control_boot_multi$ci_high[[1L]] / multi_year_null$null_mean
))
control_repeat_ci <- unname(c(
  control_boot_repeat$ci_low[[1L]] / repeat_null$null_mean,
  control_boot_repeat$ci_high[[1L]] / repeat_null$null_mean
))
case_multi_ci <- unname(c(
  case_boot_multi$ci_low[[1L]] /
    observed_case[["case_null_multi_year_mean"]],
  case_boot_multi$ci_high[[1L]] /
    observed_case[["case_null_multi_year_mean"]]
))
case_repeat_ci <- unname(c(
  case_boot_repeat$ci_low[[1L]] /
    observed_case[["case_null_repeat_mean"]],
  case_boot_repeat$ci_high[[1L]] /
    observed_case[["case_null_repeat_mean"]]
))

h3_decision <- if (control_multi_year_ratio >= case_multi_year_ratio) {
  "h3_not_supported"
} else {
  "retraction_specific_cross_year_excess"
}
h3_table <- data.frame(
  hypothesis = "H3",
  primary_statistic = "multi_year_observed_null_multiplier",
  case_multiplier = case_multi_year_ratio,
  case_multiplier_ci_low = case_multi_ci[[1L]],
  case_multiplier_ci_high = case_multi_ci[[2L]],
  control_multiplier = control_multi_year_ratio,
  control_multiplier_ci_low = control_multi_ci[[1L]],
  control_multiplier_ci_high = control_multi_ci[[2L]],
  auxiliary_repeat_multiplier_case = case_repeat_ratio,
  auxiliary_repeat_multiplier_control = control_repeat_ratio,
  auxiliary_repeat_ci_case_low = case_repeat_ci[[1L]],
  auxiliary_repeat_ci_case_high = case_repeat_ci[[2L]],
  auxiliary_repeat_ci_control_low = control_repeat_ci[[1L]],
  auxiliary_repeat_ci_control_high = control_repeat_ci[[2L]],
  frozen_rule = paste(
    "Control cross-year multiplier not lower than the retraction",
    "multiplier means H3 is not supported."
  ),
  decision = h3_decision,
  note = paste(
    "Case years are first retraction years; control years are",
    "publication years. Both networks use the same team-composition",
    "permutation null within year/field/publisher strata."
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  h3_table,
  file.path(audit_table_dir, "control_network_h3_decision.csv")
)

# Sensitivity: one control per matched case group, same network pipeline.
control_pairs <- unique(authorships_all[
  !is.na(author_id) &
    author_id != "" &
    paper_key %in% paper_meta$paper_key,
  .(case_paper_key, paper_key)
])
data.table::setorder(control_pairs, case_paper_key, paper_key)
set.seed(seed + 76000L)
sampled_pairs <- control_pairs[
  ,
  .SD[sample.int(.N, 1L)],
  by = case_paper_key
]
balanced_authorships <- authorships[
  paper_key %in% sampled_pairs$paper_key
]
balanced_edge_objects <- build_edge_summary(balanced_authorships, paper_meta)
balanced_edges <- balanced_edge_objects$edges
balanced_edge_summary <- balanced_edge_objects$edge_summary
balanced_state <- build_state(balanced_authorships, paper_meta)
balanced_keys <- make_pair_keys(
  balanced_state$slot_authors,
  balanced_state$pair_slot_a,
  balanced_state$pair_slot_b,
  balanced_state$author_count
)
balanced_repeat <- count_repeat_keys(balanced_keys)
balanced_multi_year <- count_multi_year_keys(
  balanced_keys,
  balanced_state$paper_year_code,
  balanced_state$pair_paper_index
)
balanced_iterations <- run_permutations(
  seq_len(sensitivity_permutations),
  seed + 77000L,
  balanced_state,
  "balanced-sensitivity"
)
balanced_null <- data.table::rbindlist(balanced_iterations)
balanced_repeat_summary <- summarize_null(
  balanced_repeat,
  balanced_null$repeat_edges,
  nrow(balanced_edges)
)
balanced_multi_year_summary <- summarize_null(
  balanced_multi_year,
  balanced_null$multi_year_repeat_edges,
  nrow(balanced_edges)
)
balanced_summary <- data.frame(
  scenario = "one_control_per_case",
  permutations = sensitivity_permutations,
  papers = data.table::uniqueN(balanced_authorships$paper_key),
  nodes = length(unique(balanced_authorships$author_id)),
  pair_occurrences = nrow(balanced_edges),
  repeat_observed = balanced_repeat_summary$observed,
  repeat_null_mean = balanced_repeat_summary$null_mean,
  repeat_observed_null_ratio = balanced_repeat_summary$observed_null_ratio,
  repeat_excess_per_1000_pair_occurrences =
    balanced_repeat_summary$excess_per_1000_pair_occurrences,
  repeat_p_one_sided = balanced_repeat_summary$p_one_sided,
  multi_year_observed = balanced_multi_year_summary$observed,
  multi_year_null_mean = balanced_multi_year_summary$null_mean,
  multi_year_observed_null_ratio =
    balanced_multi_year_summary$observed_null_ratio,
  multi_year_excess_per_1000_pair_occurrences =
    balanced_multi_year_summary$excess_per_1000_pair_occurrences,
  multi_year_p_one_sided = balanced_multi_year_summary$p_one_sided,
  stringsAsFactors = FALSE
)
write_csv_utf8(
  balanced_summary,
  file.path(audit_table_dir, "control_network_balanced_sensitivity.csv")
)

write_audit_manifest()
message("Control-group collaboration network completed.")
