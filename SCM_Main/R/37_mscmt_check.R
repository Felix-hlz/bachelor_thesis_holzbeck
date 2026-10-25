##########################################################################
# Optimality check of the main fit with MSCMT (Becker and Klößner 2018).
#
# Synth's one-stage V search (`v_selection = "one_stage"`, the `blocks`
# designs) is a nested problem: an inner quadratic program for W given V and
# an outer, nonconvex search over V for the smallest pre-period outcome MSPE.
# Synth's local optimizers can stop above the optimum or report a W that does
# not solve the inner problem (Becker and Klößner 2018; Kaul et al. 2022, fn.
# 13); in this project the in-space placebos of `blocks3` stop at different
# solutions depending on the donor column order (36_placebo_check.R,
# 2026-10-02). Abadie (2021, fn. 7) asks researchers to show that results are
# not overly sensitive to the choice of V.
#
# This script applies MSCMT::improveSynth() (MSCMT 1.4.4) to West10's main fit
# of each outcome: it re-solves the inner problem exactly for Synth's V
# (wnnls) and searches V globally (differential evolution, DEoptC, with its
# check of the outcome-only lower bound). A check only; nothing here enters
# the estimates or the test (user decision 2026-10-02: main fit only, no
# placebos).
#
# Decision rule (fixed before the first run, user decision 2026-10-02):
#   - no material improvement: the main fit is at the optimum MSCMT finds,
#     reported as such;
#   - material improvement of the main fit: `blocks3` is not computed
#     reliably by Synth, and `full_path` becomes the arm-1 headline (option A),
#     `blocks3` robustness. "Material" = MSCMT's pre-RMSPE is lower than
#     Synth's by more than `fit_equivalence_tolerance`, the tolerance within
#     which the project treats two fits as equivalent: relative 1e-4 until
#     2026-10-05 (named `selection_tie_tolerance` until then), 1% since then
#     (user decision 2026-10-05, the same threshold as the selection's ties
#     and reliability step).
# MSCMT's own flags (relative MSPE tolerance 1e-5) are reported as well.
#
# Three solutions are compared (added after the first run, 2026-10-02,
# because improveSynth() reports two separate results): Synth's (V, W); the
# exact W for Synth's V (`exact_inner_w()`, MSCMT's WNNLS, cross-checked against
# MSCMT's wnnls loss), which separates solver precision in the inner problem
# from the V search; and MSCMT's V* with W*(V*) from its global V search. The
# rule is evaluated for both (`inner_below_tolerance`,
# `outer_below_tolerance`); which one triggers it is reported, the decision
# itself is the user's.
#
# Outcome of the first run (user decision 2026-10-02): the rule, proposed by
# the assistant, was judged too strict and not applied. It was triggered only
# by the inner precision (-0.07% pre-RMSPE, post gap -1.74% vs -1.77%), and
# MSCMT's global V search found no better V; `blocks3` stays the headline with
# Synth's results, and the thesis reports that MSCMT gave very comparable
# results.
#
# Only designs with a one-stage V search are checked: the direct weights have
# no V, and improveSynth() checks the one-stage problem, not cross-validation.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   mscmt_check.csv      one row per outcome: pre-RMSPE, post-period results
#                        and weight shift of the three solutions, flags
#   mscmt_weights.csv    donor weights of both solutions
#   mscmt_v.csv          predictor weights V of both solutions
#   mscmt_check_log.txt  improveSynth()'s printed report
#
# Run from the repository root after 35_estimator_selection.R, with the
# variant ids as arguments (default: `selected`; designs without a V search
# are skipped with a message):
#   Rscript SCM_Main/R/37_mscmt_check.R
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/37_mscmt_check.R.",
       call. = FALSE)
}
check_packages("MSCMT")

#' Exact W for a given V (the inner problem)
#'
#' Synth's W-step: predictors scaled by their standard deviation over all
#' units, W minimizing (X1 - X0 W)' V (X1 - X0 W) over the simplex. Solved
#' with the active-set solver MSCMT uses in improveSynth() (Hanson and
#' Haskell's WNNLS, `MSCMT:::wnnls()`, not exported): min ||A w - b||^2 s.t.
#' sum(w) = 1, w >= 0, with A = V^(1/2) X0 and b = V^(1/2) X1. An
#' interior-point solver (LowRankQP) stopped measurably above this optimum
#' here (2026-10-02), so it is not used for this check.
exact_inner_w <- function(dataprep, v) {
  Xu <- cbind(dataprep$X0, dataprep$X1)
  Xs <- Xu / apply(Xu, 1L, stats::sd)
  sv <- sqrt(as.numeric(v) / sum(v))
  A <- sv * Xs[, -ncol(Xs), drop = FALSE]
  b <- sv * Xs[, ncol(Xs)]
  sol <- MSCMT:::wnnls(A = A, B = b, E = matrix(1, 1L, ncol(A)), F = 1, verbose = FALSE)
  if (isTRUE(sol$error)) stop("WNNLS failed for the inner problem.", call. = FALSE)
  as.numeric(sol$x)
}

#' MSCMT::improveSynth() on West10's main fit of one outcome
mscmt_check <- function(spec, panel, outcome) {
  fit <- fit_synth(panel, spec, outcome = outcome)
  dp <- fit$extra$dataprep_main
  so <- fit$extra$synth_main
  # improveSynth()'s printed report is kept for the log file.
  out <- with_seed(seed = spec$seed, {
    log <- utils::capture.output(
      res <- MSCMT::improveSynth(so, dp, seed = spec$seed, verbose = TRUE)
    )
    list(improved = res, log = log)
  })
  improved <- out$improved
  log <- out$log
  # Three solutions: Synth's (V, W); the exact W for Synth's V (inner problem
  # solved exactly); MSCMT's V* and W*(V*) (global V search).
  w_synth <- as.numeric(so$solution.w)
  w_exact <- exact_inner_w(dp, so$solution.v)
  w_mscmt <- as.numeric(improved$solution.w)
  for (w in list(w_exact, w_mscmt)) {
    if (any(w < -1e-8) || abs(sum(w) - 1) > 1e-6) {
      stop(spec$variant_id, " [", outcome, "]: weights violate the simplex constraints.",
           call. = FALSE)
    }
  }
  # Paths over the plot years; pre = fit years, post = post years.
  pre <- fit$path$period == "pre"
  post <- fit$path$period == "post"
  summary_of <- function(w) {
    synthetic <- as.numeric(dp$Y0plot %*% w)
    gap <- as.numeric(dp$Y1plot) - synthetic
    c(rmspe_pre = rmspe(gap[pre]), rmspe_post = rmspe(gap[post]),
      mean_post_gap = mean(gap[post]),
      mean_post_gap_pct = mean(relative_gap_percent(gap[post], synthetic[post],
                                                    spec$outcome_definition$scale)))
  }
  s <- summary_of(w_synth)
  e <- summary_of(w_exact)
  m <- summary_of(w_mscmt)
  if (abs(s[["rmspe_pre"]] - fit$rmspe_pre) > 1e-10 * max(1, fit$rmspe_pre)) {
    stop(spec$variant_id, " [", outcome, "]: Synth path does not reproduce the fit.", call. = FALSE)
  }
  # Cross-check: the WNNLS solution reproduces MSCMT's exact inner loss
  # (wnnls), and MSCMT's reported loss its own W.
  if (abs(e[["rmspe_pre"]]^2 / improved$new.loss.v - 1) > 1e-6 ||
      abs(m[["rmspe_pre"]]^2 / as.numeric(improved$loss.v) - 1) > 1e-6) {
    stop(spec$variant_id, " [", outcome, "]: exact inner solution or MSCMT loss not reproduced.",
         call. = FALSE)
  }
  rel_inner <- e[["rmspe_pre"]] / s[["rmspe_pre"]] - 1
  rel_outer <- m[["rmspe_pre"]] / min(s[["rmspe_pre"]], e[["rmspe_pre"]]) - 1
  tol <- fit_equivalence_tolerance
  row <- data.frame(
    variant = spec$variant_id, outcome = outcome,
    rmspe_pre_synth = s[["rmspe_pre"]], rmspe_pre_exact_w = e[["rmspe_pre"]],
    rmspe_pre_mscmt = m[["rmspe_pre"]],
    # Relative pre-RMSPE change: exact W for Synth's V against Synth's W
    # (inner problem); MSCMT's V search against the better of the two (outer).
    rel_change_inner = rel_inner, rel_change_outer = rel_outer,
    # MSCMT's own flags (relative tolerance 1e-5 on the losses).
    synth_w_infeasible = (as.numeric(so$loss.w) - improved$new.loss.w) / improved$new.loss.w > 1e-5,
    mscmt_v_better = (min(as.numeric(so$loss.v), improved$new.loss.v) -
                        as.numeric(improved$loss.v)) / as.numeric(improved$loss.v) > 1e-5,
    mean_post_gap_pct_synth = s[["mean_post_gap_pct"]],
    mean_post_gap_pct_exact_w = e[["mean_post_gap_pct"]],
    mean_post_gap_pct_mscmt = m[["mean_post_gap_pct"]],
    mean_post_gap_synth = s[["mean_post_gap"]], mean_post_gap_exact_w = e[["mean_post_gap"]],
    mean_post_gap_mscmt = m[["mean_post_gap"]], gap_unit = gap_unit(spec),
    post_pre_ratio_synth = s[["rmspe_post"]] / s[["rmspe_pre"]],
    post_pre_ratio_exact_w = e[["rmspe_post"]] / e[["rmspe_pre"]],
    post_pre_ratio_mscmt = m[["rmspe_post"]] / m[["rmspe_pre"]],
    weight_shift_exact_w = sum(abs(w_exact - w_synth)) / 2,
    weight_shift_mscmt = sum(abs(w_mscmt - w_synth)) / 2,
    # Decision rule (header): more than `fit_equivalence_tolerance` lower.
    inner_below_tolerance = rel_inner < -tol,
    outer_below_tolerance = rel_outer < -tol
  )
  weights <- data.frame(variant = spec$variant_id, outcome = outcome, unit = fit$weights$unit,
                        weight_synth = w_synth, weight_exact_w = w_exact, weight_mscmt = w_mscmt)
  v <- data.frame(variant = spec$variant_id, outcome = outcome,
                  predictor = rownames(dp$X1),
                  v_synth = as.numeric(so$solution.v), v_mscmt = as.numeric(improved$solution.v))
  list(row = row, weights = weights, v = v, log = log)
}

if (sys.nframe() == 0L) {
  targets <- run_targets(commandArgs(trailingOnly = TRUE))
  rows <- list()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    if (!identical(spec$v_selection, "one_stage")) {
      message(arm, " / ", v, ": skipped (v_selection \"", spec$v_selection,
              "\"; the check applies to one-stage V searches).")
      next
    }
    panel <- load_panel(spec)
    res <- lapply(spec$outcomes, function(o) mscmt_check(spec, panel, o))
    bind <- function(part) {
      out <- do.call(rbind, lapply(res, `[[`, part))
      rownames(out) <- NULL
      out
    }
    rel <- file.path("Output", spec$output_dir, "inference")
    dir <- file.path(scm_root, rel)
    assert_outputs_writable(rel)
    write_csv_file(bind("row"), file.path(dir, "mscmt_check.csv"))
    write_csv_file(bind("weights"), file.path(dir, "mscmt_weights.csv"))
    write_csv_file(bind("v"), file.path(dir, "mscmt_v.csv"))
    log_file <- file.path(dir, "mscmt_check_log.txt")
    assert_writable_target(log_file)
    writeLines(unlist(lapply(seq_along(res), function(i) {
      c(paste0("== ", spec$output_dir, " [", spec$outcomes[i], "]"), res[[i]]$log, "")
    })), log_file)
    write_run_record(dir)
    rows[[spec$output_dir]] <- cbind(arm = arm, bind("row"))
  }
  if (length(rows)) {
    rows <- do.call(rbind, rows)
    rownames(rows) <- NULL
    print(rows[c("arm", "variant", "outcome", "rmspe_pre_synth", "rmspe_pre_exact_w",
                 "rmspe_pre_mscmt", "rel_change_inner", "rel_change_outer",
                 "synth_w_infeasible", "mscmt_v_better", "mean_post_gap_pct_synth",
                 "mean_post_gap_pct_exact_w", "mean_post_gap_pct_mscmt", "weight_shift_exact_w",
                 "weight_shift_mscmt", "inner_below_tolerance", "outer_below_tolerance")],
          digits = 6, row.names = FALSE)
  }
}
