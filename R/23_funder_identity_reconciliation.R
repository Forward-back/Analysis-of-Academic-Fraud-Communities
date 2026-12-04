#!/usr/bin/env Rscript

source("R/00_setup.R", encoding = "UTF-8")

funding_table_dir <- audit_table_dir
reference_mapping_dir <- file.path(
  project_dir,
  "data",
  "reference",
  "mappings"
)
ensure_dir(reference_mapping_dir)

sample <- utils::read.csv(
  file.path(funding_table_dir, "funding_audit_sample.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)
crossref <- utils::read.csv(
  file.path(funding_table_dir, "funding_crossref_paper_metadata.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)
openalex_metadata <- utils::read.csv(
  file.path(funding_table_dir, "funding_funder_metadata.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)
crossref_metadata <- utils::read.csv(
  file.path(funding_table_dir, "funding_crossref_funder_reuse.csv"),
  stringsAsFactors = FALSE,
  check.names = FALSE,
  fileEncoding = "UTF-8"
)

assert_columns(
  sample,
  c("paper_key", "funder_ids", "audit_cluster_id"),
  "funding audit sample"
)
assert_columns(
  crossref,
  c(
    "paper_key",
    "crossref_funder_names",
    "crossref_funder_dois"
  ),
  "Crossref funding metadata"
)
assert_columns(
  openalex_metadata,
  c("funder_id", "funder_name", "funder_doi"),
  "OpenAlex funder metadata"
)
assert_columns(
  crossref_metadata,
  c("funder_key", "funder_name", "funder_doi"),
  "Crossref funder metadata"
)

normalize_doi_key <- function(value) {
  value <- tolower(trimws(ifelse(is.na(value), "", value)))
  value <- sub("^https?://(dx\\.)?doi\\.org/", "", value)
  value <- sub("^doi:\\s*", "", value)
  value <- gsub("[[:space:]]+", "", value)
  value[value == ""] <- NA_character_
  value
}

normalize_funder_name <- function(value) {
  value <- tolower(trimws(ifelse(is.na(value), "", value)))
  value <- gsub("[[:punct:]]+", " ", value)
  value <- gsub("[[:space:]]+", " ", value)
  value <- trimws(value)
  value[value == ""] <- NA_character_
  value
}

parse_semicolon <- function(value) {
  if (length(value) == 0L || is.na(value) || !nzchar(trimws(value))) {
    return(character())
  }
  pieces <- trimws(unlist(strsplit(value, ";", fixed = TRUE)))
  unique(pieces[pieces != ""])
}

openalex <- data.frame(
  source = "openalex",
  source_id = openalex_metadata$funder_id,
  source_name = openalex_metadata$funder_name,
  source_doi = normalize_doi_key(openalex_metadata$funder_doi),
  stringsAsFactors = FALSE
)
openalex$name_key <- normalize_funder_name(openalex$source_name)
openalex <- openalex[!is.na(openalex$source_id), , drop = FALSE]

crossref_funders <- data.frame(
  source = "crossref",
  source_id = crossref_metadata$funder_key,
  source_name = crossref_metadata$funder_name,
  source_doi = normalize_doi_key(crossref_metadata$funder_doi),
  stringsAsFactors = FALSE
)
crossref_funders$name_key <- normalize_funder_name(
  crossref_funders$source_name
)
crossref_funders <- crossref_funders[
  !is.na(crossref_funders$source_id),
  ,
  drop = FALSE
]

entities <- data.table::rbindlist(
  list(openalex, crossref_funders),
  fill = TRUE
)
entities <- unique(entities)

doi_to_key <- unique(entities[
  !is.na(source_doi),
  c("source_doi"),
  drop = FALSE
])
doi_to_key$canonical_key <- paste0("doi:", doi_to_key$source_doi)

name_to_doi <- entities[
  !is.na(name_key) & !is.na(source_doi),
  c("name_key", "source_doi"),
  drop = FALSE
]
name_to_doi <- unique(name_to_doi)
ambiguous_names <- names(which(table(name_to_doi$name_key) > 1L))
name_to_doi <- name_to_doi[!name_to_doi$name_key %in% ambiguous_names, ,
  drop = FALSE
]

canonical_key_for <- function(doi, name) {
  normalized_doi <- normalize_doi_key(doi)
  normalized_name <- normalize_funder_name(name)
  key <- rep(NA_character_, length(doi))
  doi_match <- match(normalized_doi, doi_to_key$source_doi)
  key[!is.na(doi_match)] <- doi_to_key$canonical_key[
    doi_match[!is.na(doi_match)]
  ]
  missing_doi <- which(is.na(doi_match))
  name_match <- match(
    normalized_name[missing_doi],
    name_to_doi$name_key
  )
  resolved <- missing_doi[!is.na(name_match)]
  key[resolved] <- paste0(
    "doi:",
    name_to_doi$source_doi[name_match[!is.na(name_match)]]
  )
  unresolved <- is.na(key)
  key[unresolved] <- ifelse(
    is.na(normalized_name[unresolved]),
    NA_character_,
    paste0("name:", normalized_name[unresolved])
  )
  key
}

entities$canonical_funder_key <- canonical_key_for(
  entities$source_doi,
  entities$source_name
)
entities$mapping_rule <- ifelse(
  !is.na(entities$source_doi),
  "doi_exact",
  ifelse(
    grepl("^doi:", entities$canonical_funder_key),
    "name_exact_to_doi",
    "normalized_name"
  )
)
entities$confidence <- ifelse(
  entities$mapping_rule == "doi_exact",
  "high",
  ifelse(entities$mapping_rule == "name_exact_to_doi", "medium", "low")
)

openalex_lookup <- entities[
  entities$source == "openalex" & !is.na(entities$canonical_funder_key),
  c("source_id", "canonical_funder_key"),
  drop = FALSE
]
openalex_lookup <- openalex_lookup[!duplicated(openalex_lookup$source_id), ]
crossref_doi_lookup <- unique(entities[
  entities$source == "crossref" & !is.na(entities$source_doi),
  c("source_doi", "canonical_funder_key"),
  drop = FALSE
])
crossref_name_lookup <- unique(entities[
  entities$source == "crossref" & !is.na(entities$name_key),
  c("name_key", "canonical_funder_key"),
  drop = FALSE
])

lookup_openalex <- function(ids) {
  match_result <- match(ids, openalex_lookup$source_id)
  keys <- openalex_lookup$canonical_funder_key[match_result]
  keys[is.na(keys)] <- paste0("openalex:", ids[is.na(keys)])
  keys
}

lookup_crossref_doi <- function(dois) {
  normalized <- normalize_doi_key(dois)
  match_result <- match(normalized, crossref_doi_lookup$source_doi)
  keys <- crossref_doi_lookup$canonical_funder_key[match_result]
  keys[is.na(keys) & !is.na(normalized)] <- paste0(
    "doi:",
    normalized[is.na(keys) & !is.na(normalized)]
  )
  keys
}

lookup_crossref_name <- function(names) {
  normalized <- normalize_funder_name(names)
  match_result <- match(normalized, crossref_name_lookup$name_key)
  keys <- crossref_name_lookup$canonical_funder_key[match_result]
  keys[is.na(keys) & !is.na(normalized)] <- paste0(
    "name:",
    normalized[is.na(keys) & !is.na(normalized)]
  )
  keys
}

paper_rows <- list()
for (index in seq_len(nrow(sample))) {
  paper_key <- sample$paper_key[[index]]
  oa_ids <- parse_semicolon(sample$funder_ids[[index]])
  cr_row <- crossref[crossref$paper_key == paper_key, , drop = FALSE]
  cr_names <- if (nrow(cr_row) == 0L) {
    character()
  } else {
    parse_semicolon(cr_row$crossref_funder_names[[1L]])
  }
  cr_dois <- if (nrow(cr_row) == 0L) {
    character()
  } else {
    parse_semicolon(cr_row$crossref_funder_dois[[1L]])
  }

  openalex_keys <- lookup_openalex(oa_ids)
  crossref_doi_keys <- lookup_crossref_doi(cr_dois)
  crossref_name_keys <- lookup_crossref_name(cr_names)
  unified_keys <- unique(c(
    openalex_keys,
    crossref_doi_keys,
    crossref_name_keys
  ))
  unified_keys <- unified_keys[!is.na(unified_keys) & unified_keys != ""]
  raw_labels <- unique(c(
    paste0("openalex:", oa_ids),
    paste0("crossref_doi:", normalize_doi_key(cr_dois)),
    paste0("crossref_name:", normalize_funder_name(cr_names))
  ))
  raw_labels <- raw_labels[
    !grepl(":NA$", raw_labels) & raw_labels != "openalex:"
  ]

  paper_rows[[length(paper_rows) + 1L]] <- data.frame(
    audit_cluster_id = sample$audit_cluster_id[[index]],
    paper_key = paper_key,
    openalex_funder_labels = length(unique(oa_ids)),
    crossref_funder_labels = length(unique(c(cr_dois, cr_names))),
    raw_funder_labels = length(raw_labels),
    unified_funder_entities = length(unified_keys),
    unified_funder_keys = paste(unified_keys, collapse = ";"),
    stringsAsFactors = FALSE
  )
}
paper_diversity <- data.table::rbindlist(paper_rows, fill = TRUE)
write_csv_utf8(
  as.data.frame(paper_diversity),
  file.path(
    funding_table_dir,
    "funding_identity_paper_diversity.csv"
  )
)

entity_frequency <- data.table::rbindlist(lapply(
  seq_len(nrow(paper_diversity)),
  function(index) {
    keys <- parse_semicolon(paper_diversity$unified_funder_keys[[index]])
    if (length(keys) == 0L) {
      return(NULL)
    }
    data.frame(
      paper_key = paper_diversity$paper_key[[index]],
      canonical_funder_key = keys,
      stringsAsFactors = FALSE
    )
  }
), fill = TRUE)
entity_reuse <- entity_frequency[
  ,
  .(
    papers = .N,
    clusters = data.table::uniqueN(paper_diversity$audit_cluster_id[
      match(paper_key, paper_diversity$paper_key)
    ])
  ),
  by = canonical_funder_key
]
entity_reuse <- entity_reuse[order(-papers, canonical_funder_key), ]
entity_reuse$reused_across_papers <- entity_reuse$papers > 1L
write_csv_utf8(
  as.data.frame(entity_reuse),
  file.path(
    funding_table_dir,
    "funding_identity_entity_reuse.csv"
  )
)

funded_papers <- paper_diversity[paper_diversity$unified_funder_entities > 0, ]
reused_entities <- entity_reuse$canonical_funder_key[
  entity_reuse$reused_across_papers
]
paper_has_reused <- vapply(
  seq_len(nrow(paper_diversity)),
  function(index) {
    keys <- parse_semicolon(paper_diversity$unified_funder_keys[[index]])
    any(keys %in% reused_entities)
  },
  logical(1)
)
summary_table <- data.frame(
  metric = c(
    "sample_papers",
    "papers_with_openalex_funders",
    "papers_with_crossref_funders",
    "papers_with_unified_funders",
    "raw_labels_total",
    "unified_entities_total",
    "raw_labels_per_funded_paper",
    "unified_entities_per_funded_paper",
    "papers_with_multiple_entities",
    "share_with_multiple_entities",
    "entities_reused_across_papers",
    "share_entities_reused",
    "papers_with_reused_funder",
    "share_papers_with_reused_funder",
    "top_entity_papers",
    "top_entity_key"
  ),
  value = c(
    nrow(paper_diversity),
    sum(paper_diversity$openalex_funder_labels > 0),
    sum(paper_diversity$crossref_funder_labels > 0),
    nrow(funded_papers),
    sum(paper_diversity$raw_funder_labels),
    sum(paper_diversity$unified_funder_entities),
    if (nrow(funded_papers) > 0) {
      mean(funded_papers$raw_funder_labels)
    } else {
      NA_real_
    },
    if (nrow(funded_papers) > 0) {
      mean(funded_papers$unified_funder_entities)
    } else {
      NA_real_
    },
    sum(funded_papers$unified_funder_entities > 1L),
    if (nrow(funded_papers) > 0) {
      mean(funded_papers$unified_funder_entities > 1L)
    } else {
      NA_real_
    },
    sum(entity_reuse$reused_across_papers),
    if (nrow(entity_reuse) > 0) {
      mean(entity_reuse$reused_across_papers)
    } else {
      NA_real_
    },
    sum(paper_has_reused),
    mean(paper_has_reused),
    if (nrow(entity_reuse) > 0) entity_reuse$papers[[1L]] else NA_real_,
    if (nrow(entity_reuse) > 0) {
      entity_reuse$canonical_funder_key[[1L]]
    } else {
      NA_character_
    }
  ),
  stringsAsFactors = FALSE
)
write_csv_utf8(
  as.data.frame(summary_table),
  file.path(
    funding_table_dir,
    "funding_identity_summary.csv"
  )
)

write_csv_utf8(
  as.data.frame(entities[order(
    entities$source,
    entities$source_name
  ), c(
    "source",
    "source_id",
    "source_name",
    "source_doi",
    "canonical_funder_key",
    "mapping_rule",
    "confidence"
  )]),
  file.path(
    reference_mapping_dir,
    "funder_identity_crosswalk_v1.csv"
  )
)

write_audit_manifest()
message("Funding funder identity reconciliation completed.")
