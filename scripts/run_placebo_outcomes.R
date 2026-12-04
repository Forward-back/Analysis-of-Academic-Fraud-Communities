#!/usr/bin/env Rscript

if (.Platform$OS.type == "windows") {
  Sys.setlocale("LC_CTYPE", "Chinese (Simplified)_China.utf8")
}
source("R/34_placebo_outcomes.R", encoding = "UTF-8")
