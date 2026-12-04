#!/usr/bin/env Rscript

if (.Platform$OS.type == "windows") {
  Sys.setlocale("LC_CTYPE", "Chinese (Simplified)_China.utf8")
}
source("R/31_funding_full_panel.R", encoding = "UTF-8")
