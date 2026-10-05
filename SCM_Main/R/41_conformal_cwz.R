##########################################################################
# Conformal inference of Chernozhukov, Wüthrich and Zhu (2021) with the
# authors' package scinference (Wüthrich; GitHub kwuthrich/scinference, commit
# 567c688, pinned in renv.lock) for the full-path design, with an in-time
# diagnostic and a comparison with the Synth 1.2-0 prediction band
# (39_conformal_band.R) of the same fits.
#
# The procedure (CWZ 2021, Section 2; scinference::scinference()): impose a
# null on the post-period effects, refit the SC estimator on all periods with
# the post-period outcomes adjusted by the null, and compare the post-period
# residuals with permutations of all residuals over time (user decision
# 2026-10-04, at inference$conformal_alpha):
#   - joint test of no effect in any post year: moving-block permutations
#     (the package default); iid permutations as a check (seeded);
#   - per-year p-value of no effect in year t: the same test on the fit years
#     plus year t (T1 = 1); its smallest value is 1/(T0 + 1);
#   - per-year interval: test inversion over a grid of effects (`ci = TRUE`);
#     the package reports the smallest and largest accepted grid value.
# The package's SC estimator is simplex-constrained least squares of the
# treated on the donor outcomes (limSolve::lsei), i.e. the full-path design.
# The procedure needs an estimator defined on all periods; it is not applied
# to blocks3, which is defined on the pre-period only (thesis notes A5).
# Solver: the package's `lsei_type = 2` (quadprog), not its default 1, which
# fails at many null values without the package noticing
# (inference$cwz_lsei_type in 01_specifications.R).
#
# Checks: the run is a direct-weight full-path design; the package's estimator
# on the fit years reproduces the fit (pre-RMSPE within 0.1%); the periods are
# the fit years followed by the post years; the grid limits do not bind; a
# per-year test of every grid value through the public function (T1 = 1)
# gives the package's interval bounds, and the number of separate pieces of
# the accepted set (one = an interval; more are noted, not stopped). With
# T0 + 1 < 1/alpha fit years no effect can be rejected in a single year, so
# the per-year intervals are the whole line (arm-2 in-time fit, 7 fit years)
# and are reported as infinite.
#
# Comparison: the Synth 1.2-0 band of the same fit is read from
# conformal_band.csv (39_conformal_band.R) and restated on the effect scale,
# gap - q to gap + q; the script stops if that file's paths differ from this
# run's fit.
#
# Outputs (Output/<arm>/full_path/inference/):
#   cwz_conformal.csv  one row per outcome, run (main, in_time) and year:
#                      treated, synthetic, gap, per-year p-value, interval,
#                      Synth 1.2-0 band on the effect scale
#   cwz_summary.csv    one row per outcome and run: joint p-values, years
#                      rejected, smallest attainable p, checks, band summary
#   Figures/cwz_conformal_<outcome>.{pdf,png}  main fit and in-time placebo
#   input_manifest.csv, session_info.txt        run record
#
# Run from the repository root after 39_conformal_band.R (a few minutes;
# refits the main and in-time fits), with variant ids as arguments (default:
# `full_path` in both arms):
#   Rscript SCM_Main/R/41_conformal_cwz.R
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
       "R/41_conformal_cwz.R.", call. = FALSE)
}
check_packages("scinference")

cwz_label <- "Chernozhukov-Wuthrich-Zhu conformal inference (scinference)"

#' CWZ inference for one fit, checked against the fit
cwz_inference <- function(fit, spec, run) {
  inf <- spec$inference
  alpha <- inf$conformal_alpha
  label <- paste0(spec$variant_id, " [", fit$outcome, ", ", run, "]")
  path <- fit$path
  pre <- path$period == "pre"
  post <- path$period == "post"
  T0 <- sum(pre)
  T1 <- sum(post)
  if (!all(pre | post) || !identical(which(pre), seq_len(T0))) {
    stop(label, ": the periods must be the fit years followed by the post years.", call. = FALSE)
  }
  Y1 <- path$treated
  Y0 <- fit$extra$dataprep_main$Y0plot
  if (!identical(as.integer(rownames(Y0)), path$year) || ncol(Y0) != nrow(fit$weights)) {
    stop(label, ": donor outcomes do not match the fit's years or donors.", call. = FALSE)
  }

  lsei_type <- inf$cwz_lsei_type

  # The package's own estimator on the fit years reproduces the fit.
  sc_pre <- scinference:::sc(Y1[pre], Y0[pre, , drop = FALSE], lsei_type)
  rmspe_sc <- rmspe(sc_pre$u.hat)
  if (abs(rmspe_sc - fit$rmspe_pre) > 1e-3 * fit$rmspe_pre) {
    stop(label, ": scinference's SC estimator on the fit years does not reproduce the fit ",
         "(pre-RMSPE ", signif(rmspe_sc, 6), " vs ", signif(fit$rmspe_pre, 6), ").", call. = FALSE)
  }

  test <- function(..., theta0 = 0) {
    scinference::scinference(inference_method = "conformal", estimation_method = "sc",
                             alpha = alpha, theta0 = theta0, lsei_type = lsei_type, ...)
  }
  gap <- path$gap[post]
  grid <- round(seq(floor(min(gap) - inf$cwz_grid_margin), ceiling(max(gap) + inf$cwz_grid_margin),
                    by = inf$cwz_grid_step), 8)
  if (!any(grid == 0)) stop(label, ": the grid must contain 0.", call. = FALSE)
  # Joint test (moving blocks) and per-year intervals.
  main <- test(Y1 = Y1, Y0 = Y0, T1 = T1, T0 = T0, permutation_method = "mb",
               ci = TRUE, ci_grid = grid)
  p_iid <- with_seed(test(Y1 = Y1, Y0 = Y0, T1 = T1, T0 = T0, permutation_method = "iid",
                          n_perm = inf$cwz_n_perm)$p_val, seed = spec$seed)
  # Per-year test of every grid value with the public function (fit years
  # plus year t, T1 = 1): the p-value of no effect in year t, and a check
  # that the accepted set is one interval with the package's bounds.
  sweep <- lapply(seq_len(T1), function(t) {
    rows <- c(seq_len(T0), T0 + t)
    p <- vapply(grid, function(theta) {
      test(Y1 = Y1[rows], Y0 = Y0[rows, , drop = FALSE], T1 = 1L, T0 = T0, theta0 = theta)$p_val
    }, numeric(1L))
    accepted <- which(p > alpha)
    list(p0 = p[grid == 0], lower = grid[min(accepted)], upper = grid[max(accepted)],
         pieces = 1L + sum(diff(accepted) > 1L))
  })
  p_year <- vapply(sweep, `[[`, numeric(1L), "p0")
  pieces <- vapply(sweep, `[[`, integer(1L), "pieces")
  lb <- main$lb
  ub <- main$ub
  if (!isTRUE(all.equal(lb, vapply(sweep, `[[`, numeric(1L), "lower"))) ||
      !isTRUE(all.equal(ub, vapply(sweep, `[[`, numeric(1L), "upper")))) {
    stop(label, ": the package's intervals differ from the per-year test inversion.", call. = FALSE)
  }

  finite <- 1 / (T0 + 1) <= alpha
  if (finite && any(lb <= min(grid) | ub >= max(grid))) {
    stop(label, ": an interval reaches the grid limits; raise inference$cwz_grid_margin.",
         call. = FALSE)
  }
  if (!finite) {
    if (any(lb > min(grid) | ub < max(grid))) {
      stop(label, ": expected the whole grid to be accepted with ", T0, " fit years.", call. = FALSE)
    }
    lb[] <- -Inf
    ub[] <- Inf
  }
  reject <- p_year <= alpha

  rows <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, run = run, year = path$year,
    period = path$period, treated = Y1, synthetic = path$synthetic, gap = path$gap,
    cwz_p_year = NA_real_, cwz_lower = NA_real_, cwz_upper = NA_real_, cwz_reject = NA,
    cwz_accepted_pieces = NA_integer_
  )
  rows$cwz_p_year[post] <- p_year
  rows$cwz_lower[post] <- lb
  rows$cwz_upper[post] <- ub
  rows$cwz_reject[post] <- reject
  rows$cwz_accepted_pieces[post] <- pieces
  notes <- c(
    if (!finite) sprintf("per-year intervals infinite: smallest per-year p 1/(T0 + 1) = %.3f > alpha", 1 / (T0 + 1)),
    if (any(pieces > 1L)) paste("accepted set not one interval in", paste(path$year[post][pieces > 1L], collapse = ", "))
  )
  summary <- data.frame(
    variant = spec$variant_id, outcome = fit$outcome, run = run,
    first_treated_year = spec$treatment_year, method = cwz_label, alpha = alpha,
    T0 = T0, T1 = T1,
    p_joint_mb = main$p_val, p_joint_mb_min = 1 / (T0 + T1),
    p_joint_iid = p_iid, n_perm_iid = inf$cwz_n_perm,
    p_year_min = 1 / (T0 + 1), years_rejected = sum(reject),
    median_interval_width = stats::median(ub - lb),
    mean_post_gap = mean(gap),
    rmspe_pre_fit = fit$rmspe_pre, rmspe_pre_scinference = rmspe_sc,
    max_weight_diff = max(abs(as.numeric(sc_pre$w.hat) - fit$weights$weight)),
    lsei_type = lsei_type, years_not_one_interval = sum(pieces > 1L),
    grid_lower = min(grid), grid_upper = max(grid), grid_step = inf$cwz_grid_step,
    note = paste(notes, collapse = "; ")
  )
  list(rows = rows, summary = summary)
}

#' Add the Synth 1.2-0 band of the same fit (39_conformal_band.R), effect scale
add_synth_band <- function(rows, summary, dir) {
  files <- file.path(dir, c("conformal_band.csv", "conformal_summary.csv"))
  if (!all(file.exists(files))) {
    stop("Run 39_conformal_band.R for ", unique(rows$variant), " first (", files[1], ").",
         call. = FALSE)
  }
  band <- utils::read.csv(files[1])
  band_summary <- utils::read.csv(files[2])
  key <- function(x) paste(x$outcome, x$run, x$year)
  i <- match(key(rows), key(band))
  if (anyNA(i) || max(abs(band$gap[i] - rows$gap)) > 1e-8) {
    stop("conformal_band.csv does not match this run's fits; rerun 39_conformal_band.R.",
         call. = FALSE)
  }
  # Band for the counterfactual [lower, upper] -> effect [treated - upper, treated - lower].
  post <- rows$period == "post"
  rows$synth_band_lower <- ifelse(post, rows$treated - band$upper[i], NA_real_)
  rows$synth_band_upper <- ifelse(post, rows$treated - band$lower[i], NA_real_)
  rows$synth_band_outside <- ifelse(post, as.logical(band$outside_band[i]), NA)
  j <- match(paste(summary$outcome, summary$run), paste(band_summary$outcome, band_summary$run))
  summary$synth_band_q <- band_summary$q[j]
  summary$synth_band_years_outside <- band_summary$post_outside[j]
  list(rows = rows, summary = summary)
}

#' Figure: effect with CWZ intervals and the Synth 1.2-0 band, main fit (left)
#' and in-time placebo (right)
draw_cwz <- function(rows, summary, spec, outcome) {
  old <- graphics::par(mfrow = c(1L, 2L), mar = c(4, 4, 3, 1), oma = c(2, 0, 2, 0))
  on.exit(graphics::par(old))
  for (run in c("main", "in_time")) {
    r <- rows[rows$run == run, ]
    s <- summary[summary$run == run, ]
    p <- r$period == "post"
    finite_cwz <- all(is.finite(r$cwz_lower[p]))
    finite_band <- is.finite(s$synth_band_q)
    ylim <- range(c(0, r$gap, if (finite_cwz) c(r$cwz_lower[p], r$cwz_upper[p]),
                    if (finite_band) c(r$synth_band_lower[p], r$synth_band_upper[p])))
    graphics::plot(NA, xlim = range(r$year), ylim = ylim, xlab = "",
                   ylab = paste("gap,", gap_unit(spec)),
                   main = sprintf("%s: joint p (moving block) %.3f\nCWZ %s; band %s",
                                  if (run == "main") "Main fit" else "In-time placebo", s$p_joint_mb,
                                  if (finite_cwz) sprintf("%d of %d years rejected", s$years_rejected, s$T1)
                                  else sprintf("intervals infinite (T0 = %d)", s$T0),
                                  if (finite_band) sprintf("%d outside", s$synth_band_years_outside)
                                  else "infinite"),
                   cex.main = 0.8)
    if (finite_band) {
      graphics::polygon(c(r$year[p], rev(r$year[p])), c(r$synth_band_lower[p], rev(r$synth_band_upper[p])),
                        col = grDevices::rgb(0, 0, 0, 0.15), border = NA)
    }
    graphics::abline(h = 0, col = "grey50")
    graphics::abline(v = s$first_treated_year - 0.5, lty = 3)
    graphics::lines(r$year, r$gap, lwd = 2)
    if (finite_cwz) {
      graphics::arrows(r$year[p], r$cwz_lower[p], r$year[p], r$cwz_upper[p], angle = 90, code = 3,
                       length = 0.03, col = "firebrick")
    }
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot(0, 0, type = "n", bty = "n", xaxt = "n", yaxt = "n")
  graphics::legend("bottom", c("gap (West10 - synthetic)", "CWZ interval (scinference)",
                               "Synth 1.2-0 prediction band"),
                   lty = c(1, 1, NA), lwd = c(2, 1, NA), pch = c(NA, NA, 15),
                   col = c("black", "firebrick", grDevices::rgb(0, 0, 0, 0.3)), horiz = TRUE,
                   bty = "n", cex = 0.75)
  graphics::mtext(sprintf("Arm %d | %s | %s | %d%% level", arms[[spec$arm]]$number, outcome,
                          spec$variant_id, round(100 * (1 - spec$inference$conformal_alpha))),
                  side = 3, line = -1.5, cex = 0.8)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  targets <- run_targets(if (length(args)) args else "full_path")
  out <- list()
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    if (!identical(spec$v_selection, "direct")) {
      stop(spec$variant_id, ": CWZ inference with scinference applies to the full-path design ",
           "(direct weights) only.", call. = FALSE)
    }
    in_time <- in_time_specification(spec)
    panel <- load_panel(spec)
    panel_in_time <- load_panel(in_time)
    res <- lapply(spec$outcomes, function(o) {
      fits <- list(main = fit_synth(panel, spec, outcome = o),
                   in_time = fit_synth(panel_in_time, in_time, outcome = o))
      for (f in fits) {
        if (is.null(f$extra$outcome_path_optimum)) {
          stop(spec$variant_id, " [", o, "]: not a full-path design.", call. = FALSE)
        }
      }
      main <- cwz_inference(fits$main, spec, "main")
      it <- cwz_inference(fits$in_time, in_time, "in_time")
      list(rows = rbind(main$rows, it$rows), summary = rbind(main$summary, it$summary))
    })
    bind <- function(part) {
      x <- do.call(rbind, lapply(res, `[[`, part))
      rownames(x) <- NULL
      # The in-time rows carry the in-time specification's variant id; keep
      # the parent variant for the files of this folder.
      x$variant <- spec$variant_id
      x
    }
    rel <- file.path("Output", spec$output_dir, "inference")
    dir <- file.path(scm_root, rel)
    # Only this script's files: the folder also holds the outputs of 30_ and 39_.
    assert_outputs_writable(file.path(rel, c(
      "cwz_conformal.csv", "cwz_summary.csv", "input_manifest.csv", "session_info.txt",
      file.path("Figures", paste0("cwz_conformal_", rep(spec$outcomes, each = 2L), c(".png", ".pdf")))
    )))
    both <- add_synth_band(bind("rows"), bind("summary"), dir)
    write_csv_file(both$rows, file.path(dir, "cwz_conformal.csv"))
    write_csv_file(both$summary, file.path(dir, "cwz_summary.csv"))
    for (o in spec$outcomes) {
      write_figure(function() draw_cwz(both$rows[both$rows$outcome == o, ],
                                       both$summary[both$summary$outcome == o, ], spec, o),
                   file.path(dir, "Figures", paste0("cwz_conformal_", o)), width = 11, height = 5)
    }
    write_run_record(dir)
    out[[spec$output_dir]] <- cbind(arm = arm, both$summary)
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  print(out[c("arm", "outcome", "run", "T0", "T1", "p_joint_mb", "p_joint_iid", "years_rejected",
              "median_interval_width", "synth_band_years_outside", "synth_band_q",
              "max_weight_diff", "note")], digits = 4, row.names = FALSE)
}
