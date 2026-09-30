# Pre-treatment holdout check of the headline and Alternative 2 (user
# decisions 2026-09-29; project_context.md, 2026-09-29). Replaces the
# candidate comparison of 2026-09-28 (archived in
# Archive/SCM_Main_2026-09-29/).
#
# Question: how well do the headline (`baseline`, full outcome path) and
# Alternative 2 (`two_avg`, two outcome averages) predict West10's own
# pre-treatment outcomes when every part of the procedure uses only the years
# before 1985?
#
# Design:
#   - each specification is rebuilt through the registry with the treatment
#     date moved to 1985 (`complete_specification()`), so predictors, V and W
#     use 1970-1984 (arm 1) / 1976-1984 (arm 2) only: the covariates average
#     the last 8 / 6 years (1977-1984 / 1979-1984), schooling 1975/1980, the
#     investment covariate over the same window; Alternative 2 keeps one
#     outcome average, 1976-1984 (its late average is truncated away);
#   - the normalization base 1976-1978 lies inside every fit window, so no
#     held-out year enters any unit's scale;
#   - held-out years 1985-1988 (the last pre-treatment year is 1988; the
#     first treated year is 1989);
#   - Synth's default optimizer, as in every fit; full-path fits also report
#     the attainable optimum and its held-out RMSPE;
#   - Alternative 1 (`adh_cv`) is not held out: its arm-2 validation window
#     (1983-1988) would reach the held-out years, and the design is reported
#     for its fit only.
# The full-sample fits (treatment 1989) are included for reference. The
# held-out years were also used in earlier design comparisons, so this is
# model-development evidence, not an untouched test.
#
# Outputs (Output/diagnostics/holdout/):
#   holdout_fits.csv     one row per arm, outcome, design and sample
#   holdout_weights.csv  donor weights of every fit
#   holdout_paths.csv    treated, synthetic and gap by year of every fit
#   Figures/holdout_gaps.{pdf,png}  gaps of the 1985 fits, both designs
#   input_manifest.csv, session_info.txt  run record (write_run_record())
#
# Run from the repository root (after 13_build_panel.R):
#   Rscript SCM_Main/R/34_holdout_check.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/34_holdout_check.R.",
       call. = FALSE)
}

holdout_cutoff <- 1985L
holdout_designs <- c("baseline", "two_avg")

#' The holdout specification of a completed specification: treatment date
#' moved to the cutoff, every derived field (windows, stages) recomputed
holdout_specification <- function(spec, cutoff = holdout_cutoff) {
  s <- complete_specification(modifyList(spec, list(treatment_year = cutoff)))
  s$variant_id <- paste0(spec$variant_id, "_holdout", cutoff)
  s$run_type <- "holdout"
  if (!all(s$normalization_years %in% s$fit_years)) {
    stop(s$variant_id, ": the normalization base must lie inside the fit window.", call. = FALSE)
  }
  s
}

#' Run both designs, both arms, all outcomes, holdout and full sample
run_holdout_check <- function() {
  fit_rows <- w_rows <- path_rows <- list()
  for (arm in names(arms)) {
    for (design in holdout_designs) {
      full <- variant_specification(arm, design)
      outcome_var <- full$outcome_definition$variable
      for (sample in c("holdout", "full_sample")) {
        spec <- if (sample == "holdout") holdout_specification(full) else full
        panel <- load_panel(spec)
        for (o in spec$outcomes) {
          f <- fit_synth(panel, spec, outcome = o)
          g <- f$path
          held <- g$year >= holdout_cutoff & g$year < first_treated_year
          opt <- f$extra$outcome_path_optimum
          v <- f$extra$v
          top <- f$weights[f$weights$weight > 0.001, ]
          top <- top[order(-top$weight), ]
          key <- data.frame(arm = arm, outcome = o, design = design, sample = sample)
          fit_rows[[length(fit_rows) + 1L]] <- cbind(key, data.frame(
            fit_years = format_year_set(spec$fit_years),
            outcome_predictors = paste(vapply(Filter(function(x) identical(x[[1L]], outcome_var) &&
                                                       length(x[[2L]]) > 1L, spec$stages$main$special),
                                              function(x) format_year_set(x[[2L]]), ""), collapse = " | "),
            covariate_window = format_year_set(spec$stages$main$predictor_years),
            rmspe_fit = f$rmspe_pre,
            rmspe_fit_optimum = f$extra$outcome_path_optimum_rmspe,
            rmspe_holdout = if (sample == "holdout") rmspe(g$gap[held]) else NA_real_,
            rmspe_holdout_optimum = if (sample == "holdout" && !is.null(opt)) {
              rmspe(opt$path$gap[held])
            } else NA_real_,
            mean_gap_holdout = if (sample == "holdout") mean(g$gap[held]) else NA_real_,
            mean_gap_holdout_pct = if (sample == "holdout") {
              100 * mean(g$gap[held] / g$synthetic[held])
            } else NA_real_,
            post_mean_gap_pct = if (sample == "full_sample") f$extra$post_mean_relative_gap_percent else NA_real_,
            v_outcome = sum(v$v_weight[grepl(outcome_var, v$predictor, fixed = TRUE)]),
            top_weights = paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
          ))
          w_rows[[length(w_rows) + 1L]] <- cbind(key, f$weights)
          path_rows[[length(path_rows) + 1L]] <- cbind(key, g)
        }
      }
    }
  }
  bind <- function(x) { out <- do.call(rbind, x); rownames(out) <- NULL; out }
  fits <- bind(fit_rows)
  weights <- bind(w_rows)
  paths <- bind(path_rows)
  assert_unique_keys(fits, c("arm", "outcome", "design", "sample"), "holdout fits")
  assert_unique_keys(weights, c("arm", "outcome", "design", "sample", "unit"), "holdout weights")
  list(fits = fits, weights = weights, paths = paths)
}

#' Gaps of the 1985 fits, one panel per arm and outcome, both designs
draw_holdout_gaps <- function(paths) {
  x <- paths[paths$sample == "holdout" & paths$year < first_treated_year, ]
  groups <- unique(x[c("arm", "outcome")])
  old <- graphics::par(mfrow = c(1L, nrow(groups)), mar = c(4, 4, 3, 1), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  for (i in seq_len(nrow(groups))) {
    g <- x[x$arm == groups$arm[i] & x$outcome == groups$outcome[i], ]
    graphics::plot(NA, xlim = range(g$year), ylim = range(g$gap), xlab = "",
                   ylab = "gap (index points)", main = groups$outcome[i], cex.main = 0.9)
    graphics::abline(h = 0, col = "grey60")
    graphics::abline(v = holdout_cutoff - 0.5, lty = 3)
    for (d in holdout_designs) {
      y <- g[g$design == d, ]
      graphics::lines(y$year, y$gap, lty = match(d, holdout_designs), lwd = 1.5)
    }
    if (i == 1L) graphics::legend("bottomleft", legend = c("full path", "two averages"),
                                  lty = 1:2, cex = 0.7, bg = "white")
  }
  graphics::mtext(paste("Fit to 1984, held-out 1985-1988 (right of the dotted line);",
                        "base 1976-1978"), outer = TRUE, cex = 0.8)
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, "Output", "diagnostics", "holdout")
  assert_outputs_writable(file.path("Output", "diagnostics"))
  res <- run_holdout_check()
  write_csv_file(res$fits, file.path(dir, "holdout_fits.csv"))
  write_csv_file(res$weights, file.path(dir, "holdout_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "holdout_paths.csv"))
  files <- file.path(dir, "Figures", paste0("holdout_gaps", c(".png", ".pdf")))
  for (f in files) assert_writable_target(f)
  dir.create(file.path(dir, "Figures"), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(files[1], width = 15, height = 4.2, units = "in", res = 200)
  tryCatch(draw_holdout_gaps(res$paths), finally = grDevices::dev.off())
  grDevices::pdf(files[2], width = 15, height = 4.2)
  tryCatch(draw_holdout_gaps(res$paths), finally = grDevices::dev.off())
  # Input manifest (MD5s) and sessionInfo() of this run.
  write_run_record(dir)
  print(res$fits[c("arm", "outcome", "design", "sample", "outcome_predictors", "covariate_window",
                   "rmspe_fit", "rmspe_fit_optimum", "rmspe_holdout", "rmspe_holdout_optimum",
                   "mean_gap_holdout_pct", "post_mean_gap_pct")], digits = 4, row.names = FALSE)
}
