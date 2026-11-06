##########################################################################
# Permutation inference (in-space placebos) for the SCM_Main analysis.
#
# The test of Abadie, Diamond and Hainmueller (2010, JASA, §3.3, Figures 4-8)
# as applied to West Germany in ADH (2015, AJPS, p. 507 and Figure 5;
# `rep_updated.r`, block "Figure 5"), computed by the package (Synth 1.2-0,
# Synth::synth_mspe_test(); 2026-10-02):
#   - every donor in turn is treated, with the other donors and West10 as its
#     donor pool (ADH include West Germany among the placebo donors); the fits
#     are run by Synth::synth_placebos() in run_headline.R and saved in
#     placebos_<outcome>.rds and paths.csv, so nothing is refitted here;
#   - the test statistic of each unit is the ratio of its post- to its
#     pre-treatment MSPE (ADH 2010; Synth::synth_mspe_test()). Tables and figures
#     report the RMSPE ratio of ADH (2015), its square root, which ranks the
#     units identically;
#   - the p-value is Synth::synth_mspe_test()'s: the share of all units, West10
#     included, whose ratio is at least as large as West10's (rank / N with
#     rank 1 = largest, ties counted against West10). It uses **all** units:
#     run_headline.R stops if a placebo refit fails, and no pre-fit filter
#     enters the p-value (README §4). With N units the smallest attainable
#     p-value is 1/N: 1/17 in arm 1, 1/9 in arm 2;
#   - check: the ratios, rank and p-value are recomputed from paths.csv and
#     must equal the package's;
#   - the placebo gap plots of ADH (2010, Figures 4-7) are drawn twice: with
#     all units, and without the units whose pre-period MSPE exceeds
#     `inference$plot_filter_pre_mspe_multiple` (5) times West10's (ADH 2010,
#     Figure 6). The filter is used for the plots only.
#
# Multiple-outcome runs (estimator "multiout"; since 2026-10-08, user request:
# basic inference for the arm-2 runs) have no package placebo object.
# run_headline.R refits their placebos with fit_multiout(), and the same
# statistic and p-value are computed from paths.csv. Sun et al. (2025, §4.4):
# the permutation "can be applied directly" with multiple outcomes. Tian et
# al. (2026, Online Appendix B.3.3) use a one-sided variant; this script keeps
# the two-sided statistic of the headline, so the runs are comparable.
#
# Applied by default to the estimator selected for each arm
# (35_estimator_selection.R; `selected`; user decision 2026-10-01: inference
# for the selected estimator only); other variants with `checks = "full"`
# can be named.
#
# Inputs of a run folder: placebos_<outcome>.rds (class synth_placebos) and
# the long path table paths.csv (columns outcome, run, treated_unit,
# excluded, year, treated, synthetic, gap, period); only the runs "main" and
# "in_space" enter.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   permutation_ratios.csv   one row per outcome and unit
#   permutation_test.csv     one row per outcome: West10's ratio, rank and
#                            p-value
#   Figures/permutation_ratios_<outcome>.{pdf,png}  ADH (2015) Figure 5
#   Figures/placebo_gaps_<outcome>.{pdf,png}        ADH (2010) Figures 4, 6
#   input_manifest.csv, session_info.txt            run record
#
# Run from the repository root after run_headline.R (a few seconds), with the
# variant ids as arguments (default: `selected`; a variant whose paths.csv
# does not exist yet is skipped with a message):
#   Rscript SCM_Main/R/30_inference.R
#   Rscript SCM_Main/R/30_inference.R spill_trade
#   Rscript SCM_Main/R/30_inference.R selected_rate   # rate on the rate selection's candidates
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}
if (!exists("scm_root") || !exists("base_specification")) {
  stop("Source R/00_setup.R and 01_specifications.R before R/30_inference.R.", call. = FALSE)
}

unit_label <- function(unit) ifelse(unit == treated_unit, "West10", unit)

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

#' The main run and the in-space placebos of a run folder, checked
#'
#' Reads Output/<arm>/<variant>/paths.csv and checks, per outcome: the
#' treated unit once as "main" and every donor once as "in_space", each over
#' the plot years; the period labels of the specification; no missing gaps in
#' the pre- and post-period. First, the run's saved specification must match
#' `spec` (01_ `check_saved_specification()`, since 2026-11-01).
read_run_paths <- function(spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "paths.csv")
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; run its placebo loop first ",
         "(run_headline.R for the headline).", call. = FALSE)
  }
  check_saved_specification(spec)
  x <- utils::read.csv(file)
  label <- paste0(spec$output_dir, "/paths.csv")
  require_columns(x, c("outcome", "run", "treated_unit", "excluded", "year", "treated",
                       "synthetic", "gap", "period"), label)
  x <- x[x$run %in% c("main", "in_space"), , drop = FALSE]
  if (!setequal(unique(x$outcome), spec$outcomes)) {
    stop(label, ": outcomes ", paste(unique(x$outcome), collapse = ", "), ", expected ",
         paste(spec$outcomes, collapse = ", "), ".", call. = FALSE)
  }
  expected_period <- ifelse(x$year %in% spec$fit_years, "pre",
                            ifelse(x$year %in% spec$post_years, "post", NA_character_))
  for (o in spec$outcomes) {
    xo <- x[x$outcome == o, , drop = FALSE]
    lab <- paste0(label, " [", o, "]")
    main_units <- unique(xo$treated_unit[xo$run == "main"])
    placebo_units <- unique(xo$treated_unit[xo$run == "in_space"])
    if (!identical(main_units, spec$treated_unit) || !setequal(placebo_units, spec$donors)) {
      stop(lab, ": main run of ", paste(main_units, collapse = ","), " and placebos of ",
           paste(sort(placebo_units), collapse = ","), "; expected ", spec$treated_unit,
           " and every donor.", call. = FALSE)
    }
    # One row per unit and plot year, no unit or year added or lost.
    assert_panel_coverage(xo, c(spec$treated_unit, spec$donors), spec$plot_years, lab,
                          unit_col = "treated_unit")
  }
  used <- !is.na(expected_period)
  if (any(x$period[used] != expected_period[used]) || any(x$period[!used] %in% c("pre", "post"))) {
    stop(label, ": period labels differ from the specification's fit and post years.",
         call. = FALSE)
  }
  if (anyNA(x$gap[used]) || anyNA(x$synthetic[used])) {
    stop(label, ": missing Synth gaps in the pre- or post-period.", call. = FALSE)
  }
  x$period[!used] <- "other"
  rownames(x) <- NULL
  x
}

#' The package's placebo object of one outcome (Synth::synth_placebos()),
#' after the saved-specification check (also read directly by 36_)
read_placebos <- function(spec, outcome) {
  file <- file.path(scm_root, "Output", spec$output_dir, paste0("placebos_", outcome, ".rds"))
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; rerun run_headline.R.", call. = FALSE)
  }
  check_saved_specification(spec)
  p <- readRDS(file)
  if (!inherits(p, "synth_placebos") || any(p$failed) ||
      !setequal(p$donor_names, spec$donors)) {
    stop(file, ": not a complete synth_placebos object for the specification's donors.",
         call. = FALSE)
  }
  p
}

# ---------------------------------------------------------------------------
# Test
# ---------------------------------------------------------------------------

#' Post/pre RMSPE ratio of every unit, by outcome, from paths.csv
#'
#' `ratio_rank` is 1 for the largest ratio; with ties a unit gets the lowest
#' position of its group (rank = number of units with a ratio at least as
#' large), so the p-value counts ties against the treated unit.
permutation_ratios <- function(paths, spec) {
  multiple <- spec$inference$plot_filter_pre_mspe_multiple
  out <- list()
  for (o in spec$outcomes) {
    x <- paths[paths$outcome == o, , drop = FALSE]
    units <- c(spec$treated_unit, sort(spec$donors))
    r <- do.call(rbind, lapply(units, function(u) {
      y <- x[x$treated_unit == u, , drop = FALSE]
      pre <- y$period == "pre"
      post <- y$period == "post"
      data.frame(unit = u, rmspe_pre = rmspe(y$gap[pre]), rmspe_post = rmspe(y$gap[post]),
                 mean_post_gap = mean(y$gap[post]),
                 mean_post_gap_pct_of_synthetic = mean(relative_gap_percent(
                   y$gap[post], y$synthetic[post], spec$outcome_definition$scale)))
    }))
    r$post_pre_ratio <- r$rmspe_post / r$rmspe_pre
    r$ratio_rank <- rank(-r$post_pre_ratio, ties.method = "max")
    r$pre_mspe_multiple_of_treated <- r$rmspe_pre^2 / r$rmspe_pre[r$unit == spec$treated_unit]^2
    r$in_plot_filter <- r$pre_mspe_multiple_of_treated <= multiple
    out[[o]] <- cbind(outcome = o, is_treated = r$unit == spec$treated_unit, r)
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  assert_unique_keys(out, c("outcome", "unit"), "permutation ratios")
  out
}

#' West10's statistic, rank and the package's permutation p-value, by outcome
#'
#' The p-value is Synth::synth_mspe_test()'s. The package's MSPE ratios must equal
#' the squared RMSPE ratios recomputed from paths.csv, and its p-value the
#' recomputed rank / N. Multiple-outcome runs (since 2026-10-08) have no
#' package placebo object: the same statistic and p-value (rank / N) are
#' computed from paths.csv only.
permutation_test <- function(ratios, spec) {
  out <- do.call(rbind, lapply(spec$outcomes, function(o) {
    r <- ratios[ratios$outcome == o, ]
    t <- r[r$is_treated, ]
    n <- nrow(r)
    if (identical(spec$estimator, "multiout")) {
      p_value <- t$ratio_rank / n
      statistic <- paste("post/pre MSPE ratio (ADH 2010), from paths.csv (multiple-outcome SCM,",
                         "no package placebo object); RMSPE ratio reported")
    } else {
      pkg <- Synth::synth_mspe_test(read_placebos(spec, o))
      pkg_ratios <- c(stats::setNames(pkg$mspe_ratio_treated, spec$treated_unit),
                      pkg$mspe_ratios_placebos)
      own <- stats::setNames(r$post_pre_ratio^2, r$unit)[names(pkg_ratios)]
      if (pkg$n_valid_placebos != n - 1L || anyNA(own) ||
          max(abs(pkg_ratios - own) / pmax(1, abs(own))) > 1e-8 ||
          abs(pkg$pvalue - t$ratio_rank / n) > 1e-12) {
        stop(spec$output_dir, " [", o, "]: Synth::synth_mspe_test() differs from the ratios in ",
             "paths.csv.", call. = FALSE)
      }
      p_value <- pkg$pvalue
      statistic <- "post/pre MSPE ratio (Synth::synth_mspe_test); RMSPE ratio reported"
    }
    data.frame(
      variant = spec$variant_id, outcome = o,
      statistic = statistic,
      units = n,
      rmspe_pre = t$rmspe_pre, rmspe_post = t$rmspe_post, post_pre_ratio = t$post_pre_ratio,
      mean_post_gap = t$mean_post_gap, gap_unit = gap_unit(spec),
      mean_post_gap_pct_of_synthetic = t$mean_post_gap_pct_of_synthetic,
      ratio_rank = t$ratio_rank,
      p_value = p_value,
      p_value_smallest_attainable = 1 / n,
      units_in_plot_filter = sum(r$in_plot_filter),
      post_years = format_year_set(spec$post_years)
    )
  }))
  rownames(out) <- NULL
  out
}

#' West10's numbers equal those run_headline.R wrote to fit.csv
check_against_fit <- function(test, spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "fit.csv")
  if (!file.exists(file)) return(invisible(FALSE))
  fit <- utils::read.csv(file)
  close <- function(a, b) all(abs(a - b) <= 1e-9 * pmax(1, abs(b)))
  f <- fit[match(test$outcome, fit$outcome), ]
  ok <- close(test$rmspe_pre, f$rmspe_pre) && close(test$post_pre_ratio, f$post_pre_ratio) &&
    close(test$mean_post_gap, f$mean_post_gap) &&
    identical(sprintf("%d of %d", test$ratio_rank, test$units), f$west10_ratio_rank)
  if (!ok) stop(spec$output_dir, ": the paths do not reproduce fit.csv.", call. = FALSE)
  invisible(TRUE)
}

#' All permutation results of one run folder
run_permutation_inference <- function(spec) {
  paths <- read_run_paths(spec)
  ratios <- permutation_ratios(paths, spec)
  test <- permutation_test(ratios, spec)
  check_against_fit(test, spec)
  list(paths = paths, ratios = ratios, test = test)
}

# ---------------------------------------------------------------------------
# Figures
# ---------------------------------------------------------------------------

# Readable figure labels (2026-10-25, user request: the earlier titles used
# code ids and the long gap unit, so the axis label and the header were cut
# off). Line 1 names the arm and the series, line 2 the estimator and design.

#' Line 1 of a figure title: arm and series
figure_series <- function(spec, outcome) {
  arm_no <- arms[[spec$arm]]$number
  rate <- identical(spec$outcome_measure, "nominal_rate")
  branch <- c(agriculture = "agriculture", producing_industry = "producing industry",
              services = "services")
  series <- if (outcome == "gfcf_total" && treated_vintage == "rev2005") {
    # Revision-2005 run: West10's arm-1 series is total new fixed assets (01_
    # `arm1_treated_concept`, 2026-11-05); the donors' is GFCF.
    if (rate) "investment rate (nominal new fixed assets / nominal GDP; donors: GFCF)" else
      "total real new fixed assets (donors: GFCF)"
  } else if (outcome == "gfcf_total") {
    if (rate) "investment rate (nominal GFCF / nominal GDP)" else "real gross fixed capital formation (GFCF)"
  } else if (outcome == "new_assets_total") {
    if (rate) "total new fixed assets / nominal GDP" else "total real new fixed assets"
  } else if (outcome %in% names(branch)) {
    if (rate) paste0("new fixed assets / nominal GDP, ", branch[[outcome]])
    else paste0("real new fixed assets, ", branch[[outcome]])
  } else if (outcome == "total_gfcf") {
    "total real GFCF (reported with the branch weights, not fitted)"
  } else {
    outcome
  }
  sprintf("Arm %d: %s", arm_no, series)
}

#' Line 2 of a figure title: estimator, design and pre-period
figure_design <- function(spec) {
  estimator <- if (identical(spec$estimator, "multiout")) {
    weights <- c(concat = "concatenated", avg = "averaged", avg_concat = "combined")
    paste0("Multiple-outcome SCM, ", weights[[spec$multiout$combine_method]], " weights",
           if ("real_gdp_index" %in% spec$multiout$auxiliary_outcomes) " + real GDP" else "")
  } else if (identical(spec$outcome_predictor, "blocks")) {
    sprintf("Block-average SCM (%d outcome blocks + covariates)", spec$outcome_blocks)
  } else if (length(spec$outcomes) > 1L) {
    "Full outcome path SCM, one fit per series"
  } else {
    "Full outcome path SCM"
  }
  design <- if (identical(spec$variant, "spill_trade")) "trade-exposed donors excluded" else NULL
  paste(c(estimator, design,
          sprintf("%d donors, pre-period %s", length(spec$donors), format_year_set(spec$fit_years))),
        collapse = "; ")
}

#' Short axis label of the gaps (the full unit is in gap_unit() and the tables)
gap_axis_label <- function(spec) {
  if (identical(spec$outcome_measure, "volume_index")) {
    sprintf("Gap (%s)", index_unit(spec$outcome_definition$scale))
  } else {
    "Gap (percentage points of GDP)"
  }
}

#' Split a "; "-separated title line into lines that fit `width` inches (an
#' open device is needed for strwidth())
wrap_title <- function(text, cex, width) {
  parts <- strsplit(text, "; ", fixed = TRUE)[[1]]
  lines <- character()
  current <- parts[1]
  for (p in parts[-1]) {
    candidate <- paste(current, p, sep = "; ")
    if (graphics::strwidth(candidate, units = "inches", cex = cex) > width) {
      lines <- c(lines, paste0(current, ";"))
      current <- p
    } else {
      current <- candidate
    }
  }
  c(lines, current)
}

#' ADH (2015) Figure 5: post/pre RMSPE ratio of every unit; West10 in black
draw_ratio_dotchart <- function(ratios, test, outcome, titles) {
  r <- ratios[ratios$outcome == outcome, ]
  r <- r[order(r$post_pre_ratio), ]
  t <- test[test$outcome == outcome, ]
  # The design line is wrapped at "; " where it is wider than the figure.
  design <- wrap_title(titles[2], cex = 0.75, width = 0.92 * graphics::par("din")[1])
  n <- length(design)
  old <- graphics::par(oma = c(0, 0, 2.2 + n, 0))
  on.exit(graphics::par(old))
  graphics::dotchart(r$post_pre_ratio, labels = unit_label(r$unit), pch = 19,
                     color = ifelse(r$is_treated, "black", "grey50"),
                     xlim = c(0, max(r$post_pre_ratio) * 1.05),
                     xlab = "Ratio of post- to pre-treatment RMSPE",
                     main = sprintf("West10 rank %d of %d, p = %.3f", t$ratio_rank, t$units,
                                    t$p_value),
                     cex.main = 0.85)
  graphics::mtext(titles[1], outer = TRUE, line = 0.8 + n, cex = 0.85, font = 2)
  for (i in seq_len(n)) {
    graphics::mtext(design[i], outer = TRUE, line = 0.6 + (n - i), cex = 0.75)
  }
}

#' ADH (2010) Figures 4 and 6: gaps of West10 (black) and the placebos (grey),
#' all units and without those whose pre-period MSPE exceeds `multiple` times
#' West10's
draw_placebo_gaps <- function(paths, ratios, outcome, spec, titles) {
  multiple <- spec$inference$plot_filter_pre_mspe_multiple
  old <- graphics::par(mfrow = c(1L, 2L), mar = c(4, 4.5, 2.5, 1), oma = c(2, 0, 3.5, 0))
  on.exit(graphics::par(old))
  x <- paths[paths$outcome == outcome, ]
  r <- ratios[ratios$outcome == outcome, ]
  panels <- list(all = r$unit,
                 filtered = r$unit[r$in_plot_filter])
  headings <- c(all = sprintf("All units (%d)", nrow(r)),
                filtered = sprintf("Pre-period MSPE at most %g times West10's (%d of %d units)",
                                   multiple, sum(r$in_plot_filter), nrow(r)))
  for (p in names(panels)) {
    y <- x[x$treated_unit %in% panels[[p]], ]
    graphics::plot(NA, xlim = range(y$year), ylim = range(y$gap), xlab = "",
                   ylab = gap_axis_label(spec), main = headings[[p]], cex.main = 0.85)
    graphics::abline(h = 0, col = "grey70")
    graphics::abline(v = spec$treatment_year - 0.5, lty = 3)
    units <- c(setdiff(panels[[p]], spec$treated_unit), spec$treated_unit)  # West10 on top
    for (u in units) {
      z <- y[y$treated_unit == u, ]
      treated <- u == spec$treated_unit
      graphics::lines(z$year, z$gap, col = if (treated) "black" else "grey60",
                      lwd = if (treated) 2 else 1)
    }
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot(0, 0, type = "n", bty = "n", xaxt = "n", yaxt = "n")
  graphics::legend("bottom", c("West10", "Placebos (each donor treated in turn)"),
                   col = c("black", "grey60"), lwd = c(2, 1), horiz = TRUE, bty = "n", cex = 0.85)
  graphics::mtext(titles[1], side = 3, line = -1.3, cex = 0.9, font = 2)
  graphics::mtext(titles[2], side = 3, line = -2.5, cex = 0.8)
}

#' Write one figure as PNG and PDF
write_figure <- function(draw, stem, width, height) {
  files <- paste0(stem, c(".png", ".pdf"))
  for (f in files) assert_writable_target(f)
  dir.create(dirname(stem), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(files[1], width = width, height = height, units = "in", res = 200)
  tryCatch(draw(), finally = grDevices::dev.off())
  grDevices::pdf(files[2], width = width, height = height)
  tryCatch(draw(), finally = grDevices::dev.off())
  invisible(files)
}

# ---------------------------------------------------------------------------
# Script mode: the selected estimator of each arm (or the named variants)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  targets <- run_targets(commandArgs(trailingOnly = TRUE), allow_base = TRUE)
  tests <- list()
  skipped <- character()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v, base = if (is.na(targets$base[k])) NULL else targets$base[k])
    if (!identical(spec$checks, "full")) {
      stop(v, " has no placebo runs (checks = \"", spec$checks, "\").", call. = FALSE)
    }
    if (!file.exists(file.path(scm_root, "Output", spec$output_dir, "paths.csv"))) {
      skipped <- c(skipped, spec$output_dir)
      next
    }
    res <- run_permutation_inference(spec)
    rel <- file.path("Output", spec$output_dir, "inference")
    dir <- file.path(scm_root, rel)
    assert_outputs_writable(rel)
    write_csv_file(res$ratios, file.path(dir, "permutation_ratios.csv"))
    write_csv_file(res$test, file.path(dir, "permutation_test.csv"))
    for (o in spec$outcomes) {
      titles <- c(figure_series(spec, o), figure_design(spec))
      write_figure(function() draw_ratio_dotchart(res$ratios, res$test, o, titles),
                   file.path(dir, "Figures", paste0("permutation_ratios_", o)),
                   width = 6, height = 5.5)
      write_figure(function() draw_placebo_gaps(res$paths, res$ratios, o, spec, titles),
                   file.path(dir, "Figures", paste0("placebo_gaps_", o)),
                   width = 11, height = 5.2)
    }
    write_run_record(dir)
    tests[[spec$output_dir]] <- cbind(arm = arm, res$test)
  }
  if (length(skipped)) {
    message("Skipped (no paths.csv yet; run run_headline.R first): ",
            paste(skipped, collapse = ", "))
  }
  tests <- do.call(rbind, tests)
  rownames(tests) <- NULL
  print(tests[c("arm", "variant", "outcome", "units", "rmspe_pre", "post_pre_ratio",
                "mean_post_gap_pct_of_synthetic", "ratio_rank", "p_value",
                "units_in_plot_filter")], digits = 4, row.names = FALSE)
}
