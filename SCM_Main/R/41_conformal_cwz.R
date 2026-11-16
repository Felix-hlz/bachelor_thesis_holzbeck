##########################################################################
# Conformal inference of Chernozhukov, Wüthrich and Zhu (2021) with the
# authors' package scinference (GitHub kwuthrich/scinference, commit 567c688)
# for the full-path design, with an in-time diagnostic. Under a null for the
# post-period effects the SC estimator (simplex-constrained least squares,
# i.e. the full-path design) is refitted on all periods, and the post-period
# residuals are compared with permutations of all residuals at level
# `inference$conformal_alpha`: a joint test of no effect in any post year
# (moving-block permutations; iid permutations as a check), per-year p-values
# and per-year intervals by test inversion on a grid (outer bounds of the
# accepted set). Not applicable to `blocks3`, which is defined on the
# pre-period only. The package solver is `lsei_type = 2`: its default fails at
# many null values without a check. With T0 + 1 < 1/alpha fit years no single
# year can be rejected, so those intervals are reported as infinite.
#
# Outputs (Output/[vintage_rev2005/]<arm>/<variant>/inference/):
# cwz_conformal.csv (by outcome, run and year), cwz_summary.csv (by outcome
# and run) and the run record. Run from the repository root (default
# `selected`): Rscript SCM_Main/R/41_conformal_cwz.R
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}

cwz_label <- "Chernozhukov-Wuthrich-Zhu conformal inference (scinference)"

#' CWZ inference for one fit, checked against the fit
cwz_inference <- function(fit, spec, run) {
  inf <- spec$inference
  alpha <- inf$conformal_alpha
  label <- paste0(spec$variant_id, " [", fit$outcome, ", ", run, "]")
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

  test <- function(..., theta0 = 0) {
    scinference::scinference(inference_method = "conformal", estimation_method = "sc",
                             alpha = alpha, theta0 = theta0, lsei_type = lsei_type, ...)
  }
  gap <- path$gap[post]
  grid <- round(seq(floor(min(gap) - inf$cwz_grid_margin), ceiling(max(gap) + inf$cwz_grid_margin),
                    by = inf$cwz_grid_step), 8)
  if (!any(grid == 0)) stop(label, ": the grid must contain 0.", call. = FALSE)
  # Joint test (moving blocks) and per-year intervals.
  main <- test(Y1 = Y1, Y0 = Y0, T1 = T1, T0 = T0, permutation_method = "mb",
               ci = TRUE, ci_grid = grid)
  p_iid <- with_seed(test(Y1 = Y1, Y0 = Y0, T1 = T1, T0 = T0, permutation_method = "iid",
                          n_perm = inf$cwz_n_perm)$p_val, seed = spec$seed)
  # Per-year test of no effect in year t (CWZ's pointwise test: fit years
  # plus year t, T1 = 1, null 0).
  p_year <- vapply(seq_len(T1), function(t) {
    rows <- c(seq_len(T0), T0 + t)
    test(Y1 = Y1[rows], Y0 = Y0[rows, , drop = FALSE], T1 = 1L, T0 = T0, theta0 = 0)$p_val
  }, numeric(1L))
  lb <- main$lb
  ub <- main$ub

  finite <- 1 / (T0 + 1) <= alpha
  if (finite && any(lb <= min(grid) | ub >= max(grid))) {
    stop(label, ": an interval reaches the grid limits; raise inference$cwz_grid_margin.",
         call. = FALSE)
  }
  if (!finite) {
    if (any(lb > min(grid) | ub < max(grid))) {
      stop(label, ": expected the whole grid to be accepted with ", T0, " fit years.", call. = FALSE)
    }
    lb[] <- -Inf
    ub[] <- Inf
  }
  reject <- p_year <= alpha

  rows <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, run = run, year = path$year,
    period = path$period, treated = Y1, synthetic = path$synthetic, gap = path$gap,
    cwz_p_year = NA_real_, cwz_lower = NA_real_, cwz_upper = NA_real_, cwz_reject = NA
  )
  rows$cwz_p_year[post] <- p_year
  rows$cwz_lower[post] <- lb
  rows$cwz_upper[post] <- ub
  rows$cwz_reject[post] <- reject
  notes <- if (!finite) {
    sprintf("per-year intervals infinite: smallest per-year p 1/(T0 + 1) = %.3f > alpha", 1 / (T0 + 1))
  }
  summary <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, run = run,
    first_treated_year = spec$treatment_year, method = cwz_label, alpha = alpha,
    T0 = T0, T1 = T1,
    p_joint_mb = main$p_val, p_joint_mb_min = 1 / (T0 + T1),
    p_joint_iid = p_iid, n_perm_iid = inf$cwz_n_perm,
    p_year_min = 1 / (T0 + 1), years_rejected = sum(reject),
    median_interval_width = stats::median(ub - lb),
    mean_post_gap = mean(gap),
    rmspe_pre_fit = fit$rmspe_pre, rmspe_pre_scinference = rmspe_sc,
    max_weight_diff = max(abs(as.numeric(sc_pre$w.hat) - fit$weights$weight)),
    lsei_type = lsei_type,
    grid_lower = min(grid), grid_upper = max(grid), grid_step = inf$cwz_grid_step,
    note = paste(notes, collapse = "; ")
  )
  list(rows = rows, summary = summary)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  targets <- run_targets(if (length(args)) args else "selected")
  out <- list()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    if (!identical(spec$v_selection, "direct")) {
      stop(spec$variant_id, ": CWZ inference with scinference applies to the full-path design ",
           "(direct weights) only.", call. = FALSE)
    }
    in_time <- in_time_specification(spec)
    panel <- load_panel(spec)
    panel_in_time <- load_panel(in_time)
    res <- lapply(spec$outcomes, function(o) {
      fits <- list(main = fit_synth(panel, spec, outcome = o),
                   in_time = fit_synth(panel_in_time, in_time, outcome = o))
      for (f in fits) {
        if (is.null(f$extra$outcome_path_optimum)) {
          stop(spec$variant_id, " [", o, "]: not a full-path design.", call. = FALSE)
        }
      }
      main <- cwz_inference(fits$main, spec, "main")
      it <- cwz_inference(fits$in_time, in_time, "in_time")
      list(rows = rbind(main$rows, it$rows), summary = rbind(main$summary, it$summary))
    })
    bind <- function(part) {
      x <- do.call(rbind, lapply(res, `[[`, part))
      rownames(x) <- NULL
      # The in-time rows carry the in-time specification's variant id; keep
      # the parent variant for the files of this folder.
      x$variant <- spec$variant_id
      x
    }
    rel <- file.path("Output", spec$output_dir, "inference")
    dir <- file.path(scm_root, rel)
    both <- list(rows = bind("rows"), summary = bind("summary"))
    write_csv_file(both$rows, file.path(dir, "cwz_conformal.csv"))
    write_csv_file(both$summary, file.path(dir, "cwz_summary.csv"))
    write_run_record(dir)
    out[[spec$output_dir]] <- cbind(arm = arm, both$summary)
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  print(out[c("arm", "outcome", "run", "T0", "T1", "p_joint_mb", "p_joint_iid", "years_rejected",
              "median_interval_width", "max_weight_diff", "note")], digits = 4, row.names = FALSE)
}
