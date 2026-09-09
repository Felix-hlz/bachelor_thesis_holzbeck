# Functions for loading third-party data stored under External.
#
# This script imports source data only. Cleaning, harmonization, and merges
# belong in separate preparation code.
# Example use from a main script:
# source(file.path("R", "pipeline_utils.R"))
# source(file.path("R", "load_external_data.R"))
# replication_data <- load_external_data()

.external_source_path <- function(project_root, ...) {
  .existing_project_path(
    project_root,
    "External",
    ...,
    label = "External source file"
  )
}

#' Load the updated Abadie et al. (2015) replication dataset
#'
#' The original variable names, row order, and Stata metadata are retained.
#' The function checks that `country` and `year` form complete, unique keys so
#' the returned data frame can be merged safely after explicit harmonization.
#'
#' @param project_root Project root containing the `External` directory.
#' @return A data frame containing the replication panel.
load_external_data <- function(
    project_root = find_project_root()) {
  if (!requireNamespace("foreign", quietly = TRUE)) {
    stop(
      "Package `foreign` is required. Restore the project environment with renv.",
      call. = FALSE
    )
  }

  path <- .external_source_path(
    project_root,
    "Abadie et al 2015 Replication Data",
    "repgermany_updated.dta"
  )

  data <- foreign::read.dta(
    file = path,
    convert.dates = TRUE,
    convert.factors = TRUE,
    convert.underscore = FALSE
  )

  .assert_complete_unique_keys(
    data,
    c("country", "year"),
    "Abadie replication data"
  )

  data
}
