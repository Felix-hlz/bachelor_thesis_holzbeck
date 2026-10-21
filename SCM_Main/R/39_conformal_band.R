##########################################################################
# Prediction band of Synth 1.2-0 (`Synth::synth_inference()`, conformal
# option) for the main fits, with an in-time diagnostic.
#
# The package's band (user decision 2026-10-04, 90%): the synthetic path plus
# and minus q, where q is the order statistic k = ceiling((n + 1)(1 - alpha))
# of the absolute pre-period gaps of the fitted synthetic control (n fit
# years). The package calls it split-conformal after Chernozhukov, Wüthrich
# and Zhu (2021). It is not their procedure: CWZ estimate the counterfactual
# under the null using all periods and permute the residuals (CWZ 2021, p.
# 1850), and a split-conformal band would calibrate on observations not used
# for the fit. Here the gaps that calibrate the band are the in-sample
# residuals the weights were fitted to. Labelled accordingly in every output:
# "Synth 1.2-0 prediction band"; reported next to the permutation test
# (30_inference.R), not as a replacement.
#
# In-time diagnostic: the same band for the in-time placebo fit (treatment
# moved to 1980 in arm 1 / 1983 in arm 2; no treatment in its "post" years),
# so the share of placebo-post years outside the band shows how the band
# behaves without a treatment. With the arm-2 in-time fit's 7 pre-period
# years the 90% band is infinite (k > n), and the diagnostic is
# uninformative there; reported as such.
#
# Checks: the package's pre- and post-period years equal the fit's; its
# treated and synthetic paths equal the fit's; q is recomputed from the gaps.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   conformal_band.csv     one row per outcome, run (main, in_time) and year:
#                          treated, synthetic, gap, lower, upper, outside
#   conformal_summary.csv  one row per outcome and run: alpha, n_pre, k, q,
#                          post years outside the band
#   Figures/conformal_band_<outcome>.{pdf,png}  main fit and in-time placebo
#   input_manifest.csv, session_info.txt        run record
#
# Run from the repository root (a few minutes; refits the main and in-time
# fits), with variant ids as arguments (default: the selected estimator of
# each arm plus `full_path` in both arms, and since 2026-10-12, when
# `full_path` became the arm-1 main specification, the arm-1 complement
# `blocks3`):
#   Rscript SCM_Main/R/39_conformal_band.R
#   Rscript SCM_Main/R/39_conformal_band.R gfcf_total:blocks3
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R", "30_inference.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("write_figure")) {
  stop("Source R/00_setup.R, 01_, 13_, 20_est_synth.R and 30_inference.R before ",
       "R/39_conformal_band.R.", call. = FALSE)
}

band_label <- "Synth 1.2-0 prediction band (synth_inference, conformal option)"

#' The package's band for one fit, checked against the fit
conformal_band <- function(fit, spec, run) {
  alpha <- spec$inference$conformal_alpha
  warnings <- character()
  inf <- withCallingHandlers(
    Synth::synth_inference(fit$extra$synth_main, fit$extra$dataprep_main,
                           method = "conformal", alpha = alpha,
                           treatment_time = spec$treatment_year),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  label <- paste0(spec$variant_id, " [", fit$outcome, ", ", run, "]")
  path <- fit$path
  pre <- path$period == "pre"
  post <- path$period == "post"
  if (!identical(as.integer(inf$time), path$year) || !identical(inf$pre_idx, which(pre)) ||
      !identical(inf$post_idx, which(post)) ||
      max(abs(inf$treated - path$treated)) > 1e-10 ||
      max(abs(inf$synthetic - path$synthetic)) > 1e-10) {
    stop(label, ": the package's periods or paths differ from the fit.", call. = FALSE)
  }
  # q recomputed: order statistic k of the absolute pre-period gaps.
  r <- sort(abs(path$gap[pre]))
  n <- length(r)
  k <- ceiling((n + 1) * (1 - alpha))
  q <- if (k > n) Inf else r[k]
  if (!identical(is.infinite(q), is.infinite(inf$conformal_q)) ||
      (is.finite(q) && abs(q - inf$conformal_q) > 1e-12)) {
    stop(label, ": conformal q not reproduced.", call. = FALSE)
  }
  outside <- post & abs(path$gap) > q
  band <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, run = run, year = path$year,
    period = path$period, treated = path$treated, synthetic = path$synthetic, gap = path$gap,
    lower = inf$intervals[, "lower"], upper = inf$intervals[, "upper"],
    outside_band = ifelse(post, outside, NA)
  )
  summary <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, run = run,
    first_treated_year = spec$treatment_year, method = band_label, alpha = alpha,
    n_pre = n, k = k, q = q, gap_unit = gap_unit(spec),
    n_post = sum(post), post_outside = sum(outside), share_post_outside = mean(outside[post]),
    rmspe_pre = fit$rmspe_pre, mean_post_gap = mean(path$gap[post]),
    note = if (is.finite(q)) "" else paste("band infinite: k > n_pre;", paste(unique(warnings), collapse = " "))
  )
  list(band = band, summary = summary)
}

#' Figure: main fit (left) and in-time placebo (right) with the band
draw_conformal_band <- function(band, summary, spec, outcome) {
  old <- graphics::par(mfrow = c(1L, 2L), mar = c(4, 4, 3, 1), oma = c(2, 0, 2, 0))
  on.exit(graphics::par(old))
  for (run in c("main", "in_time")) {
    b <- band[band$run == run, ]
    s <- summary[summary$run == run, ]
    finite <- is.finite(s$q)
    ylim <- range(c(b$treated, b$synthetic, if (finite) c(b$lower, b$upper)))
    graphics::plot(NA, xlim = range(b$year), ylim = ylim, xlab = "",
                   ylab = paste("outcome,", gap_unit(spec)),
                   main = sprintf("%s: %d%% band, %s", if (run == "main") "Main fit" else "In-time placebo",
                                  round(100 * (1 - s$alpha)),
                                  if (finite) sprintf("%d of %d post years outside", s$post_outside, s$n_post)
                                  else sprintf("infinite (n_pre = %d)", s$n_pre)),
                   cex.main = 0.85)
    if (finite) {
      graphics::polygon(c(b$year, rev(b$year)), c(b$lower, rev(b$upper)),
                        col = grDevices::rgb(0, 0, 0, 0.15), border = NA)
    }
    graphics::lines(b$year, b$treated, lwd = 2)
    graphics::lines(b$year, b$synthetic, lwd = 2, lty = 2)
    graphics::abline(v = s$first_treated_year - 0.5, lty = 3)
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot(0, 0, type = "n", bty = "n", xaxt = "n", yaxt = "n")
  graphics::legend("bottom", c("West10", "synthetic", "Synth 1.2-0 prediction band"), lty = c(1, 2, NA),
                   lwd = c(2, 2, NA), pch = c(NA, NA, 15),
                   col = c("black", "black", grDevices::rgb(0, 0, 0, 0.3)), horiz = TRUE,
                   bty = "n", cex = 0.75)
  graphics::mtext(sprintf("Arm %d | %s | %s", arms[[spec$arm]]$number, outcome, spec$variant_id),
                  side = 3, line = -1.5, cex = 0.8)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  targets <- run_targets(if (length(args)) args else c("selected", "full_path", "gfcf_total:blocks3"))
  rows <- list()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    in_time <- in_time_specification(spec)
    panel <- load_panel(spec)
    panel_in_time <- load_panel(in_time)
    res <- lapply(spec$outcomes, function(o) {
      main <- conformal_band(fit_synth(panel, spec, outcome = o), spec, "main")
      it <- conformal_band(fit_synth(panel_in_time, in_time, outcome = o), in_time, "in_time")
      list(band = rbind(main$band, it$band), summary = rbind(main$summary, it$summary))
    })
    names(res) <- spec$outcomes
    bind <- function(part) {
      out <- do.call(rbind, lapply(res, `[[`, part))
      rownames(out) <- NULL
      out
    }
    rel <- file.path("Output", spec$output_dir, "inference")
    dir <- file.path(scm_root, rel)
    assert_outputs_writable(rel)
    band <- bind("band")
    summary <- bind("summary")
    # The in-time rows carry the in-time specification's variant id; keep the
    # parent variant for the files of this folder.
    band$variant <- spec$variant_id
    summary$variant <- spec$variant_id
    write_csv_file(band, file.path(dir, "conformal_band.csv"))
    write_csv_file(summary, file.path(dir, "conformal_summary.csv"))
    for (o in spec$outcomes) {
      write_figure(function() draw_conformal_band(band[band$outcome == o, ],
                                                  summary[summary$outcome == o, ], spec, o),
                   file.path(dir, "Figures", paste0("conformal_band_", o)), width = 11, height = 5)
    }
    write_run_record(dir)
    rows[[spec$output_dir]] <- cbind(arm = arm, summary)
  }
  rows <- do.call(rbind, rows)
  rownames(rows) <- NULL
  print(rows[c("arm", "variant", "outcome", "run", "n_pre", "k", "q", "n_post", "post_outside",
               "mean_post_gap", "note")], digits = 4, row.names = FALSE)
}
