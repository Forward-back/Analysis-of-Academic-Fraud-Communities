resolve_app_data_dir <- function(root = getwd()) {
  candidates <- c(
    file.path(root, "data", "outputs", "app"),
    file.path(root, "app", "data"),
    file.path(root, "data")
  )
  for (candidate in candidates) {
    if (dir.exists(file.path(candidate, "tables"))) {
      return(normalizePath(candidate, winslash = "/", mustWork = FALSE))
    }
  }
  normalizePath(candidates[[1L]], winslash = "/", mustWork = FALSE)
}

resolve_labels_path <- function(root = getwd()) {
  candidates <- c(
    file.path(root, "app", "labels.csv"),
    file.path(root, "labels.csv"),
    file.path(root, "..", "labels.csv")
  )
  for (candidate in candidates) {
    if (file.exists(candidate)) {
      return(normalizePath(candidate, winslash = "/", mustWork = FALSE))
    }
  }
  NA_character_
}

normalize_data_dir <- function(path) {
  if (length(path) == 0L || is.na(path) || !nzchar(path)) {
    return(NA_character_)
  }
  candidates <- c(
    path,
    file.path(path, "data", "outputs", "app"),
    file.path(path, "app", "data")
  )
  for (candidate in candidates) {
    if (dir.exists(file.path(candidate, "tables"))) {
      return(normalizePath(candidate, winslash = "/", mustWork = FALSE))
    }
  }
  NA_character_
}

labels_path <- resolve_labels_path()
app_labels <- if (!is.na(labels_path)) {
  utils::read.csv(
    labels_path,
    stringsAsFactors = FALSE,
    fileEncoding = "UTF-8"
  )
} else {
  data.frame(key = character(), label = character())
}

tr <- function(key, fallback = key) {
  value <- app_labels$label[app_labels$key == key]
  if (length(value) == 0L || is.na(value[[1L]])) {
    fallback
  } else {
    value[[1L]]
  }
}

read_app_table <- function(root, filename) {
  path <- file.path(root, "tables", filename)
  if (!file.exists(path)) {
    return(NULL)
  }
  utils::read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    fileEncoding = "UTF-8"
  )
}

empty_app_data <- function(path = NA_character_) {
  list(
    ok = FALSE,
    path = path,
    coverage = NULL,
    primary = NULL,
    network = NULL,
    clusters = NULL,
    event_summary = NULL,
    event_monthly = NULL,
    event_publishers = NULL,
    funding_groups = NULL,
    funding_identity = NULL,
    match_status = NULL
  )
}

load_app_data <- function(path) {
  data_dir <- normalize_data_dir(path)
  if (is.na(data_dir)) {
    return(empty_app_data(path))
  }
  result <- list(
    ok = TRUE,
    path = data_dir,
    coverage = read_app_table(data_dir, "coverage.csv"),
    primary = read_app_table(data_dir, "primary_effects.csv"),
    network = read_app_table(data_dir, "network_family.csv"),
    clusters = read_app_table(data_dir, "audit_clusters.csv"),
    event_summary = read_app_table(data_dir, "event_2023_summary.csv"),
    event_monthly = read_app_table(data_dir, "event_2023_monthly.csv"),
    event_publishers = read_app_table(data_dir, "event_2023_publisher.csv"),
    funding_groups = read_app_table(data_dir, "funding_group_coverage.csv"),
    funding_identity = read_app_table(data_dir, "funding_identity_summary.csv"),
    match_status = read_app_table(data_dir, "match_entry_status.csv")
  )
  result$ok <- !is.null(result$coverage) && !is.null(result$primary)
  result
}

format_percent <- function(value) {
  ifelse(
    is.na(value),
    "-",
    paste0(formatC(100 * value, digits = 1, format = "f"), "%")
  )
}

format_number <- function(value) {
  ifelse(
    is.na(value),
    "-",
    formatC(value, big.mark = ",", format = "d")
  )
}

format_ci <- function(low, high) {
  ifelse(
    is.na(low) | is.na(high),
    "-",
    paste0(
      "(",
      formatC(low, digits = 3, format = "f"),
      ", ",
      formatC(high, digits = 3, format = "f"),
      ")"
    )
  )
}

family_label <- function(value) {
  vapply(value, function(item) tr(item, item), character(1))
}

outcome_label <- function(value) {
  vapply(value, function(item) tr(item, item), character(1))
}

coverage_display <- function(coverage) {
  if (is.null(coverage)) {
    return(NULL)
  }
  data <- coverage
  names(data) <- c(tr("metric"), tr("value"))
  data
}

primary_display <- function(data) {
  if (is.null(data) || nrow(data) == 0L) {
    return(NULL)
  }
  data.frame(
    Family = family_label(data$analysis_family),
    Outcome = outcome_label(data$outcome),
    OR = round(data$primary_or, 3),
    CI = format_ci(data$primary_ci_low, data$primary_ci_high),
    FDR = signif(data$primary_bh_fdr, 3),
    N = data$model_cases,
    Decision = data$decision,
    check.names = FALSE
  )
}

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0L || all(is.na(x))) y else x
}
