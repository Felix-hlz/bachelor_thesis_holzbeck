# Backdated fits for the combined in-time-placebo / backdating figures
# (README §4, "Backdating (48_)").
#
# Each design is refitted with the first treated year moved to 1984 (01_
# `backdate_year`; 35_ `training_specification()`), i.e. on 1970-1983 or
# 1976-1983, the training windows of the selection's holdout, and carried
# through the post-period: West10 and the backdated synthetic control should
# stay close over 1984-1988 (in-time placebo, ADH 2015 Fig. 4), and from 1989
# the backdated synthetic control should follow the full one (Abadie 2021).
# Designs: the selected design of each arm (its backdated fit is the `backdate`
# row of run_robustness.R, not refitted), the arm-1 complement and the six
# arm-2 multiple-outcome designs with full checks. The full fits are read from
# the run folders.
#
# Outputs (Output/[vintage_rev2005/]diagnostics/backdate/): backdate_paths.csv
# (backdated and full paths by year), backdate_weights.csv, backdate_fits.csv
# (one row per arm, design and outcome) and the run record.
# Run from the repository root after run_headline.R and run_robustness.R:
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

backdate_headline <- selected_variants()
backdate_designs <- list(
  gfcf_total = unique(c(backdate_headline[["gfcf_total"]], complement_variant("gfcf_total"))),
  new_assets_branch = c(backdate_headline[["new_assets_branch"]], "mo_concat", "mo_avg",
                        "mo_combined", "mo_concat_plus_gdp", "mo_avg_plus_gdp",
                        "mo_combined_plus_gdp")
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
  s <- training_specification(spec, cutoff = backdate_year)
  s$variant_id <- paste0(spec$variant_id, "_backdate", backdate_year)
  s$run_type <- "backdate"
  s
}

#' Saved output of run_robustness.R (Output/summary/<file>), read once
robustness_output <- local({
  cache <- list()
  function(file) {
    if (is.null(cache[[file]])) {
      path <- file.path(scm_root, output_rel("summary"), file)
      if (!file.exists(path)) stop("Missing ", path, "; run run_robustness.R first.", call. = FALSE)
      cache[[file]] <<- utils::read.csv(path)
    }
    cache[[file]]
  }
})

#' Backdated fit of the headline: the `backdate` rows of run_robustness.R
#'
#' The variant `backdate` (01_) is the selected design with the treatment date
#' moved to `backdate_year`, the specification `b` built here. The rows must
#' name that design as their base and match `b` in treatment date, fit years
#' and number of donors. Returns the parts of a fit that `backdate_design()`
#' uses: path, weights and pre-RMSPE.
robustness_backdate_fit <- function(b, arm, design, outcome) {
  pick <- function(x) x[x$arm == arm & x$variant == "backdate" & x$outcome == outcome, ]
  row <- pick(robustness_output("robustness_table.csv"))
  path <- pick(robustness_output("robustness_paths.csv"))
  weights <- pick(robustness_output("robustness_weights.csv"))
  ok <- nrow(row) == 1L && identical(row$base, design) &&
    identical(as.integer(row$first_treated_year), b$treatment_year) &&
    identical(row$fit_years, format_year_set(b$fit_years)) &&
    identical(as.integer(row$donors), length(b$donors)) &&
    setequal(weights$unit, b$donors) && !anyDuplicated(weights$unit) &&
    nrow(path) > 0L && !anyDuplicated(path$year)
  if (!isTRUE(ok)) {
    stop(arm, " / ", design, " [", outcome, "]: the `backdate` rows of summary/robustness_*.csv ",
         "do not match the backdated specification; rerun run_robustness.R.", call. = FALSE)
  }
  path <- path[order(path$year), ]
  list(path = path[c("year", "treated", "synthetic", "gap", "period")],
       weights = weights[match(b$donors, weights$unit), c("unit", "weight")],
       rmspe_pre = row$rmspe_pre)
}

backdate_design <- function(arm, design) {
  spec <- variant_specification(arm, design)
  b <- backdate_specification(spec)
  headline <- identical(design, backdate_headline[[arm]])
  panel <- if (!headline) load_panel(spec)
  full_paths <- read_run_csv(spec, "paths.csv")
  full_paths <- full_paths[full_paths$run == "main", ]
  full_weights <- read_run_csv(spec, "weights.csv")
  full_fit <- read_run_csv(spec, "fit.csv")
  placebo_years <- seq.int(b$treatment_year, first_treated_year - 1L)
  post_years <- seq.int(first_treated_year, post_end_year)
  fits <- weights <- paths <- list()
  for (o in spec$outcomes) {
    f <- if (headline) robustness_backdate_fit(b, arm, design, o) else fit_run(panel, b, o)
    fp <- full_paths[full_paths$outcome == o, ]
    fp <- fp[match(f$path$year, fp$year), ]
    fw <- full_weights[full_weights$outcome == o, ]
    w <- data.frame(unit = f$weights$unit, weight_backdate = f$weights$weight,
                    weight_full = fw$weight[match(f$weights$unit, fw$unit)])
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
      rmspe_pre_full = full_fit$rmspe_pre[full_fit$outcome == o],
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
  list(fits = bind("fits"), weights = bind("weights"), paths = bind("paths"))
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "backdate")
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
