# Shared utilities for project paths and data-shape validation.
#
# Source this module before loaders, preparation, merging, or estimation code.
# It contains only generic workflow helpers; source-specific and econometric
# checks remain next to the code whose assumptions they enforce.

#' Find the project root
#'
#' Starting at `start`, walk up the directory tree until the project file and
#' context file are found.
#'
#' @param start Directory from which to start the search.
#' @return Normalized absolute path to the project root.
find_project_root <- function(start = getwd()) {
  markers <- c("Bachelor_Thesis_Holzbeck.Rproj", "project_context.md")
  current <- normalizePath(start, winslash = "/", mustWork = TRUE)

  repeat {
    if (all(file.exists(file.path(current, markers)))) {
      return(current)
    }

    parent <- dirname(current)
    if (identical(parent, current)) {
      stop(
        "Could not find the project root from: ", start,
        ". Pass `project_root` explicitly.",
        call. = FALSE
      )
    }
    current <- parent
  }
}

.existing_project_path <- function(
    project_root,
    ...,
    label = "Project file") {
  root <- normalizePath(project_root, winslash = "/", mustWork = TRUE)
  path <- file.path(root, ...)
  if (!file.exists(path)) {
    stop(label, " not found: ", path, call. = FALSE)
  }
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

.require_project_function <- function(function_name, source_file) {
  if (!exists(function_name, mode = "function", inherits = TRUE)) {
    stop(
      "Function `", function_name, "()` is unavailable. Source `",
      source_file, "` first.",
      call. = FALSE
    )
  }
  invisible(TRUE)
}

.require_columns <- function(data, required, data_name = "Data") {
  missing_columns <- setdiff(required, names(data))
  if (length(missing_columns) > 0L) {
    stop(
      data_name, " is missing required column(s): ",
      paste(missing_columns, collapse = ", "),
      call. = FALSE
    )
  }
  invisible(TRUE)
}

.assert_complete_unique_keys <- function(data, keys, data_name = "Data") {
  .require_columns(data, keys, data_name)
  if (anyNA(data[keys])) {
    stop(data_name, " contains missing key values.", call. = FALSE)
  }
  if (anyDuplicated(data[keys])) {
    stop(data_name, " contains duplicate key rows.", call. = FALSE)
  }
  invisible(TRUE)
}

.validate_year_sequence <- function(year, expected, data_name = "Data") {
  year <- as.integer(year)
  expected <- as.integer(expected)
  if (!identical(year, expected)) {
    stop(
      data_name, " has an unexpected year sequence. Expected ",
      min(expected), "-", max(expected), ".",
      call. = FALSE
    )
  }
  invisible(TRUE)
}
