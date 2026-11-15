##########################################################################
# Permutation inference (in-space placebos) for the SCM_Main analysis.
#
# The test of Abadie, Diamond and Hainmueller (2010, JASA, §3.3, Figures 4-8)
# as applied to West Germany in ADH (2015, AJPS, p. 507 and Figure 5;
# `rep_updated.r`, block "Figure 5"), computed by the package (Synth 1.2-0,
# Synth::synth_mspe_test(); 2026-10-02):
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
#   - check: the ratios, rank and p-value are recomputed from paths.csv and
#     must equal the package's;
#   - `in_plot_filter` marks the units whose pre-period MSPE is at most
#     `inference$plot_filter_pre_mspe_multiple` (5) times West10's (ADH 2010,
#     Figure 6). It enters no p-value. Until 2026-11-15 this script drew the
#     ADH placebo-gap and ratio figures with and without it; the figures are
#     now drawn by 40_outputs.R only (user decision), and the column is kept
#     so the saved tables stay unchanged.
#
# Multiple-outcome runs (estimator "multiout"; since 2026-10-08, user request:
# basic inference for the arm-2 runs) have no package placebo object.
# run_headline.R refits their placebos with fit_multiout(), and the same
# statistic and p-value are computed from paths.csv. Sun et al. (2025, §4.4):
# the permutation "can be applied directly" with multiple outcomes. Tian et
# al. (2026, Online Appendix B.3.3) use a one-sided variant; this script keeps
# the two-sided statistic of the headline, so the runs are comparable.
#
# Applied by default to the estimator selected for each arm
# (35_estimator_selection.R; `selected`; user decision 2026-10-01: inference
# for the selected estimator only); other variants with `checks = "full"`
# can be named.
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
if (!exists("scm_root") || !exists("base_specification")) {
  stop("Source R/00_setup.R and 01_specifications.R before R/30_inference.R.", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

#' The main run and the in-space placebos of a run folder, checked
#'
#' Reads Output/<arm>/<variant>/paths.csv and checks, per outcome: the
#' treated unit once as "main" and every donor once as "in_space", each over
#' the plot years; the period labels of the specification; no missing gaps in
#' the pre- and post-period. First, the run's saved specification must match
#' `spec` (01_ `check_saved_specification()`, since 2026-11-01).
read_run_paths <- function(spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "paths.csv")
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; run its placebo loop first ",
         "(run_headline.R for the headline).", call. = FALSE)
  }
  check_saved_specification(spec)
  x <- utils::read.csv(file)
  label <- paste0(spec$output_dir, "/paths.csv")
  require_columns(x, c("outcome", "run", "treated_unit", "excluded", "year", "treated",
                       "synthetic", "gap", "period"), label)
  x <- x[x$run %in% c("main", "in_space"), , drop = FALSE]
  if (!setequal(unique(x$outcome), spec$outcomes)) {
    stop(label, ": outcomes ", paste(unique(x$outcome), collapse = ", "), ", expected ",
         paste(spec$outcomes, collapse = ", "), ".", call. = FALSE)
  }
  expected_period <- ifelse(x$year %in% spec$fit_years, "pre",
                            ifelse(x$year %in% spec$post_years, "post", NA_character_))
  for (o in spec$outcomes) {
    xo <- x[x$outcome == o, , drop = FALSE]
    lab <- paste0(label, " [", o, "]")
    main_units <- unique(xo$treated_unit[xo$run == "main"])
    placebo_units <- unique(xo$treated_unit[xo$run == "in_space"])
    if (!identical(main_units, spec$treated_unit) || !setequal(placebo_units, spec$donors)) {
      stop(lab, ": main run of ", paste(main_units, collapse = ","), " and placebos of ",
           paste(sort(placebo_units), collapse = ","), "; expected ", spec$treated_unit,
           " and every donor.", call. = FALSE)
    }
    # One row per unit and plot year, no unit or year added or lost.
    assert_panel_coverage(xo, c(spec$treated_unit, spec$donors), spec$plot_years, lab,
                          unit_col = "treated_unit")
  }
  used <- !is.na(expected_period)
  if (any(x$period[used] != expected_period[used]) || any(x$period[!used] %in% c("pre", "post"))) {
    stop(label, ": period labels differ from the specification's fit and post years.",
         call. = FALSE)
  }
  if (anyNA(x$gap[used]) || anyNA(x$synthetic[used])) {
    stop(label, ": missing Synth gaps in the pre- or post-period.", call. = FALSE)
  }
  x$period[!used] <- "other"
  rownames(x) <- NULL
  x
}

#' The package's placebo object of one outcome (Synth::synth_placebos()),
#' after the saved-specification check
read_placebos <- function(spec, outcome) {
  file <- file.path(scm_root, "Output", spec$output_dir, paste0("placebos_", outcome, ".rds"))
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; rerun run_headline.R.", call. = FALSE)
  }
  check_saved_specification(spec)
  p <- readRDS(file)
  if (!inherits(p, "synth_placebos") || any(p$failed) ||
      !setequal(p$donor_names, spec$donors)) {
    stop(file, ": not a complete synth_placebos object for the specification's donors.",
         call. = FALSE)
  }
  p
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
#' The p-value is Synth::synth_mspe_test()'s. The package's MSPE ratios must equal
#' the squared RMSPE ratios recomputed from paths.csv, and its p-value the
#' recomputed rank / N. Multiple-outcome runs (since 2026-10-08) have no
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
      pkg <- Synth::synth_mspe_test(read_placebos(spec, o))
      pkg_ratios <- c(stats::setNames(pkg$mspe_ratio_treated, spec$treated_unit),
                      pkg$mspe_ratios_placebos)
      own <- stats::setNames(r$post_pre_ratio^2, r$unit)[names(pkg_ratios)]
      if (pkg$n_valid_placebos != n - 1L || anyNA(own) ||
          max(abs(pkg_ratios - own) / pmax(1, abs(own))) > 1e-8 ||
          abs(pkg$pvalue - t$ratio_rank / n) > 1e-12) {
        stop(spec$output_dir, " [", o, "]: Synth::synth_mspe_test() differs from the ratios in ",
             "paths.csv.", call. = FALSE)
      }
      p_value <- pkg$pvalue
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

#' West10's numbers equal those run_headline.R wrote to fit.csv
check_against_fit <- function(test, spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "fit.csv")
  if (!file.exists(file)) return(invisible(FALSE))
  fit <- utils::read.csv(file)
  close <- function(a, b) all(abs(a - b) <= 1e-9 * pmax(1, abs(b)))
  f <- fit[match(test$outcome, fit$outcome), ]
  ok <- close(test$rmspe_pre, f$rmspe_pre) && close(test$post_pre_ratio, f$post_pre_ratio) &&
    close(test$mean_post_gap, f$mean_post_gap) &&
    identical(sprintf("%d of %d", test$ratio_rank, test$units), f$west10_ratio_rank)
  if (!ok) stop(spec$output_dir, ": the paths do not reproduce fit.csv.", call. = FALSE)
  invisible(TRUE)
}

#' All permutation results of one run folder
run_permutation_inference <- function(spec) {
  paths <- read_run_paths(spec)
  ratios <- permutation_ratios(paths, spec)
  test <- permutation_test(ratios, spec)
  check_against_fit(test, spec)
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
    assert_outputs_writable(rel)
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
