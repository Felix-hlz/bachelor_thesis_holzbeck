# Setup for the SCM_Main analysis: paths, packages, seed and shared helpers.
#
# Every other module assumes this file was sourced first. It reads no data and
# writes no output; its only side effects are options, the library path, the
# RNG kind and the seed. Designs and variants live in `01_specifications.R`, not here.
#
# Source it from the repository root, from SCM_Main or from a script inside
# SCM_Main (e.g. `Rscript SCM_Main/run_all.R`):
#   source("SCM_Main/R/00_setup.R")


options(stringsAsFactors = FALSE, scipen = 999)

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

# Locate SCM_Main from the running script's path or the working directory.
locate_scm_main <- function() {
  args_file <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  candidates <- character()
  if (length(args_file) == 1L) {
    script_dir <- dirname(normalizePath(sub("^--file=", "", args_file), winslash = "/"))
    candidates <- c(script_dir, dirname(script_dir))
  }
  here <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  candidates <- c(candidates, here, dirname(here), file.path(here, "SCM_Main"))
  for (candidate in candidates) {
    if (basename(candidate) == "SCM_Main" &&
        file.exists(file.path(candidate, "R", "00_setup.R"))) {
      return(normalizePath(candidate, winslash = "/"))
    }
  }
  stop("Could not locate the SCM_Main folder.", call. = FALSE)
}

scm_root <- locate_scm_main()

# Writable locations. The parent folder is created on demand.
prepared_path <- function(...) {
  path <- file.path(scm_root, "Data", "Prepared", ...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  path
}
out_path <- function(...) {
  path <- file.path(scm_root, "Output", ...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  path
}

source_module <- function(file) {
  source(file.path(scm_root, "R", file), local = FALSE)
}

# ---------------------------------------------------------------------------
# Input registry
# ---------------------------------------------------------------------------

# Raw inputs (read-only). Loaders get a path through `input_file()`, which
# stops if the file is missing, so data preparation needs the raw files while
# estimation from the prepared panels does not.
raw <- function(...) file.path(scm_root, "Data", "Raw", ...)
input_files <- c(
  stala_invest_real_1970_1990 = raw("VGRdL", "StaLa BaWu", "Investitionen", "BAI_NAnl_kon.xls"),
  stala_invest_nominal_1970_1990 = raw("VGRdL", "StaLa BaWu", "Investitionen", "BAI_NAnl_jew.xls"),
  stala_invest_1991_2002 = raw("VGRdL", "StaLa BaWu", "Investitionen", "TabellenteilR1B3_BS2004.xlsx"),
  stala_gdp_nominal_1970_1990 = raw("VGRdL", "StaLa BaWu", "BIP", "BIP_BWS_jew.xls"),
  stala_gdp_pc_nominal_1970_1990 = raw("VGRdL", "StaLa BaWu", "BIP", "BIP_jew_pro_Kopf.xls"),
  stala_gdp_pc_real_1970_1990 = raw("VGRdL", "StaLa BaWu", "BIP", "BIP_kon_pro_Kopf.xls"),
  stala_gdp_1991_2002 = raw("VGRdL", "StaLa BaWu", "BIP", "TabellenteilR1B1_BS_2004.xlsx"),
  vgrdl_rev2005_r1b1 = raw("VGRdL", "Revision 2005", "vgrdl_r1b1_bs2010_0.xlsx"),
  vgrdl_rev2005_r1b3 = raw("VGRdL", "Revision 2005", "vgrdl_r1b3_bs2010_0.xlsx"),
  vgrdl_rev2005_r3b1 = raw("VGRdL", "Revision 2005", "vgrdl_r3b1_bs2006.xlsx"),
  oecd_sna93 = raw("OECD", "OECD SNA93.csv"),
  oecd_stan08bis = raw("OECD", "OECD,DF_STAN08BIS,,filtered,2026-09-17 10-56-21.csv"),
  cepii_tradhist = raw("CEPII", "TRADHIST_v4.dta"),
  oecd_eo119_long_term_rates = raw("Bond Yields",
                                   "OECD.ECO.MAD,DSD_EO@DF_EO,1.5,filtered,2026-10-04 15-59-02.csv"),
  ameco_long_term_rates = raw("Bond Yields", "ameco0_csv", "AMECO13.CSV"),
  adh_covariates = file.path(scm_root, "Data", "External", "Abadie et al 2015", "repgermany_updated.dta")
)

#' Path of a core input; stops if the name is unknown or the file is missing
input_file <- function(name) {
  if (!name %in% names(input_files)) stop("Unknown input: ", name, call. = FALSE)
  path <- input_files[[name]]
  if (!file.exists(path)) stop("Missing input: ", path, call. = FALSE)
  path
}

# ---------------------------------------------------------------------------
# Packages (README §3; declared for renv in _dependencies.R)
# ---------------------------------------------------------------------------

# Synth 1.2-0 (GitHub j-hai/Synth, commit b3e2eaa, pinned in renv.lock)
# provides Synth::synth_placebos() and Synth::synth_mspe_test() for the
# in-space placebos. Its synth(), dataprep() and synth.tab() give the same
# results as the CRAN release 1.1-10.
if (utils::packageVersion("Synth") < "1.2.0" ||
    !"synth_placebos" %in% getNamespaceExports("Synth")) {
  stop("Synth 1.2-0 with synth_placebos() is needed (renv.lock: GitHub j-hai/Synth, ",
       "commit b3e2eaa); run renv::restore().", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Seed
# ---------------------------------------------------------------------------

# One project seed. The RNG kind is fixed explicitly so that results do not
# depend on R's defaults.
analysis_seed <- 2015L 
RNGkind(kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
set.seed(analysis_seed)

#' Evaluate `expr` with a fixed seed and restore the previous RNG state
#'
#' Wrap each stochastic step (e.g. a conformal-inference call) so that its
#' result does not depend on how many random draws ran before it.
with_seed <- function(expr, seed = analysis_seed) {
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had_seed) old_seed <- get(".Random.seed", envir = globalenv())
  on.exit({
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  })
  set.seed(seed)
  expr
}

# ---------------------------------------------------------------------------
# Parallel R processes (in-space placebos of the one-stage V search)
# ---------------------------------------------------------------------------

#' Number of parallel R processes for `n` tasks: the environment variable
#' SCM_WORKERS (default 6; 1 runs everything in this process), at most `n`.
#' Each process needs about 0.2-0.3 GB of memory.
worker_count <- function(n) {
  w <- suppressWarnings(as.integer(Sys.getenv("SCM_WORKERS", "6")))
  if (is.na(w) || w < 1L) stop("SCM_WORKERS must be a positive integer.", call. = FALSE)
  min(w, n)
}

#' lapply() over `X` on `worker_count(length(X))` parallel R processes
#'
#' The processes get this session's library paths (the renv library with the
#' pinned packages) and the global objects named in `export`; `FUN` may use
#' nothing else from the global environment. As long as `FUN` sets its own
#' seed for each element, the results equal those of lapply().
parallel_lapply <- function(X, FUN, export = character()) {
  n <- worker_count(length(X))
  if (n <= 1L) return(lapply(X, FUN))
  cl <- parallel::makeCluster(n)
  on.exit(parallel::stopCluster(cl), add = TRUE)
  parallel::clusterCall(cl, function(paths) invisible(.libPaths(paths)), .libPaths())
  parallel::clusterExport(cl, export, envir = globalenv())
  parallel::parLapplyLB(cl, X, FUN, chunk.size = 1L)
}

# ---------------------------------------------------------------------------
# Assertions (README §8)
# ---------------------------------------------------------------------------

# Stop if `x` lacks any of the `required` columns.
require_columns <- function(x, required, label) {
  missing <- setdiff(required, names(x))
  if (length(missing)) {
    stop(label, " is missing columns: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  invisible(TRUE)
}

# Stop if a key column is absent, a key value is missing or a key is
# duplicated.
assert_unique_keys <- function(x, keys, label) {
  require_columns(x, keys, label)
  if (anyNA(x[keys])) stop(label, " contains missing keys.", call. = FALSE)
  if (anyDuplicated(x[keys])) stop(label, " contains duplicate keys.", call. = FALSE)
  invisible(TRUE)
}

#' The panel holds exactly the expected units and years, once each
#'
#' Run after every import, join and reshape: it catches lost, added, renamed
#' or duplicated units and years in one step.
assert_panel_coverage <- function(x, units, years, label,
                                  unit_col = "unit", year_col = "year") {
  assert_unique_keys(x, c(unit_col, year_col), label)
  # Units present but not expected, and expected but absent.
  extra_units <- setdiff(unique(x[[unit_col]]), units)
  missing_units <- setdiff(units, x[[unit_col]])
  if (length(extra_units) || length(missing_units)) {
    stop(label, ": unexpected units [", paste(extra_units, collapse = ", "),
         "], missing units [", paste(missing_units, collapse = ", "), "].", call. = FALSE)
  }
  extra_years <- setdiff(unique(x[[year_col]]), years)
  if (length(extra_years)) {
    stop(label, ": unexpected years ", format_year_set(extra_years), ".", call. = FALSE)
  }
  expected <- length(units) * length(years)
  if (nrow(x) != expected) {
    stop(label, ": ", nrow(x), " rows, expected ", expected,
         " (", length(units), " units x ", length(years), " years).", call. = FALSE)
  }
  invisible(TRUE)
}

#' No missing values in `cols` over the estimation window `years`
#'
#' Fails if a year of the window is absent. Missing unit-years are only caught
#' together with `assert_panel_coverage()`, which must run first.
assert_no_missing <- function(x, cols, years, label, year_col = "year") {
  require_columns(x, c(cols, year_col), label)
  absent_years <- setdiff(years, x[[year_col]])
  if (length(absent_years)) {
    stop(label, ": years absent from the data: ", format_year_set(absent_years), ".",
         call. = FALSE)
  }
  rows <- x[[year_col]] %in% years
  # Number of NAs per column within the window.
  bad <- vapply(cols, function(col) sum(is.na(x[[col]][rows])), integer(1L))
  if (any(bad > 0L)) {
    stop(label, ": missing values in ", format_year_set(years), ": ",
         paste0(names(bad)[bad > 0L], " (", bad[bad > 0L], ")", collapse = ", "),
         call. = FALSE)
  }
  invisible(TRUE)
}

# ---------------------------------------------------------------------------
# Writing
# ---------------------------------------------------------------------------

#' Refuse to write outside Data/Prepared and Output
#'
#' Guards the read-only inputs in Data/Raw and Data/External.
assert_writable_target <- function(path) {
  path <- normalizePath(path, winslash = "/", mustWork = FALSE)
  allowed <- c(file.path(scm_root, "Data", "Prepared"), file.path(scm_root, "Output"))
  if (!any(startsWith(path, paste0(allowed, "/")))) {
    stop("Refusing to write outside Data/Prepared and Output: ", path, call. = FALSE)
  }
  invisible(TRUE)
}

write_csv_file <- function(x, path) {
  assert_writable_target(path)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(x, path, row.names = FALSE, na = "")
  invisible(path)
}

write_rds_file <- function(x, path) {
  assert_writable_target(path)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(x, path)
  invisible(path)
}

#' The prepared inputs in Data/Prepared (panels, prepared CSVs), named
#' "prepared:<file>".
prepared_input_files <- function() {
  dir <- file.path(scm_root, "Data", "Prepared")
  rel <- list.files(dir, recursive = TRUE)
  # Leave out the prepared files of other data vintages (folders
  # vintage_<name>/); keep those of the active vintage, if any.
  own <- if (exists("prepared_root", mode = "function")) prepared_root() else character()
  other <- grepl("^vintage_[^/]+/", rel)
  if (length(own)) other <- other & !startsWith(rel, paste0(own, "/"))
  rel <- rel[!other]
  stats::setNames(file.path(dir, rel), paste0("prepared:", rel))
}

#' MD5 checksums of the raw inputs and the prepared files (README §8)
#'
#' Covers the core inputs and every file in Data/Prepared, so a run records
#' which data it used and whether any file has changed.
input_manifest <- function(files = c(input_files, prepared_input_files())) {
  present <- file.exists(files)
  data.frame(
    input = names(files),
    path = sub(paste0(scm_root, "/"), "", normalizePath(files, winslash = "/", mustWork = FALSE),
               fixed = TRUE),
    present = unname(present),
    # NA for inputs that are not available locally (estimation-only setups).
    bytes = unname(ifelse(present, file.size(files), NA_real_)),
    md5 = unname(ifelse(present, tools::md5sum(files), NA_character_))
  )
}

#' Write the input manifest and `sessionInfo()` for a run
write_run_record <- function(dir = out_path("summary")) {
  write_csv_file(input_manifest(), file.path(dir, "input_manifest.csv"))
  info_path <- file.path(dir, "session_info.txt")
  assert_writable_target(info_path)
  writeLines(c(paste("Run:", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
               paste("Seed:", analysis_seed), "",
               utils::capture.output(utils::sessionInfo())),
             info_path)
  invisible(dir)
}

# ---------------------------------------------------------------------------
# Shared helpers
# ---------------------------------------------------------------------------

# Root mean squared prediction error, the fit measure used throughout.
rmspe <- function(x) sqrt(mean(x^2))

#' Row-bind a list of data frames, with fresh row names
stack_rows <- function(x) {
  x <- do.call(rbind, x)
  rownames(x) <- NULL
  x
}

#' Rescale a series so that its mean over `window` equals 100
#'
#' Callers pass a pre-treatment window, so no treated-period information
#' enters any unit's scale.
normalize_index <- function(value, year, window) {
  if (length(value) != length(year)) {
    stop("`value` and `year` differ in length.", call. = FALSE)
  }
  rows <- year %in% window
  # Each window year exactly once: a duplicate must not stand in for a gap.
  if (anyDuplicated(year[rows]) || !setequal(year[rows], window) ||
      anyNA(value[rows])) {
    stop("Normalization window is incomplete.", call. = FALSE)
  }
  denominator <- mean(value[rows])
  if (!is.finite(denominator) || denominator <= 0) {
    stop("Invalid normalization denominator.", call. = FALSE)
  }
  100 * value / denominator
}

#' Log index: 100 * ln(index / 100), in log points relative to the unit's
#' base mean
#'
#' The index keeps its arithmetic base mean of 100 (`normalize_index()`), as
#' in Born et al. (2019), whose SCM code divides real GDP by its 1995 mean and
#' then takes logs. NA stays NA; a non-positive or infinite index stops.
log_index <- function(index) {
  ok <- is.na(index) | (is.finite(index) & index > 0)
  if (!all(ok)) stop("Log index: non-positive or infinite index values.", call. = FALSE)
  100 * log(index / 100)
}

format_year_set <- function(years) {
  years <- sort(unique(as.integer(years)))
  if (length(years) > 1L && identical(years, seq.int(min(years), max(years)))) {
    paste0(min(years), "-", max(years))
  } else {
    paste(years, collapse = ",")
  }
}
