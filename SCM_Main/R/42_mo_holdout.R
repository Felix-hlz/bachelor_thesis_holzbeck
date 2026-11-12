# Pre-treatment holdout of the multiple-outcome runs of both arms (user
# requests 2026-10-05; README §4).
#
# The holdout of the estimator selection (35_; Kaul, Klößner, Pfeifer and
# Schieler 2022, §6): each run is refitted with the first treated year moved to
# `selection_cutoff` (1984), so that every matching window ends in 1983, and
# predicts West10's own outcomes over 1984-1988 (`training_specification()`
# of 35_). Criterion: RMSPE over these validation years, per outcome (arm 2:
# the total, which the multiple-outcome runs do not fit, and the three
# branches, also pooled over the branches). Training windows are 1970-1983 or
# 1976-1983, so every run of an arm is judged on the same validation years;
# the 1976-1978 index base lies inside each.
#
# Runs, per arm:
#   - every multiple-outcome variant with status "ready" or "reference" (arm 1:
#     `mo_concat_gdp`; arm 2: `mo_concat`, `mo_avg`, `mo_combined`, their
#     `_plus_gdp` and `_spill` versions, `mo_concat_1970`, `mo_avg_1970`,
#     `mo_concat_noaut`, since 2026-11-10 `mo_concat_rate`; `mo_tian` and
#     `mo_tian_1970` until 2026-11-10);
#     `mo_combined` recomputes its nu from the training years;
#   - as a benchmark, the arm's headline (the candidate selected by 35_, a
#     single-outcome Synth fit per outcome); its selection outcome must
#     reproduce the validation RMSPE in Output/selection/selection_table.csv;
#
# Reading: which design best predicts pre-1989 years it was not fitted on.
# The validation years were already used for the estimator selection and in
# model development, so this is comparative evidence, not an untouched test,
# and it is not inference.
#
# Outputs (Output/diagnostics/holdout_mo/, 01_ `output_rel()`):
#   holdout_mo_fits.csv     one row per arm, run and outcome: training and
#                           validation RMSPE, mean validation gap, refit
#                           pre-RMSPE, weight change between training fit and
#                           refit (sum of absolute differences)
#   holdout_mo_summary.csv  one row per arm and run: validation RMSPE of the
#                           selection outcome (GFCF / the total) and, in arm 2,
#                           pooled over the branches; ranks within the arm
#                           among the runs on the volume index (since
#                           2026-11-12: runs on the nominal rate, in pp of GDP,
#                           are not ranked against log points); weights
#   holdout_mo_weights.csv  donor weights of every training fit and refit
#   holdout_mo_paths.csv    treated, synthetic and gap by year of every
#                           training fit
#   input_manifest.csv, session_info.txt   run record
# Run from the repository root (after 13_build_panel.R and 35_):
#   Rscript SCM_Main/R/42_mo_holdout.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
              "21_est_mult_outcomes.R", "35_estimator_selection.R")) {
    source_module(f)
  }
}
if (!exists("training_specification") || !exists("fit_multiout") || !exists("fit_synth")) {
  stop("Source R/00_setup.R, 01_, 13_, 20_, 21_ and 35_ before R/42_mo_holdout.R.", call. = FALSE)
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
  if (!identical(train$panel_id, spec$panel_id)) stop(spec$variant_id, ": training panel differs.", call. = FALSE)
  fits <- weights <- paths <- list()
  for (o in spec$outcomes) {
    tr <- fit_run(panel, train, o)
    rf <- fit_run(panel, spec, o)
    held <- tr$path$year %in% validation_years
    if (sum(held) != length(validation_years) || any(tr$path$period[held] != "post") ||
        (spec$estimator == "multiout" && any(tr$extra$matched_years >= selection_cutoff))) {
      stop(spec$variant_id, " / ", o, ": validation years enter the training fit.", call. = FALSE)
    }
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
      nu_training = if (is.null(tr$extra$nu)) NA_real_ else tr$extra$nu,
      note = ""
    ))
    weights[[o]] <- rbind(cbind(key, outcome = o, sample = "training", tr$weights),
                          cbind(key, outcome = o, sample = "refit", rf$weights))
    paths[[o]] <- cbind(key, outcome = o, tr$path)
  }
  list(fits = do.call(rbind, fits), weights = do.call(rbind, weights), paths = do.call(rbind, paths))
}

#' Holdout of every run of both arms, with the per-run summary
run_mo_holdout <- function() {
  selected <- selected_variants()
  sel_file <- file.path(scm_root, output_rel("selection", "selection_table.csv"))
  sel <- if (file.exists(sel_file)) utils::read.csv(sel_file)
  bind <- function(x) {
    x <- do.call(rbind, x)
    rownames(x) <- NULL
    x
  }
  per_arm <- lapply(names(arms), function(arm) {
    headline <- variant_specification(arm, selected[[arm]])
    mo <- Filter(function(s) s$estimator == "multiout",
                 arm_specifications(arm, statuses = c("ready", "reference")))
    runs <- c(list(list(spec = headline, role = "headline (single outcome)")),
              lapply(mo, function(s) list(spec = s, role = "multiple outcomes")))
    out <- lapply(runs, function(r) holdout_run(r$spec, r$role))
    fits <- bind(lapply(out, `[[`, "fits"))
    main <- selection_outcome[[arm]]
    # The headline's selection outcome must reproduce the estimator selection.
    if (!is.null(sel)) {
      ref <- sel$rmspe_validation[sel$arm == arm & sel$candidate == headline$variant_id]
      own <- fits$rmspe_validation[fits$run == headline$variant_id & fits$outcome == main]
      if (length(ref) != 1L || abs(own - ref) > 1e-6 * ref) {
        stop(arm, ": headline holdout ", own, " differs from selection_table.csv (", ref, ").",
             call. = FALSE)
      }
    }
    list(fits = fits, weights = bind(lapply(out, `[[`, "weights")),
         paths = bind(lapply(out, `[[`, "paths")))
  })
  fits <- bind(lapply(per_arm, `[[`, "fits"))
  weights <- bind(lapply(per_arm, `[[`, "weights"))
  paths <- bind(lapply(per_arm, `[[`, "paths"))
  assert_unique_keys(fits, c("arm", "run", "outcome"), "holdout fits")
  assert_unique_keys(weights, c("arm", "run", "outcome", "sample", "unit"), "holdout weights")
  assert_unique_keys(paths, c("arm", "run", "outcome", "year"), "holdout paths")

  # Per arm and run: the selection outcome (GFCF / the total), in arm 2 the
  # branches pooled (RMSPE over branches x validation years, index points),
  # and the weights of the training fit and the refit for the selection
  # outcome (identical across outcomes for multiple-outcome runs).
  groups <- split(fits, factor(paste(fits$arm, fits$run), unique(paste(fits$arm, fits$run))))
  summary <- bind(lapply(groups, function(f) {
    main <- selection_outcome[[f$arm[1L]]]
    p <- paths[paths$arm == f$arm[1L] & paths$run == f$run[1L] & paths$outcome %in% holdout_branches &
                 paths$year %in% validation_years, ]
    w <- weights[weights$arm == f$arm[1L] & weights$run == f$run[1L] & weights$outcome == main, ]
    top <- function(s) {
      x <- w[w$sample == s & w$weight > 0.001, ]
      x <- x[order(-x$weight), ]
      paste(sprintf("%s %.3f", x$unit, x$weight), collapse = ", ")
    }
    data.frame(arm = f$arm[1L], run = f$run[1L], role = f$role[1L],
               outcome_measure = f$outcome_measure[1L],
               combine_method = f$combine_method[1L], donors = f$donors[1L],
               fit_years_training = f$fit_years_training[1L], main_outcome = main,
               rmspe_validation_main = f$rmspe_validation[f$outcome == main],
               rmspe_validation_branches_pooled = if (nrow(p)) rmspe(p$gap) else NA_real_,
               rmspe_refit_pre_main = f$rmspe_refit_pre[f$outcome == main],
               weights_training_main = top("training"), weights_refit_main = top("refit"),
               note = f$note[1L])
  }))
  # Ranks compare RMSPEs in one unit only: the runs on the volume index (log
  # points). A run on the nominal rate (pp of GDP; `mo_concat_rate`) keeps its
  # RMSPE but gets no rank (until 2026-11-12 it was ranked with the index runs).
  on_index <- summary$outcome_measure == "volume_index"
  rank_index <- function(x) stats::ave(ifelse(on_index, x, NA_real_), summary$arm,
                                       FUN = function(v) rank(v, na.last = "keep"))
  summary$rank_main <- rank_index(summary$rmspe_validation_main)
  summary$rank_branches_pooled <- rank_index(summary$rmspe_validation_branches_pooled)
  summary$note[!on_index] <- trimws(paste(summary$note[!on_index],
                                          "not ranked: nominal rate (pp of GDP), not comparable with the index runs"))
  list(fits = fits, summary = summary, weights = weights, paths = paths)
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "holdout_mo")
  assert_outputs_writable(rel)
  res <- run_mo_holdout()
  dir <- file.path(scm_root, rel)
  write_csv_file(res$fits, file.path(dir, "holdout_mo_fits.csv"))
  write_csv_file(res$summary, file.path(dir, "holdout_mo_summary.csv"))
  write_csv_file(res$weights, file.path(dir, "holdout_mo_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "holdout_mo_paths.csv"))
  write_run_record(dir)
  print(res$summary[c("arm", "run", "donors", "fit_years_training", "rmspe_validation_main",
                      "rmspe_validation_branches_pooled", "rank_main", "rank_branches_pooled",
                      "weights_training_main")], digits = 4, row.names = FALSE)
  print(res$fits[c("arm", "run", "outcome", "rmspe_training", "rmspe_validation",
                   "mean_gap_validation_pct", "rmspe_refit_pre", "weight_change")],
        digits = 4, row.names = FALSE)
}
