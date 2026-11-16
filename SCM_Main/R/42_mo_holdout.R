# Pre-treatment holdout of the arm-2 designs (README §4): the selected
# design, `spill_trade` and every multiple-outcome variant.
#
# The holdout of the estimator selection (35_; Kaul, Klößner, Pfeifer and
# Schieler 2022, §6): each run is refitted with the first treated year moved
# to 1984 (`training_specification()` of 35_) and predicts West10's own
# outcomes over 1984-1988. Criterion: RMSPE over these validation years, for
# the total and pooled over the three branches. The validation years were
# also used in the estimator selection, so this is comparative evidence, not
# inference.
#
# Outputs (Output/[vintage_rev2005/]diagnostics/holdout_mo/):
#   holdout_mo_fits.csv     one row per run and outcome
#   holdout_mo_summary.csv  one row per run, with ranks among the volume-index runs
#   holdout_mo_weights.csv  donor weights of every training fit and refit
#   holdout_mo_paths.csv    paths of every training fit
#   input_manifest.csv, session_info.txt
# Run from the repository root (after 35_): Rscript SCM_Main/R/42_mo_holdout.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
              "21_est_mult_outcomes.R", "35_estimator_selection.R")) {
    source_module(f)
  }
}

holdout_branches <- c("agriculture", "producing_industry", "services")
validation_years <- seq.int(selection_cutoff, first_treated_year - 1L)

#' Fit of one outcome with the specification's estimator
fit_run <- function(panel, spec, outcome) {
  if (spec$estimator == "multiout") fit_multiout(panel, spec, outcome = outcome)
  else fit_synth(panel, spec, outcome = outcome)
}

#' Training fit and full pre-period refit of one run, every outcome
holdout_run <- function(spec, role) {
  key <- data.frame(arm = spec$arm, run = spec$variant_id, role = role, estimator = spec$estimator,
                    outcome_measure = spec$outcome_measure,
                    combine_method = if (spec$estimator == "multiout") spec$multiout$combine_method else NA,
                    donors = length(spec$donors))
  train <- training_specification(spec)
  panel <- load_panel(spec)
  fits <- weights <- paths <- list()
  for (o in spec$outcomes) {
    tr <- fit_run(panel, train, o)
    rf <- fit_run(panel, spec, o)
    held <- tr$path$year %in% validation_years
    fits[[o]] <- cbind(key, data.frame(
      outcome = o,
      fit_years_training = format_year_set(train$fit_years),
      rmspe_training = tr$rmspe_pre,
      rmspe_validation = rmspe(tr$path$gap[held]),
      mean_gap_validation = mean(tr$path$gap[held]),
      mean_gap_validation_pct = mean(relative_gap_percent(
        tr$path$gap[held], tr$path$synthetic[held], spec$outcome_definition$scale)),
      rmspe_refit_pre = rf$rmspe_pre,
      weight_change = sum(abs(tr$weights$weight - rf$weights$weight[match(tr$weights$unit, rf$weights$unit)])),
      nu_training = if (is.null(tr$extra$nu)) NA_real_ else tr$extra$nu
    ))
    weights[[o]] <- rbind(cbind(key, outcome = o, sample = "training", tr$weights),
                          cbind(key, outcome = o, sample = "refit", rf$weights))
    paths[[o]] <- cbind(key, outcome = o, tr$path)
  }
  list(fits = do.call(rbind, fits), weights = do.call(rbind, weights), paths = do.call(rbind, paths))
}

bind <- function(x) {
  x <- do.call(rbind, x)
  rownames(x) <- NULL
  x
}

#' Holdout of every arm-2 run, with the per-run summary
run_mo_holdout <- function(arm = "new_assets_branch") {
  mo <- Filter(function(s) s$estimator == "multiout", arm_specifications(arm))
  runs <- c(list(list(spec = variant_specification(arm, selected_variants()[[arm]]),
                      role = "headline (single outcome)"),
                 list(spec = variant_specification(arm, "spill_trade"),
                      role = "headline without the trade-exposed donors")),
            lapply(mo, function(s) list(spec = s, role = "multiple outcomes")))
  out <- lapply(runs, function(r) holdout_run(r$spec, r$role))
  fits <- bind(lapply(out, `[[`, "fits"))
  weights <- bind(lapply(out, `[[`, "weights"))
  paths <- bind(lapply(out, `[[`, "paths"))

  # Per run: the total, the branches pooled and the weights for the total
  # (identical across outcomes for multiple-outcome runs).
  main <- selection_outcome[[arm]]
  summary <- bind(lapply(split(fits, factor(fits$run, unique(fits$run))), function(f) {
    p <- paths[paths$run == f$run[1L] & paths$outcome %in% holdout_branches &
                 paths$year %in% validation_years, ]
    w <- weights[weights$run == f$run[1L] & weights$outcome == main, ]
    top <- function(s) {
      x <- w[w$sample == s & w$weight > 0.001, ]
      x <- x[order(-x$weight), ]
      paste(sprintf("%s %.3f", x$unit, x$weight), collapse = ", ")
    }
    data.frame(arm = arm, run = f$run[1L], role = f$role[1L],
               outcome_measure = f$outcome_measure[1L],
               combine_method = f$combine_method[1L], donors = f$donors[1L],
               fit_years_training = f$fit_years_training[1L], main_outcome = main,
               rmspe_validation_main = f$rmspe_validation[f$outcome == main],
               rmspe_validation_branches_pooled = rmspe(p$gap),
               rmspe_refit_pre_main = f$rmspe_refit_pre[f$outcome == main],
               weights_training_main = top("training"), weights_refit_main = top("refit"))
  }))
  # Ranks among the designs with all donors on the volume index (log points):
  # not ranked are `spill_trade` (fewer donors) and the nominal rate (pp of
  # GDP, `mo_concat_rate`).
  ranked <- summary$outcome_measure == "volume_index" & summary$run != "spill_trade"
  summary$rank_main <- rank(ifelse(ranked, summary$rmspe_validation_main, NA), na.last = "keep")
  summary$rank_branches_pooled <- rank(ifelse(ranked, summary$rmspe_validation_branches_pooled, NA),
                                       na.last = "keep")
  list(fits = fits, summary = summary, weights = weights, paths = paths)
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, output_rel("diagnostics", "holdout_mo"))
  res <- run_mo_holdout()
  write_csv_file(res$fits, file.path(dir, "holdout_mo_fits.csv"))
  write_csv_file(res$summary, file.path(dir, "holdout_mo_summary.csv"))
  write_csv_file(res$weights, file.path(dir, "holdout_mo_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "holdout_mo_paths.csv"))
  write_run_record(dir)
  print(res$summary[c("run", "donors", "fit_years_training", "rmspe_validation_main",
                      "rmspe_validation_branches_pooled", "rank_main", "rank_branches_pooled",
                      "weights_training_main")], digits = 4, row.names = FALSE)
}
