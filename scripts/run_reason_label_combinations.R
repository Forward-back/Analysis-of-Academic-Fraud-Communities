#!/usr/bin/env Rscript

if (.Platform$OS.type == "windows") {
  Sys.setlocale("LC_CTYPE", "Chinese (Simplified)_China.utf8")
}
source("R/32_reason_label_combinations.R", encoding = "UTF-8")
