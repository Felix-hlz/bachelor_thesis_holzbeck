##########################################################################
# Classic synthetic control estimator (Synth) for the SCM_Main analysis.
#
# The estimation core is taken from the replication code of
#
#   Abadie, A., Diamond, A., and Hainmueller, J. (2015)
#   "Comparative Politics and the Synthetic Control Method"
#   American Journal of Political Science, 59(2), 495-510.
#
# (`External/Abadie et al 2015 Replication Data/rep_updated.r`; cite ADH 2015
# and the Synth package, Abadie, Diamond and Hainmueller 2011, JSS). Section
# headers of the form "## ADH: ..." mark the parts of rep_updated.r each block
# follows. Changes against rep_updated.r (README §2, §7, §9):
#   - the ADH steps run inside `fit_synth(panel, specification, treated,
#     donors)`, the shared estimator interface of README §7, so inference
#     (30_), falsification (31_) and spillover runs (32_) call the same code
#     for any treated unit and donor set;
#   - data, windows and predictors come from the prepared panel (13_) and the
#     specification (01_: `specification$stages`) instead of hard-coded values;
#     every predictor window ends in the last pre-treatment year (1988 in the
#     baseline; first treated year 1989), not 1990 (README §1);
#   - V (design of 2026-09-29, README §2): the headline (full path) and
#     Alternative 2 (two outcome averages) use `v_selection = "one_stage"`,
#     Synth's numerical V search on the whole pre-period outcome fit (ADH 2015,
#     fn. 17); Alternative 1 uses `"cross_validation"`, ADH's training/main
#     scheme with `custom.v`. Every V search uses Synth's default optimizer and
#     the rep_updated.r ipop settings (`specification$optimizer`);
#   - the ADH tables of a single fit (Table 1: synthetic and regression
#     weights; Table 2: predictor balance) are returned as data, not written;
#     the figures (ADH Figures 1-3) belong to 40_outputs.R;
#   - ADH's in-time placebo (Figure 4), in-space placebos (Figure 5) and
#     leave-one-out (Figure 6) loops belong to 30_inference.R and
#     31_falsification.R, which call `fit_synth()`; ADH's sparse synthetic
#     controls (Tables 3-4, Figure 7) are not part of the plan (README §2);
#   - full-path fits report the attainable outcome-path optimum
#     (`outcome_path_optimum()`: its pre-RMSPE, weights and path) next to
#     Synth's fit, a diagnostic of where the default search stops
#     (33_optimizer_check.R);
#   - base R only: xtable, dplyr and gtools are not project dependencies.
#
# This module consumes a prepared panel (`load_panel(spec)`). It reads no raw
# data and writes no files. Run as a script, it fits the baseline of both arms
# and prints the headline numbers:
#   Rscript SCM_Main/R/20_est_synth.R
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R")) {
    source_module(f)
  }
}
if (!exists("scm_root") || !exists("complete_specification")) {
  stop("Source R/00_setup.R and 01_specifications.R before R/20_est_synth.R.", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

#' `Synth::dataprep()` for one stage of a specification
#'
#' The call of rep_updated.r with the ADH values replaced by the stage's
#' predictors and windows (01_specifications.R, `synth_stages()`):
#'   predictors            <- stage$regular (averaged over predictor_years)
#'   special.predictors    <- stage$special (list(variable, years, "mean"))
#'   time.predictors.prior <- stage$predictor_years
#'   time.optimize.ssr     <- stage$optimize_years
#'   time.plot             <- specification$plot_years
synth_dataprep <- function(d, stage, specification, dependent, treated_id, control_ids) {
  Synth::dataprep(
    foo = d,
    predictors = if (length(stage$regular)) stage$regular else NULL,
    predictors.op = "mean",
    dependent = dependent,
    unit.variable = "unit_id",
    time.variable = "year",
    special.predictors = if (length(stage$special)) stage$special else NULL,
    treatment.identifier = treated_id,
    controls.identifier = control_ids,
    time.predictors.prior = stage$predictor_years,
    time.optimize.ssr = stage$optimize_years,
    unit.names.variable = "unit",
    time.plot = specification$plot_years
  )
}

#' Stage-independent identity of each predictor row
#'
#' `custom.v` is positional, so the training V may only be passed to the main
#' stage if both stages list the same predictors in the same order. Special
#' predictors carry their years in the Synth row name (e.g.
#' `special.industry.1981.1988`); the years are dropped. invest60/70/80 would
#' count as one predictor, as in rep_updated.r (training `invest70`, main
#' `invest80`); the project uses `gfcf_share` in both stages instead.
predictor_key <- function(data_prep) {
  key <- sub("^special\\.([^.]+)\\..*$", "\\1", rownames(data_prep$X1))
  sub("^invest[0-9]{2}$", "invest", key)
}

#' Attainable minimum of the outcome-path RMSPE over the fit years
#'
#' Diagnostic, not an estimator. When every fit year of the outcome is a
#' predictor, the nested Synth problem (V chosen to minimize the outcome MSPE,
#' W given V) attains the direct minimum of ||Z1 - Z0 w||^2 over the simplex
#' (Kaul, Klößner, Pfeifer and Schieler 2022): V on the outcome predictors
#' alone reproduces it. The minimum is solved with LowRankQP (the solver of the
#' Abadie-L'Hour code, 22_est_psc.R). Returns list(rmspe, w) with the donor
#' weights in the column order of `Z0`, or NULL if the stage does not contain
#' the full outcome path or LowRankQP is not installed.
outcome_path_optimum <- function(stage, dataprep, dependent) {
  path_years <- unlist(lapply(stage$special, function(x) {
    if (identical(x[[1L]], dependent) && length(x[[2L]]) == 1L) x[[2L]]
  }))
  if (!setequal(path_years, stage$optimize_years) ||
      !requireNamespace("LowRankQP", quietly = TRUE)) {
    return(NULL)
  }
  Z0 <- dataprep$Z0
  Z1 <- as.numeric(dataprep$Z1)
  n <- ncol(Z0)
  utils::capture.output(res <- LowRankQP::LowRankQP(
    Vmat = crossprod(Z0), dvec = -as.numeric(crossprod(Z0, Z1)), Amat = matrix(1, 1L, n),
    bvec = 1, uvec = rep(1, n), method = "LU"
  ))
  w <- pmax(as.numeric(res$alpha), 0)
  w <- w / sum(w)
  list(rmspe = rmspe(Z1 - Z0 %*% w), w = w)
}

#' Run `expr` and drop what Synth prints to the console
quietly <- function(expr, quiet = TRUE) {
  if (!quiet) return(expr)
  utils::capture.output(value <- expr)
  value
}

# ---------------------------------------------------------------------------
# Estimator
# ---------------------------------------------------------------------------

#' Fit the classic synthetic control of one outcome (ADH 2015)
#'
#' @param panel Prepared panel of the specification (`load_panel(spec)`).
#' @param specification Completed specification (01_specifications.R) with
#'   `estimator = "synth"`; also the run specifications of
#'   `in_time_specification()` and `without_donors()`.
#' @param treated Unit code of the treated unit (in-space placebos pass a donor).
#' @param donors Unit codes of the donor pool (in-space placebos may include
#'   `DEW_WEST10`, as ADH include West Germany among the placebo donors).
#' @param outcome Outcome of the panel to fit. Needed only when the
#'   specification has several outcomes (arm 2); Synth fits each separately.
#' @param quiet Suppress Synth's console output.
#' @return A list with the shared estimator interface (README §7):
#'   `weights`, `path` (year, treated, synthetic, gap, period), `gap`,
#'   `rmspe_pre`, `rmspe_post` and `extra` (V, predictor balance = ADH
#'   Table 2: treated, synthetic and population-weighted donor mean in the last
#'   pre-treatment year; regression weights = ADH Table 1, losses, the dataprep
#'   and synth objects of both stages).
fit_synth <- function(panel, specification,
                      treated = specification$treated_unit,
                      donors = specification$donors,
                      outcome = NULL, quiet = TRUE) {
  spec <- specification
  if (!identical(spec$estimator, "synth") ||
      !spec$v_selection %in% c("one_stage", "cross_validation")) {
    stop(spec$variant_id, ": fit_synth() needs estimator 'synth' with one-stage or ",
         "cross-validated V.", call. = FALSE)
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
  dependent <- spec$outcome_definition$variable
  label <- paste0(spec$variant_id, " [", outcome, ", treated ", treated, "]")

  # Data of this fit: one outcome, the treated unit and its donors, ordered by
  # unit id and year.
  d <- panel[panel$outcome == outcome & panel$unit %in% c(treated, donors), , drop = FALSE]
  d <- as.data.frame(d[order(d$unit_id, d$year), , drop = FALSE])
  rownames(d) <- NULL
  assert_panel_coverage(d, c(treated, donors), spec$panel_years, label)
  assert_no_missing(d, dependent, spec$plot_years, label)

  lookup <- unique(d[c("unit", "unit_id")])
  treated_id <- lookup$unit_id[lookup$unit == treated]
  # Synth::dataprep() labels the X0/Y0 columns in the order of
  # controls.identifier, so donors go in ascending id order (README §9, pitfall 9).
  control_ids <- sort(lookup$unit_id[match(donors, lookup$unit)])
  assert_ascending_controls(control_ids)
  opt <- spec$optimizer

  fits <- with_seed(seed = spec$seed, {
    if (spec$v_selection == "cross_validation") {
      ## ADH: pick v by cross-validation
      # data setup for training model
      dataprep.train <- synth_dataprep(d, spec$stages$training, spec, dependent,
                                       treated_id, control_ids)
      # fit training model (ipop settings of rep_updated.r, plus optimxmethod)
      synth.train <- quietly(do.call(Synth::synth, c(list(data.prep.obj = dataprep.train), opt)),
                             quiet)

      # data prep for main model
      dataprep.out <- synth_dataprep(d, spec$stages$main, spec, dependent,
                                     treated_id, control_ids)
      if (!identical(predictor_key(dataprep.train), predictor_key(dataprep.out))) {
        stop(label, ": training and main predictors differ in identity or order: ",
             paste(predictor_key(dataprep.train), collapse = ","), " vs ",
             paste(predictor_key(dataprep.out), collapse = ","), call. = FALSE)
      }
      # fit main model with v from training model. As in rep_updated.r, only
      # custom.v is passed: the ipop settings of `spec$optimizer` apply to the
      # training stage's V search, while the main stage's W uses Synth's
      # default ipop settings (Alternative 1 follows ADH here on purpose;
      # review 2026-09-30: with the recorded settings producing industry's
      # pre-RMSPE is 5.278 instead of 5.403, other series change by <= 0.015).
      synth.out <- quietly(Synth::synth(
        data.prep.obj = dataprep.out,
        custom.v = as.numeric(synth.train$solution.v)
      ), quiet)
    } else {
      ## One-stage V (headline; ADH 2015, fn. 17; ADH 2010): V chosen by
      ## Synth's search so that W minimizes the outcome MSPE over the whole
      ## pre-period.
      dataprep.train <- NULL
      synth.train <- NULL
      dataprep.out <- synth_dataprep(d, spec$stages$main, spec, dependent,
                                     treated_id, control_ids)
      synth.out <- quietly(do.call(Synth::synth, c(list(data.prep.obj = dataprep.out), opt)),
                           quiet)
    }
    list(dataprep.train = dataprep.train, synth.train = synth.train,
         dataprep.out = dataprep.out, synth.out = synth.out)
  })
  dataprep.out <- fits$dataprep.out
  synth.out <- fits$synth.out

  #### ADH: Table 2 (predictor balance)
  # Unrounded here; rounding belongs to the output stage.
  synth.tables <- Synth::synth.tab(dataprep.res = dataprep.out, synth.res = synth.out,
                                   round.digit = 15)
  # Pop weight: ADH replace synth.tab()'s unweighted "Sample Mean" by the
  # donor mean weighted with population in 1990 ("Rest of OECD Sample"). Here
  # the year is the last pre-treatment year (1988 in the baseline), as no
  # window of this project reaches the treatment date (README §1).
  pop_year <- spec$last_pre_year
  pop_rows <- d$year == pop_year
  Wpop <- d$pop[pop_rows][match(control_ids, d$unit_id[pop_rows])]
  if (length(Wpop) != length(control_ids) || anyNA(Wpop) || any(Wpop <= 0)) {
    stop(label, ": donor population missing in ", pop_year, ".", call. = FALSE)
  }
  Wpop <- Wpop / sum(Wpop)
  X0orig <- dataprep.out$X0
  balance <- data.frame(
    predictor = rownames(synth.tables$tab.pred),
    treated = unname(synth.tables$tab.pred[, "Treated"]),
    synthetic = unname(synth.tables$tab.pred[, "Synthetic"]),
    donor_mean_pop_weighted = as.numeric(X0orig %*% Wpop)
  )
  attr(balance, "pop_year") <- pop_year

  #### ADH: Table 1 (synthetic and regression weights)
  # synth weights
  w <- as.numeric(synth.out$solution.w)
  w_ids <- suppressWarnings(as.integer(rownames(synth.out$solution.w)))
  if (!identical(w_ids, as.integer(control_ids)) ||
      !identical(as.integer(synth.tables$tab.w$unit.numbers), as.integer(control_ids))) {
    stop(label, ": Synth weights are not labelled by the ascending donor ids.", call. = FALSE)
  }
  if (any(w < -1e-7) || abs(sum(w) - 1) > 1e-5) {
    stop(label, ": Synth donor weights violate the simplex constraints.", call. = FALSE)
  }
  # regression weights: X0 (donors x (1 + predictors)), X1 (1 + predictors).
  # Descriptive only. Defined only with fewer regressors than donors and a
  # well-conditioned X0'X0; otherwise NA (e.g. the full-path form, or 7
  # predictors with 8 donors, where X0'X0 is numerically singular).
  X0 <- cbind(1, t(dataprep.out$X0))
  X1 <- as.matrix(c(1, dataprep.out$X1))
  xtx <- crossprod(X0)
  regression_w <- if (ncol(X0) < nrow(X0) && rcond(xtx) > 1e-10) {
    as.numeric(X0 %*% solve(xtx, X1))
  } else {
    rep(NA_real_, nrow(X0))
  }
  weights <- data.frame(
    unit = lookup$unit[match(control_ids, lookup$unit_id)],
    unit_id = control_ids,
    weight = w,
    regression_weight = regression_w
  )

  #### ADH: Figures 2 and 3 (treated and synthetic path, gap)
  synthY0 <- as.numeric(dataprep.out$Y0plot %*% synth.out$solution.w)
  Y1 <- as.numeric(dataprep.out$Y1plot)
  if (length(Y1) != length(spec$plot_years)) {
    stop(label, ": the Synth path does not match the plot years.", call. = FALSE)
  }
  path <- data.frame(
    year = as.integer(spec$plot_years),
    treated = Y1,
    synthetic = synthY0,
    gap = Y1 - synthY0,
    period = ifelse(spec$plot_years %in% spec$fit_years, "pre",
                    ifelse(spec$plot_years %in% spec$post_years, "post",
                           ifelse(spec$plot_years %in% spec$anticipation_years_reported,
                                  "anticipation", "other")))
  )
  assert_synth_path(dataprep.out$Y0plot, w, path$synthetic, label)
  gap <- stats::setNames(path$gap, path$year)

  #### ADH: Figure 5 (pre- and post-treatment RMSPE)
  pre <- path$period == "pre"
  post <- path$period == "post"
  rmspe_pre <- rmspe(path$gap[pre])
  rmspe_post <- rmspe(path$gap[post])
  # Synth's loss.v is the outcome MSPE over the main stage's optimize_years,
  # which are the fit years.
  if (!identical(as.integer(spec$stages$main$optimize_years), path$year[pre]) ||
      abs(sqrt(as.numeric(synth.out$loss.v)) - rmspe_pre) > 1e-6 * max(1, rmspe_pre)) {
    stop(label, ": pre-period RMSPE differs from Synth's loss.v.", call. = FALSE)
  }
  # Full-path fits: the attainable pre-RMSPE, weights and path, reported to
  # document how close Synth's numerical V search comes to the optimum and
  # what the gap would be there (a diagnostic, not the estimate).
  optimum <- if (spec$v_selection == "one_stage") {
    outcome_path_optimum(spec$stages$main, dataprep.out, dependent)
  }
  path_optimum <- NULL
  if (!is.null(optimum)) {
    synth_opt <- as.numeric(dataprep.out$Y0plot %*% optimum$w)
    path_optimum <- list(
      rmspe_pre = optimum$rmspe,
      weights = data.frame(unit = weights$unit, weight = optimum$w),
      path = data.frame(year = path$year, synthetic = synth_opt, gap = Y1 - synth_opt,
                        period = path$period)
    )
    if (abs(rmspe(path_optimum$path$gap[pre]) - optimum$rmspe) > 1e-8 * max(1, optimum$rmspe)) {
      stop(label, ": the optimum's path does not reproduce its pre-RMSPE.", call. = FALSE)
    }
  }

  list(
    estimator = "synth",
    variant_id = spec$variant_id,
    outcome = outcome,
    treated = treated,
    donors = weights$unit,
    weights = weights[c("unit", "weight")],
    path = path,
    gap = gap,
    rmspe_pre = rmspe_pre,
    rmspe_post = rmspe_post,
    extra = list(
      v = data.frame(predictor = rownames(synth.tables$tab.v),
                     v_weight = as.numeric(synth.out$solution.v)),
      balance = balance,
      weights = weights,
      # Attainable pre-RMSPE with the full outcome path (NA otherwise), and
      # the optimum's weights and path (NULL otherwise).
      outcome_path_optimum_rmspe = if (is.null(path_optimum)) NA_real_ else path_optimum$rmspe_pre,
      outcome_path_optimum = path_optimum,
      rmspe_ratio = rmspe_post / rmspe_pre,
      post_mean_gap = mean(path$gap[post]),
      post_mean_relative_gap_percent = 100 * mean(path$gap[post] / path$synthetic[post]),
      anticipation_gap = path$gap[path$period == "anticipation"],
      loss = data.frame(
        stage = c("training", "main"),
        loss_w = c(if (is.null(fits$synth.train)) NA_real_ else as.numeric(fits$synth.train$loss.w),
                   as.numeric(synth.out$loss.w)),
        loss_v = c(if (is.null(fits$synth.train)) NA_real_ else as.numeric(fits$synth.train$loss.v),
                   as.numeric(synth.out$loss.v))
      ),
      dataprep_training = fits$dataprep.train,
      synth_training = fits$synth.train,
      dataprep_main = dataprep.out,
      synth_main = synth.out
    )
  )
}

# ---------------------------------------------------------------------------
# Script mode: headline and the two alternatives of both arms (nothing is
# written)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  for (arm in names(arms)) for (variant in c("baseline", "two_avg", "adh_cv")) {
    spec <- variant_specification(arm, variant)
    panel <- load_panel(spec)
    for (o in spec$outcomes) {
      fit <- fit_synth(panel, spec, outcome = o)
      top <- fit$weights[fit$weights$weight > 0.001, ]
      top <- top[order(-top$weight), ]
      v <- fit$extra$v
      v_covariates <- sum(v$v_weight[!grepl(spec$outcome_definition$variable, v$predictor,
                                            fixed = TRUE)])
      cat(sprintf(
        paste0("%s / %s / %s: pre-RMSPE %.4f (attainable %.4f), post-RMSPE %.2f, ",
               "mean post gap %.2f (%.2f%%), V on covariates %.3f\n  weights: %s\n"),
        arm, spec$variant_id, o, fit$rmspe_pre, fit$extra$outcome_path_optimum_rmspe,
        fit$rmspe_post, fit$extra$post_mean_gap, fit$extra$post_mean_relative_gap_percent,
        v_covariates, paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
      ))
    }
  }
}
