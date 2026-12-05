#!/usr/bin/env Rscript

# Chinese labels live in the source file; parse it under a UTF-8 locale before
# R/00_setup.R switches to the project's Chinese MBCS locale.
if (.Platform$OS.type == "windows") {
  Sys.setlocale("LC_CTYPE", "Chinese (Simplified)_China.utf8")
}
source("R/35_batch_within_publisher_support.R", encoding = "UTF-8")
