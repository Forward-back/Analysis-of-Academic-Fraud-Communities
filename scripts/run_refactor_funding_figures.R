#!/usr/bin/env Rscript

if (.Platform$OS.type == "windows") {
  Sys.setlocale("LC_CTYPE", "Chinese (Simplified)_China.utf8")
}
source("R/42_refactor_funding_figures.R", encoding = "UTF-8")
