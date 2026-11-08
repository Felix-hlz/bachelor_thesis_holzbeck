# The headline and the other fully treated designs, step by step (README §2).
#
# This script shows the route from specification to result for variants with
# `checks = "full"` in the registry (README §2.1). By default it runs the
# headline: the estimator selected for each arm by 35_estimator_selection.R
# (`selected`; user decision 2026-10-01: full checks for the selected
# candidate only). Other fully treated variants (`spill_trade`, `rate`, or a
# candidate by name) can be passed as arguments; a variant id runs in every
# arm it is defined for. Per variant and arm:
#   1. specification: outcome, treated unit, donors, years, predictors
#      (01_specifications.R);
#   2. prepared panel (13_build_panel.R);
#   3. Synth::dataprep() and Synth::synth() (fit_synth(), 20_est_synth.R,
#      following ADH's rep_updated.r);
#   4. path, gap, fit, weights (ADH Table 1), V and predictor balance
#      (ADH Table 2);
#   5. in-time placebo, in-space placebos (ADH Figure 5: post/pre RMSPE ratio
#      of every unit) and leave-one-out;
#   6. results and the run record in Output/<arm>/<variant>/.
# The in-space placebos are run by the package (Synth 1.2-0,
# Synth::synth_placebos(); 2026-10-02) with the main fit's Synth::synth()
# arguments (`fit$extra$synth_args`): every donor is swapped into the treated
# slot and West10 takes its place among the donors, as in ADH (2015). The
# placebo objects are saved as placebos_<outcome>.rds; the permutation test
# (30_inference.R, Synth::synth_mspe_test()) reads them and paths.csv. The in-time
# placebo and leave-one-out have no package function and call fit_synth().
# R/36_placebo_check.R refits the placebos with fit_synth() as a check.
# One-stage V designs (the `blocks` candidates; since 2026-10-12, user
# decision following the supervisor's advice): every fit searches V from
# several starting values (20_ `multistart_synth()`), and the in-space
# placebos run through 20_ `multistart_placebos()`, the package's placebo loop
# with the same search, so every placebo unit is fitted like West10. Each
# start's pre-period loss is saved in v_multistart.csv (one row per run and
# start; round 0 = Synth's own two starts), and fit.csv reports the search
# (`v_search`) and the pre-RMSPE of Synth's own starts
# (`rmspe_pre_synth_starts`).
# Variants with `checks = "fit_only"` are fitted by run_robustness.R.
#
# Needs only the prepared panels (no raw data) and, for `selected`,
# Output/selection/selection.csv. A few seconds per variant under direct
# weights; about 15 minutes for an arm-1 `blocks` design until 2026-10-12
# (optimx "All" V search per run), about five times that with the multiple
# starts (about 5 minutes per fit). Run from the repository root, with the
# variant ids as arguments (default: `selected`):
#   Rscript SCM_Main/run_headline.R
#   Rscript SCM_Main/run_headline.R spill_trade rate
# A variant on a candidate other than the selected one (since 2026-10-12; id
# and folder `<variant>_on_<candidate>`), e.g. the arm-1 complement `blocks3`
# with its spillover and rate variants:
#   Rscript SCM_Main/run_headline.R gfcf_total:blocks3 gfcf_total:spill_trade_on_blocks3 gfcf_total:rate_on_blocks3
# `selected_rate` (since 2026-10-06) runs `rate` on the rate selection's
# candidate of each arm (35_ with `rate`); where that differs from the index
# headline the run is `rate_on_<candidate>` in Output/<arm>/rate_on_<candidate>/:
#   Rscript SCM_Main/run_headline.R selected_rate
#
# Multiple-outcome variants (estimator "multiout", 21_est_mult_outcomes.R;
# user request 2026-10-08: leave-one-out and basic inference for the arm-2
# runs) get the same runs with fit_multiout() in place of Synth
# (`run_multiout_full()`): main fit, in-time placebo, in-space placebos with
# West10 among each placebo's donors, and leave-one-out. The weights are
# refitted in every run on the same series and matching years. Sun et al.
# (2025, §4.4) note that the ADH permutation "can be applied directly" with
# multiple outcomes. There is no package placebo object, so no
# placebos_<outcome>.rds; 30_inference.R computes the same test from
# paths.csv. There is no V, so no v.csv. Name the arm, because `mo_concat`
# and `mo_avg` are superseded in arm 1:
#   Rscript SCM_Main/run_headline.R new_assets_branch:mo_concat new_assets_branch:mo_avg mo_combined

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(script)), "R", "00_setup.R"))
for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
            "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
            "21_est_mult_outcomes.R")) {
  source_module(f)
}

targets <- run_targets(commandArgs(trailingOnly = TRUE), allow_base = TRUE)
for (v in unique(targets$variant)) {
  if (!identical(variant_registry[[v]]$checks, "full")) {
    stop(v, " is not a registered variant with checks = \"full\"; fit-only variants run in ",
         "run_robustness.R.", call. = FALSE)
  }
}

#' Stack a list of data frames that share their columns
stack <- function(x) {
  out <- do.call(rbind, x)
  rownames(out) <- NULL
  out
}

#' In-space placebos of a main fit by Synth::synth_placebos()
#'
#' Every donor is treated in turn, with the main fit's Synth::synth()
#' arguments. Stops if a refit failed (the permutation test uses all units,
#' README §4), if the placebos are not the specification's donors, or if the
#' package's treated gap differs from the fit's.
run_placebos <- function(fit, spec) {
  if (spec$v_selection == "cross_validation") {
    stop(spec$variant_id, ": cross-validated V would be transferred from West10 to every ",
         "placebo; no package placebo route.", call. = FALSE)
  }
  multistart <- fit$extra$v_multistart_settings
  # A design with a fixed donor order (since 2026-11-07; 01_
  # `design_donor_orders`) runs its placebos on the dataprep object in that
  # column order, so every placebo donor's column takes West10 as in the main
  # fit's order (as 38_ does for each order); otherwise the ascending objects.
  dp <- placebo_dataprep(fit)
  so <- if (is.null(fit$extra$synth_search)) fit$extra$synth_main else fit$extra$synth_search
  placebos <- if (!is.null(multistart) && multistart$starts > 0) {
    # Multiple-start V search (since 2026-10-12): the package's placebo loop
    # with the same search for every placebo (20_ `multistart_placebos()`).
    multistart_placebos(so, dp, spec$treatment_year, fit$extra$synth_args, multistart, spec$seed)
  } else {
    with_seed(seed = spec$seed, quietly(do.call(Synth::synth_placebos, c(
      list(synth.res = so, dataprep.res = dp, treatment_time = spec$treatment_year),
      fit$extra$synth_args
    ))))
  }
  label <- paste0(spec$variant_id, " [", fit$outcome, "]")
  if (any(placebos$failed)) {
    stop(label, ": placebo refit(s) failed for ",
         paste(placebos$donor_names[placebos$failed], collapse = ", "), ".", call. = FALSE)
  }
  if (!identical(sort(placebos$donor_names), sort(spec$donors)) ||
      !identical(as.integer(placebos$time), fit$path$year) ||
      max(abs(placebos$treated$gap - fit$path$gap)) > 1e-10) {
    stop(label, ": package placebos do not match the main fit.", call. = FALSE)
  }
  placebos
}

#' The dataprep object the in-space placebos run on: in the design's donor
#' order if it has one (20_ `fit_synth()`, `dataprep_search`), else ascending
placebo_dataprep <- function(fit) {
  if (is.null(fit$extra$dataprep_search)) fit$extra$dataprep_main else fit$extra$dataprep_search
}

#' Path of placebo `i` (treated = the donor's own outcome)
placebo_path <- function(placebos, i, fit) {
  treated <- as.numeric(placebo_dataprep(fit)$Y0plot[, i])
  gap <- placebos$placebos[[i]]$gap
  data.frame(year = fit$path$year, treated = treated, synthetic = treated - gap, gap = gap,
             period = fit$path$period)
}

#' West10's post/pre RMSPE ratio rank among all units, from a path table
#' with the runs "main" and "in_space" (ties against West10, as in
#' Synth::synth_mspe_test() and 30_inference.R)
ratio_rank <- function(paths, spec) {
  ratio <- function(y) rmspe(y$gap[y$period == "post"]) / rmspe(y$gap[y$period == "pre"])
  r <- c(ratio(paths[paths$run == "main", ]),
         vapply(spec$donors, function(d) ratio(paths[paths$run == "in_space" & paths$treated_unit == d, ]),
                numeric(1L)))
  sprintf("%d of %d", sum(r >= r[1L]), length(r))
}

#' Full treatment of a multiple-outcome variant (header): steps 2-6 with
#' fit_multiout()
run_multiout_full <- function(spec) {
  mo <- spec$multiout
  cat(sprintf(paste0("\n== %s / %s | multiple-outcome SCM (%s, de-meaned %s) | treated %s | ",
                     "%d donors: %s\n   fit %s | post %s | fitted series: %s | gaps in %s\n"),
              spec$arm, spec$variant_id, mo$combine_method, mo$fixedeff, spec$treated_unit,
              length(spec$donors), paste(spec$donors, collapse = " "),
              format_year_set(spec$fit_years), format_year_set(spec$post_years),
              paste(c(mo$fitted_outcomes, mo$auxiliary_outcomes), collapse = ", "), gap_unit(spec)))
  panel <- load_panel(spec)
  in_time <- in_time_specification(spec)
  panel_in_time <- load_panel(in_time)
  fit_rows <- weight_rows <- balance_rows <- path_rows <- list()
  for (o in spec$outcomes) {
    runs <- list()
    add_run <- function(path, run, treated_unit, excluded) {
      runs[[length(runs) + 1L]] <<- cbind(run = run, treated_unit = treated_unit,
                                          excluded = excluded, path)
    }
    fit <- fit_multiout(panel, spec, outcome = o)
    add_run(fit$path, "main", spec$treated_unit, "")
    add_run(fit_multiout(panel_in_time, in_time, outcome = o)$path, "in_time", spec$treated_unit, "")
    # In-space placebos: every donor treated in turn, West10 among its donors.
    for (d in spec$donors) {
      placebo <- fit_multiout(panel, spec, treated = d,
                              donors = c(setdiff(spec$donors, d), spec$treated_unit), outcome = o)
      add_run(placebo$path, "in_space", d, "")
    }
    # Leave-one-out: each donor with a positive weight dropped in turn.
    for (d in fit$weights$unit[fit$weights$weight > spec$inference$relevant_weight]) {
      add_run(fit_multiout(panel, without_donors(spec, d), outcome = o)$path, "leave_one_out",
              spec$treated_unit, d)
    }
    paths <- stack(runs)
    fit_rows[[o]] <- data.frame(
      outcome = o, rmspe_pre = fit$rmspe_pre, rmspe_pre_attainable = NA_real_,
      rmspe_post = fit$rmspe_post, post_pre_ratio = fit$extra$rmspe_ratio,
      mean_post_gap = fit$extra$post_mean_gap, gap_unit = gap_unit(spec),
      mean_post_gap_pct_of_synthetic = fit$extra$post_mean_relative_gap_percent,
      west10_ratio_rank = ratio_rank(paths, spec)
    )
    weight_rows[[o]] <- cbind(outcome = o, fit$extra$weights)
    balance_rows[[o]] <- cbind(outcome = o, fit$extra$balance)  # Tian et al. Table 2
    path_rows[[o]] <- cbind(outcome = o, paths)
    cat(sprintf("   %-18s pre-RMSPE %.3f | mean post gap %.2f (%.2f%%) | ratio rank %s%s\n",
                o, fit$rmspe_pre, fit$extra$post_mean_gap, fit$extra$post_mean_relative_gap_percent,
                fit_rows[[o]]$west10_ratio_rank, if (fit$extra$outcome_fitted) "" else " [not fitted]"))
  }
  dir <- file.path(scm_root, "Output", spec$output_dir)
  assert_outputs_writable(file.path("Output", spec$output_dir))
  write_csv_file(stack(fit_rows), file.path(dir, "fit.csv"))
  write_csv_file(stack(weight_rows), file.path(dir, "weights.csv"))
  write_csv_file(stack(balance_rows), file.path(dir, "balance.csv"))
  write_csv_file(stack(path_rows), file.path(dir, "paths.csv"))
  write_rds_file(spec, file.path(dir, "specification.rds"))
  write_run_record(dir)
}

for (k in seq_len(nrow(targets))) {
  v <- targets$variant[k]
  arm <- targets$arm[k]
  # 1. Specification -----------------------------------------------------------
  spec <- variant_specification(arm, v, base = if (is.na(targets$base[k])) NULL else targets$base[k])
  if (identical(spec$estimator, "multiout")) {
    run_multiout_full(spec)
    next
  }
  main <- spec$stages$main
  annual <- vapply(main$special, function(x) identical(x[[1L]], spec$outcome_definition$variable) &&
                     length(x[[2L]]) == 1L, logical(1L))
  cat(sprintf("\n== %s / %s | treated %s | %d donors: %s\n   fit %s | post %s | gaps in %s\n",
              arm, spec$variant_id, spec$treated_unit, length(spec$donors),
              paste(spec$donors, collapse = " "), format_year_set(spec$fit_years),
              format_year_set(spec$post_years), gap_unit(spec)))
  cat(sprintf("   predictors: annual outcome values (%d); %s over %s; %s\n   V: %s\n",
              sum(annual), paste(main$regular, collapse = ", "),
              format_year_set(main$predictor_years),
              paste(vapply(main$special[!annual], format_special, ""), collapse = "; "), main$v))
  if (length(main$untargeted)) {
    cat(sprintf("   balance only (untargeted): %s\n",
                paste(vapply(main$untargeted, format_special, ""), collapse = "; ")))
  }

  # 2. Prepared panel ------------------------------------------------------------
  panel <- load_panel(spec)
  in_time <- in_time_specification(spec)
  panel_in_time <- load_panel(in_time)

  fit_rows <- weight_rows <- balance_rows <- v_rows <- path_rows <- placebo_objects <- list()
  ms_rows <- list()
  for (o in spec$outcomes) {
    # Record a run's path.
    add_run <- function(path, run, treated_unit, excluded) {
      runs[[length(runs) + 1L]] <<- cbind(run = run, treated_unit = treated_unit,
                                          excluded = excluded, path)
    }
    runs <- list()
    # Record a run's multiple-start V search (one-stage V since 2026-10-12).
    add_starts <- function(trace, run, treated_unit, excluded) {
      if (is.null(trace)) return(invisible())
      ms_rows[[length(ms_rows) + 1L]] <<- cbind(outcome = o, run = run, treated_unit = treated_unit,
                                                excluded = excluded, trace)
    }

    # 3. Synth ---------------------------------------------------------------------
    fit <- fit_synth(panel, spec, outcome = o)

    # 4. Path, fit, weights, V, balance ---------------------------------------------
    fit_rows[[o]] <- data.frame(
      outcome = o, rmspe_pre = fit$rmspe_pre,
      rmspe_pre_attainable = fit$extra$outcome_path_optimum_rmspe,
      rmspe_post = fit$rmspe_post, post_pre_ratio = fit$extra$rmspe_ratio,
      mean_post_gap = fit$extra$post_mean_gap, gap_unit = gap_unit(spec),
      mean_post_gap_pct_of_synthetic = fit$extra$post_mean_relative_gap_percent,
      v_search = v_search_label(spec),
      rmspe_pre_synth_starts = fit$extra$rmspe_pre_synth_starts
    )
    weight_rows[[o]] <- cbind(outcome = o, fit$extra$weights)   # ADH Table 1
    balance_rows[[o]] <- cbind(outcome = o, fit$extra$balance)  # ADH Table 2
    v_rows[[o]] <- cbind(outcome = o, fit$extra$v)
    add_run(fit$path, "main", spec$treated_unit, "")
    add_starts(fit$extra$v_multistart, "main", spec$treated_unit, "")

    # 5. Placebos and leave-one-out ---------------------------------------------------
    # In-time placebo: treatment moved to 1980 (arm 1) / 1983 (arm 2).
    in_time_fit <- fit_synth(panel_in_time, in_time, outcome = o)
    add_run(in_time_fit$path, "in_time", spec$treated_unit, "")
    add_starts(in_time_fit$extra$v_multistart, "in_time", spec$treated_unit, "")
    # In-space placebos (Synth::synth_placebos(), or its multiple-start
    # version): every donor treated in turn, West10 among its donors.
    placebos <- run_placebos(fit, spec)
    for (i in seq_along(placebos$donor_names)) {
      add_run(placebo_path(placebos, i, fit), "in_space", placebos$donor_names[i], "")
      add_starts(placebos$placebos[[i]]$v_multistart, "in_space", placebos$donor_names[i], "")
    }
    placebo_objects[[o]] <- placebos
    # Leave-one-out: each donor with a positive weight dropped in turn.
    for (d in fit$weights$unit[fit$weights$weight > spec$inference$relevant_weight]) {
      loo <- fit_synth(panel, without_donors(spec, d), outcome = o)
      add_run(loo$path, "leave_one_out", spec$treated_unit, d)
      add_starts(loo$extra$v_multistart, "leave_one_out", spec$treated_unit, d)
    }
    path_rows[[o]] <- cbind(outcome = o, stack(runs))
    # West10's rank: units whose MSPE ratio is at least West10's (ties against
    # West10, as in Synth::synth_mspe_test()).
    test <- Synth::synth_mspe_test(placebos)
    rank <- sum(c(test$mspe_ratio_treated, test$mspe_ratios_placebos) >= test$mspe_ratio_treated)
    fit_rows[[o]]$west10_ratio_rank <- sprintf("%d of %d", rank, test$n_valid_placebos + 1L)

    cat(sprintf("   %-18s pre-RMSPE %.3f (attainable %.3f) | mean post gap %.2f (%.2f%%) | ratio rank %s
",
                o, fit$rmspe_pre, fit$extra$outcome_path_optimum_rmspe, fit$extra$post_mean_gap,
                fit$extra$post_mean_relative_gap_percent, fit_rows[[o]]$west10_ratio_rank))
  }

  # 6. Save --------------------------------------------------------------------------
  dir <- file.path(scm_root, "Output", spec$output_dir)
  assert_outputs_writable(file.path("Output", spec$output_dir))
  write_csv_file(stack(fit_rows), file.path(dir, "fit.csv"))
  write_csv_file(stack(weight_rows), file.path(dir, "weights.csv"))
  write_csv_file(stack(balance_rows), file.path(dir, "balance.csv"))
  write_csv_file(stack(v_rows), file.path(dir, "v.csv"))
  write_csv_file(stack(path_rows), file.path(dir, "paths.csv"))
  if (length(ms_rows)) write_csv_file(stack(ms_rows), file.path(dir, "v_multistart.csv"))
  for (o in names(placebo_objects)) {
    write_rds_file(placebo_objects[[o]], file.path(dir, paste0("placebos_", o, ".rds")))
  }
  write_rds_file(spec, file.path(dir, "specification.rds"))
  write_run_record(dir)
}
