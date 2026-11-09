# Setup for the SCM_Main analysis: paths, packages, seed and shared helpers.
#
# Every other module assumes this file was sourced first. It reads no data and
# writes no output; its only side effects are options, the library path, the
# RNG kind and the seed. Designs and variants live in `01_specifications.R`, not here.
#
# Source it from the repository root, from SCM_Main or from a script inside
# SCM_Main (e.g. `Rscript SCM_Main/run_all.R`):
#   source("SCM_Main/R/00_setup.R")
#
# See README.md §7 (code structure) and §8 (validation).

options(stringsAsFactors = FALSE, scipen = 999)

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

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
project_root <- dirname(scm_root)

# Read-only inputs. The functions only build paths; they never create folders.
# With `check = FALSE` (the input registry below) the file need not exist yet:
# its existence is checked when a loader reads it (`input_file()`), so the
# estimation scripts run from the prepared panels without the raw data.
raw_path <- function(..., check = TRUE) {
  path <- file.path(scm_root, "Data", "Raw", ...)
  if (check && !file.exists(path)) stop("Missing raw input: ", path, call. = FALSE)
  path
}
external_path <- function(..., check = TRUE) {
  path <- file.path(scm_root, "Data", "External", ...)
  if (check && !file.exists(path)) stop("Missing external input: ", path, call. = FALSE)
  path
}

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
# Input registry (read-only; README §6)
# ---------------------------------------------------------------------------

# Core inputs of the main design. The registry only records the paths; nothing
# is read or checked here. Loaders get a path through `input_file()`, which
# stops if the file is missing, so data preparation needs the raw files while
# estimation from the prepared panels does not.
input_files <- c(
  stala_invest_real_1970_1990 = raw_path("VGRdL", "StaLa BaWu", "Investitionen", "BAI_NAnl_kon.xls", check = FALSE),
  stala_invest_nominal_1970_1990 = raw_path("VGRdL", "StaLa BaWu", "Investitionen", "BAI_NAnl_jew.xls", check = FALSE),
  stala_invest_1991_2002 = raw_path("VGRdL", "StaLa BaWu", "Investitionen", "TabellenteilR1B3_BS2004.xlsx", check = FALSE),
  stala_invest_1991_2002_text = raw_path("VGRdL", "StaLa BaWu", "Investitionen", "TextteilR1B3_BS2004.xlsx", check = FALSE),
  stala_gdp_nominal_1970_1990 = raw_path("VGRdL", "StaLa BaWu", "BIP", "BIP_BWS_jew.xls", check = FALSE),
  stala_gdp_pc_nominal_1970_1990 = raw_path("VGRdL", "StaLa BaWu", "BIP", "BIP_jew_pro_Kopf.xls", check = FALSE),
  stala_gdp_pc_real_1970_1990 = raw_path("VGRdL", "StaLa BaWu", "BIP", "BIP_kon_pro_Kopf.xls", check = FALSE),
  stala_gdp_1991_2002 = raw_path("VGRdL", "StaLa BaWu", "BIP", "TabellenteilR1B1_BS_2004.xlsx", check = FALSE),
  vgrdl_rev2005_r1b1 = raw_path("VGRdL", "Revision 2005", "vgrdl_r1b1_bs2010_0.xlsx", check = FALSE),
  vgrdl_rev2005_r1b3 = raw_path("VGRdL", "Revision 2005", "vgrdl_r1b3_bs2010_0.xlsx", check = FALSE),
  vgrdl_rev2005_r3b1 = raw_path("VGRdL", "Revision 2005", "vgrdl_r3b1_bs2006.xlsx", check = FALSE),
  oecd_sna93 = raw_path("OECD", "OECD SNA93.csv", check = FALSE),
  oecd_stan08bis = raw_path("OECD", "OECD,DF_STAN08BIS,,filtered,2026-09-17 10-56-21.csv", check = FALSE),
  imf_banking_crises = raw_path("IMF", "SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx", check = FALSE),
  cepii_tradhist = raw_path("CEPII", "TRADHIST_v4.dta", check = FALSE),
  adh_covariates = external_path("Abadie et al 2015", "repgermany_updated.dta", check = FALSE),
  # Investment covariate: long-term interest rates (user decision 2026-10-05;
  # SOURCES.md §3.9), read by 18_prepare_bond_yields.R. The AMECO real GDP
  # (AMECO6.CSV) and unemployment (AMECO1.CSV) inputs of 19_prepare_ameco_macro.R
  # were unregistered when that script was removed (2026-10-06, user decision).
  oecd_eo119_long_term_rates = raw_path("Bond Yields",
                                        "OECD.ECO.MAD,DSD_EO@DF_EO,1.5,filtered,2026-10-04 15-59-02.csv",
                                        check = FALSE),
  ameco_long_term_rates = raw_path("Bond Yields", "ameco0_csv", "AMECO13.CSV", check = FALSE)
  )

# Optional inputs (README §6): Tian et al.'s data, used only to prepare the
# outcomes of the variant `mo_tian` (13_ `build_tian_outcomes()`). Existence is
# checked only when a module asks for one via `optional_input()`, so a missing
# optional file does not block runs that do not need it.
optional_input_files <- c(
  tian_all = file.path(scm_root, "Data", "External", "Tian et al 2026", "Data_Germany", "all.xlsx"),
  tian_repgermany = file.path(scm_root, "Data", "External", "Tian et al 2026", "Data_Germany",
                              "repgermany.csv")
)

#' Path of a core input; stops if the name is unknown or the file is missing
input_file <- function(name) {
  if (!name %in% names(input_files)) stop("Unknown input: ", name, call. = FALSE)
  path <- input_files[[name]]
  if (!file.exists(path)) stop("Missing input: ", path, call. = FALSE)
  path
}

optional_input <- function(name) {
  if (!name %in% names(optional_input_files)) {
    stop("Unknown optional input: ", name, call. = FALSE)
  }
  path <- optional_input_files[[name]]
  if (!file.exists(path)) stop("Missing optional input: ", path, call. = FALSE)
  path
}

# ---------------------------------------------------------------------------
# Packages (README §3)
# ---------------------------------------------------------------------------

# Use the project renv library when renv is not already active (the project
# .Rprofile activates it only when R starts in the repository root). Nothing is
# installed or upgraded here.
if (!nzchar(Sys.getenv("RENV_PROJECT"))) {
  renv_lib <- file.path(
    project_root, "renv", "library", "windows",
    paste0("R-", R.version$major, ".", sub("\\..*$", "", R.version$minor)),
    R.version$platform
  )
  if (dir.exists(renv_lib)) {
    .libPaths(c(renv_lib, .libPaths()))
  } else {
    warning("Project renv library not found (", renv_lib, "); using the default library.",
            call. = FALSE)
  }
  rm(renv_lib)
}

# Core estimators: Synth (classic SCM), augsynth (conformal inference, multiple
# outcomes). Readers: readxl (StaLa, VGRdL, IMF), foreign (ADH .dta). optimx and
# kernlab are Synth's optimizers; rgenoud runs Synth's genoud search, part of
# every one-stage V search (20_ `multistart_synth()`), so a missing package
# stops here instead of every genoud run failing. These are checked when this
# file is sourced.
required_packages <- c("Synth", "augsynth", "readxl", "foreign", "optimx", "kernlab", "rgenoud")

# Optional packages, checked by the module that uses them, e.g.
# `check_packages("synthdid")` at the top of 23_est_sdid.R (appendix only).
# LowRankQP is the solver of the authors' penalized SC code (22_est_psc.R)
# and of the exact outcome-path optimum, a diagnostic in 20_est_synth.R.
# quadprog was the solver of Tian et al.'s multiple-outcome code in
# 21_est_mult_outcomes.R until 2026-10-05 (now augsynth); it stays declared as
# the solver behind scinference's lsei_type 2 (limSolve, 41_conformal_cwz.R).
# haven reads the Stata 13+ TRADHIST file in the standalone 16_trade_exposure.R
# (foreign reads only up to Stata 12).
# scinference (Wüthrich; GitHub kwuthrich/scinference, commit 567c688, pinned
# in renv.lock) runs the conformal inference of Chernozhukov, Wüthrich and Zhu
# (2021) for the full-path design in 41_conformal_cwz.R.
# ggplot2 draws the thesis figures in 40_outputs.R (user request 2026-10-26:
# ggplot2 only; already in renv.lock as a dependency of augsynth).
optional_packages <- c("synthdid", "LowRankQP", "quadprog", "haven", "scinference", "ggplot2")
# Both lists are also declared in _dependencies.R so that renv detects them.

check_packages <- function(packages = required_packages) {
  missing <- packages[!vapply(packages, requireNamespace, logical(1L), quietly = TRUE)]
  if (length(missing)) {
    stop("Missing installed package(s): ", paste(missing, collapse = ", "),
         ". Restore the project renv environment before running.", call. = FALSE)
  }
  invisible(TRUE)
}
check_packages()
# Synth 1.2-0 (GitHub j-hai/Synth, pinned in renv.lock: commit b3e2eaa of
# 2026-10-04; commit 7ad2c8f from 2026-10-02) provides Synth::synth_placebos()
# and Synth::synth_mspe_test() for the in-space placebos (named
# generate_placebos() and mspe_test() before b3e2eaa). synth(), dataprep() and
# synth.tab() give results identical to the CRAN release 1.1-10 (checked
# 2026-10-02) and to 7ad2c8f (checked 2026-10-04).
if (utils::packageVersion("Synth") < "1.2.0" ||
    !"synth_placebos" %in% getNamespaceExports("Synth")) {
  stop("Synth 1.2-0 with synth_placebos() is needed (renv.lock: GitHub j-hai/Synth, ",
       "commit b3e2eaa); run renv::restore().", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Seed
# ---------------------------------------------------------------------------

# One project seed. The RNG
# kind is fixed explicitly so that results do not depend on R's defaults.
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

#check whether dataset contains all required columns
require_columns <- function(x, required, label) {
  missing <- setdiff(required, names(x))
  if (length(missing)) {
    stop(label, " is missing columns: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  invisible(TRUE)
}

# Validate columns: check existence, then reject if any key values are missing or any keys are
# duplicates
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
#' This function checks whether the panel is analysis-ready
assert_panel_coverage <- function(x, units, years, label,
                                  unit_col = "unit", year_col = "year") {
  assert_unique_keys(x, c(unit_col, year_col), label)
  # find units that shouldn't be there
  extra_units <- setdiff(unique(x[[unit_col]]), units)
  # check whether years are missing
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
  # count NAs
  bad <- vapply(cols, function(col) sum(is.na(x[[col]][rows])), integer(1L))
  if (any(bad > 0L)) {
    stop(label, ": missing values in ", format_year_set(years), ": ",
         paste0(names(bad)[bad > 0L], " (", bad[bad > 0L], ")", collapse = ", "),
         call. = FALSE)
  }
  invisible(TRUE)
}

# Avoid silent mislabeling of weights to the wrong controls
#' Control ids strictly ascending before `Synth::dataprep()`
#'
#' `synth::dataprep()` labels the columns of X0/Y0 by sorted id; unsorted
#' `controls.identifier` silently mislabels donors (README §9, pitfall 9).
assert_ascending_controls <- function(ids, label = "controls.identifier") {
  if (anyNA(ids) || is.unsorted(ids, strictly = TRUE)) {
    stop(label, " must be strictly ascending without NA.", call. = FALSE)
  }
  invisible(TRUE)
}

#' The synthetic path equals `Y0 %*% w`
assert_synth_path <- function(Y0, w, synthetic, label, tol = 1e-8) {
  implied <- as.numeric(Y0 %*% as.numeric(w))
  if (length(implied) != length(synthetic) ||
      max(abs(implied - as.numeric(synthetic))) > tol) {
    stop(label, ": synthetic path differs from Y0 %*% w.", call. = FALSE)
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
  # Duplicate column names would be renamed silently on reading (e.g. treated.1).
  if (anyDuplicated(names(x))) {
    stop(basename(path), ": duplicate column names: ",
         paste(unique(names(x)[duplicated(names(x))]), collapse = ", "), call. = FALSE)
  }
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

#' Stop before writing anything if an existing output file is locked
#'
#' On Windows a file open in another program (typically a PDF in a viewer)
#' cannot be overwritten. Checking first stops the run before it leaves outputs
#' from two different runs side by side. The probe opens each file for update
#' and closes it without writing. Targets are folders (checked recursively) or
#' single files.
assert_outputs_writable <- function(targets = c("Output", file.path("Data", "Prepared"))) {
  targets <- file.path(scm_root, targets)
  existing <- c(unlist(lapply(targets[dir.exists(targets)], list.files,
                              recursive = TRUE, full.names = TRUE)),
                targets[file.exists(targets) & !dir.exists(targets)])
  writable <- vapply(existing, function(path) {
    con <- tryCatch(suppressWarnings(file(path, open = "r+b")), error = function(e) NULL)
    if (is.null(con)) return(FALSE)
    close(con)
    TRUE
  }, logical(1L))
  if (!all(writable)) {
    message("Output files open in another program:\n  ",
            paste(sub(paste0(scm_root, "/"), "", existing[!writable], fixed = TRUE),
                  collapse = "\n  "))
    stop(sum(!writable), " output file(s) are open in another program and cannot be ",
         "overwritten (listed above). Close them and rerun; nothing has been written.",
         call. = FALSE)
  }
  invisible(TRUE)
}

#' The prepared inputs in Data/Prepared (panels, prepared CSVs), named
#' "prepared:<file>". Fingerprinted in every run record since 2026-10-21
#' (static code review): the estimation reads these files, not the raw ones,
#' so two runs on different prepared panels must not share a manifest.
prepared_input_files <- function() {
  dir <- file.path(scm_root, "Data", "Prepared")
  rel <- list.files(dir, recursive = TRUE)
  # Since 2026-11-04: the prepared files of another treated vintage
  # (Data/Prepared/vintage_<v>/, 01_ `prepared_root()`) are not inputs of this
  # run, so the default run's manifest lists exactly the files it did before.
  own <- if (exists("prepared_root", mode = "function")) prepared_root() else character()
  other <- grepl("^vintage_[^/]+/", rel)
  if (length(own)) other <- other & !startsWith(rel, paste0(own, "/"))
  rel <- rel[!other]
  stats::setNames(file.path(dir, rel), paste0("prepared:", rel))
}

#' MD5 checksums of the raw inputs and the prepared files (README §8)
#'
#' Covers the core inputs, any optional input present on disk and, since
#' 2026-10-21, every file in Data/Prepared.
#' Records: which datasets were used, whether files were changed
input_manifest <- function(files = c(input_files,
                                      optional_input_files[file.exists(optional_input_files)],
                                      prepared_input_files())) {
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

# Root Mean Square Prediction Error; Key metric for fit-evaluation
rmspe <- function(x) sqrt(mean(x^2))

#' Rescale a series so that its mean over `window` equals 100
#' Make sure "window" refers to the pre-treatment period!
#' The window is the part's pre-treatment period, so no treated-period
#' information enters any unit's scale.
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

#' Log index (since 2026-10-24, user decision): 100 * ln(index / 100), in log
#' points relative to the unit's base mean
#'
#' The index keeps its arithmetic base mean of 100 (`normalize_index()`), as
#' in Born et al. (2019), whose SCM code divides real GDP by its 1995 mean and
#' then takes logs. NA stays NA; a non-positive or infinite index stops.
log_index <- function(index) {
  ok <- is.na(index) | (is.finite(index) & index > 0)
  if (!all(ok)) stop("Log index: non-positive or infinite index values.", call. = FALSE)
  100 * log(index / 100)
}

#' Back-transformation of a log index to the index (base mean = 100)
index_from_log <- function(log_index) 100 * exp(log_index / 100)

format_year_set <- function(years) {
  years <- sort(unique(as.integer(years)))
  if (length(years) > 1L && identical(years, seq.int(min(years), max(years)))) {
    paste0(min(years), "-", max(years))
  } else {
    paste(years, collapse = ",")
  }
}
