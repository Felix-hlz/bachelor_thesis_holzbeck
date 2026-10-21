# Index-scale check of the headlines (user request 2026-10-09; README §4).
#
# Refits the selected estimator of each arm (35_; arm 1 `blocks3` until
# 2026-10-12, since then `full_path` in both arms) on a log index, L = 100 * ln(index / 100), instead of the index
# in index points, and compares the two forms. Panel, donors, years,
# predictors and Synth settings are unchanged; only the outcome column, and
# with it every outcome predictor, is transformed in memory. The prepared
# panels are not changed. The weights do not depend on the constant or scale
# of the log (Synth rescales predictors; weights sum to one), so this choice
# only gives readable units (log points, about % of the base).
#
# Both forms are compared in index points, the log paths converted back with
# index = 100 * exp(L / 100):
#   - pre-RMSPE over the fit years;
#   - mean gap 1989-2002 in % of the synthetic control;
#   - the donor weights and their shift (half the sum of absolute differences).
# The refitted index form must reproduce the headline's fit.csv.
#
# Output: Output/diagnostics/log_index/log_index_check.{csv,tex} and run record.
# Default runs: the two headlines and the arm-1 complement `blocks3` (until
# 2026-10-12: the headlines, arm 1 `blocks3`, plus arm-1 `full_path` as a
# scale-only reference). `full_path` uses direct weights without a V search,
# so its difference isolates the scale; `blocks3`'s V search can stop at
# different local solutions (README §2.0, donor-order check), so its
# difference mixes scale and search (since 2026-10-12 the best of several
# starts, 20_ `multistart_synth()`).
# Scope (since 2026-10-21, static code review): Synth designs only. Each
# outcome is then a separate fit on the one outcome column that is
# transformed. Multiple-outcome designs are rejected: they also match or
# report series in other columns (`real_gdp_index`, `total_gfcf`) that would
# stay in levels while their paths were converted back as if logged.
# Run from the repository root (variant ids as in run_headline.R):
#   Rscript SCM_Main/R/47_log_index_check.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R", "12_data_covariates.R",
              "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}

#' Donor weights above 0.001 as "unit weight, ..." (largest first)
weight_list <- function(w) {
  w <- w[w$weight > 0.001, ]
  paste(sprintf("%s %.2f", w$unit, w$weight)[order(-w$weight)], collapse = ", ")
}

#' Index and log-index fits of one specification, every outcome
log_index_check <- function(spec) {
  if (!identical(spec$estimator, "synth")) {
    stop(spec$variant_id, ": the log-index check supports Synth designs only (estimator '",
         spec$estimator, "').", call. = FALSE)
  }
  panel <- load_panel(spec)
  v <- spec$outcome_definition$variable
  panel_log <- panel
  panel_log[[v]] <- 100 * log(panel[[v]] / 100)
  ref <- file.path(scm_root, "Output", spec$output_dir, "fit.csv")
  ref <- if (file.exists(ref)) utils::read.csv(ref)
  do.call(rbind, lapply(spec$outcomes, function(o) {
    a <- fit_synth(panel, spec, outcome = o)
    b <- fit_synth(panel_log, spec, outcome = o)
    r <- ref$rmspe_pre[ref$outcome == o]
    if (length(r) == 1L && abs(r - a$rmspe_pre) > 1e-6 * r) {
      stop(spec$variant_id, " [", o, "]: index refit differs from fit.csv.", call. = FALSE)
    }
    tr <- 100 * exp(b$path$treated / 100)
    sy <- 100 * exp(b$path$synthetic / 100)
    pre <- b$path$period == "pre"
    post <- b$path$period == "post"
    w <- merge(a$weights, b$weights, by = "unit", suffixes = c("_index", "_log"))
    data.frame(arm = spec$arm, variant = spec$variant_id, outcome = o,
               rmspe_pre_index = a$rmspe_pre, rmspe_pre_log = rmspe((tr - sy)[pre]),
               gap_pct_index = a$extra$post_mean_relative_gap_percent,
               gap_pct_log = 100 * mean(tr[post] / sy[post] - 1),
               weight_shift = sum(abs(w$weight_index - w$weight_log)) / 2,
               weights_index = weight_list(a$weights), weights_log = weight_list(b$weights))
  }))
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  targets <- run_targets(if (length(args)) args else c("selected", "gfcf_total:blocks3"))
  res <- do.call(rbind, lapply(seq_len(nrow(targets)), function(k) {
    log_index_check(variant_specification(targets$arm[k], targets$variant[k]))
  }))
  rel <- output_rel("diagnostics", "log_index")
  assert_outputs_writable(rel)
  dir <- file.path(scm_root, rel)
  write_csv_file(res, file.path(dir, "log_index_check.csv"))
  num <- function(x, d) gsub("-", "$-$", formatC(x, format = "f", digits = d), fixed = TRUE)
  rows <- sprintf("%s & %s & %s & %s & %s & %s & %s & %s \\\\", ifelse(res$arm == "gfcf_total", "1", "2"),
                  gsub("_", "\\\\_", res$variant), gsub("_", " ", res$outcome),
                  num(res$rmspe_pre_index, 2), num(res$rmspe_pre_log, 2),
                  num(res$gap_pct_index, 1), num(res$gap_pct_log, 1), num(res$weight_shift, 2))
  tex <- c("\\begin{table}[htbp]", "\\centering", "\\small",
           "\\caption{Headline estimates on the index and on a log index}", "\\label{tab:log-index}",
           "\\begin{tabular}{lllrrrrr}", "\\hline",
           " & & & \\multicolumn{2}{c}{Pre-RMSPE} & \\multicolumn{2}{c}{Mean gap (\\%)} & Weight \\\\",
           "Arm & Estimator & Outcome & Index & Log & Index & Log & shift \\\\", "\\hline", rows, "\\hline",
           "\\end{tabular}", "\\par\\smallskip",
           "\\begin{minipage}{0.95\\linewidth}\\footnotesize",
           paste("\\textit{Notes:} Main specification of each arm (\\texttt{full\\_path}, direct",
                 "weights without V search, so its difference isolates the scale) and the arm-1",
                 "complement \\texttt{blocks3}, refitted on $100\\ln(\\text{index}/100)$. Pre-RMSPE in index",
                 "points over the fit years, log paths converted back to index points; mean gap",
                 "1989--2002 in \\% of the synthetic control; weight shift: half the sum of absolute",
                 "differences of the donor weights. The V search of \\texttt{blocks3} (best of several",
                 "starts) can stop at different local solutions, so its difference mixes scale and search."),
           "\\end{minipage}", "\\end{table}")
  f <- file.path(dir, "log_index_check.tex")
  assert_writable_target(f)
  writeLines(tex, f, useBytes = TRUE)
  write_run_record(dir)
  print(res, digits = 3, row.names = FALSE)
  message("Written to ", rel)
}
