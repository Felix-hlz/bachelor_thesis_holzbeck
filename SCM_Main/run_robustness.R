# Robustness table: the main fit of every registered design (README §2.1),
# compared with the selected design's gap and with the range of its in-space
# placebo gaps (ADH 2010, 2015; Abadie 2021). Robustness variants are deltas
# of the arm's selected candidate (01_ `robustness_base()`).
#
# Inputs: the prepared panels, Output/selection/ (35_; the candidates' refits
# are read from selection_fits.rds, not fitted again) and the selected
# design's inference output (run_headline.R, R/30_inference.R).
# Outputs (Output/summary/): robustness_table.csv (one row per arm, variant
# and outcome), robustness_weights.csv, robustness_paths.csv (its `backdate`
# rows are the selected design's backdated fit in 48_backdate.R) and the run
# record.
# Run from the repository root: Rscript SCM_Main/run_robustness.R

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(script)), "R", "00_setup.R"))
for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
            "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
            "21_est_mult_outcomes.R")) {
  source_module(f)
}

#' Main fit of one outcome with the specification's estimator
fit_estimator <- function(panel, spec, outcome) {
  switch(spec$estimator,
         synth = fit_synth(panel, spec, outcome = outcome),
         multiout = fit_multiout(panel, spec, outcome = outcome))
}

#' The selection's refit of a candidate for one outcome (35_
#' `selection_fits.rds`); NULL if the selection did not fit this outcome or
#' its saved specification differs from `spec`
selection_fits <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) cache <<- readRDS(file.path(scm_root, selection_rel("selection_fits.rds")))
    cache
  }
})
selection_fit <- function(spec, outcome) {
  for (x in selection_fits()) {
    if (identical(x$arm, spec$arm) && identical(x$candidate, spec$variant_id) &&
        identical(x$outcome, outcome) && !length(specification_differences(x$specification, spec))) {
      return(x$fit)
    }
  }
  NULL
}

stack <- function(x) {
  out <- do.call(rbind, x)
  rownames(out) <- NULL
  out
}

# Every fit's mean gap over the run's post-period, whatever the variant's own
# treatment date: "mean_gap_1989_2002" (StaLa) or "mean_gap_1989_2006"
# (Revision 2005; 01_ `mean_gap_column()`).
gap_col <- mean_gap_column()
headline_gap_col <- paste0("headline_", gap_col)

#' Smallest and largest mean post gap of the base candidate's in-space placebos
headline_placebo_range <- function(arm, base) {
  file <- file.path(scm_root, "Output", variant_specification(arm, base)$output_dir, "inference",
                    "permutation_ratios.csv")
  if (!file.exists(file)) {
    stop("Missing ", file, ". Run run_headline.R and R/30_inference.R first.", call. = FALSE)
  }
  r <- utils::read.csv(file)
  do.call(rbind, lapply(split(r, r$outcome), function(x) {
    placebo <- x$mean_post_gap[!x$is_treated]
    out <- data.frame(outcome = x$outcome[1L], headline_gap = x$mean_post_gap[x$is_treated],
                      headline_placebo_gap_min = min(placebo), headline_placebo_gap_max = max(placebo))
    names(out)[names(out) == "headline_gap"] <- headline_gap_col
    out
  }))
}

#' Table row, weights and path of one main fit
fit_record <- function(fit, spec) {
  w <- fit$weights
  top <- w[w$weight > 0.001, ]  # weights listed in the table
  top <- top[order(-top$weight), ]
  common <- fit$path$year %in% seq.int(first_treated_year, post_end_year)
  opt <- fit$extra$outcome_path_optimum
  row <- data.frame(
    arm = spec$arm, variant = spec$variant_id, checks = spec$checks,
    base = if (is.null(spec$base)) NA_character_ else spec$base,
    form = spec$form, v_search = v_search_label(spec), outcome = fit$outcome, gap_unit = gap_unit(spec),
    first_treated_year = spec$treatment_year, fit_years = format_year_set(spec$fit_years),
    post_years = format_year_set(spec$post_years), donors = length(spec$donors),
    excluded = paste(setdiff(spec$donor_pool, spec$donors), collapse = ","),
    rmspe_pre = fit$rmspe_pre, rmspe_pre_attainable = fit$extra$outcome_path_optimum_rmspe,
    rmspe_post = fit$rmspe_post, post_pre_ratio = fit$extra$rmspe_ratio,
    mean_post_gap = fit$extra$post_mean_gap,
    mean_post_gap_pct_of_synthetic = fit$extra$post_mean_relative_gap_percent,
    mean_gap_window = mean(fit$path$gap[common]),
    weights = paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
  )
  names(row)[names(row) == "mean_gap_window"] <- gap_col
  path <- cbind(arm = spec$arm, variant = spec$variant_id, outcome = fit$outcome, fit$path,
                synthetic_optimum = if (is.null(opt)) NA_real_ else opt$path$synthetic,
                gap_optimum = if (is.null(opt)) NA_real_ else opt$path$gap)
  list(row = row, weights = cbind(arm = spec$arm, variant = spec$variant_id, outcome = fit$outcome,
                                  w[c("unit", "weight")]),
       path = path)
}

bases <- selected_variants()[names(arms)]
records <- list()
for (arm in names(arms)) {
  headline_placebo_range(arm, bases[[arm]])  # stops early if the inference output is missing
  for (spec in arm_specifications(arm)) {
    panel <- load_panel(spec)
    for (o in spec$outcomes) {
      fit <- selection_fit(spec, o)
      from_selection <- !is.null(fit)
      if (!from_selection) fit <- fit_estimator(panel, spec, o)
      records[[length(records) + 1L]] <- fit_record(fit, spec)
      message(sprintf("%s / %s / %s: pre-RMSPE %.3f, mean post gap %.2f (%.2f%%)%s", arm,
                      spec$variant_id, o, fit$rmspe_pre, fit$extra$post_mean_gap,
                      fit$extra$post_mean_relative_gap_percent,
                      if (from_selection) " [from the selection]" else ""))
    }
  }
}

table <- stack(lapply(records, `[[`, "row"))
table$row_order <- seq_len(nrow(table))
ranges <- stack(lapply(names(arms), function(a) cbind(arm = a, headline_placebo_range(a, bases[[a]]))))
table <- merge(table, ranges, by = c("arm", "outcome"), all.x = TRUE, sort = FALSE)
table <- table[order(table$row_order), ]
table$row_order <- NULL
# The placebo range applies only to fits on the headline's scale (the volume
# index); `rate` is compared with its own placebos.
on_index_scale <- startsWith(table$gap_unit, index_unit)
table[!on_index_scale, c(headline_gap_col, "headline_placebo_gap_min",
                         "headline_placebo_gap_max")] <- NA
table$within_headline_placebo_range <- ifelse(
  on_index_scale, table[[gap_col]] >= table$headline_placebo_gap_min &
    table[[gap_col]] <= table$headline_placebo_gap_max, NA)
rownames(table) <- NULL

# The placebo file's treated row must be the selected design's fit of this run.
for (a in names(arms)) {
  r <- table[table$arm == a & table$variant == bases[[a]], ]
  if (!nrow(r) || any(abs(r[[gap_col]] - r[[headline_gap_col]]) > 1e-9 * pmax(1, abs(r[[gap_col]])))) {
    stop(a, ": the placebo range of ", bases[[a]], " does not belong to its fit in this run; ",
         "rerun run_headline.R and R/30_inference.R for it.", call. = FALSE)
  }
}

dir <- file.path(scm_root, output_rel("summary"))
write_csv_file(table, file.path(dir, "robustness_table.csv"))
write_csv_file(stack(lapply(records, `[[`, "weights")), file.path(dir, "robustness_weights.csv"))
write_csv_file(stack(lapply(records, `[[`, "path")), file.path(dir, "robustness_paths.csv"))
write_run_record(dir)

print(table[c("arm", "variant", "base", "outcome", "rmspe_pre", "rmspe_pre_attainable",
              "mean_post_gap_pct_of_synthetic", gap_col, "within_headline_placebo_range")],
      digits = 3, row.names = FALSE)
message("Written to ", output_rel("summary"))
