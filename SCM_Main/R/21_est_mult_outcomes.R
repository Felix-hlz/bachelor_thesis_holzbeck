##########################################################################
# Multiple-outcome synthetic control (Sun, Ben-Michael and Feller 2025,
# Review of Economics and Statistics, doi:10.1162/rest_a_01592: concatenated,
# averaged and combined weights). The concatenated estimator equals Tian, Lee and
# Panchenko (2026).
#
# Weights from Sun et al.'s package augsynth (GitHub ebenmichael/augsynth
# 0.2.0, commit 7e70072): augsynth_multiout(progfunc = "None", scm = TRUE,
# fixedeff = TRUE), de-meaned plain SCM; `multiout$combine_method` is
# "concat", "avg" or "avg_concat" (combined weights, `combined_weights()`).
# Each series enters in deviations from the unit's mean over its matching
# years (the fit years in which every unit has it); synthetic = the unit's
# mean + the weighted donor deviations. Package pitfalls (DOCUMENTATION.md §7) are
# handled in `multiout_weights()`.
# Functions only: they read the prepared panel and write nothing.
##########################################################################

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

#' Units x years matrix of one series
#'
#' A series is an outcome of the panel (rows `outcome == series`, column
#' `investment_index`) or an auxiliary unit-year column of the panel (ADH
#' gdp, infrate, trade; `real_gdp_index`). These columns are identical in
#' every outcome's rows, so they are read from the rows of the arm's first
#' outcome. Unit-years absent from the panel are NA.
series_matrix <- function(panel, spec, series, units, years) {
  if (series %in% panel$outcome) {
    x <- panel[panel$outcome == series, c("unit", "year", spec$outcome_definition$variable)]
  } else {
    x <- panel[panel$outcome == panel$outcome[1L], c("unit", "year", series)]
  }
  x <- x[x$unit %in% units & x$year %in% years, ]
  Y <- matrix(NA_real_, length(units), length(years), dimnames = list(units, years))
  Y[cbind(match(x$unit, units), match(x$year, years))] <- x[[3L]]
  Y
}

#' Matching years of one series: the fit years in which every unit of the arm
#' (treated unit and donor pool) has it
#'
#' Fixed per arm, so placebo and leave-one-out runs match the same years.
series_match_years <- function(panel, spec, series) {
  Y <- series_matrix(panel, spec, series, c(spec$treated_unit, spec$donor_pool), spec$fit_years)
  spec$fit_years[colSums(is.na(Y)) == 0L]
}

#' Matrices of the fitted series over their matching years (treated unit in
#' the first row), as observed
multiout_series <- function(panel, spec, series, units) {
  lapply(stats::setNames(series, series), function(s) {
    series_matrix(panel, spec, s, units, series_match_years(panel, spec, s))
  })
}

#' Each matrix de-meaned by row (Sun et al)
multiout_centre <- function(Y_list) lapply(Y_list, function(Y) Y - rowMeans(Y))

# ---------------------------------------------------------------------------
# Weights (augsynth)
# ---------------------------------------------------------------------------

#' Donor weights from augsynth::augsynth_multiout()
#'
#' `Y_list`: one units x years matrix per series over its matching years,
#' treated unit in the first row, as observed (the package de-means and
#' standardizes). `nu`: only for "avg_concat". The package fits the units
#' sorted by name but labels the weights in data order, so the unit keys sort
#' in the run's order and the data matrix is checked; it also needs one
#' post-treatment year (a placeholder of zeros, not used).
multiout_weights <- function(Y_list, combine_method, nu = NULL) {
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
                                fixedeff = TRUE, combine_method = combine_method, ...)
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
  as.numeric(fit$weights)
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
#' of the series and q_cat of all series and years, on the de-meaned and
#' standardized series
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

#' Sun et al.'s combined weights: argmin nu * q_avg + (1 - nu) * q_cat 
#'
#' augsynth's "avg_concat" minimizes nu_pkg * q_avg^2 + (1 - nu_pkg) * q_cat^2.
#' Both objectives are convex, and their first-order conditions coincide when
#' nu_pkg = nu * q_cat / (nu * q_cat + (1 - nu) * q_avg) at the solution, so
#' nu_pkg is found by root search and the weights are the package's.
combined_weights <- function(Y_raw, Y_pre, nu) {
  fit_at <- function(nu_pkg) multiout_weights(Y_raw, "avg_concat", nu_pkg)
  condition <- function(nu_pkg) {
    q <- imbalance_q(Y_pre, fit_at(nu_pkg))
    nu_pkg - nu * q[["cat"]] / (nu * q[["cat"]] + (1 - nu) * q[["avg"]])
  }
  nu_pkg <- stats::uniroot(condition, c(0, 1), tol = 1e-10)$root
  list(weights = fit_at(nu_pkg), nu_package = nu_pkg)
}

#' Treated path, synthetic path and gap of one series, given donor weights
#'
#' `Y` holds the plot years, treated unit first. Synthetic = the treated
#' unit's mean over `centre_years` + the weighted donor deviations from their
#' own means over those years (Sun et al. eq. 1).
multiout_path <- function(Y, W, spec, centre_years) {
  years <- as.integer(colnames(Y))
  centre <- years %in% centre_years
  mean_donors <- rowMeans(Y[-1L, centre, drop = FALSE])
  synthetic <- mean(Y[1L, centre]) + as.numeric(t(Y[-1L, , drop = FALSE] - mean_donors) %*% W)
  data.frame(
    year = years,
    treated = as.numeric(Y[1L, ]),
    synthetic = synthetic,
    gap = as.numeric(Y[1L, ]) - synthetic,
    period = ifelse(years %in% spec$fit_years, "pre",
                    ifelse(years %in% spec$post_years, "post", "other"))
  )
}

# ---------------------------------------------------------------------------
# Estimator
# ---------------------------------------------------------------------------

#' Fit the multiple-outcome synthetic control and report one outcome
#'
#' The weights are fitted on `multiout$fitted_outcomes` and
#' `multiout$auxiliary_outcomes` and do not depend on the reported `outcome`.
#' `reuse`: an earlier fit_multiout() result of the same run (same
#' specification, treated unit and donors), whose weights (and nu) are taken
#' over: same estimates, fewer solver calls. Returns the interface of
#' fit_synth(): `weights` (with unit ids), `path`, `rmspe_pre`, `rmspe_post`
#' and `extra` (post-period summaries; `nu` of the combined weights, Sun et
#' al.'s, and `nu_package`, the package's nu with the same optimum).
fit_multiout <- function(panel, specification,
                         treated = specification$treated_unit,
                         donors = specification$donors,
                         outcome = NULL, reuse = NULL) {
  spec <- specification
  mo <- spec$multiout
  if (is.null(outcome)) outcome <- spec$outcomes
  donors <- as.character(donors)
  # Donors in ascending unit id, as in fit_synth(), so weight tables line up.
  lookup <- unique(panel[c("unit", "unit_id")])
  donors <- donors[order(lookup$unit_id[match(donors, lookup$unit)])]
  units <- c(treated, donors)
  series <- c(mo$fitted_outcomes, mo$auxiliary_outcomes)

  Y_raw <- multiout_series(panel, spec, series, units)
  Y_pre <- multiout_centre(Y_raw)
  nu <- nu_package <- NULL
  if (!is.null(reuse)) {
    W <- reuse$weights$weight
    nu <- reuse$extra$nu
    nu_package <- reuse$extra$nu_package
  } else if (mo$combine_method == "avg_concat") {
    nu <- sun_nu(Y_pre, multiout_weights(Y_raw, "concat"))
    combined <- combined_weights(Y_raw, Y_pre, nu)
    W <- combined$weights
    nu_package <- combined$nu_package
  } else {
    W <- multiout_weights(Y_raw, mo$combine_method)
  }

  # Reported outcome over the plot years, centred over its matching years.
  Y <- series_matrix(panel, spec, outcome, units, spec$plot_years)
  path <- multiout_path(Y, W, spec, series_match_years(panel, spec, outcome))
  pre <- path$period == "pre"
  post <- path$period == "post"
  rmspe_pre <- rmspe(path$gap[pre])
  rmspe_post <- rmspe(path$gap[post])

  list(
    outcome = outcome,
    weights = data.frame(unit = donors, unit_id = lookup$unit_id[match(donors, lookup$unit)],
                         weight = W),
    path = path,
    rmspe_pre = rmspe_pre,
    rmspe_post = rmspe_post,
    extra = list(
      nu = nu,
      nu_package = nu_package,
      rmspe_ratio = rmspe_post / rmspe_pre,
      post_mean_gap = mean(path$gap[post]),
      post_mean_relative_gap_percent = mean(relative_gap_percent(
        path$gap[post], path$synthetic[post], spec$outcome_definition$scale))
    )
  )
}

#' Fit of one outcome with the specification's estimator (`reuse`: see
#' `fit_multiout()`)
fit_estimator <- function(panel, spec, outcome, treated = spec$treated_unit, donors = spec$donors,
                          reuse = NULL) {
  if (spec$estimator == "multiout") {
    fit_multiout(panel, spec, outcome = outcome, treated = treated, donors = donors, reuse = reuse)
  } else {
    fit_synth(panel, spec, outcome = outcome, treated = treated, donors = donors)
  }
}

# ---------------------------------------------------------------------------
# Diagnostics (Sun et al. 2025)
# ---------------------------------------------------------------------------

#' Low-rank diagnostic of a multiple-outcome specification (Sun et al. 2025,
#' §4.5): shares of the squared singular values of the stacked de-meaned
#' pre-treatment matrix, scaled as the concatenated objective scales it
multiout_singular_values <- function(panel, spec) {
  units <- c(spec$treated_unit, spec$donors)
  series <- c(spec$multiout$fitted_outcomes, spec$multiout$auxiliary_outcomes)
  Y_pre <- multiout_centre(multiout_series(panel, spec, series, units))
  Z <- do.call(cbind, lapply(Y_pre, function(Y) Y / (stats::sd(Y[-1L, ]) * sqrt(ncol(Y)))))
  d <- svd(Z)$d
  data.frame(component = seq_along(d), share = d^2 / sum(d^2),
             cumulative_share = cumsum(d^2) / sum(d^2))
}

#' Leave-one-outcome-out fit of a multiple-outcome design (Sun et al. 2025,
#' §4.5 and Online Appendix Fig. E.1)
#'
#' Pre-treatment MSPE of each matched series relative to uniform donor
#' weights, under the design's weights fitted on the other series
#' (`fitted_on = "other_series"`; combined weights with Sun et al.'s heuristic
#' nu on those series) and under separate weights fitted on one series alone
#' (`fitted_on` = that series; de-meaned SCM).
multiout_leave_one_out <- function(panel, spec) {
  units <- c(spec$treated_unit, spec$donors)
  series <- c(spec$multiout$fitted_outcomes, spec$multiout$auxiliary_outcomes)
  Y_raw <- multiout_series(panel, spec, series, units)
  Y_pre <- multiout_centre(Y_raw)
  method <- spec$multiout$combine_method
  design_weights <- function(s) {
    if (method != "avg_concat") return(multiout_weights(Y_raw[s], method))
    combined_weights(Y_raw[s], Y_pre[s], sun_nu(Y_pre[s], multiout_weights(Y_raw[s], "concat")))$weights
  }
  uniform <- rep(1 / length(spec$donors), length(spec$donors))
  relative_mspe <- function(s, W) {
    mean(standardized_gaps(Y_pre[s], W)^2) / mean(standardized_gaps(Y_pre[s], uniform)^2)
  }
  other <- data.frame(fitted_on = "other_series", series = series,
                      mspe_vs_uniform = vapply(series, function(s) {
                        relative_mspe(s, design_weights(setdiff(series, s)))
                      }, 0))
  separate <- lapply(stats::setNames(series, series), function(s) multiout_weights(Y_raw[s], "concat"))
  cross <- expand.grid(fitted_on = series, series = series, stringsAsFactors = FALSE)
  cross$mspe_vs_uniform <- mapply(function(f, s) relative_mspe(s, separate[[f]]),
                                  cross$fitted_on, cross$series)
  rbind(other, cross, make.row.names = FALSE)
}
