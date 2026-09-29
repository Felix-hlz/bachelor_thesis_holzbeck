# Pre-treatment holdout check of candidate headline specifications (user
# request 2026-09-28; project_context.md, 2026-09-28).
#
# Question: which combination of V selection and outcome representation
# predicts West10's own pre-treatment outcomes best when every part of the
# procedure (predictors, V and W) uses only the years before a cutoff?
#
# DESIGN, FIXED BEFORE THE FIRST RUN (2026-09-28):
#   - Panel: the baseline panel (index base 1976-1978, each unit's own mean =
#     100). The base lies inside every fold's fit window, so no held-out year
#     enters any unit's scale.
#   - Folds: fit window = start year to cutoff - 1; held-out years = cutoff to
#     1989. Cutoffs: arm 1 1980, 1985; arm 2 1983, 1985. A full-sample fit
#     (cutoff 1990) gives in-sample fit, covariate balance and, for the record
#     only, post-treatment gaps; post-treatment gaps are NOT a selection
#     criterion.
#   - Candidates (V selection / outcome representation):
#       multi_avg          one-stage V (ADH 2015 fn. 17); index averaged over
#                          5-year blocks aligned at 1970, 1975, ... (arm 1
#                          1970-74, 75-79, 80-84, 85-89; arm 2 1976-79, 80-84,
#                          85-89), truncated at the cutoff; a final block of
#                          one year is merged into the previous block
#       full_path          one-stage V; every fit year of the index
#       single_avg         one-stage V; one index average over the fit window
#       cv_single_avg      ADH cross-validation as in the current baseline:
#                          training window start-1978 (arm 1) / start-1981
#                          (arm 2), validation window from there to cutoff - 1
#                          (run only if the validation window has >= 3 years)
#       multi_avg_noinv,   as multi_avg / full_path without the ADH investment
#       full_path_noinv    ratio covariate
#   - Covariates, identical for all candidates within a fold: gdp, trade and
#     infrate averaged over the fit window; industry over the fit window from
#     1971; schooling at the last two five-yearly observations before the
#     cutoff; invest70 (the 1970s ratio, stored on the 1980 row), which ends
#     before every cutoff. (The final specification's covariate windows are a
#     separate choice; this check compares outcome representations and V
#     selection under a common covariate rule.) Under cv_single_avg the
#     training stage uses these rules on the training window and the main
#     stage on the validation window, as in the ADH procedure.
#   - Primary criterion: RMSPE over the held-out years (index points; common
#     scale because all candidates share the base), averaged over folds.
#     Secondary: fit-window RMSPE, donor-weight stability (share of weight that
#     moves between a fold and the full sample), covariate balance in the full
#     sample.
#
# RERUN 2026-09-28 (user request), design unchanged: after the first run,
# fit_synth() gained optimxmethod = "All" (Synth's default optimizer had
# stopped early in some full-path fits) and robust regression weights (the
# one failed fit was a regression-weight error, not a Synth failure). The
# first run's results are recorded in project_context.md (2026-09-28).
# SECOND RERUN 2026-09-28 (registry restructure, design unchanged): full-path
# candidates use the headline's outcome-path V (fit_synth() stops if a fit
# misses the attainable optimum); averages use one-stage V through all optimx
# methods; cross-validation uses the predecessor's optimizer settings.
# `outcome_blocks()` now lives in 01_specifications.R (same rule).
# THIRD RERUN 2026-09-28 (user decision, design unchanged): the analytic
# outcome-path V is dropped. All one-stage candidates use Synth's numerical V
# search with its default optimizer; every candidate uses the ipop settings of
# rep_updated.r (the baseline `optimizer`). `rmspe_fit_optimum` reports the
# attainable full-path fit; nothing stops if it is missed.
#
# Estimation uses fit_synth() (20_est_synth.R) unchanged; this script only
# builds the run specifications. It writes to Output/diagnostics/holdout/:
#   holdout_fits.csv       one row per arm, outcome, cutoff and candidate
#   holdout_summary.csv    per arm, outcome and candidate: mean held-out RMSPE,
#                          full-sample fit, weight stability, covariate balance
#   holdout_weights.csv    donor weights of every fit
#   holdout_paths.csv      treated, synthetic and gap by year of every fit
#   Figures/holdout_rmspe.{pdf,png}
#
# Run from the repository root:
#   Rscript SCM_Main/R/34_holdout_check.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/34_holdout_check.R.",
       call. = FALSE)
}

holdout_cutoffs <- list(gfcf_total = c(1980L, 1985L), new_assets_branch = c(1983L, 1985L))
holdout_training_end <- c(gfcf_total = 1978L, new_assets_branch = 1981L)
holdout_candidates <- c("multi_avg", "full_path", "single_avg", "cv_single_avg",
                        "multi_avg_noinv", "full_path_noinv")

#' The last two five-yearly schooling observations up to `last`
schooling_years <- function(last) utils::tail(seq.int(1960L, last, by = 5L), 2L)

#' Covariates of one stage whose predictor window is `window`
covariate_stage <- function(window, invest = TRUE) {
  list(
    regular = c("gdp", "trade", "infrate"),
    special = c(list(special("industry", window[window >= 1971L]),
                     special("schooling", schooling_years(max(window)))),
                if (invest) list(special("invest70", 1980L))),
    predictor_years = as.integer(window)
  )
}

#' Synth stages of one candidate for fit window `fit`; NULL if not feasible
candidate_stages <- function(candidate, fit, outcome_var, training_end) {
  invest <- !grepl("_noinv$", candidate)
  one_stage <- function(outcome_special, outcome_regular = FALSE) {
    st <- covariate_stage(fit, invest)
    if (outcome_regular) st$regular <- c(outcome_var, st$regular)
    st$special <- c(outcome_special, st$special)
    st$optimize_years <- as.integer(fit)
    list(main = st)
  }
  switch(
    sub("_noinv$", "", candidate),
    multi_avg = one_stage(lapply(outcome_blocks(fit), function(b) special(outcome_var, b))),
    full_path = one_stage(lapply(fit, function(y) special(outcome_var, y))),
    single_avg = one_stage(list(), outcome_regular = TRUE),
    cv_single_avg = {
      training <- seq.int(min(fit), training_end)
      validation <- setdiff(fit, training)
      if (length(validation) < 3L) return(NULL)
      tr <- covariate_stage(training, invest)
      tr$regular <- c(outcome_var, tr$regular)
      tr$optimize_years <- as.integer(validation)
      mn <- covariate_stage(validation, invest)
      mn$regular <- c(outcome_var, mn$regular)
      mn$optimize_years <- as.integer(fit)
      list(training = tr, main = mn)
    }
  )
}

#' Run specification of one fold: fit window start to cutoff - 1
holdout_specification <- function(base_spec, cutoff, stages, candidate) {
  s <- base_spec
  s$variant_id <- paste0("holdout_", candidate, "_", cutoff)
  s$run_type <- "holdout"
  # V as in the registry forms, with the baseline optimizer settings.
  s$v_selection <- if (!is.null(stages$training)) "cross_validation" else "one_stage"
  s$stages <- stages
  s$treatment_year <- cutoff
  s$last_pre_year <- cutoff - 1L
  s$fit_years <- seq.int(s$start_year, cutoff - 1L)
  s$post_years <- if (cutoff >= reunification_year) {
    seq.int(cutoff, s$post_end)
  } else {
    seq.int(cutoff, reunification_year - 1L)
  }
  s$plot_years <- seq.int(s$start_year, max(s$post_years))
  s$anticipation_years_reported <- integer()
  s$in_time <- NULL
  if (!all(s$normalization_years %in% s$fit_years)) {
    stop(s$variant_id, ": the normalization base must lie inside the fit window.", call. = FALSE)
  }
  s
}

#' Mean absolute standardized covariate imbalance (non-outcome predictors)
covariate_imbalance <- function(fit, outcome_var) {
  dp <- fit$extra$dataprep_main
  rows <- !grepl(outcome_var, rownames(dp$X1), fixed = TRUE)
  x1 <- dp$X1[rows, 1L]
  x0w <- as.numeric(dp$X0[rows, , drop = FALSE] %*% fit$extra$synth_main$solution.w)
  sds <- apply(cbind(dp$X1[rows, , drop = FALSE], dp$X0[rows, , drop = FALSE]), 1L, stats::sd)
  mean(abs(x1 - x0w) / sds)
}

#' Run all folds and candidates; returns the tables
run_holdout_check <- function() {
  fit_rows <- w_rows <- path_rows <- list()
  for (arm in names(arms)) {
    base_spec <- baseline_specification(arm)
    panel <- load_panel(base_spec)
    outcome_var <- base_spec$outcome_definition$variable
    for (o in base_spec$outcomes) {
      for (cutoff in c(holdout_cutoffs[[arm]], reunification_year)) {
        fit_years <- seq.int(base_spec$start_year, cutoff - 1L)
        for (candidate in holdout_candidates) {
          stages <- candidate_stages(candidate, fit_years, outcome_var,
                                     holdout_training_end[[arm]])
          if (is.null(stages)) next
          spec <- holdout_specification(base_spec, cutoff, stages, candidate)
          key <- data.frame(arm = arm, outcome = o, cutoff = cutoff, candidate = candidate,
                            fold = if (cutoff < reunification_year) "holdout" else "full_sample")
          f <- tryCatch(fit_synth(panel, spec, outcome = o), error = function(e) e)
          if (inherits(f, "error")) {
            fit_rows[[length(fit_rows) + 1L]] <- cbind(key, data.frame(error = conditionMessage(f)))
            message("FAILED: ", paste(unlist(key), collapse = " / "), ": ", conditionMessage(f))
            next
          }
          v_outcome <- sum(f$extra$v$v_weight[grepl(outcome_var, f$extra$v$predictor, fixed = TRUE)])
          top <- f$weights[order(-f$weights$weight), ][1:4, ]
          fit_rows[[length(fit_rows) + 1L]] <- cbind(key, data.frame(
            error = NA_character_,
            n_predictors = nrow(f$extra$v),
            rmspe_fit = f$rmspe_pre,
            # Attainable fit-window RMSPE of the full outcome path (full-path candidates).
            rmspe_fit_optimum = f$extra$outcome_path_optimum_rmspe,
            rmspe_holdout = if (cutoff < reunification_year) f$rmspe_post else NA_real_,
            post_mean_gap_index_points = if (cutoff >= reunification_year) f$extra$post_mean_gap else NA_real_,
            post_mean_gap_pct = if (cutoff >= reunification_year) f$extra$post_mean_relative_gap_percent else NA_real_,
            v_outcome_predictors = v_outcome,
            covariate_imbalance = covariate_imbalance(f, outcome_var),
            top_weights = paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
          ))
          w_rows[[length(w_rows) + 1L]] <- cbind(key, f$weights)
          path_rows[[length(path_rows) + 1L]] <- cbind(key, f$path)
        }
      }
    }
  }
  bind <- function(x) {
    cols <- unique(unlist(lapply(x, names)))
    out <- do.call(rbind, lapply(x, function(r) { r[setdiff(cols, names(r))] <- NA; r[cols] }))
    rownames(out) <- NULL
    out
  }
  fits <- bind(fit_rows)
  weights <- bind(w_rows)
  paths <- bind(path_rows)
  assert_unique_keys(fits, c("arm", "outcome", "cutoff", "candidate"), "holdout fits")
  assert_unique_keys(weights, c("arm", "outcome", "cutoff", "candidate", "unit"), "holdout weights")

  # Summary per arm, outcome and candidate.
  groups <- unique(fits[c("arm", "outcome", "candidate")])
  summary <- do.call(rbind, lapply(seq_len(nrow(groups)), function(i) {
    g <- groups[i, ]
    x <- fits[fits$arm == g$arm & fits$outcome == g$outcome & fits$candidate == g$candidate, ]
    full <- x[x$fold == "full_sample", ]
    w <- weights[weights$arm == g$arm & weights$outcome == g$outcome &
                   weights$candidate == g$candidate, ]
    w_full <- w[w$cutoff == reunification_year, ]
    shifts <- vapply(setdiff(unique(w$cutoff), reunification_year), function(k) {
      wk <- w[w$cutoff == k, ]
      sum(abs(wk$weight - w_full$weight[match(wk$unit, w_full$unit)])) / 2
    }, numeric(1L))
    cbind(g, data.frame(
      holdout_folds = sum(x$fold == "holdout" & is.na(x$error)),
      mean_rmspe_holdout = mean(x$rmspe_holdout[x$fold == "holdout"], na.rm = TRUE),
      max_rmspe_holdout = suppressWarnings(max(x$rmspe_holdout[x$fold == "holdout"], na.rm = TRUE)),
      rmspe_fit_full_sample = if (nrow(full)) full$rmspe_fit else NA_real_,
      covariate_imbalance_full_sample = if (nrow(full)) full$covariate_imbalance else NA_real_,
      mean_weight_shift_fold_vs_full = if (length(shifts) && nrow(w_full)) mean(shifts) else NA_real_,
      v_outcome_full_sample = if (nrow(full)) full$v_outcome_predictors else NA_real_,
      post_mean_gap_pct_full_sample = if (nrow(full)) full$post_mean_gap_pct else NA_real_
    ))
  }))
  list(fits = fits, summary = summary, weights = weights, paths = paths)
}

#' Held-out RMSPE by candidate, one panel per arm and outcome
draw_holdout_rmspe <- function(fits) {
  x <- fits[fits$fold == "holdout" & is.na(fits$error), ]
  groups <- unique(x[c("arm", "outcome")])
  old <- graphics::par(mfrow = c(1L, nrow(groups)), mar = c(8, 4, 3, 1), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  for (i in seq_len(nrow(groups))) {
    g <- x[x$arm == groups$arm[i] & x$outcome == groups$outcome[i], ]
    pos <- match(g$candidate, holdout_candidates)
    cutoffs <- sort(unique(g$cutoff))
    graphics::plot(pos, g$rmspe_holdout, xaxt = "n", xlab = "", xlim = c(0.5, length(holdout_candidates) + 0.5),
                   ylim = c(0, max(g$rmspe_holdout)), pch = c(16, 1)[match(g$cutoff, cutoffs)],
                   ylab = "held-out RMSPE (index points)",
                   main = paste(groups$arm[i], groups$outcome[i], sep = "\n"), cex.main = 0.85)
    graphics::axis(1, at = seq_along(holdout_candidates), labels = holdout_candidates, las = 2,
                   cex.axis = 0.75)
    means <- tapply(g$rmspe_holdout, g$candidate, mean)
    graphics::points(match(names(means), holdout_candidates), means, pch = 4, cex = 1.6, lwd = 2)
    graphics::legend("topleft", legend = c(paste("cutoff", cutoffs), "mean"),
                     pch = c(16, 1, 4)[seq_len(length(cutoffs) + 1L)], cex = 0.65, bg = "white")
  }
  graphics::mtext("Pre-treatment holdout: RMSPE over the held-out years before 1990 (base 1976-1978)",
                  outer = TRUE, cex = 0.8)
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, "Output", "diagnostics", "holdout")
  assert_outputs_writable(file.path("Output", "diagnostics", "holdout"))
  res <- run_holdout_check()
  write_csv_file(res$fits, file.path(dir, "holdout_fits.csv"))
  write_csv_file(res$summary, file.path(dir, "holdout_summary.csv"))
  write_csv_file(res$weights, file.path(dir, "holdout_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "holdout_paths.csv"))
  files <- file.path(dir, "Figures", paste0("holdout_rmspe", c(".png", ".pdf")))
  for (f in files) assert_writable_target(f)
  dir.create(file.path(dir, "Figures"), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(files[1], width = 15, height = 4.8, units = "in", res = 200)
  tryCatch(draw_holdout_rmspe(res$fits), finally = grDevices::dev.off())
  grDevices::pdf(files[2], width = 15, height = 4.8)
  tryCatch(draw_holdout_rmspe(res$fits), finally = grDevices::dev.off())
  print(res$summary, digits = 3, row.names = FALSE)
}
