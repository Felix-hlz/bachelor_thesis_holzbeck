# Full runs of the designs with `checks = "full"` (README §2): by default the
# selected design of each arm (35_), otherwise the variant ids given as
# arguments ("arm:variant" for one arm, "complement" for the arm-1 runner-up).
# Per design, arm and outcome: the main fit (20_ `fit_synth()`, following
# ADH's rep_updated.r, or 21_ `fit_multiout()`), the in-time placebo, the
# in-space placebos and leave-one-out. Synth designs also save the weights,
# V and predictor balance (ADH Tables 1-2). Their in-space placebos run
# through Synth::synth_placebos() with the main fit's arguments, West10 among
# each placebo's donors as in ADH (2015); one-stage V designs use 20_
# `multistart_placebos()`, the same V search on parallel R processes
# (SCM_WORKERS). Multiple-outcome designs refit every placebo with
# fit_multiout(); their weights do not depend on the reported outcome, so
# each run is fitted once and its weights are reused for the other outcomes.
#
# Outputs (Output/[vintage_rev2005/]<arm>/<variant>/): fit.csv, weights.csv,
# paths.csv, specification.rds and the run record; Synth designs also
# balance.csv, v.csv, placebos_<outcome>.rds and, with a V search,
# v_multistart.csv. 30_inference.R adds the permutation test. Seconds per
# design with direct weights, about 10 minutes per fit with a V search.
# Run from the repository root:
#   Rscript SCM_Main/run_headline.R
#   Rscript SCM_Main/run_headline.R spill_trade rate complement mo_concat

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(script)), "R", "00_setup.R"))
for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
            "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
            "21_est_mult_outcomes.R")) {
  source_module(f)
}

targets <- run_targets(commandArgs(trailingOnly = TRUE))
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

#' In-space placebos of a Synth fit by Synth::synth_placebos()
#'
#' Every donor is treated in turn, with the main fit's Synth::synth()
#' arguments. Stops if a refit failed: the permutation test uses all units
#' (README §4).
run_placebos <- function(fit, spec) {
  dp <- fit$extra$dataprep_main
  so <- fit$extra$synth_main
  placebos <- if (!is.null(spec$v_search)) {
    # One-stage V search: the package's placebo loop with the same search for
    # every placebo (20_ `multistart_placebos()`).
    multistart_placebos(so, dp, spec$treatment_year, fit$extra$synth_args, spec$v_search, spec$seed)
  } else {
    with_seed(seed = spec$seed, quietly(do.call(Synth::synth_placebos, c(
      list(synth.res = so, dataprep.res = dp, treatment_time = spec$treatment_year),
      fit$extra$synth_args
    ))))
  }
  if (any(placebos$failed)) {
    stop(spec$variant_id, " [", fit$outcome, "]: placebo refit(s) failed for ",
         paste(placebos$donor_names[placebos$failed], collapse = ", "), ".", call. = FALSE)
  }
  placebos
}

#' Path of Synth placebo `i` (treated = the donor's own outcome)
placebo_path <- function(placebos, i, fit) {
  treated <- as.numeric(fit$extra$dataprep_main$Y0plot[, i])
  gap <- placebos$placebos[[i]]$gap
  data.frame(year = fit$path$year, treated = treated, synthetic = treated - gap, gap = gap,
             period = fit$path$period)
}

for (k in seq_len(nrow(targets))) {
  spec <- variant_specification(targets$arm[k], targets$variant[k])
  synth <- identical(spec$estimator, "synth")
  message(sprintf("== %s / %s: %d donors, fit %s, post %s", spec$arm, spec$variant_id,
                  length(spec$donors), format_year_set(spec$fit_years),
                  format_year_set(spec$post_years)))
  panel <- load_panel(spec)
  in_time <- in_time_specification(spec)
  panel_in_time <- load_panel(in_time)

  # One fit of the design; multiple-outcome fits keep each run's weights
  # (`kept`, by run) for the next outcome.
  kept <- list()
  fit_run <- function(run, panel, s, outcome, treated = s$treated_unit, donors = s$donors) {
    if (synth) return(fit_synth(panel, s, treated, donors, outcome = outcome))
    f <- fit_multiout(panel, s, treated, donors, outcome = outcome, reuse = kept[[run]])
    kept[[run]] <<- f
    f
  }

  fit_rows <- weight_rows <- balance_rows <- v_rows <- path_rows <- ms_rows <- placebo_objects <- list()
  for (o in spec$outcomes) {
    # Record a run's path and, for one-stage V designs, its V-search trace.
    runs <- list()
    add <- function(path, run, unit = spec$treated_unit, excluded = "", trace = NULL) {
      runs[[length(runs) + 1L]] <<- cbind(run = run, treated_unit = unit, excluded = excluded, path)
      if (!is.null(trace)) {
        ms_rows[[length(ms_rows) + 1L]] <<- cbind(outcome = o, run = run, treated_unit = unit,
                                                  excluded = excluded, trace)
      }
    }

    fit <- fit_run("main", panel, spec, o)
    add(fit$path, "main", trace = fit$extra$v_multistart)
    # In-time placebo: treatment moved to 1980 (arm 1) / 1983 (arm 2).
    it <- fit_run("in_time", panel_in_time, in_time, o)
    add(it$path, "in_time", trace = it$extra$v_multistart)
    # In-space placebos: every donor treated in turn, West10 among its donors.
    if (synth) {
      placebos <- run_placebos(fit, spec)
      placebo_objects[[o]] <- placebos
      for (i in seq_along(placebos$donor_names)) {
        add(placebo_path(placebos, i, fit), "in_space", placebos$donor_names[i],
            trace = placebos$placebos[[i]]$v_multistart)
      }
    } else {
      for (d in spec$donors) {
        p <- fit_run(paste("in_space", d), panel, spec, o, treated = d,
                     donors = c(setdiff(spec$donors, d), spec$treated_unit))
        add(p$path, "in_space", d)
      }
    }
    # Leave-one-out: each donor with a weight above `relevant_weight` dropped in turn.
    for (d in fit$weights$unit[fit$weights$weight > spec$inference$relevant_weight]) {
      loo <- fit_run(paste("leave_one_out", d), panel, without_donors(spec, d), o)
      add(loo$path, "leave_one_out", excluded = d, trace = loo$extra$v_multistart)
    }

    fit_rows[[o]] <- data.frame(
      outcome = o, rmspe_pre = fit$rmspe_pre,
      rmspe_post = fit$rmspe_post, post_pre_ratio = fit$extra$rmspe_ratio,
      mean_post_gap = fit$extra$post_mean_gap, gap_unit = gap_unit(spec),
      mean_post_gap_pct_of_synthetic = fit$extra$post_mean_relative_gap_percent
    )
    if (synth) {
      fit_rows[[o]]$v_search <- v_search_label(spec)
      fit_rows[[o]]$rmspe_pre_synth_starts <- fit$extra$rmspe_pre_synth_starts
      balance_rows[[o]] <- cbind(outcome = o, fit$extra$balance)  # ADH Table 2
      v_rows[[o]] <- cbind(outcome = o, fit$extra$v)
    }
    weight_rows[[o]] <- cbind(outcome = o, fit$extra$weights)     # ADH Table 1
    path_rows[[o]] <- cbind(outcome = o, stack(runs))
  }

  dir <- file.path(scm_root, "Output", spec$output_dir)
  write_csv_file(stack(fit_rows), file.path(dir, "fit.csv"))
  write_csv_file(stack(weight_rows), file.path(dir, "weights.csv"))
  write_csv_file(stack(path_rows), file.path(dir, "paths.csv"))
  if (synth) {
    write_csv_file(stack(balance_rows), file.path(dir, "balance.csv"))
    write_csv_file(stack(v_rows), file.path(dir, "v.csv"))
    for (o in names(placebo_objects)) {
      write_rds_file(placebo_objects[[o]], file.path(dir, paste0("placebos_", o, ".rds")))
    }
  }
  if (length(ms_rows)) write_csv_file(stack(ms_rows), file.path(dir, "v_multistart.csv"))
  write_rds_file(spec, file.path(dir, "specification.rds"))
  write_run_record(dir)
}
