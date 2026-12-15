#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")

args <- commandArgs(trailingOnly = TRUE)
permutations <- 1000L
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
if (is.na(workers) || workers < 1L) {
  stop("Worker count must be a positive integer.")
}

family_columns <- c(
  "family_publication_process",
  "family_image_integrity",
  "family_plagiarism_authorship"
)

network_panel <- readRDS(file.path(
  processed_dir,
  "p0",
  "openalex_mainland_network_complete_paper_panel.rds"
))
authorships_long <- readRDS(file.path(
  processed_dir,
  "p0",
  "mainland_authorships_long.rds"
))

paper_columns <- c(
  "paper_key",
  "retraction_year_first",
  "field_id",
  "publisher",
  family_columns
)
paper_meta_all <- data.table::as.data.table(
  network_panel[, paper_columns, drop = FALSE]
)
paper_meta_all[, field_id := ifelse(
  is.na(field_id) | field_id == "",
  "missing_field",
  field_id
)]
paper_meta_all[, publisher := ifelse(
  is.na(publisher) | publisher == "",
  "missing_publisher",
  publisher
)]

authorships_all <- data.table::as.data.table(authorships_long)
authorships_all <- authorships_all[
  paper_key %in% network_panel$paper_key
]
authorships_all <- unique(authorships_all[, .(paper_key, author_id)])
authorships_all <- authorships_all[
  !is.na(author_id) & author_id != ""
]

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

build_family_state <- function(family) {
  family_papers <- paper_meta_all[
    paper_meta_all[[family]] %in% TRUE,
    ,
    drop = FALSE
  ]
  family_paper_keys <- sort(unique(family_papers$paper_key))
  family_authorships <- authorships_all[
    paper_key %in% family_paper_keys,
    ,
    drop = FALSE
  ]
  data.table::setorder(family_authorships, paper_key, author_id)

  author_ids <- sort(unique(family_authorships$author_id))
  author_count <- length(author_ids)
  family_authorships[, author_int := match(author_id, author_ids)]
  paper_keys <- sort(unique(family_authorships$paper_key))
  family_authorships[, paper_index := match(paper_key, paper_keys)]
  data.table::setorder(family_authorships, paper_index, author_int)
  family_authorships[, slot_id := seq_len(.N)]

  family_papers <- family_papers[
    match(paper_keys, paper_key),
    ,
    drop = FALSE
  ]
  family_papers$paper_index <- seq_len(nrow(family_papers))
  family_papers$stratum <- paste(
    family_papers$retraction_year_first,
    family_papers$field_id,
    family_papers$publisher,
    sep = "|"
  )

  pair_slots <- family_authorships[, {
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
  pair_paper_index <- pair_slots$paper_index
  paper_year_code <- as.integer(family_papers$retraction_year_first) - 2000L
  paper_slot_indices <- split(
    seq_len(nrow(family_authorships)),
    family_authorships$paper_index
  )
  stratum_pools <- lapply(
    split(family_authorships$author_int, family_papers$stratum[
      family_authorships$paper_index
    ]),
    function(ids) {
      frequencies <- table(ids)
      list(
        ids = as.integer(names(frequencies)),
        weights = as.numeric(frequencies)
      )
    }
  )
  paper_stratum <- family_papers$stratum

  list(
    family = family,
    papers = nrow(family_papers),
    paper_keys = paper_keys,
    authorships = family_authorships,
    pair_slots = pair_slots,
    pair_paper_index = pair_paper_index,
    paper_year_code = paper_year_code,
    paper_slot_indices = paper_slot_indices,
    paper_stratum = paper_stratum,
    stratum_pools = stratum_pools,
    author_count = author_count
  )
}

make_pair_keys <- function(slot_authors, slot_a, slot_b, author_count) {
  first <- slot_authors[slot_a]
  second <- slot_authors[slot_b]
  keys <- pmin(first, second) * (author_count + 1L) + pmax(first, second)
  keys[first == second] <- NA_integer_
  keys
}

run_family_permutation <- function(iteration, family_seed, state) {
  set.seed(family_seed + iteration)
  null_authors <- integer(nrow(state$authorships))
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

  pair_keys <- make_pair_keys(
    null_authors,
    state$pair_slots$slot_a,
    state$pair_slots$slot_b,
    state$author_count
  )
  data.frame(
    family = state$family,
    iteration = iteration,
    repeat_edges = count_repeat_keys(pair_keys),
    multi_year_repeat_edges = count_multi_year_keys(
      pair_keys,
      state$paper_year_code,
      state$pair_paper_index
    ),
    fallback_papers = fallback_papers
  )
}

family_states <- lapply(family_columns, build_family_state)
names(family_states) <- family_columns

iteration_rows <- vector("list", length(family_columns))
for (index in seq_along(family_columns)) {
  family <- family_columns[[index]]
  state <- family_states[[family]]
  family_seed <- seed + 81000L + index * 1000L
  iteration_ids <- seq_len(permutations)
  if (workers == 1L) {
    rows <- lapply(iteration_ids, function(iteration) {
      if (iteration %% 100L == 0L || iteration == permutations) {
        message(family, " permutation ", iteration, "/", permutations)
      }
      run_family_permutation(iteration, family_seed, state)
    })
  } else {
    cluster <- parallel::makeCluster(workers)
    parallel::clusterExport(
      cluster,
      c("run_family_permutation", "count_repeat_keys",
        "count_multi_year_keys", "make_pair_keys"),
      envir = environment()
    )
    rows <- parallel::parLapplyLB(
      cluster,
      iteration_ids,
      function(iteration, family_seed, state) {
        run_family_permutation(iteration, family_seed, state)
      },
      family_seed = family_seed,
      state = state
    )
    parallel::stopCluster(cluster)
  }
  iteration_rows[[index]] <- data.table::rbindlist(rows)
}
iterations <- data.table::rbindlist(iteration_rows)
data.table::setorder(iterations, family, iteration)
write_csv_utf8(
  as.data.frame(iterations),
  file.path(audit_table_dir, "network_family_stratified_null_iterations.csv")
)

summary_rows <- list()
iterations_frame <- as.data.frame(iterations)
for (family in family_columns) {
  state <- family_states[[family]]
  observed_keys <- make_pair_keys(
    state$authorships$author_int,
    state$pair_slots$slot_a,
    state$pair_slots$slot_b,
    state$author_count
  )
  observed_repeat <- count_repeat_keys(observed_keys)
  observed_multi_year <- count_multi_year_keys(
    observed_keys,
    state$paper_year_code,
    state$pair_paper_index
  )
  family_iterations <- iterations_frame[
    iterations_frame$family == family,
    ,
    drop = FALSE
  ]
  summarize <- function(observed, values) {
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
      z_score = if (is.finite(null_sd) && null_sd > 0) {
        (observed - null_mean) / null_sd
      } else {
        NA_real_
      },
      p_one_sided = (1 + sum(values >= observed)) / (length(values) + 1),
      stringsAsFactors = FALSE
    )
  }
  repeat_summary <- summarize(observed_repeat, family_iterations$repeat_edges)
  multi_summary <- summarize(
    observed_multi_year,
    family_iterations$multi_year_repeat_edges
  )
  summary_rows[[length(summary_rows) + 1L]] <- data.frame(
    analysis_family = family,
    papers = state$papers,
    pair_occurrences = if (is.null(state$pair_slots)) {
      0L
    } else {
      nrow(state$pair_slots)
    },
    repeat_observed = repeat_summary$observed,
    repeat_null_mean = repeat_summary$null_mean,
    repeat_null_q025 = repeat_summary$null_q025,
    repeat_null_q975 = repeat_summary$null_q975,
    repeat_excess = repeat_summary$excess,
    repeat_observed_null_ratio = repeat_summary$observed_null_ratio,
    repeat_p_one_sided = repeat_summary$p_one_sided,
    multi_year_observed = multi_summary$observed,
    multi_year_null_mean = multi_summary$null_mean,
    multi_year_null_q025 = multi_summary$null_q025,
    multi_year_null_q975 = multi_summary$null_q975,
    multi_year_excess = multi_summary$excess,
    multi_year_observed_null_ratio = multi_summary$observed_null_ratio,
    multi_year_p_one_sided = multi_summary$p_one_sided,
    fallback_papers_mean = mean(family_iterations$fallback_papers),
    stringsAsFactors = FALSE
  )
}
summary_table <- data.table::rbindlist(summary_rows, fill = TRUE)
summary_table$repeat_p_fdr <- stats::p.adjust(
  summary_table$repeat_p_one_sided,
  method = "BH"
)
summary_table$multi_year_p_fdr <- stats::p.adjust(
  summary_table$multi_year_p_one_sided,
  method = "BH"
)
write_csv_utf8(
  as.data.frame(summary_table),
  file.path(audit_table_dir, "network_family_stratified_null_summary.csv")
)

write_audit_manifest()
message("Family-stratified network null completed.")
