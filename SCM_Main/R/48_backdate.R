# Backdated fits for the thesis's combined in-time-placebo / backdating figure
# (user decision 2026-10-28; README §4, "Backdating (48_)").
#
# Each design shown in the thesis is refitted with the first treated year moved
# to `backdate_year()` (01_; 1984 for both start years since 2026-10-28, briefly 1985), with
# the specification otherwise unchanged: 35_ `training_specification()`, which
# also checks that no outcome, covariate or loss window reaches the new date.
# Fit years: 1970-1983 (arm 1 and the 1970 MO designs, 14 years) or 1976-1983
# (arm 2, 8 years): the training windows of the estimator selection's holdout
# (35_ `selection_cutoff`), so backdating and holdout are one exercise. The
# backdated fit is
# carried through 2002, so one figure shows
#   - the placebo window 1984-1988, before the actual treatment: the in-time
#     placebo (ADH 2015, Fig. 4) - West10 and the backdated synthetic control
#     should stay close;
#   - the years from 1989: the backdating of Abadie (2021) and a holdout of the
#     full fit - the backdated synthetic control should follow the design's
#     full-pre-period synthetic control, so that the gap develops similarly.
# The full fits are read from the run folders (run_headline.R), not refitted.
#
# Designs: arm 1 `full_path` (headline) and `blocks3`; arm 2 `full_path`
# (headline, one fit per series) and the eight multiple-outcome designs with
# full checks (`mo_concat`, `mo_avg`, `mo_combined`, their `_plus_gdp`
# versions, `mo_concat_1970`, `mo_avg_1970`).
#
# Checks: the backdated `full_path` (both arms) and `blocks3` fits equal the
# `backdate` rows of run_robustness.R (Output/summary/ and
# Output/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/):
# pre-RMSPE, mean gap 1989-2002 and weights; West10's series equals the full
# run's; no backdated window reaches the backdate year (MO: no matched year).
#
# Outputs (Output/diagnostics/backdate/; with SCM_COVARIATES=adh under
# Output/covariates_adh/):
#   backdate_paths.csv    arm, design, outcome, year: treated, synthetic and gap
#                         of the backdated fit, period ("pre" to 1984,
#                         "placebo" to 1988, "post" from 1989), and the full
#                         fit's synthetic and gap
#   backdate_weights.csv  donor weights of the backdated and the full fit
#   backdate_fits.csv     one row per arm, design and outcome: fit years,
#                         pre-RMSPE (backdated fit) and the full fit's,
#                         RMSPE and mean gap of the placebo window, 1989-2002 of
#                         both fits, RMSE between the two synthetic paths over
#                         1989-2002, weight change (sum of absolute differences)
#   input_manifest.csv, session_info.txt
# Run from the repository root after run_headline.R for every design and
# run_robustness.R with only=backdate in both robustness folders (a few
# minutes; `blocks3` runs the multiple-start V search):
#   Rscript SCM_Main/R/48_backdate.R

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
  stop("Source R/00_setup.R, 01_, 13_, 20_, 21_ and 35_ before R/48_backdate.R.", call. = FALSE)
}

backdate_designs <- list(
  gfcf_total = c("full_path", "blocks3"),
  new_assets_branch = c("full_path", "mo_concat", "mo_avg", "mo_combined", "mo_concat_plus_gdp",
                        "mo_avg_plus_gdp", "mo_combined_plus_gdp", "mo_concat_1970", "mo_avg_1970")
)
# The robustness rows each candidate's backdated fit must reproduce.
backdate_reference <- list(
  gfcf_total = c(full_path = "summary", blocks3 = "summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path"),
  new_assets_branch = c(full_path = "summary")
)

fit_run <- function(panel, spec, outcome) {
  if (spec$estimator == "multiout") fit_multiout(panel, spec, outcome = outcome)
  else fit_synth(panel, spec, outcome = outcome)
}

read_run_csv <- function(spec, file) {
  path <- file.path(scm_root, "Output", spec$output_dir, file)
  if (!file.exists(path)) stop("Missing ", path, "; run run_headline.R for ", spec$variant_id, ".", call. = FALSE)
  utils::read.csv(path)
}

#' Backdated specification of a design (35_ training_specification(): every
#' window ends before the backdate year)
backdate_specification <- function(spec) {
  year <- backdate_year(spec$start_year)
  s <- training_specification(spec, cutoff = year)
  s$variant_id <- paste0(spec$variant_id, "_backdate", year)
  s$run_type <- "backdate"
  s
}

backdate_design <- function(arm, design) {
  spec <- variant_specification(arm, design)
  b <- backdate_specification(spec)
  panel <- load_panel(spec)
  if (!identical(b$panel_id, spec$panel_id)) stop(design, ": backdated panel differs.", call. = FALSE)
  full_paths <- read_run_csv(spec, "paths.csv")
  full_paths <- full_paths[full_paths$run == "main", ]
  full_weights <- read_run_csv(spec, "weights.csv")
  full_fit <- read_run_csv(spec, "fit.csv")
  placebo_years <- seq.int(b$treatment_year, first_treated_year - 1L)
  post_years <- seq.int(first_treated_year, post_end_year)
  fits <- weights <- paths <- list()
  for (o in spec$outcomes) {
    f <- fit_run(panel, b, o)
    if (any(f$path$year[f$path$period == "pre"] >= b$treatment_year) ||
        (b$estimator == "multiout" && any(f$extra$matched_years >= b$treatment_year))) {
      stop(design, " / ", o, ": the backdated fit uses years from ", b$treatment_year, ".", call. = FALSE)
    }
    fp <- full_paths[full_paths$outcome == o, ]
    fp <- fp[match(f$path$year, fp$year), ]
    if (anyNA(fp$year) || max(abs(fp$treated - f$path$treated)) > 1e-9) {
      stop(design, " / ", o, ": West10's series differs from the full run's.", call. = FALSE)
    }
    fw <- full_weights[full_weights$outcome == o, ]
    w <- data.frame(unit = f$weights$unit, weight_backdate = f$weights$weight,
                    weight_full = fw$weight[match(f$weights$unit, fw$unit)])
    if (anyNA(w$weight_full)) stop(design, " / ", o, ": donors differ from the full run.", call. = FALSE)
    period <- ifelse(f$path$year < b$treatment_year, "pre",
                     ifelse(f$path$year < first_treated_year, "placebo", "post"))
    p <- data.frame(year = f$path$year, treated = f$path$treated, synthetic = f$path$synthetic,
                    gap = f$path$gap, period = period, synthetic_full = fp$synthetic,
                    gap_full = fp$gap)
    pl <- p$year %in% placebo_years
    po <- p$year %in% post_years
    key <- data.frame(arm = arm, design = design, outcome = o)
    fits[[o]] <- cbind(key, data.frame(
      treatment_year = b$treatment_year, fit_years = format_year_set(b$fit_years),
      donors = length(b$donors),
      rmspe_pre = f$rmspe_pre,
      rmspe_pre_full = one_value(full_fit$rmspe_pre[full_fit$outcome == o], paste(design, o)),
      rmspe_placebo = rmspe(p$gap[pl]), mean_gap_placebo = mean(p$gap[pl]),
      mean_gap_post = mean(p$gap[po]), mean_gap_post_full = mean(p$gap_full[po]),
      rmse_vs_full_post = rmspe(p$synthetic[po] - p$synthetic_full[po]),
      weight_change = sum(abs(w$weight_backdate - w$weight_full))
    ))
    weights[[o]] <- cbind(key, w)
    paths[[o]] <- cbind(key, p)
    message(sprintf("%s / %s / %s: fit %s, pre-RMSPE %.2f, gap placebo window %.2f, %s %.2f (full %.2f)",
                    arm, design, o, format_year_set(b$fit_years), f$rmspe_pre, mean(p$gap[pl]),
                    post_period_label(), mean(p$gap[po]), mean(p$gap_full[po])))
  }
  list(fits = do.call(rbind, fits), weights = do.call(rbind, weights), paths = do.call(rbind, paths))
}

one_value <- function(x, what) {
  if (length(x) != 1L || is.na(x)) stop("No unique value for ", what, ".", call. = FALSE)
  x
}

#' The backdated candidates equal the `backdate` rows of run_robustness.R
check_against_robustness <- function(res) {
  for (arm in names(backdate_reference)) {
    for (design in names(backdate_reference[[arm]])) {
      dir <- file.path(scm_root, output_rel(backdate_reference[[arm]][[design]]))
      t <- utils::read.csv(file.path(dir, "robustness_table.csv"))
      w <- utils::read.csv(file.path(dir, "robustness_weights.csv"))
      id <- if (design == "full_path") "backdate" else paste0("backdate_on_", design)
      for (o in arms[[arm]]$outcomes) {
        r <- t[t$arm == arm & t$variant == id & t$outcome == o, ]
        x <- res$fits[res$fits$arm == arm & res$fits$design == design & res$fits$outcome == o, ]
        ww <- w[w$arm == arm & w$variant == id & w$outcome == o, ]
        xw <- res$weights[res$weights$arm == arm & res$weights$design == design & res$weights$outcome == o, ]
        ok <- nrow(r) == 1L && nrow(x) == 1L && r$first_treated_year == x$treatment_year &&
          abs(r$rmspe_pre - x$rmspe_pre) <= 1e-9 * max(1, x$rmspe_pre) &&
          abs(r[[mean_gap_column()]] - x$mean_gap_post) <= 1e-9 * max(1, abs(x$mean_gap_post)) &&
          max(abs(ww$weight[match(xw$unit, ww$unit)] - xw$weight_backdate)) <= 1e-9
        if (!isTRUE(ok)) {
          stop(arm, " / ", design, " [", o, "]: backdated fit differs from ", id, " in ",
               backdate_reference[[arm]][[design]], "/robustness_table.csv; rerun run_robustness.R ",
               "with only=backdate there.", call. = FALSE)
        }
      }
    }
  }
  invisible(TRUE)
}

run_backdate <- function() {
  out <- list()
  for (arm in names(backdate_designs)) {
    for (design in backdate_designs[[arm]]) out[[paste(arm, design)]] <- backdate_design(arm, design)
  }
  bind <- function(k) {
    x <- do.call(rbind, lapply(out, `[[`, k))
    rownames(x) <- NULL
    x
  }
  res <- list(fits = bind("fits"), weights = bind("weights"), paths = bind("paths"))
  assert_unique_keys(res$fits, c("arm", "design", "outcome"), "backdate fits")
  assert_unique_keys(res$weights, c("arm", "design", "outcome", "unit"), "backdate weights")
  assert_unique_keys(res$paths, c("arm", "design", "outcome", "year"), "backdate paths")
  check_against_robustness(res)
  res
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "backdate")
  assert_outputs_writable(rel)
  dir <- file.path(scm_root, rel)
  res <- run_backdate()
  write_csv_file(res$fits, file.path(dir, "backdate_fits.csv"))
  write_csv_file(res$weights, file.path(dir, "backdate_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "backdate_paths.csv"))
  write_run_record(dir)
  print(res$fits[c("arm", "design", "outcome", "fit_years", "rmspe_pre", "rmspe_pre_full",
                   "mean_gap_placebo", "mean_gap_post", "mean_gap_post_full", "rmse_vs_full_post",
                   "weight_change")], digits = 3, row.names = FALSE)
  message("Written to ", rel)
}
