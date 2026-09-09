# Functions for loading the original source files under Data/Raw.
#
# These functions only import the source files. Cleaning, reshaping, filtering,
# and construction of analysis variables belong in separate preparation code.
# Example use from a main script:
# source(file.path("R", "pipeline_utils.R"))
# source(file.path("R", "load_raw_data.R"))
# oecd_sna93 <- load_oecd_sna93()
# vgrdl_pre_1991 <- load_vgrdl_r3b1_bs2006(sheets = "15.1")

.raw_source_path <- function(project_root, ...) {
  .existing_project_path(
    project_root,
    "Data",
    "Raw",
    ...,
    label = "Raw source file"
  )
}

#helper to load an excel sheet, allowin 3 different methods of selecting sheets ()
.load_excel_source <- function(
    path,
    sheets = NULL,
    col_names = FALSE,
    name_repair = "unique_quiet",
    ...) {
  #check if readxl is installed
  if (!requireNamespace("readxl", quietly = TRUE)) {
    stop(
      "Package `readxl` is required. Restore the project environment with renv.",
      call. = FALSE
    )
  }

  available_sheets <- readxl::excel_sheets(path)

  if (is.null(sheets)) {
    selected_sheets <- available_sheets
  } else if (is.character(sheets)) {
    if (length(sheets) == 0L || anyNA(sheets)) {
      stop("Character `sheets` must contain at least one sheet name.", call. = FALSE)
    }
    missing_sheets <- setdiff(sheets, available_sheets)
    if (length(missing_sheets) > 0L) {
      stop(
        "Unknown sheet(s) in ", basename(path), ": ",
        paste(missing_sheets, collapse = ", "),
        call. = FALSE
      )
    }
    selected_sheets <- sheets
  } else if (is.numeric(sheets)) {
    if (
      length(sheets) == 0L || anyNA(sheets) ||
      any(sheets != as.integer(sheets)) ||
      any(sheets < 1L | sheets > length(available_sheets))
    ) {
      stop(
        "Numeric `sheets` must contain valid whole-number sheet indices.",
        call. = FALSE
      )
    }
    selected_sheets <- available_sheets[as.integer(sheets)]
  } else {
    stop("`sheets` must be NULL, character names, or numeric indices.", call. = FALSE)
  }

  if (anyDuplicated(selected_sheets)) {
    stop("`sheets` must not contain duplicates.", call. = FALSE)
  }

  imported <- lapply(
    selected_sheets,
    function(sheet) {
      readxl::read_excel(
        path = path,
        sheet = sheet,
        col_names = col_names,
        .name_repair = name_repair,
        ...
      )
    }
  )
  names(imported) <- selected_sheets

  if (length(imported) == 1L) {
    return(imported[[1L]])
  }

  imported
}



#In the following the loaders: utilizing the above helper functions, they load the files from each data source


#' Load Destatis Fachserie 18 Reihe 1.5
#'
#' @param project_root Project root containing `Data/Raw`.
#' @param sheets Excel sheet names or indices. `NULL` loads every sheet.
#' @param col_names Passed to [readxl::read_excel()]. Defaults to `FALSE` so
#'   title and multi-row header content is not discarded.
#' @param name_repair Passed to [readxl::read_excel()].
#' @param ... Additional arguments passed to [readxl::read_excel()], such as
#'   `range`, `skip`, `n_max`, or `col_types`.
#' @return A tibble for one selected sheet, or a named list for multiple sheets.
load_destatis_fachserie_18_1_5 <- function(
    project_root = find_project_root(),
    sheets = NULL,
    col_names = FALSE,
    name_repair = "unique_quiet",
    ...) {
  path <- .raw_source_path(
    project_root,
    "Destatis",
    "Fachserie 18 Reihe 1.5.xlsx"
  )
  .load_excel_source(
    path = path,
    sheets = sheets,
    col_names = col_names,
    name_repair = name_repair,
    ...
  )
}

#' Load the archived OECD SNA93 extract
#'
#' @param project_root Project root containing `Data/Raw`.
#' @param na_strings Character values to interpret as missing.
#' @param file_encoding Encoding of the CSV source.
#' @return A data frame with the source column names unchanged.
load_oecd_sna93 <- function(
    project_root = find_project_root(),
    na_strings = c("", ".."),
    file_encoding = "UTF-8") {
  path <- .raw_source_path(project_root, "OECD", "OECD SNA93.csv")

  utils::read.csv(
    file = path,
    header = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = na_strings,
    fileEncoding = file_encoding
  )
}

#' Load VGRdL Reihe 3 Band 1, calculation status 2006
#'
#' @inheritParams load_destatis_fachserie_18_1_5
#' @return A tibble for one selected sheet, or a named list for multiple sheets.
load_vgrdl_r3b1_bs2006 <- function(
    project_root = find_project_root(),
    sheets = NULL,
    col_names = FALSE,
    name_repair = "unique_quiet",
    ...) {
  path <- .raw_source_path(
    project_root,
    "VGRdL",
    "vgrdl_r3b1_bs2006.xlsx"
  )
  .load_excel_source(
    path = path,
    sheets = sheets,
    col_names = col_names,
    name_repair = name_repair,
    ...
  )
}

#' Load VGRdL Reihe 1 Band 3, calculation status 2010
#'
#' @inheritParams load_destatis_fachserie_18_1_5
#' @return A tibble for one selected sheet, or a named list for multiple sheets.
load_vgrdl_r1b3_bs2010_0 <- function(
    project_root = find_project_root(),
    sheets = NULL,
    col_names = FALSE,
    name_repair = "unique_quiet",
    ...) {
  path <- .raw_source_path(
    project_root,
    "VGRdL",
    "vgrdl_r1b3_bs2010_0.xlsx"
  )
  .load_excel_source(
    path = path,
    sheets = sheets,
    col_names = col_names,
    name_repair = name_repair,
    ...
  )
}
