# Main entry point for the real-GFCF panel build and baseline SCM analysis.
#
# This script can be run with Rscript or sourced from RStudio. It locates the
# project root without requiring rstudioapi, then runs the two documented
# execution scripts in their required order.

main_file_argument <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
if (length(main_file_argument) == 1L) {
  main_path <- sub("^--file=", "", main_file_argument)
  main_directory <- dirname(normalizePath(main_path, winslash = "/", mustWork = TRUE))
} else if (requireNamespace("rstudioapi", quietly = TRUE) && rstudioapi::isAvailable()) {
  active_path <- rstudioapi::getActiveDocumentContext()$path
  main_directory <- if (nzchar(active_path)) {
    dirname(normalizePath(active_path, winslash = "/", mustWork = TRUE))
  } else {
    getwd()
  }
} else {
  main_directory <- getwd()
}

pipeline_utils_path <- if (file.exists(file.path(main_directory, "pipeline_utils.R"))) {
  file.path(main_directory, "pipeline_utils.R")
} else {
  file.path(main_directory, "R", "pipeline_utils.R")
}
source(pipeline_utils_path)

project_root <- find_project_root(main_directory)
setwd(project_root)

source(file.path(project_root, "Code", "01_build_real_gfcf_panel.R"))
source(file.path(project_root, "Code", "SCM_baseline.R"))