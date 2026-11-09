##########################################################################
# Check of the package's in-space placebos against the project's own loop.
#
# run_headline.R runs the in-space placebos with Synth::synth_placebos()
# (Synth 1.2-0), and 30_inference.R takes the p-value from
# Synth::synth_mspe_test(). This script refits every placebo with the project's
# fit_synth() (20_est_synth.R), the loop run_headline.R used before
# 2026-10-02: each donor treated in turn, the other donors and West10 as its
# donor pool in ascending id order, the same Synth::synth() arguments. The
# two routes differ only in the column order of the donor pool (the package
# puts West10 into the placebo donor's column), so their fits should agree up
# to the optimizer's numerical tolerance. A check only; nothing here enters
# the estimates or the test. For one-stage V designs both routes use the
# multiple-start V search since 2026-10-12 (20_ `multistart_placebos()` in
# run_headline.R, `fit_synth()` here), so the check shows whether the column
# order still matters after the restarts.
# Since 2026-11-07 a design can have a fixed donor order (01_
# `design_donor_orders`; the Revision-2005 `blocks3`). Then both routes use
# it: the package route runs on the dataprep object in that order
# (run_headline.R), and fit_synth() puts West10 where the placebo unit stands
# in it (20_ `donor_search_order()`), the column the package swaps it into.
#
# Per outcome and placebo: pre-RMSPE and post/pre RMSPE ratio of both routes,
# the largest absolute gap difference over the plot years, and West10's rank
# and p-value under both routes.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   placebo_engine_check.csv   one row per outcome and placebo unit
#   placebo_engine_test.csv    one row per outcome: West10's rank and p-value
#                              under both routes
#
# Run from the repository root after run_headline.R and 30_inference.R, with
# the variant ids as arguments (default: `selected`). Runtime as the
# placebo part of run_headline.R (about 10 minutes for an arm-1 `blocks`
# design, seconds under direct weights):
#   Rscript SCM_Main/R/36_placebo_check.R
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R", "30_inference.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("read_placebos")) {
  stop("Source R/00_setup.R, 01_, 13_, 20_est_synth.R and 30_inference.R before ",
       "R/36_placebo_check.R.", call. = FALSE)
}

#' Both routes for every placebo of one outcome
placebo_engine_check <- function(spec, panel, outcome) {
  paths <- read_run_paths(spec)
  paths <- paths[paths$outcome == outcome, , drop = FALSE]
  pkg <- read_placebos(spec, outcome)
  units <- c(spec$treated_unit, sort(spec$donors))
  rows <- lapply(units, function(u) {
    p <- paths[paths$treated_unit == u, , drop = FALSE]
    p <- p[order(p$year), ]
    own <- if (u == spec$treated_unit) {
      fit_synth(panel, spec, outcome = outcome)
    } else {
      fit_synth(panel, spec, treated = u, donors = setdiff(units, u), outcome = outcome)
    }
    if (!identical(own$path$year, p$year)) stop(u, ": plot years differ.", call. = FALSE)
    pre <- p$period == "pre"
    post <- p$period == "post"
    data.frame(
      outcome = outcome, unit = u, is_treated = u == spec$treated_unit,
      rmspe_pre_package = rmspe(p$gap[pre]), rmspe_pre_own = own$rmspe_pre,
      ratio_package = rmspe(p$gap[post]) / rmspe(p$gap[pre]),
      ratio_own = own$extra$rmspe_ratio,
      max_abs_gap_diff = max(abs(p$gap - own$path$gap))
    )
  })
  out <- do.call(rbind, rows)
  out$rmspe_pre_rel_diff <- out$rmspe_pre_own / out$rmspe_pre_package - 1
  out$ratio_rel_diff <- out$ratio_own / out$ratio_package - 1
  out
}

#' West10's rank and p-value under both routes
engine_test <- function(check, spec) {
  do.call(rbind, lapply(split(check, check$outcome), function(x) {
    n <- nrow(x)
    rank_of <- function(r) sum(r >= r[x$is_treated])
    data.frame(
      variant = spec$variant_id, outcome = x$outcome[1L], units = n,
      rank_package = rank_of(x$ratio_package), p_value_package = rank_of(x$ratio_package) / n,
      rank_own = rank_of(x$ratio_own), p_value_own = rank_of(x$ratio_own) / n,
      max_abs_gap_diff = max(x$max_abs_gap_diff),
      max_abs_rmspe_pre_rel_diff = max(abs(x$rmspe_pre_rel_diff)),
      max_abs_ratio_rel_diff = max(abs(x$ratio_rel_diff))
    )
  }))
}

if (sys.nframe() == 0L) {
  targets <- run_targets(commandArgs(trailingOnly = TRUE))
  tests <- list()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    panel <- load_panel(spec)
    check <- do.call(rbind, lapply(spec$outcomes, function(o) {
      placebo_engine_check(spec, panel, o)
    }))
    rownames(check) <- NULL
    test <- engine_test(check, spec)
    rownames(test) <- NULL
    rel <- file.path("Output", spec$output_dir, "inference")
    assert_outputs_writable(rel)
    write_csv_file(check, file.path(scm_root, rel, "placebo_engine_check.csv"))
    write_csv_file(test, file.path(scm_root, rel, "placebo_engine_test.csv"))
    tests[[spec$output_dir]] <- cbind(arm = arm, test)
  }
  tests <- do.call(rbind, tests)
  rownames(tests) <- NULL
  print(tests, digits = 4, row.names = FALSE)
}
