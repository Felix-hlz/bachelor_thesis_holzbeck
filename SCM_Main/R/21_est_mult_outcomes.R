##########################################################################
# Multiple-outcome synthetic control for the SCM_Main analysis.
#
# Methods:
#   Sun, L., Ben-Michael, E. and Feller, A. (2025) "Using multiple outcomes to
#   improve the synthetic control method", Review of Economics and Statistics,
#   doi:10.1162/rest_a_01592: concatenated, averaged and combined weights
#   (§4.1, §4.5), de-meaned estimators (eq. 1), low-rank diagnostics (§4.5);
#   Tian, W., Lee, S. and Panchenko, V. (2026) "Synthetic controls with
#   multiple outcomes", The Econometrics Journal, 29(3), 343-359,
#   doi:10.1093/ectj/utag005: the concatenated estimator (eq. 2.6; Sun et al.
#   §4.1: the same weights). (Until 2026-11-10 the variants `mo_tian` and
#   `mo_tian_1970` also matched the nine outcomes of their German
#   application; removed, user decision.)
#
# Weights come from Sun et al.'s package augsynth (Ben-Michael, GitHub
# ebenmichael/augsynth 0.2.0, commit 7e70072 in renv.lock; user decision
# 2026-10-05, README §3): augsynth_multiout(progfunc = "None", scm = TRUE),
# plain SCM without the ridge augmentation. Until 2026-10-05 this file copied
# Tian et al.'s solver (fn_W() from Germany.R, quadprog); the package gives
# the same weights for the same objective (README §3).
#
# Objectives (`multiout$combine_method`), in the package's scaling:
#   "concat"     every series in each of its matching years, each series
#                scaled by 1 / (sqrt(#years) * its SD over the donors);
#   "avg"        the yearly mean of the series, each divided by its SD over
#                the donors;
#   "avg_concat" Sun et al.'s combined weights (§4.5, p. 18; user decision
#                2026-10-08): argmin nu * q_avg + (1 - nu) * q_cat with
#                nu = sqrt(q_avg / q_cat) at the concatenated weights, q the
#                RMS imbalances of p. 11; nu on the averaged objective, as in
#                the paper's formula (its prose states the reverse). The
#                package minimizes the squared imbalances instead, so its own
#                nu is set where both optima coincide (`combined_weights()`).
#                Until 2026-10-08: the package's objective with
#                nu = q_avg / q_cat.
# De-meaned (`fixedeff = TRUE`): every series in deviations from each unit's
# mean over its matching years; synthetic = the unit's mean + the weighted
# donor deviations (Sun et al. eq. 1). `fixedeff = FALSE` matches levels.
#
# Matching years: each series in the fit years in which every unit of the arm
# has it (Tian et al. Online Appendix B.3.2). "avg" and "avg_concat" need the
# same years for every series.
#
# Package pitfalls handled in `multiout_weights()` (README §9, pitfall 3):
#   - augsynth fits the units sorted by name but labels the weights in data
#     order; the units therefore get keys that sort in the run's order, and
#     the package's data matrix is checked against the input;
#   - augsynth needs at least one post-treatment year; its weights depend on
#     the pre-treatment years only and its predictions are not used, so one
#     placeholder year of zeros is passed.
#
# Reads the prepared panel (`load_panel(spec)`); reads no raw data and writes
# no files. Run as a script, it fits every multiple-outcome variant with status
# "ready" or "reference" and prints fits, weights, balance and diagnostics:
#   Rscript SCM_Main/R/21_est_mult_outcomes.R
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R")) {
    source_module(f)
  }
}
if (!exists("scm_root") || !exists("complete_specification") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_specifications.R and 13_build_panel.R before ",
       "R/21_est_mult_outcomes.R.", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

#' Units x years matrix of one series
#'
#' A series is an outcome of the panel (rows `outcome == series`, column
#' `investment_index`) or an auxiliary unit-year column of the panel (ADH gdp, infrate, trade;
#' `real_gdp_index`). These columns are identical in every outcome's rows, so
#' they are read from the rows of the arm's first outcome. Stops on any missing value unless
#' `allow_missing`.
series_matrix <- function(panel, spec, series, units, years, allow_missing = FALSE) {
  if (series %in% panel$outcome) {
    x <- panel[panel$outcome == series, c("unit", "year", spec$outcome_definition$variable)]
  } else {
    x <- panel[panel$outcome == panel$outcome[1L], c("unit", "year", series)]
  }
  x <- x[x$unit %in% units & x$year %in% years, ]
  Y <- matrix(NA_real_, length(units), length(years), dimnames = list(units, years))
  Y[cbind(match(x$unit, units), match(x$year, years))] <- x[[3L]]
  if (!allow_missing && anyNA(Y)) {
    stop(spec$variant_id, ": ", series, " is missing for some unit in ",
         format_year_set(years), ".", call. = FALSE)
  }
  Y
}

#' Matching years of one series: the fit years in which every unit of the arm
#' (treated unit and donor pool) has it
#'
#' Fixed per arm, so placebo and leave-one-out runs match the same years. Stops
#' if there is none.
series_match_years <- function(panel, spec, series) {
  Y <- series_matrix(panel, spec, series, c(spec$treated_unit, spec$donor_pool), spec$fit_years,
                     allow_missing = TRUE)
  years <- spec$fit_years[colSums(is.na(Y)) == 0L]
  if (!length(years)) {
    stop(spec$variant_id, ": ", series, " has no fit year in which every unit is observed.",
         call. = FALSE)
  }
  years
}

#' Matrices of the fitted series over their matching years (treated unit in
#' the first row), as observed
multiout_series <- function(panel, spec, series, units) {
  lapply(stats::setNames(series, series), function(s) {
    series_matrix(panel, spec, s, units, series_match_years(panel, spec, s))
  })
}

#' De-mean each matrix by row if `fixedeff` (Sun et al. eq. 1)
multiout_centre <- function(Y_list, fixedeff) {
  if (!isTRUE(fixedeff)) return(Y_list)
  lapply(Y_list, function(Y) Y - rowMeans(Y))
}

# ---------------------------------------------------------------------------
# Weights (augsynth)
# ---------------------------------------------------------------------------

#' Donor weights from augsynth::augsynth_multiout()
#'
#' `Y_list`: one units x years matrix per series over its matching years,
#' treated unit in the first row, as observed (the package de-means if
#' `fixedeff` and standardizes). `nu`: only for "avg_concat".
multiout_weights <- function(Y_list, combine_method, fixedeff, nu = NULL) {
  n <- nrow(Y_list[[1L]])
  key <- sprintf("u%03d", seq_len(n))  # sorts in the run's order (augsynth sorts by name)
  pre_years <- sort(unique(as.integer(unlist(lapply(Y_list, colnames)))))
  t_int <- max(pre_years) + 1L         # placeholder post-treatment year (header)
  long <- expand.grid(year = c(pre_years, t_int), unit = key, stringsAsFactors = FALSE)
  long$trt <- as.integer(long$unit == key[1L])
  pre <- long$year < t_int
  X <- list()
  for (s in names(Y_list)) {
    j <- match(long$year, as.integer(colnames(Y_list[[s]])))
    long[[s]] <- ifelse(pre, Y_list[[s]][cbind(match(long$unit, key), j)], 0)
    X[[s]] <- matrix(long[[s]][pre], n, length(pre_years), byrow = TRUE)
  }
  form <- stats::as.formula(paste0("cbind(", paste(names(Y_list), collapse = ", "), ") ~ trt"))
  call_package <- function(...) {
    augsynth::augsynth_multiout(form, unit, year, t_int, long, progfunc = "None", scm = TRUE,
                                fixedeff = fixedeff, combine_method = combine_method, ...)
  }
  fit <- withCallingHandlers(
    if (is.null(nu)) call_package() else call_package(nu = nu),
    # `nu` is also handed on to the (unused) ridge step, which warns about it.
    warning = function(w) {
      if (grepl("Unused parameters in using ridge augmented weights: nu", conditionMessage(w),
                fixed = TRUE)) invokeRestart("muffleWarning")
    }
  )
  # Pitfall: the package must have seen the units in the run's order.
  if (!identical(as.integer(fit$data$trt), c(1L, rep(0L, n - 1L))) ||
      !isTRUE(all.equal(unname(fit$data$X), unname(do.call(cbind, X))))) {
    stop("augsynth_multiout(): units not in the expected order.", call. = FALSE)
  }
  W <- as.numeric(fit$weights)
  if (any(W < -1e-6) || abs(sum(W) - 1) > 1e-6) {
    stop("augsynth_multiout(): weights violate the simplex constraints.", call. = FALSE)
  }
  W
}

#' Standardized pre-treatment gaps (years x series) of weights W, each series
#' divided by its SD over the donors, as augsynth standardizes it
standardized_gaps <- function(Y_pre, W) {
  sapply(Y_pre, function(Y) {
    Z <- Y / stats::sd(Y[-1L, ])
    Z[1L, ] - as.numeric(t(Z[-1L, , drop = FALSE]) %*% W)
  })
}

#' Sun et al.'s RMS imbalances (p. 11) of weights W: q_avg of the yearly mean
#' of the series and q_cat of all series and years, on the de-meaned (if
#' `fixedeff`) and standardized series
imbalance_q <- function(Y_pre, W) {
  gap <- standardized_gaps(Y_pre, W)
  c(avg = sqrt(mean(rowMeans(gap)^2)), cat = sqrt(mean(gap^2)))
}

#' Sun et al.'s heuristic nu = sqrt(q_avg) / sqrt(q_cat) at the concatenated
#' weights (§4.5, p. 18)
sun_nu <- function(Y_pre, W_concat) {
  q <- imbalance_q(Y_pre, W_concat)
  sqrt(q[["avg"]] / q[["cat"]])
}

#' Sun et al.'s combined weights: argmin nu * q_avg + (1 - nu) * q_cat (§4.5)
#'
#' augsynth's "avg_concat" minimizes nu_pkg * q_avg^2 + (1 - nu_pkg) * q_cat^2.
#' Both objectives are convex, and their first-order conditions coincide when
#' nu_pkg = nu * q_cat / (nu * q_cat + (1 - nu) * q_avg) at the solution, so
#' nu_pkg is found by root search and the weights are the package's.
combined_weights <- function(Y_raw, Y_pre, fixedeff, nu) {
  fit_at <- function(nu_pkg) multiout_weights(Y_raw, "avg_concat", fixedeff, nu_pkg)
  condition <- function(nu_pkg) {
    q <- imbalance_q(Y_pre, fit_at(nu_pkg))
    nu_pkg - nu * q[["cat"]] / (nu * q[["cat"]] + (1 - nu) * q[["avg"]])
  }
  nu_pkg <- stats::uniroot(condition, c(0, 1), tol = 1e-10)$root
  list(weights = fit_at(nu_pkg), nu_package = nu_pkg)
}

#' Treated path, synthetic path and gap of one series, given donor weights
#'
#' `Y` holds the plot years, treated unit first. De-meaned: synthetic = the
#' treated unit's mean over `centre_years` + the weighted donor deviations
#' from their own means over those years (Sun et al. eq. 1). Levels:
#' t(Y0) %*% W, as in Tian et al.'s Germany.R.
multiout_path <- function(Y, W, spec, centre_years) {
  years <- as.integer(colnames(Y))
  if (isTRUE(spec$multiout$fixedeff)) {
    centre <- years %in% centre_years
    mean_treated <- mean(Y[1L, centre])
    mean_donors <- rowMeans(Y[-1L, centre, drop = FALSE])
  } else {
    mean_treated <- 0
    mean_donors <- 0
  }
  synthetic <- mean_treated + as.numeric(t(Y[-1L, , drop = FALSE] - mean_donors) %*% W)
  data.frame(
    year = years,
    treated = as.numeric(Y[1L, ]),
    synthetic = synthetic,
    gap = as.numeric(Y[1L, ]) - synthetic,
    period = ifelse(years %in% spec$fit_years, "pre",
                    ifelse(years %in% spec$post_years, "post",
                           ifelse(years %in% spec$anticipation_years_reported,
                                  "anticipation", "other")))
  )
}

# ---------------------------------------------------------------------------
# Estimator
# ---------------------------------------------------------------------------

#' Fit the multiple-outcome synthetic control and report one outcome
#'
#' @param panel Prepared panel of the specification (`load_panel(spec)`).
#' @param specification Completed specification with `estimator = "multiout"`
#'   (variants `mo_*`); also the run specifications of
#'   `in_time_specification()` and `without_donors()`.
#' @param treated Unit code of the treated unit (in-space placebos pass a donor).
#' @param donors Unit codes of the donor pool.
#' @param outcome Reported outcome (one of `specification$outcomes`). The
#'   weights are fitted on `multiout$fitted_outcomes` and
#'   `multiout$auxiliary_outcomes` and do not depend on it.
#' @param reuse An earlier fit_multiout() result of the same run (same
#'   specification, treated unit and donors), usually for another reported
#'   outcome. Its weights (and nu) are taken over instead of fitted again:
#'   same estimates, fewer solver calls (since 2026-11-12, run_headline.R
#'   `run_multiout_full()`). Stops if it belongs to another run.
#' @return The shared estimator interface of fit_synth() (README §7):
#'   `weights`, `path` (year, treated, synthetic, gap, period), `gap`,
#'   `rmspe_pre` (all fit years), `rmspe_post` and `extra` (weights with unit
#'   ids; `nu` of the combined weights (Sun et al.'s) and `nu_package`, the
#'   package's nu with the same optimum; `balance`: per fitted series its
#'   matching years, treated, synthetic and unweighted donor means over them
#'   (the analogue of Tian et al.'s Table 2) and pre-treatment RMSPE of the
#'   synthetic control and the donor mean; since 2026-10-08 also the reported
#'   outcomes that are not fitted (`fitted_as` "reported, not fitted"; arm 2:
#'   the Neue Anlagen total and total GFCF), over their matching years; `rmspe_matched`, the reported
#'   outcome's RMSPE over its matching years; `outcome_path_optimum` NULL, as
#'   for designs without an exact optimum).
fit_multiout <- function(panel, specification,
                         treated = specification$treated_unit,
                         donors = specification$donors,
                         outcome = NULL, reuse = NULL) {
  spec <- specification
  mo <- spec$multiout
  if (!identical(spec$estimator, "multiout")) {
    stop(spec$variant_id, ": fit_multiout() needs estimator 'multiout'.", call. = FALSE)
  }
  if (is.null(outcome)) {
    if (length(spec$outcomes) != 1L) {
      stop(spec$variant_id, ": several outcomes; pass `outcome`.", call. = FALSE)
    }
    outcome <- spec$outcomes
  }
  if (length(outcome) != 1L || !outcome %in% spec$outcomes) {
    stop(spec$variant_id, ": outcome must be one of ", paste(spec$outcomes, collapse = ", "),
         ".", call. = FALSE)
  }
  if (!identical(attr(panel, "panel_id"), spec$panel_id)) {
    stop(spec$variant_id, ": panel is ", attr(panel, "panel_id"), ", expected ",
         spec$panel_id, ".", call. = FALSE)
  }
  donors <- as.character(donors)
  if (length(treated) != 1L || length(donors) < 2L || anyDuplicated(donors) ||
      treated %in% donors) {
    stop(spec$variant_id, ": donors must be unique, exclude the treated unit and number at ",
         "least two.", call. = FALSE)
  }
  unknown <- setdiff(c(treated, donors), panel$unit)
  if (length(unknown)) {
    stop(spec$variant_id, ": unknown unit(s) ", paste(unknown, collapse = ", "), ".",
         call. = FALSE)
  }
  # Donors in ascending unit id, as in fit_synth(), so weight tables line up.
  lookup <- unique(panel[c("unit", "unit_id")])
  donors <- donors[order(lookup$unit_id[match(donors, lookup$unit)])]
  units <- c(treated, donors)
  series <- c(mo$fitted_outcomes, mo$auxiliary_outcomes)

  Y_raw <- multiout_series(panel, spec, series, units)
  Y_pre <- multiout_centre(Y_raw, mo$fixedeff)
  if (mo$combine_method != "concat" && length(unique(lapply(Y_raw, colnames))) != 1L) {
    stop(spec$variant_id, ": '", mo$combine_method, "' needs the same matching years for ",
         "every series.", call. = FALSE)
  }
  nu <- nu_package <- NULL
  if (!is.null(reuse)) {
    # Weights of an earlier fit of the same run (another reported outcome).
    if (!identical(reuse$variant_id, spec$variant_id) || !identical(reuse$treated, treated) ||
        !identical(reuse$donors, donors) || !identical(reuse$extra$fitted_series, series) ||
        !identical(reuse$extra$fit_years, spec$fit_years)) {
      stop(spec$variant_id, ": `reuse` is a fit of another run.", call. = FALSE)
    }
    W <- reuse$weights$weight
    nu <- reuse$extra$nu
    nu_package <- reuse$extra$nu_package
  } else if (mo$combine_method == "avg_concat") {
    nu <- sun_nu(Y_pre, multiout_weights(Y_raw, "concat", mo$fixedeff))
    combined <- combined_weights(Y_raw, Y_pre, mo$fixedeff, nu)
    W <- combined$weights
    nu_package <- combined$nu_package
  } else {
    W <- multiout_weights(Y_raw, mo$combine_method, mo$fixedeff)
  }
  weights <- data.frame(unit = donors, unit_id = lookup$unit_id[match(donors, lookup$unit)],
                        weight = W)

  # Reported outcome over the plot years, centred over its matching years.
  matched_years <- series_match_years(panel, spec, outcome)
  Y <- series_matrix(panel, spec, outcome, units, spec$plot_years)
  path <- multiout_path(Y, W, spec, matched_years)
  gap <- stats::setNames(path$gap, path$year)
  pre <- path$period == "pre"
  post <- path$period == "post"
  rmspe_pre <- rmspe(path$gap[pre])
  rmspe_post <- rmspe(path$gap[post])

  # Balance (Tian et al. Table 2, over each series' matching years): means of
  # the treated unit, the synthetic control and the unweighted donor mean as
  # observed, and the pre-treatment RMSPE (de-meaned if fixedeff) in the
  # series' own units and in SDs over the donors.
  reported <- setdiff(spec$outcomes, series)
  Y_rep <- multiout_series(panel, spec, reported, units)
  Y_raw_all <- c(Y_raw, Y_rep)
  Y_pre_all <- c(Y_pre, multiout_centre(Y_rep, mo$fixedeff))
  balance <- do.call(rbind, lapply(c(series, reported), function(s) {
    raw <- Y_raw_all[[s]]
    fit <- Y_pre_all[[s]]
    fit_gap <- fit[1L, ] - as.numeric(t(fit[-1L, , drop = FALSE]) %*% W)
    mean_gap <- fit[1L, ] - colMeans(fit[-1L, , drop = FALSE])
    sd_s <- stats::sd(fit[-1L, ])
    fitted_as <- if (s %in% mo$fitted_outcomes) "outcome" else if (s %in% series) "auxiliary" else
      "reported, not fitted"
    data.frame(series = s, fitted_as = fitted_as,
               years = format_year_set(as.integer(colnames(raw))),
               treated_mean = mean(raw[1L, ]),
               synthetic_mean = mean(as.numeric(t(raw[-1L, , drop = FALSE]) %*% W)),
               donor_mean = mean(raw[-1L, ]),
               sd = sd_s, rmspe_pre = rmspe(fit_gap), rmspe_pre_sd = rmspe(fit_gap) / sd_s,
               rmspe_pre_donor_mean = rmspe(mean_gap))
  }))
  rownames(balance) <- NULL

  list(
    estimator = "multiout",
    variant_id = spec$variant_id,
    outcome = outcome,
    treated = treated,
    donors = donors,
    weights = weights[c("unit", "weight")],
    path = path,
    gap = gap,
    rmspe_pre = rmspe_pre,
    rmspe_post = rmspe_post,
    extra = list(
      weights = weights,
      balance = balance,
      combine_method = mo$combine_method,
      nu = nu,
      nu_package = nu_package,
      fixedeff = isTRUE(mo$fixedeff),
      fitted_series = series,
      fit_years = spec$fit_years,
      outcome_fitted = outcome %in% series,
      matched_years = matched_years,
      rmspe_matched = rmspe(path$gap[path$year %in% matched_years]),
      # No exact optimum to compare with: W solves the package's QP.
      outcome_path_optimum_rmspe = NA_real_,
      outcome_path_optimum = NULL,
      rmspe_ratio = rmspe_post / rmspe_pre,
      post_mean_gap = mean(path$gap[post]),
      post_mean_relative_gap_percent = mean(relative_gap_percent(
        path$gap[post], path$synthetic[post], spec$outcome_definition$scale)),
      anticipation_gap = path$gap[path$period == "anticipation"]
    )
  )
}

# ---------------------------------------------------------------------------
# Diagnostics (Sun et al. 2025, §4.5)
# ---------------------------------------------------------------------------

#' Low-rank diagnostics of a multiple-outcome specification
#'
#' Sun et al. (§4.5, "Assess the low-rank assumption"):
#'   - `singular_values`: share of the squared singular values of the stacked
#'     (de-meaned) pre-treatment matrix, scaled as the concatenated objective
#'     scales it, carried by the first components;
#'   - `held_out`: each fitted series left out in turn; its pre-treatment RMSPE
#'     (in SDs over the donors) under the concatenated weights of the other
#'     series, against its own separate weights. Sun et al. read the level of
#'     the held-out fit. The ratio is inflated whenever a series is fitted
#'     almost exactly by its own weights: a series dominated by a common trend
#'     (ADH's nominal gdp: own 0.016, held-out 0.117, ratio 7.5) or one with few
#'     matching years. Read the held-out RMSPE
#'     itself, not the ratio alone.
#'   - since 2026-10-08 (user request to document the check precisely), as Sun
#'     et al. read it (Online Appendix Fig. E.1: MSPE relative to uniform
#'     weights): the RMSPE under uniform donor weights, the held-out MSPE
#'     relative to it (< 1: the other series' weights beat uniform weights),
#'     and the held-out fit under the combined weights of the other series with
#'     nu = 0.5, as in their Fig. E.1 (`combined_weights()`; NA if the other
#'     series do not share their matching years).
multiout_diagnostics <- function(panel, spec) {
  units <- c(spec$treated_unit, spec$donors)
  series <- c(spec$multiout$fitted_outcomes, spec$multiout$auxiliary_outcomes)
  fixedeff <- spec$multiout$fixedeff
  Y_raw <- multiout_series(panel, spec, series, units)
  Y_pre <- multiout_centre(Y_raw, fixedeff)
  Z <- do.call(cbind, lapply(Y_pre, function(Y) Y / (stats::sd(Y[-1L, ]) * sqrt(ncol(Y)))))
  d <- svd(Z)$d
  singular_values <- data.frame(component = seq_along(d), share = d^2 / sum(d^2),
                                cumulative_share = cumsum(d^2) / sum(d^2))
  std_rmspe <- function(s, W) rmspe(standardized_gaps(Y_pre[s], W))
  uniform <- rep(1 / length(spec$donors), length(spec$donors))
  held_out <- do.call(rbind, lapply(series, function(s) {
    rest <- setdiff(series, s)
    own <- std_rmspe(s, multiout_weights(Y_raw[s], "concat", fixedeff))
    held <- std_rmspe(s, multiout_weights(Y_raw[rest], "concat", fixedeff))
    unif <- std_rmspe(s, uniform)
    held_com <- if (length(rest) >= 2L && length(unique(lapply(Y_raw[rest], colnames))) == 1L) {
      std_rmspe(s, combined_weights(Y_raw[rest], Y_pre[rest], fixedeff, 0.5)$weights)
    } else {
      NA_real_
    }
    data.frame(series = s, rmspe_pre_sd_own_weights = own,
               rmspe_pre_sd_held_out = held, ratio = held / own,
               rmspe_pre_sd_uniform = unif, mspe_held_out_vs_uniform = (held / unif)^2,
               rmspe_pre_sd_held_out_combined05 = held_com,
               mspe_held_out_combined05_vs_uniform = (held_com / unif)^2)
  }))
  list(singular_values = singular_values, held_out = held_out)
}

# ---------------------------------------------------------------------------
# Script mode: every ready or reference multiple-outcome variant (nothing is
# written)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  for (arm in names(arms)) {
    specs <- Filter(function(s) s$estimator == "multiout",
                    arm_specifications(arm, statuses = c("ready", "reference")))
    for (spec in specs) {
      panel <- load_panel(spec)
      cat(sprintf("\n== %s / %s | %s, de-meaned %s | donors %s | fit %s\n", arm, spec$variant_id,
                  spec$multiout$combine_method, spec$multiout$fixedeff,
                  paste(spec$donors, collapse = " "), format_year_set(spec$fit_years)))
      for (o in spec$outcomes) {
        fit <- fit_multiout(panel, spec, outcome = o)
        cat(sprintf(paste0("   %-18s pre-RMSPE %.3f (matched years %.3f) | ",
                           "mean post gap %.2f (%.2f%%)%s\n"), o,
                    fit$rmspe_pre, fit$extra$rmspe_matched,
                    fit$extra$post_mean_gap, fit$extra$post_mean_relative_gap_percent,
                    if (fit$extra$outcome_fitted) "" else " [not fitted]"))
      }
      top <- fit$weights[fit$weights$weight > 0.001, ]
      top <- top[order(-top$weight), ]
      cat("   weights:", paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", "),
          if (!is.null(fit$extra$nu)) {
            sprintf("| nu %.3f (package %.3f)", fit$extra$nu, fit$extra$nu_package)
          }, "\n")
      print(fit$extra$balance, digits = 3, row.names = FALSE)
      # The diagnostics use the concatenated objective; `mo_avg`, `mo_combined`
      # and `mo_avg_1970` share the series of a concatenated variant.
      if (spec$multiout$combine_method != "concat") next
      diagnostics <- multiout_diagnostics(panel, spec)
      cat(sprintf("-- diagnostics: first 1/2/3 singular components carry %s of the variation\n",
                  paste(sprintf("%.1f%%", 100 * diagnostics$singular_values$cumulative_share[1:3]),
                        collapse = " / ")))
      print(diagnostics$held_out, digits = 3, row.names = FALSE)
    }
  }
}
