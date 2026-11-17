# Backdated fits and the arm-2 holdout (README §4, "Backdating and holdout (48_)").
#
# Each design is refitted with the first treated year moved to 1984 (01_
# `training_specification()`), i.e. on 1970-1983 or 1976-1983, and carried
# through the post-period. Over 1984-1988 the backdated synthetic control
# predicts West10's own outcomes: the in-time placebo (ADH 2015 Fig. 4) and
# the pre-treatment holdout (RMSPE over these validation years; Kaul et al.
# 2022, §6). From 1989 it should follow the full one (Abadie 2021).
# Designs: the selected design of each arm (its backdated fit is the
# `backdate` row of run_robustness.R, not refitted), the arm-1 complement and,
# in arm 2, `spill_trade` and the multiple-outcome designs on the volume
# index, with all donors and without the trade-exposed ones. The full fits are
# the rows of run_robustness.R.
#
# Outputs (Output/[vintage_rev2005/]diagnostics/backdate/): backdate_fits.csv
# (one row per arm, design and outcome), backdate_weights.csv,
# backdate_paths.csv and the run record.
# Run from the repository root after run_robustness.R: Rscript SCM_Main/R/48_backdate.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
              "21_est_mult_outcomes.R")) {
    source_module(f)
  }
}

backdate_designs <- function() {
  selected <- selected_variants()
  mo <- Filter(function(s) s$estimator == "multiout" && s$outcome_measure == "volume_index",
               arm_specifications("new_assets_branch"))
  list(gfcf_total = unique(c(selected[["gfcf_total"]], complement_variant("gfcf_total"))),
       new_assets_branch = c(selected[["new_assets_branch"]], "spill_trade", names(mo)))
}

#' A fit saved by run_robustness.R (path, weights, pre-RMSPE), checked against
#' `spec`; `base`: the design of a `backdate` row
robustness_fit <- function(robust, arm, variant, outcome, spec, base = NULL) {
  pick <- function(x) x[x$arm == arm & x$variant == variant & x$outcome == outcome, ]
  row <- pick(robust$table)
  path <- pick(robust$paths)
  weights <- pick(robust$weights)
  ok <- nrow(row) == 1L && (is.null(base) || identical(row$base, base)) &&
    identical(as.integer(row$first_treated_year), spec$treatment_year) &&
    identical(row$fit_years, format_year_set(spec$fit_years)) &&
    identical(as.integer(row$donors), length(spec$donors)) &&
    setequal(weights$unit, spec$donors) && !anyDuplicated(weights$unit) &&
    setequal(path$year, spec$plot_years) && !anyDuplicated(path$year)
  if (!isTRUE(ok)) {
    stop(arm, " / ", variant, " [", outcome, "]: the rows of summary/robustness_*.csv do not ",
         "match the specification; rerun run_robustness.R.", call. = FALSE)
  }
  list(path = path[order(path$year), c("year", "treated", "synthetic", "gap", "period")],
       weights = weights[match(spec$donors, weights$unit), c("unit", "weight")],
       rmspe_pre = row$rmspe_pre)
}

backdate_design <- function(robust, arm, design) {
  spec <- variant_specification(arm, design)
  b <- training_specification(spec)
  headline <- identical(design, selected_variants()[[arm]])
  panel <- if (!headline) load_panel(spec)
  post_years <- seq.int(first_treated_year, post_end_year)
  fits <- weights <- paths <- list()
  for (o in spec$outcomes) {
    f <- if (headline) {
      robustness_fit(robust, arm, "backdate", o, b, base = design)
    } else {
      fit_estimator(panel, b, o)
    }
    full <- robustness_fit(robust, arm, design, o, spec)
    fp <- full$path[match(f$path$year, full$path$year), ]
    w <- data.frame(unit = f$weights$unit, weight_backdate = f$weights$weight,
                    weight_full = full$weights$weight[match(f$weights$unit, full$weights$unit)])
    p <- data.frame(year = f$path$year, treated = f$path$treated, synthetic = f$path$synthetic,
                    gap = f$path$gap,
                    period = ifelse(f$path$year < b$treatment_year, "pre",
                                    ifelse(f$path$year < first_treated_year, "placebo", "post")),
                    synthetic_full = fp$synthetic)
    pl <- p$year %in% validation_years
    po <- p$year %in% post_years
    key <- data.frame(arm = arm, design = design, outcome = o)
    fits[[o]] <- cbind(key, data.frame(
      treatment_year = b$treatment_year, fit_years = format_year_set(b$fit_years),
      rmspe_pre = f$rmspe_pre, rmspe_pre_full = full$rmspe_pre,
      rmspe_placebo = rmspe(p$gap[pl]), mean_gap_placebo = mean(p$gap[pl]),
      mean_gap_post = mean(p$gap[po]), mean_gap_post_full = mean(fp$gap[po]),
      rmse_vs_full_post = rmspe(p$synthetic[po] - p$synthetic_full[po])
    ))
    weights[[o]] <- cbind(key, w)
    paths[[o]] <- cbind(key, p)
  }
  lapply(list(fits = fits, weights = weights, paths = paths), stack_rows)
}

run_backdate <- function() {
  read <- function(f) utils::read.csv(file.path(scm_root, output_rel("summary"), f))
  robust <- list(table = read("robustness_table.csv"), paths = read("robustness_paths.csv"),
                 weights = read("robustness_weights.csv"))
  designs <- backdate_designs()
  out <- unlist(lapply(names(designs), function(arm) {
    lapply(designs[[arm]], backdate_design, robust = robust, arm = arm)
  }), recursive = FALSE)
  lapply(c(fits = "fits", weights = "weights", paths = "paths"),
         function(k) stack_rows(lapply(out, `[[`, k)))
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, output_rel("diagnostics", "backdate"))
  res <- run_backdate()
  write_csv_file(res$fits, file.path(dir, "backdate_fits.csv"))
  write_csv_file(res$weights, file.path(dir, "backdate_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "backdate_paths.csv"))
  write_run_record(dir)
  print(res$fits[c("arm", "design", "outcome", "rmspe_pre", "rmspe_placebo", "mean_gap_post",
                   "mean_gap_post_full")], digits = 3, row.names = FALSE)
}
