# Optimizer check of arm 1 (GFCF): the headline and Alternative 2 (user
# decisions 2026-09-29; project_context.md, 2026-09-29).
#
# Every fit uses Synth's default optimizer (01_specifications.R). Its numerical
# V search can stop before the optimum. This script compares, run by run, the
# default Synth fit with a comparator:
#   - headline (`baseline`, full outcome path): the exact optimum. Whatever V is
#     chosen, W lies on the simplex, so the pre-period outcome MSPE cannot fall
#     below min_W ||Z1 - Z0 W||^2, a convex quadratic problem, and some V
#     attains it (Kaul, Klößner, Pfeifer and Schieler 2022). `fit_synth()`
#     solves it with LowRankQP (`extra$outcome_path_optimum`);
#   - Alternative 2 (`two_avg`, two outcome averages): no such bound exists, as
#     V also steers W through the covariates. The comparator is the best fit
#     (lowest pre-period outcome MSPE, Synth's own objective) among the default
#     and two stronger searches Synth offers: `optimxmethod = "All"` and
#     `genoud = TRUE` (seed 2015 via `fit_synth()`). It is the best fit found,
#     not a proven optimum; a genoud error is recorded and the run keeps the
#     other candidates.
# The stronger searches are diagnostics only; the estimates use the default
# (user decision 2026-09-29).
# Runs per design:
#   - main fit (West10, 16 donors);
#   - in-time placebo (1980, fit 1970-1979, post 1980-1988);
#   - in-space placebos: each donor as treated unit, the other donors and
#     West10 as its donor pool (ADH include West Germany among the placebo
#     donors);
#   - leave-one-out: each donor with a default weight above
#     `inference$loo_weight_tolerance` dropped, full re-estimation.
# Reported per run: pre-RMSPE (default vs comparator), mean post gap in index
# points and percent of synthetic, post/pre RMSPE ratio, and the share of donor
# weight that moves between the two solutions; West10's rank of the post/pre
# ratio among the in-space placebos under both. These are code outputs for the
# thesis paragraph on optimization, not inference results (30_inference.R does
# not exist yet).
#
# Outputs (Output/diagnostics/optimizer/), both designs with a `variant`
# column:
#   optimizer_runs.csv     one row per design and run
#   optimizer_summary.csv  counts, largest deviations, West10's rank
#   optimizer_weights.csv  donor weights of every run, default and comparator
#   optimizer_paths.csv    treated, synthetic and gap by year, both solutions
#   Figures/optimizer_gaps.{pdf,png}          headline
#   Figures/optimizer_gaps_two_avg.{pdf,png}  Alternative 2
#   input_manifest.csv, session_info.txt      run record (write_run_record())
# Runtime: about 2 minutes for the headline; Alternative 2 runs three searches
# per run (genoud up to several minutes each), about an hour in total.
#
# Run from the repository root (after 13_build_panel.R):
#   Rscript SCM_Main/R/33_optimizer_check.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/33_optimizer_check.R.",
       call. = FALSE)
}

optimizer_check_designs <- c("baseline", "two_avg")
# Stronger Synth searches for designs without an exact optimum (diagnostic).
optimizer_alternatives <- list(optimx_all = list(optimxmethod = "All"),
                               genoud = list(genoud = TRUE))

#' The comparator of one default fit
#'
#' Full path: the exact optimum. Otherwise: refit with each stronger Synth
#' search and keep the lowest pre-RMSPE among the default and those fits.
#' Returns list(method, rmspe_pre, weights, path, rmspe_by_method, errors).
comparator_fit <- function(fit, panel, spec, treated, donors) {
  opt <- fit$extra$outcome_path_optimum
  if (!is.null(opt)) {
    return(list(method = "exact optimum", rmspe_pre = opt$rmspe_pre, weights = opt$weights,
                path = opt$path, rmspe_by_method = c(default = fit$rmspe_pre), errors = ""))
  }
  fits <- list(default = fit)
  errors <- character()
  for (m in names(optimizer_alternatives)) {
    s <- spec
    s$optimizer <- c(spec$optimizer, optimizer_alternatives[[m]])
    f <- tryCatch(fit_synth(panel, s, treated = treated, donors = donors),
                  error = function(e) e)
    if (inherits(f, "error")) {
      errors <- c(errors, paste0(m, ": ", conditionMessage(f)))
    } else {
      fits[[m]] <- f
    }
  }
  rmspes <- vapply(fits, `[[`, numeric(1L), "rmspe_pre")
  best <- names(rmspes)[which.min(rmspes)]
  b <- fits[[best]]
  list(method = best, rmspe_pre = b$rmspe_pre, weights = b$weights,
       path = b$path[c("year", "synthetic", "gap", "period")],
       rmspe_by_method = rmspes, errors = paste(errors, collapse = "; "))
}

#' One row per run: default Synth fit against the comparator
optimizer_row <- function(fit, cmp, run_type, spec) {
  post <- fit$path$period == "post"
  gap_stats <- function(gap, synthetic, rmspe_pre) {
    c(mean_gap = mean(gap[post]), mean_gap_pct = 100 * mean(gap[post] / synthetic[post]),
      ratio = rmspe(gap[post]) / rmspe_pre)
  }
  d <- gap_stats(fit$path$gap, fit$path$synthetic, fit$rmspe_pre)
  o <- gap_stats(cmp$path$gap, cmp$path$synthetic, cmp$rmspe_pre)
  by_method <- function(m) if (m %in% names(cmp$rmspe_by_method)) cmp$rmspe_by_method[[m]] else NA_real_
  data.frame(
    variant = spec$variant_id,
    run_type = run_type,
    treated = fit$treated,
    excluded = paste(setdiff(spec$donor_pool, spec$donors), collapse = ","),
    post_years = format_year_set(fit$path$year[post]),
    comparator = cmp$method,
    rmspe_pre_default = fit$rmspe_pre,
    rmspe_pre_optimx_all = by_method("optimx_all"),
    rmspe_pre_genoud = by_method("genoud"),
    rmspe_pre_comparator = cmp$rmspe_pre,
    excess_pct = 100 * (fit$rmspe_pre / cmp$rmspe_pre - 1),
    mean_gap_default = d[["mean_gap"]],
    mean_gap_comparator = o[["mean_gap"]],
    mean_gap_pct_default = d[["mean_gap_pct"]],
    mean_gap_pct_comparator = o[["mean_gap_pct"]],
    ratio_default = d[["ratio"]],
    ratio_comparator = o[["ratio"]],
    # Share of donor weight that moves between the two solutions (0 = same W).
    weight_shift = sum(abs(fit$weights$weight - cmp$weights$weight)) / 2,
    errors = cmp$errors
  )
}

#' All runs of one arm-1 design; returns the tables
run_optimizer_check <- function(variant = "baseline", arm = "gfcf_total") {
  spec <- variant_specification(arm, variant)
  panel <- load_panel(spec)
  runs <- list()
  add <- function(p, s, run_type, treated = s$treated_unit, donors = s$donors) {
    fit <- fit_synth(p, s, treated = treated, donors = donors)
    cmp <- comparator_fit(fit, p, s, treated, donors)
    runs[[length(runs) + 1L]] <<- list(fit = fit, cmp = cmp, row = optimizer_row(fit, cmp, run_type, s))
    message(variant, " / ", run_type, " / ", treated, ": default ", signif(fit$rmspe_pre, 5),
            ", comparator ", signif(cmp$rmspe_pre, 5), " (", cmp$method, ")")
    fit
  }

  main <- add(panel, spec, "main")

  in_time <- in_time_specification(spec)
  add(load_panel(in_time), in_time, "in_time")

  # In-space placebos: every donor in turn is treated; the other donors and
  # West10 form its pool.
  for (d in spec$donors) {
    add(panel, spec, "in_space", treated = d, donors = setdiff(c(spec$treated_unit, spec$donors), d))
  }

  # Leave-one-out over the donors with a positive default weight.
  loo <- main$weights$unit[main$weights$weight > spec$inference$loo_weight_tolerance]
  for (d in loo) {
    s <- without_donors(spec, d)
    add(panel, s, "leave_one_out")
  }

  rows <- do.call(rbind, lapply(runs, `[[`, "row"))
  weights <- do.call(rbind, lapply(runs, function(r) {
    data.frame(variant = r$row$variant, run_type = r$row$run_type, treated = r$row$treated,
               excluded = r$row$excluded, unit = r$fit$weights$unit,
               weight_default = r$fit$weights$weight, weight_comparator = r$cmp$weights$weight)
  }))
  paths <- do.call(rbind, lapply(runs, function(r) {
    p <- r$fit$path
    o <- r$cmp$path
    data.frame(variant = r$row$variant, run_type = r$row$run_type, treated = r$row$treated,
               excluded = r$row$excluded, year = p$year, period = p$period,
               treated_value = p$treated, synthetic_default = p$synthetic, gap_default = p$gap,
               synthetic_comparator = o$synthetic, gap_comparator = o$gap)
  }))
  assert_unique_keys(rows, c("variant", "run_type", "treated", "excluded"), "optimizer runs")
  assert_unique_keys(weights, c("variant", "run_type", "treated", "excluded", "unit"),
                     "optimizer weights")

  # West10's rank of the post/pre RMSPE ratio among West10 and the in-space
  # placebos (1 = largest), under both solutions.
  space <- rows[rows$run_type %in% c("main", "in_space"), ]
  rank_of_west10 <- function(col) {
    r <- rank(-space[[col]], ties.method = "min")
    r[space$run_type == "main"]
  }
  by_type <- lapply(split(rows, rows$run_type), function(x) {
    data.frame(
      runs = nrow(x),
      above_comparator_0.1pct = sum(x$excess_pct > 0.1),
      above_comparator_1pct = sum(x$excess_pct > 1),
      max_excess_pct = max(x$excess_pct),
      max_abs_change_mean_gap_pct = max(abs(x$mean_gap_pct_default - x$mean_gap_pct_comparator)),
      max_weight_shift = max(x$weight_shift),
      search_errors = sum(nzchar(x$errors))
    )
  })
  summary <- cbind(variant = spec$variant_id, run_type = names(by_type), do.call(rbind, by_type))
  rownames(summary) <- NULL
  summary$west10_rank_default <- NA_integer_
  summary$west10_rank_comparator <- NA_integer_
  summary$units_ranked <- NA_integer_
  summary[summary$run_type == "main",
          c("west10_rank_default", "west10_rank_comparator", "units_ranked")] <-
    c(rank_of_west10("ratio_default"), rank_of_west10("ratio_comparator"), nrow(space))
  list(runs = rows, summary = summary, weights = weights, paths = paths)
}

#' Gap paths, default (solid) vs comparator (dashed): main fit, in-time
#' placebo, in-space placebos
draw_optimizer_gaps <- function(paths, title) {
  old <- graphics::par(mfrow = c(1L, 3L), mar = c(4, 4, 3, 1), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  panel_plot <- function(types, heading, treatment_year) {
    x <- paths[paths$run_type %in% types, ]
    ylim <- range(c(x$gap_default, x$gap_comparator))
    graphics::plot(NA, xlim = range(x$year), ylim = ylim, xlab = "", ylab = "gap (index points)",
                   main = heading, cex.main = 0.9)
    graphics::abline(h = 0, col = "grey60")
    graphics::abline(v = treatment_year - 0.5, lty = 3)
    for (k in unique(paste(x$run_type, x$treated, x$excluded))) {
      y <- x[paste(x$run_type, x$treated, x$excluded) == k, ]
      col <- if (all(y$treated == treated_unit)) "black" else "grey55"
      graphics::lines(y$year, y$gap_default, col = col, lwd = if (col == "black") 2 else 1)
      graphics::lines(y$year, y$gap_comparator, col = col, lty = 2, lwd = if (col == "black") 2 else 1)
    }
  }
  panel_plot("main", "Main fit (West10)", first_treated_year)
  panel_plot("in_time", "In-time placebo (1980)", 1980L)
  panel_plot(c("in_space", "main"), "In-space placebos (grey) and West10", first_treated_year)
  graphics::mtext(title, outer = TRUE, cex = 0.8)
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, "Output", "diagnostics", "optimizer")
  assert_outputs_writable(file.path("Output", "diagnostics"))
  if (!requireNamespace("rgenoud", quietly = TRUE)) {
    stop("rgenoud is needed for the Alternative 2 comparator (genoud = TRUE).", call. = FALSE)
  }
  results <- lapply(optimizer_check_designs, run_optimizer_check)
  names(results) <- optimizer_check_designs
  bind <- function(part) {
    out <- do.call(rbind, lapply(results, `[[`, part))
    rownames(out) <- NULL
    out
  }
  write_csv_file(bind("runs"), file.path(dir, "optimizer_runs.csv"))
  write_csv_file(bind("summary"), file.path(dir, "optimizer_summary.csv"))
  write_csv_file(bind("weights"), file.path(dir, "optimizer_weights.csv"))
  write_csv_file(bind("paths"), file.path(dir, "optimizer_paths.csv"))
  titles <- c(
    baseline = "Arm 1 GFCF headline: Synth default (solid) vs exact optimum (dashed)",
    two_avg = paste("Arm 1 GFCF Alternative 2: Synth default (solid) vs best of default,",
                    "optimx 'All' and genoud (dashed)")
  )
  dir.create(file.path(dir, "Figures"), recursive = TRUE, showWarnings = FALSE)
  for (v in optimizer_check_designs) {
    stem <- if (v == "baseline") "optimizer_gaps" else paste0("optimizer_gaps_", v)
    files <- file.path(dir, "Figures", paste0(stem, c(".png", ".pdf")))
    for (f in files) assert_writable_target(f)
    grDevices::png(files[1], width = 14, height = 4.8, units = "in", res = 200)
    tryCatch(draw_optimizer_gaps(results[[v]]$paths, titles[[v]]), finally = grDevices::dev.off())
    grDevices::pdf(files[2], width = 14, height = 4.8)
    tryCatch(draw_optimizer_gaps(results[[v]]$paths, titles[[v]]), finally = grDevices::dev.off())
  }
  # Input manifest (MD5s) and sessionInfo() of this run.
  write_run_record(dir)
  print(bind("summary"), digits = 3, row.names = FALSE)
  print(bind("runs")[c("variant", "run_type", "treated", "excluded", "comparator",
                       "rmspe_pre_default", "rmspe_pre_optimx_all", "rmspe_pre_genoud",
                       "excess_pct", "mean_gap_pct_default", "mean_gap_pct_comparator",
                       "ratio_default", "ratio_comparator", "weight_shift", "errors")],
        digits = 3, row.names = FALSE)
}
