#!/usr/bin/env Rscript

# Keep source parsing in UTF-8 before R/00_setup.R switches locale on Windows.
if (.Platform$OS.type == "windows") {
  Sys.setlocale("LC_CTYPE", "Chinese (Simplified)_China.utf8")
}
source("R/38_batch_within_publisher_deep_models.R", encoding = "UTF-8")
