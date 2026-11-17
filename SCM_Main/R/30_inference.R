##########################################################################
# Permutation inference with in-space placebos (ADH 2010, §3.3; ADH 2015,
# p. 507 and Fig. 5), from the placebo fits that run_headline.R saved;
# nothing is refitted here.
#   - Every donor in turn is treated, with the other donors and West10 as its
#     pool. The statistic is each unit's post/pre MSPE ratio, reported as the
#     RMSPE ratio, which ranks the units identically.
#   - The p-value is the share of all units whose ratio is at least West10's
#     (rank / units, ties against West10), as Synth::synth_mspe_test()'s; the
#     same test for the multiple-outcome runs (Sun et al. 2025, §4.4). The
#     smallest attainable p is 1/17 in arm 1 and 1/9 in arm 2. No pre-fit
#     filter enters it.
#
# Outputs (Output/[vintage_rev2005/]<arm>/<variant>/inference/):
# permutation_ratios.csv (one row per outcome and unit), permutation_test.csv
# (one row per outcome) and the run record. Run from the repository root
# after run_headline.R, with the variant ids as arguments (default `selected`):
#   Rscript SCM_Main/R/30_inference.R selected spill_trade
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}

#' The main run and the in-space placebos of a run folder (paths.csv), after
#' checking that the run's saved specification matches `spec` (01_
#' `check_saved_specification()`)
read_run_paths <- function(spec) {
  check_saved_specification(spec)
  x <- utils::read.csv(file.path(scm_root, "Output", spec$output_dir, "paths.csv"))
  x[x$run %in% c("main", "in_space"), , drop = FALSE]
}

#' Post/pre RMSPE ratio of every unit, by outcome, from paths.csv
#'
#' `ratio_rank` is 1 for the largest ratio; with ties a unit gets the lowest
#' position of its group (rank = number of units with a ratio at least as
#' large), so the p-value counts ties against the treated unit. Every unit
#' needs one complete path and a finite ratio, so that rank / units is the
#' permutation p-value.
permutation_ratios <- function(paths, spec) {
  out <- list()
  for (o in spec$outcomes) {
    x <- paths[paths$outcome == o, , drop = FALSE]
    units <- c(spec$treated_unit, sort(spec$donors))
    r <- do.call(rbind, lapply(units, function(u) {
      y <- x[x$treated_unit == u, , drop = FALSE]
      if (!setequal(y$year, spec$plot_years) || anyDuplicated(y$year)) {
        stop(spec$variant_id, " [", o, "]: no complete path for ", u, " in paths.csv.", call. = FALSE)
      }
      pre <- y$period == "pre"
      post <- y$period == "post"
      data.frame(unit = u, rmspe_pre = rmspe(y$gap[pre]), rmspe_post = rmspe(y$gap[post]),
                 mean_post_gap = mean(y$gap[post]),
                 mean_post_gap_pct_of_synthetic = mean(relative_gap_percent(
                   y$gap[post], y$synthetic[post], spec$outcome_definition$scale)))
    }))
    r$post_pre_ratio <- r$rmspe_post / r$rmspe_pre
    if (!all(is.finite(r$post_pre_ratio))) {
      stop(spec$variant_id, " [", o, "]: undefined post/pre RMSPE ratio.", call. = FALSE)
    }
    r$ratio_rank <- rank(-r$post_pre_ratio, ties.method = "max")
    out[[o]] <- cbind(outcome = o, is_treated = r$unit == spec$treated_unit, r)
  }
  stack_rows(out)
}

#' West10's statistic, rank and permutation p-value (rank / units), by outcome
permutation_test <- function(ratios, spec) {
  stack_rows(lapply(spec$outcomes, function(o) {
    r <- ratios[ratios$outcome == o, ]
    t <- r[r$is_treated, ]
    data.frame(
      variant = spec$variant_id, outcome = o, units = nrow(r),
      rmspe_pre = t$rmspe_pre, rmspe_post = t$rmspe_post, post_pre_ratio = t$post_pre_ratio,
      mean_post_gap = t$mean_post_gap,
      mean_post_gap_pct_of_synthetic = t$mean_post_gap_pct_of_synthetic,
      ratio_rank = t$ratio_rank, p_value = t$ratio_rank / nrow(r)
    )
  }))
}

# ---------------------------------------------------------------------------
# Script mode: the selected estimator of each arm (or the named variants)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  targets <- run_targets(commandArgs(trailingOnly = TRUE))
  tests <- list()
  skipped <- character()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    if (!identical(spec$checks, "full")) {
      stop(v, " has no placebo runs (checks = \"", spec$checks, "\").", call. = FALSE)
    }
    if (!file.exists(file.path(scm_root, "Output", spec$output_dir, "paths.csv"))) {
      skipped <- c(skipped, spec$output_dir)
      next
    }
    ratios <- permutation_ratios(read_run_paths(spec), spec)
    test <- permutation_test(ratios, spec)
    dir <- file.path(scm_root, "Output", spec$output_dir, "inference")
    write_csv_file(ratios, file.path(dir, "permutation_ratios.csv"))
    write_csv_file(test, file.path(dir, "permutation_test.csv"))
    write_run_record(dir)
    tests[[spec$output_dir]] <- cbind(arm = arm, test)
  }
  if (length(skipped)) {
    message("Skipped (no paths.csv yet; run run_headline.R first): ",
            paste(skipped, collapse = ", "))
  }
  print(stack_rows(tests)[c("arm", "variant", "outcome", "units", "rmspe_pre", "post_pre_ratio",
                            "mean_post_gap_pct_of_synthetic", "ratio_rank", "p_value")],
        digits = 4, row.names = FALSE)
}
