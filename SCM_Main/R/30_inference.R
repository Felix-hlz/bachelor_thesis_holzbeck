##########################################################################
# Permutation inference (in-space placebos) for the SCM_Main analysis.
#
# The test of Abadie, Diamond and Hainmueller (2010, JASA, §3.3, Figures 4-8)
# as applied to West Germany in ADH (2015, AJPS, p. 507 and Figure 5;
# `rep_updated.r`, block "Figure 5"):
#   - every donor in turn is treated, with the other donors and West10 as its
#     donor pool (ADH include West Germany among the placebo donors); the fits
#     are run by run_headline.R and saved in paths.csv, so nothing is refitted
#     here;
#   - the test statistic of each unit is the ratio of its post- to its
#     pre-treatment RMSPE (ADH 2015; ADH 2010 use the MSPE ratio, its square,
#     which ranks the units identically);
#   - the p-value is the share of all units, West10 included, whose ratio is
#     at least as large as West10's: p = rank / N with rank 1 = largest and
#     ties counted against West10. It uses **all** units; no pre-fit filter
#     enters the p-value (README §4). With N units the smallest attainable
#     p-value is 1/N: 1/17 in arm 1, 1/9 in arm 2;
#   - the placebo gap plots of ADH (2010, Figures 4-7) are drawn twice: with
#     all units, and without the units whose pre-period MSPE exceeds
#     `inference$plot_filter_pre_mspe_multiple` (5) times West10's (ADH 2010,
#     Figure 6). The filter is used for the plots only.
#
# Two solutions per unit (README §2, §2.5):
#   - `synth`: Synth's default fit, the estimate;
#   - `optimum`: the attainable optimum of the full-path design, i.e. the
#     donor weights that minimize the pre-period outcome MSPE exactly
#     (`outcome_path_optimum()`, 20_est_synth.R; columns `synthetic_optimum`
#     and `gap_optimum` of paths.csv). The default search stops above it in
#     some placebo runs (33_optimizer_check.R), so the optimum shows whether
#     the permutation result depends on where the search stopped. It is a
#     diagnostic, not a second estimate. Designs without an exact optimum
#     (e.g. `two_avg`) have empty optimum columns and get the `synth`
#     solution only. For `two_avg` the best fit of stronger Synth searches
#     exists only for arm 1 (33_optimizer_check.R) and is not used here
#     (README §2.5, pending the supervisor discussion).
#
# Applied to every variant with `checks = "full"` in the registry (README
# §2.1): `baseline`, `two_avg`, `spill_trade`, `rate`.
#
# The input is the long path table of a run folder (columns outcome, run,
# treated_unit, excluded, year, treated, synthetic, gap, period,
# synthetic_optimum, gap_optimum); only the runs "main" and "in_space" enter.
# Any estimator whose placebo loop writes this table can use the same code.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   permutation_ratios.csv   one row per outcome, solution and unit
#   permutation_test.csv     one row per outcome and solution: West10's
#                            ratio, rank and p-value
#   Figures/permutation_ratios_<outcome>.{pdf,png}  ADH (2015) Figure 5
#   Figures/placebo_gaps_<outcome>.{pdf,png}        ADH (2010) Figures 4, 6
#   input_manifest.csv, session_info.txt            run record
#
# Run from the repository root after run_headline.R (a few seconds), with the
# variant ids as arguments (default: every variant with `checks = "full"`;
# a variant whose paths.csv does not exist yet is skipped with a message):
#   Rscript SCM_Main/R/30_inference.R
#   Rscript SCM_Main/R/30_inference.R baseline spill_trade
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}
if (!exists("scm_root") || !exists("baseline_specification")) {
  stop("Source R/00_setup.R and 01_specifications.R before R/30_inference.R.", call. = FALSE)
}

# The two solutions and their columns in paths.csv.
permutation_solutions <- list(
  synth = c(synthetic = "synthetic", gap = "gap"),
  optimum = c(synthetic = "synthetic_optimum", gap = "gap_optimum")
)
solution_labels <- c(synth = "Synth default (estimate)",
                     optimum = "Attainable optimum (diagnostic)")

unit_label <- function(unit) ifelse(unit == treated_unit, "West10", unit)

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

#' The main run and the in-space placebos of a run folder, checked
#'
#' Reads Output/<arm>/<variant>/paths.csv and checks, per outcome: the
#' treated unit once as "main" and every donor once as "in_space", each over
#' the plot years; the period labels of the specification; no missing gaps in
#' the pre- and post-period; the optimum columns either complete or empty.
read_run_paths <- function(spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "paths.csv")
  if (!file.exists(file)) {
    stop(spec$variant_id, ": ", file, " not found; run its placebo loop first ",
         "(run_headline.R for the headline).", call. = FALSE)
  }
  x <- utils::read.csv(file)
  label <- paste0(spec$output_dir, "/paths.csv")
  require_columns(x, c("outcome", "run", "treated_unit", "excluded", "year", "treated",
                       unlist(permutation_solutions), "period"), label)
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
  for (o in spec$outcomes) {
    missing_opt <- is.na(x$gap_optimum[used & x$outcome == o])
    if (any(missing_opt) && !all(missing_opt)) {
      stop(label, " [", o, "]: the optimum path is missing for some units only.", call. = FALSE)
    }
  }
  x$period[!used] <- "other"
  rownames(x) <- NULL
  x
}

# ---------------------------------------------------------------------------
# Test
# ---------------------------------------------------------------------------

#' Post/pre RMSPE ratio of every unit, by outcome and solution
#'
#' `ratio_rank` is 1 for the largest ratio; with ties a unit gets the lowest
#' position of its group (rank = number of units with a ratio at least as
#' large), so the p-value counts ties against the treated unit.
permutation_ratios <- function(paths, spec) {
  multiple <- spec$inference$plot_filter_pre_mspe_multiple
  out <- list()
  for (o in spec$outcomes) for (s in names(permutation_solutions)) {
    cols <- permutation_solutions[[s]]
    x <- paths[paths$outcome == o, , drop = FALSE]
    if (all(is.na(x[[cols[["gap"]]]]))) next  # no exact optimum for this design
    units <- c(spec$treated_unit, sort(spec$donors))
    r <- do.call(rbind, lapply(units, function(u) {
      y <- x[x$treated_unit == u, , drop = FALSE]
      pre <- y$period == "pre"
      post <- y$period == "post"
      gap <- y[[cols[["gap"]]]]
      data.frame(unit = u, rmspe_pre = rmspe(gap[pre]), rmspe_post = rmspe(gap[post]),
                 mean_post_gap = mean(gap[post]),
                 mean_post_gap_pct_of_synthetic =
                   100 * mean(gap[post] / y[[cols[["synthetic"]]]][post]))
    }))
    r$post_pre_ratio <- r$rmspe_post / r$rmspe_pre
    r$ratio_rank <- rank(-r$post_pre_ratio, ties.method = "max")
    r$pre_mspe_multiple_of_treated <- r$rmspe_pre^2 / r$rmspe_pre[r$unit == spec$treated_unit]^2
    r$in_plot_filter <- r$pre_mspe_multiple_of_treated <= multiple
    out[[length(out) + 1L]] <- cbind(outcome = o, solution = s,
                                     is_treated = r$unit == spec$treated_unit, r)
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  assert_unique_keys(out, c("outcome", "solution", "unit"), "permutation ratios")
  # The optimum is the minimum of the pre-period outcome error, so no unit
  # can fit better under Synth's default. Where Synth reaches the optimum,
  # LowRankQP's interior-point solution can lie marginally above it (arm-2
  # services, NLD placebo: 1.6e-5 relative, 2026-09-30); hence the tolerance.
  both <- merge(out[out$solution == "synth", c("outcome", "unit", "rmspe_pre")],
                out[out$solution == "optimum", c("outcome", "unit", "rmspe_pre")],
                by = c("outcome", "unit"), suffixes = c("_synth", "_optimum"))
  worse <- both$rmspe_pre_optimum > both$rmspe_pre_synth * (1 + 1e-4)
  if (any(worse)) {
    stop("Optimum above the Synth fit for ",
         paste(both$outcome[worse], both$unit[worse], collapse = ", "), ".", call. = FALSE)
  }
  out
}

#' West10's statistic, rank and permutation p-value, by outcome and solution
permutation_test <- function(ratios, spec) {
  keys <- unique(ratios[c("outcome", "solution")])
  out <- do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    r <- ratios[ratios$outcome == keys$outcome[i] & ratios$solution == keys$solution[i], ]
    t <- r[r$is_treated, ]
    n <- nrow(r)
    data.frame(
      variant = spec$variant_id, outcome = keys$outcome[i], solution = keys$solution[i],
      statistic = "post/pre RMSPE ratio",
      units = n,
      rmspe_pre = t$rmspe_pre, rmspe_post = t$rmspe_post, post_pre_ratio = t$post_pre_ratio,
      mean_post_gap = t$mean_post_gap, gap_unit = gap_unit(spec),
      mean_post_gap_pct_of_synthetic = t$mean_post_gap_pct_of_synthetic,
      ratio_rank = t$ratio_rank,
      p_value = t$ratio_rank / n,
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
  s <- test[test$solution == "synth", ]
  f <- fit[match(s$outcome, fit$outcome), ]
  ok <- close(s$rmspe_pre, f$rmspe_pre) && close(s$post_pre_ratio, f$post_pre_ratio) &&
    close(s$mean_post_gap, f$mean_post_gap)
  o <- test[test$solution == "optimum", ]
  if (nrow(o)) ok <- ok && close(o$rmspe_pre, fit$rmspe_pre_attainable[match(o$outcome, fit$outcome)])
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

#' ADH (2015) Figure 5: post/pre RMSPE ratio of every unit, one panel per
#' solution; West10 in black
draw_ratio_dotchart <- function(ratios, test, outcome, title) {
  sols <- unique(ratios$solution[ratios$outcome == outcome])
  old <- graphics::par(mfrow = c(1L, length(sols)), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  xlim <- c(0, max(ratios$post_pre_ratio[ratios$outcome == outcome]) * 1.05)
  for (s in sols) {
    r <- ratios[ratios$outcome == outcome & ratios$solution == s, ]
    r <- r[order(r$post_pre_ratio), ]
    t <- test[test$outcome == outcome & test$solution == s, ]
    graphics::dotchart(r$post_pre_ratio, labels = unit_label(r$unit), pch = 19,
                       color = ifelse(r$is_treated, "black", "grey50"), xlim = xlim,
                       xlab = "Post-period RMSPE / pre-period RMSPE",
                       main = sprintf("%s\nWest10 rank %d of %d, p = %.3f",
                                      solution_labels[[s]], t$ratio_rank, t$units, t$p_value),
                       cex.main = 0.85)
  }
  graphics::mtext(title, outer = TRUE, cex = 0.8)
}

#' ADH (2010) Figures 4 and 6: gaps of West10 (black) and the placebos (grey),
#' all units and without those whose pre-period MSPE exceeds `multiple` times
#' West10's; one row per solution
draw_placebo_gaps <- function(paths, ratios, outcome, spec, title) {
  multiple <- spec$inference$plot_filter_pre_mspe_multiple
  sols <- unique(ratios$solution[ratios$outcome == outcome])
  old <- graphics::par(mfrow = c(length(sols), 2L), mar = c(4, 4, 3, 1), oma = c(2, 0, 2, 0))
  on.exit(graphics::par(old))
  x <- paths[paths$outcome == outcome, ]
  for (s in sols) {
    gap <- permutation_solutions[[s]][["gap"]]
    r <- ratios[ratios$outcome == outcome & ratios$solution == s, ]
    panels <- list(all = r$unit,
                   filtered = r$unit[r$in_plot_filter])
    headings <- c(all = "all units",
                  filtered = sprintf("pre-period MSPE at most %g x West10's (%d of %d units)",
                                     multiple, sum(r$in_plot_filter), nrow(r)))
    for (p in names(panels)) {
      y <- x[x$treated_unit %in% panels[[p]], ]
      graphics::plot(NA, xlim = range(y$year), ylim = range(y[[gap]]), xlab = "",
                     ylab = paste("gap,", gap_unit(spec)),
                     main = paste0(solution_labels[[s]], ": ", headings[[p]]), cex.main = 0.85)
      graphics::abline(h = 0, col = "grey70")
      graphics::abline(v = spec$treatment_year - 0.5, lty = 3)
      units <- c(setdiff(panels[[p]], spec$treated_unit), spec$treated_unit)  # West10 on top
      for (u in units) {
        z <- y[y$treated_unit == u, ]
        treated <- u == spec$treated_unit
        graphics::lines(z$year, z[[gap]], col = if (treated) "black" else "grey60",
                        lwd = if (treated) 2 else 1)
      }
    }
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot(0, 0, type = "n", bty = "n", xaxt = "n", yaxt = "n")
  graphics::legend("bottom", c("West10", "placebo (donor treated)"), col = c("black", "grey60"),
                   lwd = c(2, 1), horiz = TRUE, bty = "n", cex = 0.85)
  graphics::mtext(title, side = 3, line = -1.5, cex = 0.8)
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
# Script mode: every fully treated variant of both arms
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  variants <- commandArgs(trailingOnly = TRUE)
  if (!length(variants)) {
    variants <- names(variant_registry)[vapply(variant_registry, function(e) {
      identical(e$checks, "full")
    }, logical(1L))]
  }
  tests <- list()
  skipped <- character()
  for (v in variants) for (arm in intersect(names(arms), variant_registry[[v]]$arms)) {
    spec <- if (v == "baseline") baseline_specification(arm) else variant_specification(arm, v)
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
      title <- sprintf("Arm %d: %s | %s | %s, first treated year %d", arms[[arm]]$number,
                       spec$outcome_definition$concept, o, spec$variant_id, spec$treatment_year)
      n_sol <- length(unique(res$ratios$solution[res$ratios$outcome == o]))
      write_figure(function() draw_ratio_dotchart(res$ratios, res$test, o, title),
                   file.path(dir, "Figures", paste0("permutation_ratios_", o)),
                   width = 5 * n_sol, height = 5.5)
      write_figure(function() draw_placebo_gaps(res$paths, res$ratios, o, spec, title),
                   file.path(dir, "Figures", paste0("placebo_gaps_", o)),
                   width = 11, height = 4.2 * n_sol + 0.8)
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
  print(tests[c("arm", "variant", "outcome", "solution", "units", "rmspe_pre", "post_pre_ratio",
                "mean_post_gap_pct_of_synthetic", "ratio_rank", "p_value",
                "units_in_plot_filter")], digits = 4, row.names = FALSE)
}
