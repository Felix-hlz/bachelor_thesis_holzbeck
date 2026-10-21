# Pre-treatment holdout of `spill_trade` against the headline (user request
# 2026-10-06; README §4, §10).
#
# `spill_trade` drops the donors whose merchandise trade with West Germany
# (exports plus imports) is at least 10% of their GDP, mean 1984-1988
# (16_trade_exposure.R; arm 1 AUT, BEL, CHE, NLD; arm 2 AUT, BEL, NLD). The
# user's criterion of 2026-09-30 for giving it more weight in the thesis:
# better holdout performance than the headline, or similar holdout
# performance with more confidence in the design. What counts as "similar"
# was not fixed; this script reports the numbers, not a verdict.
#
# Holdout: the estimator selection's (35_; Kaul et al. 2022, §6). Each run is
# refitted with the first treated year moved to `selection_cutoff` (1984), so
# every window ends in 1983, and predicts West10's own outcomes over
# 1984-1988 (`training_specification()` of 35_, `holdout_run()` of 42_). Runs
# per arm: the headline (the selected candidate) and `spill_trade` on the
# same candidate (01_ `robustness_base()`): arm 1 `blocks3` until 2026-10-12,
# since then `full_path` in both arms. The headline's selection outcome must reproduce
# Output/selection/selection_table.csv.
#
# The validation years were already used for the estimator selection and in
# model development, and the post-1989 `spill_trade` results have been known
# since 2026-09-30, so this is comparative evidence, not a blind test.
#
# Outputs (Output/diagnostics/holdout_spill_trade/):
#   holdout_spill_trade_fits.csv     one row per arm, run and outcome
#   holdout_spill_trade_summary.csv  one row per arm and run: validation RMSPE
#                                    of the selection outcome (and in arm 2 of
#                                    the branches pooled), relative to the
#                                    headline; weights
#   holdout_spill_trade_weights.csv, holdout_spill_trade_paths.csv
#   input_manifest.csv, session_info.txt   run record
# Run from the repository root (after 35_; about 5 minutes):
#   Rscript SCM_Main/R/44_spill_trade_holdout.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
              "21_est_mult_outcomes.R", "35_estimator_selection.R", "42_mo_holdout.R")) {
    source_module(f)
  }
}
if (!exists("holdout_run")) stop("Source R/42_mo_holdout.R before R/44_spill_trade_holdout.R.", call. = FALSE)

#' Holdout of the headline and `spill_trade` in both arms
run_spill_trade_holdout <- function() {
  selected <- selected_variants()
  sel <- utils::read.csv(file.path(scm_root, output_rel("selection", "selection_table.csv")))
  bind <- function(x) {
    x <- do.call(rbind, x)
    rownames(x) <- NULL
    x
  }
  out <- lapply(names(arms), function(arm) {
    list(holdout_run(variant_specification(arm, selected[[arm]]), "headline"),
         holdout_run(variant_specification(arm, "spill_trade"), "spill_trade"))
  })
  out <- unlist(out, recursive = FALSE)
  fits <- bind(lapply(out, `[[`, "fits"))
  weights <- bind(lapply(out, `[[`, "weights"))
  paths <- bind(lapply(out, `[[`, "paths"))
  assert_unique_keys(fits, c("arm", "run", "outcome"), "holdout fits")

  summary <- bind(lapply(names(arms), function(arm) {
    main <- selection_outcome[[arm]]
    head <- fits[fits$arm == arm & fits$role == "headline" & fits$outcome == main, ]
    ref <- sel$rmspe_validation[sel$arm == arm & sel$candidate == head$run]
    if (length(ref) != 1L || abs(head$rmspe_validation - ref) > 1e-6 * ref) {
      stop(arm, ": headline holdout ", head$rmspe_validation, " differs from selection_table.csv.",
           call. = FALSE)
    }
    pooled <- function(run) {
      p <- paths[paths$arm == arm & paths$run == run & paths$outcome %in% holdout_branches &
                   paths$year %in% validation_years, ]
      if (nrow(p)) rmspe(p$gap) else NA_real_
    }
    bind(lapply(c("headline", "spill_trade"), function(role) {
      f <- fits[fits$arm == arm & fits$role == role, ]
      w <- weights[weights$arm == arm & weights$role == role & weights$outcome == main &
                     weights$sample == "training" & weights$weight > 0.001, ]
      w <- w[order(-w$weight), ]
      data.frame(
        arm = arm, run = f$run[1L], role = role, donors = f$donors[1L],
        fit_years_training = f$fit_years_training[1L], main_outcome = main,
        rmspe_validation_main = f$rmspe_validation[f$outcome == main],
        rmspe_validation_branches_pooled = pooled(f$run[1L]),
        mean_gap_validation_pct_main = f$mean_gap_validation_pct[f$outcome == main],
        rmspe_refit_pre_main = f$rmspe_refit_pre[f$outcome == main],
        weights_training_main = paste(sprintf("%s %.3f", w$unit, w$weight), collapse = ", ")
      )
    }))
  }))
  # Positive: spill_trade predicts the validation years worse than the headline.
  for (col in c("rmspe_validation_main", "rmspe_validation_branches_pooled")) {
    h <- stats::ave(ifelse(summary$role == "headline", summary[[col]], NA), summary$arm,
                    FUN = function(x) x[!is.na(x)][1L])
    summary[[paste0(col, "_vs_headline_pct")]] <- 100 * (summary[[col]] / h - 1)
  }
  list(fits = fits, summary = summary, weights = weights, paths = paths)
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "holdout_spill_trade")
  assert_outputs_writable(rel)
  res <- run_spill_trade_holdout()
  dir <- file.path(scm_root, rel)
  write_csv_file(res$fits, file.path(dir, "holdout_spill_trade_fits.csv"))
  write_csv_file(res$summary, file.path(dir, "holdout_spill_trade_summary.csv"))
  write_csv_file(res$weights, file.path(dir, "holdout_spill_trade_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "holdout_spill_trade_paths.csv"))
  write_run_record(dir)
  print(res$summary[c("arm", "run", "donors", "rmspe_validation_main",
                      "rmspe_validation_main_vs_headline_pct", "rmspe_validation_branches_pooled",
                      "rmspe_validation_branches_pooled_vs_headline_pct",
                      "mean_gap_validation_pct_main", "weights_training_main")],
        digits = 4, row.names = FALSE)
  print(res$fits[c("arm", "run", "outcome", "rmspe_training", "rmspe_validation",
                   "mean_gap_validation_pct", "rmspe_refit_pre")], digits = 4, row.names = FALSE)
}
