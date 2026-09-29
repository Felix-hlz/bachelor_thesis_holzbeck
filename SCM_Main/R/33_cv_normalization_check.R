# Normalization check for the volume index (user decisions 2026-09-28;
# project_context.md, 2026-09-28).
#
# Background. The predecessor normalized every unit's index over its whole
# pre-period. Under ADH cross-validation the training outcome predictor (the
# index averaged over the training window) is then a function of the unit's
# growth from the training to the validation window only, so the training
# predictors carry validation-window information. The baseline therefore
# normalizes over a fixed base, 1976-1978, in both Synth stages: the overlap of
# the two arms' training windows, ending before either validation window.
#
# The check fits three designs of both arms (arm 2: all four outcomes) under
# each normalization base, each used consistently in every Synth stage, so that
# sensitivity to the base can be told apart from sensitivity to the design
# (registry of 2026-09-28):
#   full_path        : the headline (`baseline`, one-stage V)
#   block_avg        : the block-average sensitivity (`block_avg`, one-stage V)
#   cross_validation : the ADH reference (`cv_reference`), documenting why the
#                      base was changed and CV abandoned
#   bases            : 1976-1978 (baseline), whole pre-period (predecessor),
#                      1970-1974 (arm 1 only; first half of its training window)
# Specifications with a changed base are built here with `modifyList()`; the
# headline ones equal the registry variants `norm_preperiod` / `norm_first_half`.
#
# Index points differ between bases (each base = 100). Gaps are therefore also
# reported on a common scale, million EUR at 1995 prices: the index gap times
# West10's own mean level over the base, divided by 100. This rescales the
# indexed model's gap; it is not a level SCM.
#
# Outputs (Output/diagnostics/normalization/):
#   normalization_summary.csv   one row per arm, outcome, design and base
#   normalization_v.csv         V by predictor
#   normalization_weights.csv   donor weights
#   normalization_paths.csv     treated, synthetic and gap by year (index and
#                               million EUR)
#   Figures/normalization_gaps.{pdf,png}  gaps in million EUR, all versions
#
# Run from the repository root (after 13_build_panel.R):
#   Rscript SCM_Main/R/33_cv_normalization_check.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/33_cv_normalization_check.R.",
       call. = FALSE)
}

#' The specifications of the check for one arm, named "<design> / <base>"
#'
#' Designs (registry of 2026-09-28): the headline full path and the
#' block-average sensitivity (both one-stage V) and the ADH cross-validation
#' reference, each under the baseline base 1976-1978, the whole pre-period and
#' (arm 1) the first half of the training window, 1970-1974.
normalization_check_specs <- function(arm) {
  a <- arm_definition(arm)
  with_base <- function(spec, base, suffix) {
    spec <- complete_specification(modifyList(spec, list(normalization_base = base)))
    spec$variant_id <- paste0(spec$variant_id, "_", suffix)
    spec
  }
  designs <- list(
    full_path = baseline_specification(a$arm),
    block_avg = variant_specification(a$arm, "baseline", "block_avg"),
    cross_validation = variant_specification(a$arm, "cv_reference")
  )
  first_half <- if (a$arm %in% variant_registry$norm_first_half$arms) {
    variant_specification(a$arm, "norm_first_half")$normalization_base
  }
  # A combination the specification guard rejects is not defined and is
  # skipped with a message (e.g. block averages with the base 1970-1974: the
  # 1970-1974 block would be 100 for every unit).
  try_base <- function(spec, base, suffix) {
    tryCatch(with_base(spec, base, suffix), error = function(e) {
      message("Skipped ", spec$variant_id, " with base ", paste(format_year_set(base)), ": ",
              conditionMessage(e))
      NULL
    })
  }
  specs <- list()
  for (v in names(designs)) {
    specs[[paste(v, "/ base")]] <- designs[[v]]
    specs[[paste(v, "/ pre_period")]] <- try_base(designs[[v]], "pre_period", "norm_preperiod")
    if (!is.null(first_half)) {
      specs[[paste(v, "/ first_half")]] <- try_base(designs[[v]], first_half, "norm_first_half")
    }
  }
  Filter(Negate(is.null), specs)
}

#' Run the check; returns the tables
run_normalization_check <- function() {
  summary_rows <- v_rows <- w_rows <- path_rows <- list()
  for (arm in names(arms)) {
    specs <- normalization_check_specs(arm)
    panels <- lapply(specs, load_panel)
    for (o in specs[[1L]]$outcomes) {
      for (name in names(specs)) {
        spec <- specs[[name]]
        f <- fit_synth(panels[[name]], spec, outcome = o)
        p <- panels[[name]]
        # Common scale: West10's own mean level over the base, per 100 index points.
        rows <- p$outcome == o & p$unit == spec$treated_unit & p$year %in% spec$normalization_years
        eur_per_point <- mean(p$level_real[rows]) / 100
        gap_eur <- f$path$gap * eur_per_point
        pre <- f$path$period == "pre"
        post <- f$path$period == "post"
        key <- data.frame(arm = arm, outcome = o, design = sub(" / .*$", "", name),
                          v_selection = spec$v_selection,
                          base = format_year_set(spec$normalization_years),
                          variant_id = spec$variant_id, panel_id = spec$panel_id)
        top <- f$weights[order(-f$weights$weight), ][1:4, ]
        summary_rows[[length(summary_rows) + 1L]] <- cbind(key, data.frame(
          rmspe_pre_index = f$rmspe_pre,
          rmspe_post_index = f$rmspe_post,
          rmspe_ratio = f$extra$rmspe_ratio,
          post_mean_gap_index_points = f$extra$post_mean_gap,
          post_mean_gap_pct_of_synthetic = f$extra$post_mean_relative_gap_percent,
          meur_per_index_point = eur_per_point,
          rmspe_pre_meur = rmspe(gap_eur[pre]),
          post_mean_gap_meur = mean(gap_eur[post]),
          # Total V on the outcome predictors (one average, blocks or the full path).
          v_outcome_predictor = sum(f$extra$v$v_weight[grepl(spec$outcome_definition$variable,
                                                             f$extra$v$predictor, fixed = TRUE)]),
          # Attainable pre-RMSPE of the full outcome path (full path only).
          rmspe_pre_attainable = f$extra$outcome_path_optimum_rmspe,
          top_weights = paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
        ))
        v_rows[[length(v_rows) + 1L]] <- cbind(key, f$extra$v)
        w_rows[[length(w_rows) + 1L]] <- cbind(key, f$weights)
        path_rows[[length(path_rows) + 1L]] <- cbind(key, data.frame(
          year = f$path$year, period = f$path$period, treated_index = f$path$treated,
          synthetic_index = f$path$synthetic, gap_index = f$path$gap, gap_meur = gap_eur))
      }
    }
  }
  out <- lapply(list(summary = summary_rows, v = v_rows, weights = w_rows, paths = path_rows),
                function(x) { r <- do.call(rbind, x); rownames(r) <- NULL; r })
  k <- c("arm", "outcome", "design", "base")
  assert_unique_keys(out$summary, k, "normalization summary")
  assert_unique_keys(out$v, c(k, "predictor"), "normalization V")
  assert_unique_keys(out$weights, c(k, "unit"), "normalization weights")
  assert_unique_keys(out$paths, c(k, "year"), "normalization paths")
  out
}

#' Gaps in million EUR (1995 prices), one panel per arm and outcome
draw_normalization_gaps <- function(paths) {
  groups <- unique(paths[c("arm", "outcome")])
  # Colour by base (baseline, whole pre-period, first half), line type by design.
  base_role <- function(x) {
    ifelse(x$base == "1976-1978", "base 1976-1978",
           ifelse(grepl("norm_preperiod$", x$variant_id),
                  "whole pre-period", "first half 1970-1974"))
  }
  paths$role <- base_role(paths)
  cols <- c("base 1976-1978" = "#000000", "whole pre-period" = "#C0392B",
            "first half 1970-1974" = "#2471A3")
  ltys <- c(full_path = "solid", block_avg = "dashed", cross_validation = "dotted")
  old <- graphics::par(mfrow = c(1L, nrow(groups)), mar = c(4, 4.5, 3, 1), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  for (i in seq_len(nrow(groups))) {
    g <- paths[paths$arm == groups$arm[i] & paths$outcome == groups$outcome[i], ]
    graphics::plot(NA, xlim = range(g$year), ylim = range(c(g$gap_meur, 0)), xlab = "year",
                   ylab = "gap, million EUR (1995 prices)",
                   main = paste(groups$arm[i], groups$outcome[i], sep = "\n"), cex.main = 0.85)
    versions <- unique(g[c("role", "design")])
    for (j in seq_len(nrow(versions))) {
      x <- g[g$role == versions$role[j] & g$design == versions$design[j], ]
      graphics::lines(x$year, x$gap_meur, lwd = 2, col = cols[[versions$role[j]]],
                      lty = ltys[[versions$design[j]]])
    }
    graphics::abline(h = 0, lty = "dotted")
    graphics::abline(v = min(g$year[g$period == "post"]) - 0.5, lty = "dotted")
    graphics::legend("bottomleft", legend = paste(versions$role, versions$design, sep = ", "),
                     col = cols[versions$role], lty = ltys[versions$design], lwd = 2,
                     cex = 0.6, bg = "white")
  }
  graphics::mtext(paste("Gap West10 - synthetic by normalization base (both stages) and",
                        "design; index gap times West10's base-period mean level / 100"),
                  outer = TRUE, cex = 0.8)
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, "Output", "diagnostics", "normalization")
  assert_outputs_writable(file.path("Output", "diagnostics", "normalization"))
  res <- run_normalization_check()
  write_csv_file(res$summary, file.path(dir, "normalization_summary.csv"))
  write_csv_file(res$v, file.path(dir, "normalization_v.csv"))
  write_csv_file(res$weights, file.path(dir, "normalization_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "normalization_paths.csv"))
  files <- file.path(dir, "Figures", paste0("normalization_gaps", c(".png", ".pdf")))
  for (f in files) assert_writable_target(f)
  dir.create(file.path(dir, "Figures"), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(files[1], width = 15, height = 4.6, units = "in", res = 200)
  tryCatch(draw_normalization_gaps(res$paths), finally = grDevices::dev.off())
  grDevices::pdf(files[2], width = 15, height = 4.6)
  tryCatch(draw_normalization_gaps(res$paths), finally = grDevices::dev.off())
  print(res$summary[c("arm", "outcome", "design", "base", "rmspe_pre_index",
                      "rmspe_pre_attainable", "post_mean_gap_pct_of_synthetic",
                      "rmspe_pre_meur", "post_mean_gap_meur", "v_outcome_predictor",
                      "top_weights")],
        digits = 3, row.names = FALSE)
}
