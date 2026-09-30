# The headline synthetic control of both arms, step by step (README §2).
#
# This script shows the route from specification to result for the headline
# (`baseline`: every pre-treatment outcome year plus the covariates, V chosen
# by Synth to minimize the pre-treatment outcome fit, first treated year 1989):
#   1. specification: outcome, treated unit, donors, years, predictors
#      (01_specifications.R);
#   2. prepared panel (13_build_panel.R);
#   3. Synth::dataprep() and Synth::synth() (fit_synth(), 20_est_synth.R,
#      following ADH's rep_updated.r);
#   4. path, gap, fit, weights (ADH Table 1), V and predictor balance
#      (ADH Table 2);
#   5. in-time placebo, in-space placebos (ADH Figure 5: post/pre RMSPE ratio
#      of every unit) and leave-one-out;
#   6. results and the run record in Output/<arm>/baseline/.
# Inference (p-values, conformal intervals) and figures follow in 30_-32_ and
# 40_; nothing here is interpreted as a test.
#
# Needs only the prepared panels (no raw data). About 6 minutes.
# Run from the repository root:
#   Rscript SCM_Main/run_headline.R

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(script)), "R", "00_setup.R"))
for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
            "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
  source_module(f)
}

#' Stack a list of data frames that share their columns
stack <- function(x) {
  out <- do.call(rbind, x)
  rownames(out) <- NULL
  out
}

for (arm in names(arms)) {
  # 1. Specification -----------------------------------------------------------
  spec <- baseline_specification(arm)
  main <- spec$stages$main
  annual <- vapply(main$special, function(x) identical(x[[1L]], spec$outcome_definition$variable) &&
                     length(x[[2L]]) == 1L, logical(1L))
  cat(sprintf("\n== %s | treated %s | %d donors: %s\n   fit %s | post %s | index base %s\n",
              arm, spec$treated_unit, length(spec$donors), paste(spec$donors, collapse = " "),
              format_year_set(spec$fit_years), format_year_set(spec$post_years),
              format_year_set(spec$normalization_years)))
  cat(sprintf("   predictors: outcome in every fit year (%d); %s over %s; %s\n",
              sum(annual), paste(main$regular, collapse = ", "),
              format_year_set(main$predictor_years),
              paste(vapply(main$special[!annual], format_special, ""), collapse = "; ")))

  # 2. Prepared panel ------------------------------------------------------------
  panel <- load_panel(spec)
  in_time <- in_time_specification(spec)
  panel_in_time <- load_panel(in_time)

  fit_rows <- weight_rows <- balance_rows <- v_rows <- path_rows <- list()
  for (o in spec$outcomes) {
    # 3. Synth ---------------------------------------------------------------------
    fit <- fit_synth(panel, spec, outcome = o)

    # 4. Path, fit, weights, V, balance ---------------------------------------------
    fit_rows[[o]] <- data.frame(
      outcome = o, rmspe_pre = fit$rmspe_pre,
      rmspe_pre_attainable = fit$extra$outcome_path_optimum_rmspe,
      rmspe_post = fit$rmspe_post, post_pre_ratio = fit$extra$rmspe_ratio,
      mean_post_gap_index_points = fit$extra$post_mean_gap,
      mean_post_gap_pct_of_synthetic = fit$extra$post_mean_relative_gap_percent
    )
    weight_rows[[o]] <- cbind(outcome = o, fit$extra$weights)   # ADH Table 1
    balance_rows[[o]] <- cbind(outcome = o, fit$extra$balance)  # ADH Table 2
    v_rows[[o]] <- cbind(outcome = o, fit$extra$v)
    runs <- list(cbind(run = "main", treated_unit = spec$treated_unit, excluded = "", fit$path))

    # 5. Placebos and leave-one-out ---------------------------------------------------
    # In-time placebo: treatment moved to 1980 (arm 1) / 1983 (arm 2).
    p <- fit_synth(panel_in_time, in_time, outcome = o)
    runs[[length(runs) + 1L]] <- cbind(run = "in_time", treated_unit = spec$treated_unit,
                                       excluded = "", p$path)
    # In-space placebos: every donor treated in turn, West10 among its donors.
    ratios <- data.frame(unit = spec$treated_unit, ratio = fit$extra$rmspe_ratio,
                         rmspe_pre = fit$rmspe_pre)
    for (d in spec$donors) {
      p <- fit_synth(panel, spec, treated = d, donors = setdiff(c(spec$treated_unit, spec$donors), d),
                     outcome = o)
      runs[[length(runs) + 1L]] <- cbind(run = "in_space", treated_unit = d, excluded = "", p$path)
      ratios <- rbind(ratios, data.frame(unit = d, ratio = p$extra$rmspe_ratio, rmspe_pre = p$rmspe_pre))
    }
    # Leave-one-out: each donor with a positive weight dropped in turn.
    for (d in fit$weights$unit[fit$weights$weight > spec$inference$loo_weight_tolerance]) {
      p <- fit_synth(panel, without_donors(spec, d), outcome = o)
      runs[[length(runs) + 1L]] <- cbind(run = "leave_one_out", treated_unit = spec$treated_unit,
                                         excluded = d, p$path)
    }
    path_rows[[o]] <- cbind(outcome = o, stack(runs))
    rank <- rank(-ratios$ratio, ties.method = "min")[1L]
    fit_rows[[o]]$west10_ratio_rank <- sprintf("%d of %d", rank, nrow(ratios))

    cat(sprintf("   %-18s pre-RMSPE %.3f (attainable %.3f) | mean post gap %.2f (%.2f%%) | ratio rank %s\n",
                o, fit$rmspe_pre, fit$extra$outcome_path_optimum_rmspe, fit$extra$post_mean_gap,
                fit$extra$post_mean_relative_gap_percent, fit_rows[[o]]$west10_ratio_rank))
  }

  # 6. Save --------------------------------------------------------------------------
  dir <- file.path(scm_root, "Output", arm, "baseline")
  assert_outputs_writable(file.path("Output", arm, "baseline"))
  write_csv_file(stack(fit_rows), file.path(dir, "fit.csv"))
  write_csv_file(stack(weight_rows), file.path(dir, "weights.csv"))
  write_csv_file(stack(balance_rows), file.path(dir, "balance.csv"))
  write_csv_file(stack(v_rows), file.path(dir, "v.csv"))
  write_csv_file(stack(path_rows), file.path(dir, "paths.csv"))
  write_rds_file(spec, file.path(dir, "specification.rds"))
  write_run_record(dir)
}
