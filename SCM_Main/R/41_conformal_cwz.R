##########################################################################
# Conformal inference of Chernozhukov, Wüthrich and Zhu (2021) with the
# authors' package scinference (GitHub kwuthrich/scinference, commit 567c688)
# for the full-path design. Under the null of no effect in any post year the
# SC estimator (simplex-constrained least squares, i.e. the full-path design)
# is refitted on all periods, and the post-period residuals are compared with
# moving-block permutations of all residuals (joint test). The per-year test
# of no effect in year t does the same on the fit years plus year t; it
# rejects at level `inference$conformal_alpha`. scinference's SC estimator
# does not reproduce `blocks3`. The package solver is `lsei_type = 2`: its
# default fails at many null values without a check.
#
# Outputs (Output/[vintage_rev2005/]<arm>/<variant>/inference/):
# cwz_conformal.csv (by outcome and year), cwz_summary.csv (by outcome) and
# the run record. Run from the repository root (default `selected`):
# Rscript SCM_Main/R/41_conformal_cwz.R
##########################################################################

if (sys.nframe() == 0L) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_modules("01_specifications.R", "20_est_synth.R")
}

#' CWZ inference for one fit, checked against the fit
cwz_inference <- function(fit, spec) {
  inf <- spec$inference
  alpha <- inf$conformal_alpha
  label <- paste0(spec$variant_id, " [", fit$outcome, "]")
  path <- fit$path
  pre <- path$period == "pre"
  post <- path$period == "post"
  T0 <- sum(pre)
  T1 <- sum(post)
  Y1 <- path$treated
  Y0 <- fit$extra$dataprep_main$Y0plot

  lsei_type <- inf$cwz_lsei_type

  # The package's own estimator on the fit years reproduces the fit.
  sc_pre <- scinference:::sc(Y1[pre], Y0[pre, , drop = FALSE], lsei_type)
  rmspe_sc <- rmspe(sc_pre$u.hat)
  if (abs(rmspe_sc - fit$rmspe_pre) > 1e-3 * fit$rmspe_pre) {
    stop(label, ": scinference's SC estimator on the fit years does not reproduce the fit ",
         "(pre-RMSPE ", signif(rmspe_sc, 6), " vs ", signif(fit$rmspe_pre, 6), ").", call. = FALSE)
  }

  test <- function(...) {
    scinference::scinference(inference_method = "conformal", estimation_method = "sc",
                             alpha = alpha, theta0 = 0, lsei_type = lsei_type, ...)
  }
  # Joint test (moving blocks).
  p_joint <- test(Y1 = Y1, Y0 = Y0, T1 = T1, T0 = T0, permutation_method = "mb")$p_val
  # Per-year test of no effect in year t (CWZ's pointwise test: fit years
  # plus year t, T1 = 1).
  p_year <- vapply(seq_len(T1), function(t) {
    rows <- c(seq_len(T0), T0 + t)
    test(Y1 = Y1[rows], Y0 = Y0[rows, , drop = FALSE], T1 = 1L, T0 = T0)$p_val
  }, numeric(1L))
  reject <- p_year <= alpha

  rows <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, year = path$year,
    period = path$period, treated = Y1, synthetic = path$synthetic, gap = path$gap,
    cwz_p_year = NA_real_, cwz_reject = NA
  )
  rows$cwz_p_year[post] <- p_year
  rows$cwz_reject[post] <- reject
  summary <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome,
    first_treated_year = spec$treatment_year, alpha = alpha,
    T0 = T0, T1 = T1,
    p_joint_mb = p_joint, p_joint_mb_min = 1 / (T0 + T1),
    p_year_min = 1 / (T0 + 1), years_rejected = sum(reject),
    mean_post_gap = mean(path$gap[post]),
    rmspe_pre_fit = fit$rmspe_pre, rmspe_pre_scinference = rmspe_sc,
    max_weight_diff = max(abs(as.numeric(sc_pre$w.hat) - fit$weights$weight))
  )
  list(rows = rows, summary = summary)
}

if (sys.nframe() == 0L) {
  targets <- run_targets(commandArgs(trailingOnly = TRUE))
  out <- list()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    if (!identical(spec$v_selection, "direct")) {
      stop(spec$variant_id, ": CWZ inference with scinference applies to the full-path design ",
           "(direct weights) only.", call. = FALSE)
    }
    panel <- load_panel(spec)
    res <- lapply(spec$outcomes, function(o) cwz_inference(fit_synth(panel, spec, outcome = o), spec))
    rows <- stack_rows(lapply(res, `[[`, "rows"))
    summary <- stack_rows(lapply(res, `[[`, "summary"))
    dir <- file.path(scm_root, "Output", spec$output_dir, "inference")
    write_csv_file(rows, file.path(dir, "cwz_conformal.csv"))
    write_csv_file(summary, file.path(dir, "cwz_summary.csv"))
    write_run_record(dir)
    out[[spec$output_dir]] <- cbind(arm = arm, summary)
  }
  out <- stack_rows(out)
  print(out[c("arm", "outcome", "T0", "T1", "p_joint_mb", "years_rejected", "max_weight_diff")],
        digits = 4, row.names = FALSE)
}
