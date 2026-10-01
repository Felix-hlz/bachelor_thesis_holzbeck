##########################################################################
# Multiple-outcome synthetic control for the SCM_Main analysis.
#
# The estimator is the one proposed in
#
#   Tian, W., Lee, S. and Panchenko, V. (2026)
#   "Synthetic controls with multiple outcomes"
#   The Econometrics Journal, 29(3), 343-359. doi:10.1093/ectj/utag005
#
# (eq. 2.6: one set of simplex weights that minimizes the pre-treatment
# imbalance of all related outcomes stacked together), which
#
#   Sun, L., Ben-Michael, E. and Feller, A. (2025)
#   "Using multiple outcomes to improve the synthetic control method"
#   Review of Economics and Statistics. doi:10.1162/rest_a_01592
#
# call the concatenated weights (`combine_method = "concat"`, variants
# `mo_concat`, `mo_tian`). Sun et al. add the averaged weights, which fit the
# average of the standardized outcomes (`"avg"`, variant `mo_avg`).
#
# The code follows the authors' replication code for Tian et al.'s German
# application (`Germany.R`, replication package doi:10.5281/zenodo.18931234;
# local copy Archive/External/Tian et al 2026 replication set Germany/). Blocks
# marked "## Tian:" follow it:
#   - fn_W() is copied verbatim: W by quadprog::solve.QP() on the simplex, with
#     Tian's ridge of 1e-7;
#   - the matching matrix Z has one row per unit and one column per matching
#     variable, is scaled without centring, and gets equal V = 1/ncol(Z);
#   - the synthetic path is t(Y0) %*% W.
# Changes against Germany.R (README §3, §9):
#   - data come from the prepared panel (13_) and the specification (01_:
#     `spec$multiout`) instead of repgermany.dta and all.xlsx. The matching
#     variables are each fitted series in every year of the matching window
#     (default: the fit years 1970-1988 / 1976-1988), not one year (Tian: 1989):
#       `mo_concat`, `mo_avg`, arm 1: the GFCF index plus ADH gdp, infrate and
#              trade (auxiliary outcomes, fitted only; their treated values
#              after 1988 are not effects, README §9 pitfall 5);
#       `mo_concat`, `mo_avg`, arm 2: the three branch indices; the total is
#              reported with the branch weights but not fitted, because it is
#              the sum of the branches;
#       `mo_tian`, arm 1: the GFCF index plus Tian et al.'s nine outcomes
#              (Data/Prepared/tian_outcomes_1985-1988.csv, built as in
#              Germany.R), matched over 1985-1988, the pre-treatment years
#              their OECD extract covers; 1970-1984 are not matched;
#   - a series is matched in the years of the window in which every unit of
#     the arm has it (Tian et al. Online Appendix B.3.2: each outcome is
#     matched in the periods in which it is observed), and each series is
#     weighted by 1/(its number of years), relative to the longest series (their
#     1/#pre-periods). Only `mo_tian` has such a series (private social
#     expenditure: NOR missing 1986-1987, so matched in 1985 and 1988);
#   - de-meaned outcomes (`fixedeff = TRUE`, `mo_concat`, `mo_avg`): every
#     series in deviations from each unit's own mean over its matching years,
#     and the synthetic outcome is the treated unit's mean plus the weighted
#     donor deviations (Sun et al. eq. 1; Tian et al. Online Appendix B.1,
#     eq. B.1.1, and their Sweden application, B.3.2). `mo_tian` matches levels
#     (`fixedeff = FALSE`), as Germany.R does;
#   - scaling: Germany.R divides each column of Z by its SD across units. With
#     one year per outcome that is one SD per outcome. With several years per
#     outcome, each series is divided by one SD, of its (de-meaned) values over
#     all units and matching years, as Sun et al. (§4.5) recommend. Column-wise
#     scaling would weight years by how similar the units are in that year:
#     under the 1976-1978 index base the SD across units is 2.2 index points in
#     1977 against 21.9 in 1988 (arm 1, not de-meaned), so 1977 would get
#     about 100 times the weight of 1988;
#   - `fit_multiout()` returns the shared estimator interface of fit_synth()
#     (README §7), one outcome per call, so run_robustness.R and the placebo
#     loops can use either estimator. W does not depend on `outcome`. The
#     pre-RMSPE covers all fit years, matched or not;
#   - the low-rank diagnostics Sun et al. (§4.5) recommend are added
#     (`multiout_diagnostics()`).
# Not implemented: Sun et al.'s combined-weights sensitivity (§4.5), augmented
# (ridge) SCM, which Tian et al. recommend when the fit is poor, and inference
# (Tian et al. Online Appendix B.3.3 use ADH permutation; README §4).
#
# This module consumes the prepared panel (`load_panel(spec)`) and, for
# `mo_tian`, the prepared Tian outcomes (`load_tian_outcomes()`). It reads no
# raw data and writes no files. Run as a script, it fits every
# multiple-outcome variant of both arms and prints the results and the
# diagnostics:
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
if (!exists("scm_root") || !exists("complete_specification") || !exists("load_tian_outcomes")) {
  stop("Source R/00_setup.R, 01_specifications.R and 13_build_panel.R before ",
       "R/21_est_mult_outcomes.R.", call. = FALSE)
}
check_packages("quadprog")

# ---------------------------------------------------------------------------
# Tian et al. (2026): weights (Germany.R, copied verbatim)
# ---------------------------------------------------------------------------

## Tian: fn_W
# Zi: matching variables of the treated unit (column vector); ZJ: one row per
# donor; V: diagonal matrix of variable weights. Minimizes
# (Zi - t(ZJ) W)' V (Zi - t(ZJ) W) subject to sum(W) = 1 and W >= 0.
fn_W = function(Zi,ZJ,V){
  require("quadprog")
  J = nrow(ZJ)
  Dmat = ZJ %*% V %*% t(ZJ)+ (10^-7) * diag(J)
  dvec = ZJ %*% V %*% Zi
  Amat = cbind(cbind(rep(1,J)),diag(1,J,J))
  bvec = c(1,rep(0,J))
  W = solve.QP(Dmat, dvec, Amat, bvec, meq = 1)$solution
  return(W)
}

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# Tian et al.'s outcomes, read once per session (only `mo_tian` needs them).
tian_outcome_cache <- new.env(parent = emptyenv())
tian_outcome_data <- function() {
  if (is.null(tian_outcome_cache$data)) tian_outcome_cache$data <- load_tian_outcomes()
  tian_outcome_cache$data
}

#' Units x years matrix of one series
#'
#' A series is an outcome of the panel (rows `outcome == series`, column
#' `investment_index`), one of Tian et al.'s outcomes (`tian_*`, prepared file)
#' or an auxiliary ADH column of the panel (gdp, infrate, trade). The ADH
#' columns are identical in every outcome's rows, so they are read from the
#' rows of the arm's first outcome. Stops on any missing value unless
#' `allow_missing`.
series_matrix <- function(panel, spec, series, units, years, allow_missing = FALSE) {
  if (series %in% panel$outcome) {
    x <- panel[panel$outcome == series, c("unit", "year", spec$outcome_definition$variable)]
  } else if (series %in% tian_outcome_variables) {
    x <- tian_outcome_data()[c("unit", "year", series)]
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

#' Matching years of one series
#'
#' The years of the matching window (`multiout$match_years`, default the fit
#' years) in which every unit of the arm (treated unit and donor pool) has the
#' series. Fixed per arm, so placebo and leave-one-out runs match the same
#' years. Stops if the window leaves the run's fit years (e.g. the in-time
#' placebo of `mo_tian`, whose data start in 1985).
series_match_years <- function(panel, spec, series) {
  window <- if (length(spec$multiout$match_years)) {
    as.integer(spec$multiout$match_years)
  } else {
    spec$fit_years
  }
  if (!all(window %in% spec$fit_years)) {
    stop(spec$variant_id, ": matching years ", format_year_set(window),
         " lie outside the fit years ", format_year_set(spec$fit_years), ".", call. = FALSE)
  }
  Y <- series_matrix(panel, spec, series, c(spec$treated_unit, spec$donor_pool), window,
                     allow_missing = TRUE)
  years <- window[colSums(is.na(Y)) == 0L]
  if (!length(years)) {
    stop(spec$variant_id, ": ", series, " has no year in which every unit is observed.",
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

#' De-mean each matrix by row if `fixedeff`
multiout_centre <- function(Y_list, fixedeff) {
  ## Sun et al. eq. (1); Tian et al. Online Appendix B.1: deviations from each
  ## unit's mean over the matching years
  if (!isTRUE(fixedeff)) return(Y_list)
  lapply(Y_list, function(Y) Y - rowMeans(Y))
}

#' Standardized matching matrix Z of a set of matrices
#'
#' Each series divided by its SD over all units and matching years (see
#' header) and weighted by 1/(its number of years), relative to the longest
#' series (Tian et al. Online Appendix B.3.2), then stacked side by side
#' ("concat", Tian et al. eq. 2.6) or averaged year by year ("avg", Sun et
#' al.'s averaged objective, which needs the same years for every series).
multiout_Z <- function(Y_list, combine_method) {
  n_years <- vapply(Y_list, ncol, integer(1L))
  Z_list <- lapply(Y_list, function(Y) {
    Y / stats::sd(as.numeric(Y)) * sqrt(max(n_years) / ncol(Y))
  })
  if (combine_method == "avg" &&
      length(unique(lapply(Y_list, colnames))) != 1L) {
    stop("combine_method 'avg' needs the same matching years for every series.", call. = FALSE)
  }
  switch(combine_method,
         concat = do.call(cbind, Z_list),
         avg = Reduce(`+`, Z_list) / length(Z_list),
         stop("Unknown combine_method: ", combine_method, call. = FALSE))
}

#' Donor weights from a matching matrix Z (treated unit in the first row)
multiout_solve <- function(Z) {
  ## Tian: V = rep(1/ncol(Z),ncol(Z))
  ##       W = fn_W(cbind(Z[treated,]),Z[donors,],diag(V,ncol(Z)))
  V <- rep(1 / ncol(Z), ncol(Z))
  W <- suppressPackageStartupMessages(
    fn_W(cbind(Z[1L, ]), Z[-1L, , drop = FALSE], diag(V, ncol(Z)))
  )
  if (any(W < -1e-8) || abs(sum(W) - 1) > 1e-8) {
    stop("fn_W(): weights violate the simplex constraints.", call. = FALSE)
  }
  W
}

#' Treated path, synthetic path and gap of one series, given donor weights
#'
#' `Y` holds the plot years, treated unit first. De-meaned: synthetic = the
#' treated unit's mean over `centre_years` + the weighted donor deviations
#' from their own means over those years (Sun et al. eq. 1). Levels:
#' t(Y0) %*% W.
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
  ## Tian: synthY0 = t(Y[donors,])%*%W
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
#'   (variants `mo_concat`, `mo_avg`, `mo_tian`); also the run specifications
#'   of `in_time_specification()` and `without_donors()`.
#' @param treated Unit code of the treated unit (in-space placebos pass a donor).
#' @param donors Unit codes of the donor pool.
#' @param outcome Reported outcome (one of `specification$outcomes`). The
#'   weights are fitted on `multiout$fitted_outcomes` and
#'   `multiout$auxiliary_outcomes` and do not depend on it.
#' @return The shared estimator interface of fit_synth() (README §7):
#'   `weights`, `path` (year, treated, synthetic, gap, period), `gap`,
#'   `rmspe_pre` (all fit years), `rmspe_post` and `extra` (weights with unit
#'   ids; `balance`: per fitted series its matching years, treated, synthetic
#'   and unweighted donor means over them (the analogue of Tian et al.'s
#'   Table 2) and pre-treatment RMSPE of the synthetic control and the donor
#'   mean; `rmspe_matched`, the reported outcome's RMSPE over its matching
#'   years; `outcome_path_optimum` NULL, as for designs without an exact
#'   optimum).
fit_multiout <- function(panel, specification,
                         treated = specification$treated_unit,
                         donors = specification$donors,
                         outcome = NULL) {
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

  ## Tian: Z = scale(Z, center = F, scale = sd); V = 1/ncol(Z); W = fn_W(...)
  Y_raw <- multiout_series(panel, spec, series, units)
  Y_pre <- multiout_centre(Y_raw, mo$fixedeff)
  W <- multiout_solve(multiout_Z(Y_pre, mo$combine_method))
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
  # series' own units and in SDs.
  balance <- do.call(rbind, lapply(series, function(s) {
    raw <- Y_raw[[s]]
    fit <- Y_pre[[s]]
    fit_gap <- fit[1L, ] - as.numeric(t(fit[-1L, , drop = FALSE]) %*% W)
    mean_gap <- fit[1L, ] - colMeans(fit[-1L, , drop = FALSE])
    sd_s <- stats::sd(as.numeric(fit))
    data.frame(series = s, fitted_as = if (s %in% mo$fitted_outcomes) "outcome" else "auxiliary",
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
      fixedeff = isTRUE(mo$fixedeff),
      fitted_series = series,
      outcome_fitted = outcome %in% series,
      matched_years = matched_years,
      rmspe_matched = rmspe(path$gap[path$year %in% matched_years]),
      # No exact optimum to compare with: W is the exact solution of the QP.
      outcome_path_optimum_rmspe = NA_real_,
      outcome_path_optimum = NULL,
      rmspe_ratio = rmspe_post / rmspe_pre,
      post_mean_gap = mean(path$gap[post]),
      post_mean_relative_gap_percent = 100 * mean(path$gap[post] / path$synthetic[post]),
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
#'   - `singular_values`: share of the squared singular values of the stacked,
#'     (de-meaned) and standardized matching matrix (all units x series and
#'     matching years) carried by the first components;
#'   - `held_out`: each fitted series left out in turn; its pre-treatment RMSPE
#'     (in SDs) under the concatenated weights of the other series, against
#'     its own separate weights (the single-outcome estimator, same
#'     de-meaning and solver). A ratio near 1 supports a shared factor
#'     structure. With few matching years (`mo_tian`: 1985-1988) a single
#'     series is fitted almost exactly by its own weights, so the ratio is
#'     uninformative there; read the held-out RMSPE itself.
multiout_diagnostics <- function(panel, spec) {
  units <- c(spec$treated_unit, spec$donors)
  series <- c(spec$multiout$fitted_outcomes, spec$multiout$auxiliary_outcomes)
  Y_pre <- multiout_centre(multiout_series(panel, spec, series, units), spec$multiout$fixedeff)
  d <- svd(multiout_Z(Y_pre, "concat"))$d
  singular_values <- data.frame(component = seq_along(d), share = d^2 / sum(d^2),
                                cumulative_share = cumsum(d^2) / sum(d^2))

  std_rmspe <- function(s, W) {
    Zs <- Y_pre[[s]] / stats::sd(as.numeric(Y_pre[[s]]))
    rmspe(Zs[1L, ] - as.numeric(t(Zs[-1L, , drop = FALSE]) %*% W))
  }
  held_out <- do.call(rbind, lapply(series, function(s) {
    own <- std_rmspe(s, multiout_solve(multiout_Z(Y_pre[s], "concat")))
    others <- setdiff(series, s)
    held <- std_rmspe(s, multiout_solve(multiout_Z(Y_pre[others], "concat")))
    data.frame(series = s, rmspe_pre_sd_own_weights = own,
               rmspe_pre_sd_held_out = held, ratio = held / own)
  }))
  list(singular_values = singular_values, held_out = held_out)
}

# ---------------------------------------------------------------------------
# Script mode: every multiple-outcome variant of both arms (nothing is written)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  for (arm in names(arms)) {
    variants <- Filter(function(v) arm %in% variant_registry[[v]]$arms,
                       c("mo_concat", "mo_avg", "mo_tian"))
    for (variant in variants) {
      spec <- variant_specification(arm, variant)
      panel <- load_panel(spec)
      cat(sprintf("\n== %s / %s | fitted: %s | de-meaned %s | matched %s\n", arm, spec$variant_id,
                  paste(c(spec$multiout$fitted_outcomes, spec$multiout$auxiliary_outcomes),
                        collapse = ", "),
                  spec$multiout$fixedeff,
                  format_year_set(if (length(spec$multiout$match_years)) spec$multiout$match_years
                                  else spec$fit_years)))
      for (o in spec$outcomes) {
        fit <- fit_multiout(panel, spec, outcome = o)
        cat(sprintf(paste0("   %-18s pre-RMSPE %.3f (%s; matched years %.3f) | ",
                           "mean post gap %.2f (%.2f%%)%s\n"), o,
                    fit$rmspe_pre, format_year_set(spec$fit_years), fit$extra$rmspe_matched,
                    fit$extra$post_mean_gap, fit$extra$post_mean_relative_gap_percent,
                    if (fit$extra$outcome_fitted) "" else " [not fitted]"))
      }
      top <- fit$weights[fit$weights$weight > 0.001, ]
      top <- top[order(-top$weight), ]
      cat("   weights:", paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", "), "\n")
      print(fit$extra$balance, digits = 3, row.names = FALSE)
      # The diagnostics use the concatenated objective; `mo_avg` shares its series.
      if (spec$multiout$combine_method != "concat") next
      diagnostics <- multiout_diagnostics(panel, spec)
      cat(sprintf("-- diagnostics: first 1/2/3 singular components carry %s of the variation\n",
                  paste(sprintf("%.1f%%", 100 * diagnostics$singular_values$cumulative_share[1:3]),
                        collapse = " / ")))
      print(diagnostics$held_out, digits = 3, row.names = FALSE)
    }
  }
}
