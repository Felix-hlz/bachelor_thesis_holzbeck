##########################################################################
# Permutation inference (in-space placebos) for the SCM_Main analysis.
#
# The test of Abadie, Diamond and Hainmueller (2010, JASA, §3.3, Figures 4-8)
# as applied to West Germany in ADH (2015, AJPS, p. 507 and Figure 5;
# `rep_updated.r`, block "Figure 5"), computed by the package (Synth 1.2-0,
# Synth::synth_mspe_test()):
#   - every donor in turn is treated, with the other donors and West10 as its
#     donor pool (ADH include West Germany among the placebo donors); the fits
#     are run by Synth::synth_placebos() in run_headline.R and saved in
#     placebos_<outcome>.rds and paths.csv, so nothing is refitted here;
#   - the test statistic of each unit is the ratio of its post- to its
#     pre-treatment MSPE (ADH 2010; Synth::synth_mspe_test()). Tables and figures
#     report the RMSPE ratio of ADH (2015), its square root, which ranks the
#     units identically;
#   - the p-value is Synth::synth_mspe_test()'s: the share of all units, West10
#     included, whose ratio is at least as large as West10's (rank / N with
#     rank 1 = largest, ties counted against West10). It uses **all** units:
#     run_headline.R stops if a placebo refit fails, and no pre-fit filter
#     enters the p-value (README §4). With N units the smallest attainable
#     p-value is 1/N: 1/17 in arm 1, 1/9 in arm 2;
#   - the reported ratios and rank are computed from paths.csv;
#   - `in_plot_filter` marks the units whose pre-period MSPE is at most
#     `inference$plot_filter_pre_mspe_multiple` (5) times West10's (ADH 2010,
#     Figure 6). It is reported in the tables and enters no p-value.
#
# Multiple-outcome runs (estimator "multiout") have no package placebo object.
# run_headline.R refits their placebos with fit_multiout(), and the same
# statistic and p-value are computed from paths.csv. Sun et al. (2025, §4.4):
# the permutation "can be applied directly" with multiple outcomes. Tian et
# al. (2026, Online Appendix B.3.3) use a one-sided variant; this script keeps
# the two-sided statistic of the headline, so the runs are comparable.
#
# Applied by default to the estimator selected for each arm
# (35_estimator_selection.R; `selected`); other variants with
# `checks = "full"` can be named.
#
# Inputs of a run folder: placebos_<outcome>.rds (class synth_placebos) and
# the long path table paths.csv (columns outcome, run, treated_unit,
# excluded, year, treated, synthetic, gap, period); only the runs "main" and
# "in_space" enter.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   permutation_ratios.csv   one row per outcome and unit
#   permutation_test.csv     one row per outcome: West10's ratio, rank and
#                            p-value
#   input_manifest.csv, session_info.txt            run record
#
# Run from the repository root after run_headline.R (a few seconds), with the
# variant ids as arguments (default: `selected`; a variant whose paths.csv
# does not exist yet is skipped with a message):
#   Rscript SCM_Main/R/30_inference.R
#   Rscript SCM_Main/R/30_inference.R spill_trade
#   Rscript SCM_Main/R/30_inference.R complement      # the selection's runner-up (arm 1)
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

#' The main run and the in-space placebos of a run folder
#'
#' Reads Output/<arm>/<variant>/paths.csv after checking that the run's saved
#' specification matches `spec` (01_ `check_saved_specification()`). Years
#' outside the fit and post years are labelled "other".
read_run_paths <- function(spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "paths.csv")
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; run its placebo loop first ",
         "(run_headline.R for the headline).", call. = FALSE)
  }
  check_saved_specification(spec)
  x <- utils::read.csv(file)
  x <- x[x$run %in% c("main", "in_space"), , drop = FALSE]
  x$period[!x$year %in% c(spec$fit_years, spec$post_years)] <- "other"
  rownames(x) <- NULL
  x
}

#' The package's placebo object of one outcome (Synth::synth_placebos()); the
#' saved specification is checked once per run folder in `read_run_paths()`
read_placebos <- function(spec, outcome) {
  file <- file.path(scm_root, "Output", spec$output_dir, paste0("placebos_", outcome, ".rds"))
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; rerun run_headline.R.", call. = FALSE)
  }
  readRDS(file)
}

# ---------------------------------------------------------------------------
# Test
# ---------------------------------------------------------------------------

#' Post/pre RMSPE ratio of every unit, by outcome, from paths.csv
#'
#' `ratio_rank` is 1 for the largest ratio; with ties a unit gets the lowest
#' position of its group (rank = number of units with a ratio at least as
#' large), so the p-value counts ties against the treated unit.
permutation_ratios <- function(paths, spec) {
  multiple <- spec$inference$plot_filter_pre_mspe_multiple
  out <- list()
  for (o in spec$outcomes) {
    x <- paths[paths$outcome == o, , drop = FALSE]
    units <- c(spec$treated_unit, sort(spec$donors))
    r <- do.call(rbind, lapply(units, function(u) {
      y <- x[x$treated_unit == u, , drop = FALSE]
      pre <- y$period == "pre"
      post <- y$period == "post"
      data.frame(unit = u, rmspe_pre = rmspe(y$gap[pre]), rmspe_post = rmspe(y$gap[post]),
                 mean_post_gap = mean(y$gap[post]),
                 mean_post_gap_pct_of_synthetic = mean(relative_gap_percent(
                   y$gap[post], y$synthetic[post], spec$outcome_definition$scale)))
    }))
    r$post_pre_ratio <- r$rmspe_post / r$rmspe_pre
    r$ratio_rank <- rank(-r$post_pre_ratio, ties.method = "max")
    r$pre_mspe_multiple_of_treated <- r$rmspe_pre^2 / r$rmspe_pre[r$unit == spec$treated_unit]^2
    r$in_plot_filter <- r$pre_mspe_multiple_of_treated <= multiple
    out[[o]] <- cbind(outcome = o, is_treated = r$unit == spec$treated_unit, r)
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  assert_unique_keys(out, c("outcome", "unit"), "permutation ratios")
  out
}

#' West10's statistic, rank and the package's permutation p-value, by outcome
#'
#' The p-value is Synth::synth_mspe_test()'s. Multiple-outcome runs have no
#' package placebo object: the same statistic and p-value (rank / N) are
#' computed from paths.csv only.
permutation_test <- function(ratios, spec) {
  out <- do.call(rbind, lapply(spec$outcomes, function(o) {
    r <- ratios[ratios$outcome == o, ]
    t <- r[r$is_treated, ]
    n <- nrow(r)
    if (identical(spec$estimator, "multiout")) {
      p_value <- t$ratio_rank / n
      statistic <- paste("post/pre MSPE ratio (ADH 2010), from paths.csv (multiple-outcome SCM,",
                         "no package placebo object); RMSPE ratio reported")
    } else {
      p_value <- Synth::synth_mspe_test(read_placebos(spec, o))$pvalue
      statistic <- "post/pre MSPE ratio (Synth::synth_mspe_test); RMSPE ratio reported"
    }
    data.frame(
      variant = spec$variant_id, outcome = o,
      statistic = statistic,
      units = n,
      rmspe_pre = t$rmspe_pre, rmspe_post = t$rmspe_post, post_pre_ratio = t$post_pre_ratio,
      mean_post_gap = t$mean_post_gap, gap_unit = gap_unit(spec),
      mean_post_gap_pct_of_synthetic = t$mean_post_gap_pct_of_synthetic,
      ratio_rank = t$ratio_rank,
      p_value = p_value,
      p_value_smallest_attainable = 1 / n,
      units_in_plot_filter = sum(r$in_plot_filter),
      post_years = format_year_set(spec$post_years)
    )
  }))
  rownames(out) <- NULL
  out
}

#' All permutation results of one run folder
run_permutation_inference <- function(spec) {
  paths <- read_run_paths(spec)
  ratios <- permutation_ratios(paths, spec)
  test <- permutation_test(ratios, spec)
  list(paths = paths, ratios = ratios, test = test)
}

# ---------------------------------------------------------------------------
# Script mode: the selected estimator of each arm (or the named variants)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  targets <- run_targets(commandArgs(trailingOnly = TRUE), allow_base = TRUE)
  tests <- list()
  skipped <- character()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v, base = if (is.na(targets$base[k])) NULL else targets$base[k])
    if (!identical(spec$checks, "full")) {
      stop(v, " has no placebo runs (checks = \"", spec$checks, "\").", call. = FALSE)
    }
    if (!file.exists(file.path(scm_root, "Output", spec$output_dir, "paths.csv"))) {
      skipped <- c(skipped, spec$output_dir)
      next
    }
    res <- run_permutation_inference(spec)
    rel <- file.path("Output", spec$output_dir, "inference")
    dir <- file.path(scm_root, rel)
    write_csv_file(res$ratios, file.path(dir, "permutation_ratios.csv"))
    write_csv_file(res$test, file.path(dir, "permutation_test.csv"))
    write_run_record(dir)
    tests[[spec$output_dir]] <- cbind(arm = arm, res$test)
  }
  if (length(skipped)) {
    message("Skipped (no paths.csv yet; run run_headline.R first): ",
            paste(skipped, collapse = ", "))
  }
  tests <- do.call(rbind, tests)
  rownames(tests) <- NULL
  print(tests[c("arm", "variant", "outcome", "units", "rmspe_pre", "post_pre_ratio",
                "mean_post_gap_pct_of_synthetic", "ratio_rank", "p_value",
                "units_in_plot_filter")], digits = 4, row.names = FALSE)
}
