# The whole analysis in one command (since 2026-11-10; README, "Run order").
#
# Runs every step of the pipeline in order, for one data vintage or for both,
# stops at the first step that fails, and records the time of every step.
#   Rscript SCM_Main/run_all.R            # both vintages: StaLa, then Revision 2005
#   Rscript SCM_Main/run_all.R stala      # the StaLa delivery only (code default)
#   Rscript SCM_Main/run_all.R rev2005    # VGRdL Revision 2005 only (thesis main run)
#   Rscript SCM_Main/run_all.R --from-prepared [stala|rev2005]
#                                         # without the raw data (since 2026-11-14)
# --from-prepared skips the steps that read Data/Raw or Data/External (15_, 16_,
# 18_, 13_ and the seam diagnosis 14_) and starts from the prepared files
# tracked in Data/Prepared; 40_ then reads the saved outputs of 14_ in Output/.
# The Revision-2005 run needs the StaLa run first: it shares the trade shares
# and interest rates prepared by 16_ and 18_, and its overview figure shows
# the StaLa fits of arm 1 (40_).
#
# What runs (per vintage):
#   data        15_ shock countries, 16_ trade exposure and 18_ bond yields
#               (StaLa call only; shared inputs), 13_ panels
#   selection   35_: the headline of each arm by the pre-treatment holdout;
#               its runner-up is the arm-1 complement
#   full runs   run_headline.R and 30_ for the headline (`selected`), its
#               spillover check and rate (`spill_trade`, `rate`), the
#               complement, and the eight arm-2 multiple-outcome designs
#   checks      14_ seam diagnosis (StaLa only), 41_ conformal inference,
#               42_, 44_, 45_ holdouts and multiple-outcome diagnostics,
#               run_robustness.R, 48_ backdated fits (46_, the arm-2
#               comparison tables, retired 2026-11-15: 40_ writes them)
#   outputs     40_ figures and tables for the thesis
# No variant is run on a design that the selection did not pick (user decision
# 2026-11-10); the complement gets its own full run only.
#
# Parallel placebos of the V-search designs: environment variable SCM_WORKERS
# (00_ `parallel_lapply()`, default 6).
# Times: Output/run_all_times.csv (StaLa) and
# Output/vintage_rev2005/run_all_times.csv, one row per step.

# +-1 SD band of the pre-treatment gap in the path figures of 40_ (Born et
# al. 2019); set to FALSE to draw the figures without it (2026-11-15).
sd_band <- TRUE
Sys.setenv(SCM_SD_BAND = sd_band)

args <- commandArgs(trailingOnly = TRUE)
from_prepared <- "--from-prepared" %in% args
args <- setdiff(args, "--from-prepared")
vintages <- if (length(args)) args else c("stala", "rev2005")
if (length(args) > 1L || !all(vintages %in% c("stala", "rev2005"))) {
  stop("Usage: Rscript SCM_Main/run_all.R [--from-prepared] [stala|rev2005]", call. = FALSE)
}
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
scm_main <- dirname(normalizePath(script))
# Every step is called from the repository root, as its header documents.
setwd(dirname(scm_main))
rscript <- file.path(R.home("bin"), "Rscript")

multiple_outcome <- c("new_assets_branch:mo_concat", "new_assets_branch:mo_avg", "mo_combined",
                      "mo_concat_plus_gdp", "mo_avg_plus_gdp", "mo_combined_plus_gdp",
                      "mo_concat_1970", "mo_avg_1970")
full_runs <- c("selected", "spill_trade", "rate", "complement", multiple_outcome)

#' The steps of one vintage: script (relative to SCM_Main) and its arguments
steps_of <- function(vintage) {
  stala <- vintage == "stala"
  raw <- !from_prepared
  Filter(Negate(is.null), list(
    if (raw) list("R/15_shock_countries.R"),
    if (raw && stala) list("R/16_trade_exposure.R"),
    if (raw && stala) list("R/18_prepare_bond_yields.R"),
    if (raw) list("R/13_build_panel.R"),
    list("R/35_estimator_selection.R"),
    list("run_headline.R", full_runs),
    list("R/30_inference.R", full_runs),
    if (raw && stala) list("R/14_seam_diagnosis.R"),
    list("R/41_conformal_cwz.R"),
    list("R/42_mo_holdout.R"),
    list("R/44_spill_trade_holdout.R"),
    list("R/45_mo_diagnostics.R"),
    list("run_robustness.R"),
    list("R/48_backdate.R"),
    list("R/40_outputs.R")
  ))
}

run_vintage <- function(vintage) {
  if (vintage == "stala") Sys.unsetenv("SCM_TREATED_VINTAGE") else Sys.setenv(SCM_TREATED_VINTAGE = vintage)
  out_dir <- file.path(scm_main, "Output")
  if (vintage != "stala") out_dir <- file.path(out_dir, paste0("vintage_", vintage))
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  times_file <- file.path(out_dir, "run_all_times.csv")
  times <- NULL
  for (step in steps_of(vintage)) {
    step_args <- if (length(step) > 1L) step[[2L]] else character()
    message(sprintf("\n=== %s | %s %s | %s", vintage, step[[1L]], paste(step_args, collapse = " "),
                    format(Sys.time(), "%Y-%m-%d %H:%M:%S")))
    start <- Sys.time()
    status <- system2(rscript, c(shQuote(file.path(basename(scm_main), step[[1L]])), step_args))
    end <- Sys.time()
    times <- rbind(times, data.frame(
      vintage = vintage, step = step[[1L]], arguments = paste(step_args, collapse = " "),
      start = format(start, "%Y-%m-%d %H:%M:%S"), end = format(end, "%Y-%m-%d %H:%M:%S"),
      minutes = round(as.numeric(difftime(end, start, units = "mins")), 2), exit_status = status))
    utils::write.csv(times, times_file, row.names = FALSE)
    if (status != 0L) stop(vintage, ": ", step[[1L]], " failed (exit status ", status, ").", call. = FALSE)
  }
  message(sprintf("\n%s: all steps done in %.1f minutes; times in %s", vintage, sum(times$minutes),
                  times_file))
  invisible(times)
}

for (vintage in vintages) run_vintage(vintage)
