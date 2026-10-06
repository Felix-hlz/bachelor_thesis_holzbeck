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
#     base specification; first treated year 1989), not 1990 (README §1);
#   - every design is one Synth::synth() call with the arguments
#     `synth_arguments()` (2026-10-02), so the in-space placebos can be run by
#     the package's Synth::synth_placebos() with the same arguments:
#     `specification$optimizer` (Synth's default ipop settings, optimx
#     "All"), plus `custom.v` where V is not searched;
#   - V (README §2; estimator selection of 2026-10-01): the full path
#     (`full_path`) uses `v_selection = "direct"`: no V search, W minimizes the
#     pre-period outcome MSPE directly, the optimum the nested Synth problem
#     attains whatever the covariates (Kaul et al. 2022, §3.1). It is
#     Synth::synth() with `custom.v = direct_custom_v()`, which undoes
#     Synth's predictor scaling on the outcome-year rows and gives the
#     covariates zero weight. The `blocks` candidates use `"one_stage"`,
#     Synth's numerical V search on the whole pre-period outcome fit (ADH
#     2015, fn. 17); the superseded `adh_cv` uses `"cross_validation"`, ADH's
#     training/main scheme with `custom.v`;
#   - the ADH tables of a single fit (Table 1: synthetic weights, without
#     ADH's regression-weight column; Table 2: predictor balance) are returned
#     as data, not written;
#     the figures (ADH Figures 1-3) belong to 40_outputs.R;
#   - ADH's in-time placebo (Figure 4), in-space placebos (Figure 5) and
#     leave-one-out (Figure 6) loops call `fit_synth()` from the entry
#     scripts (run_headline.R for the headline); the permutation test on the
#     saved placebo paths is 30_inference.R; ADH's sparse synthetic
#     controls (Tables 3-4, Figure 7) are not part of the plan (README §2);
#   - full-path fits report the attainable outcome-path optimum
#     (`outcome_path_optimum()`, solved exactly with LowRankQP: its
#     pre-RMSPE, weights and path) as a diagnostic of how close Synth's ipop
#     solution comes to it;
#   - base R only: xtable, dplyr and gtools are not project dependencies.
#
# This module consumes a prepared panel (`load_panel(spec)`). It reads no raw
# data and writes no files. Run as a script, it fits the selection candidates of both
# arms and prints their main numbers:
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

#' Rows of a dataprep's predictor matrix that hold one outcome year each
#'
#' Synth names a special predictor `list(dependent, year, "mean")`
#' `special.<dependent>.<year>`. Returns a logical vector over the rows of X1.
outcome_year_rows <- function(dataprep, dependent) {
  rn <- rownames(dataprep$X1)
  startsWith(rn, paste0("special.", dependent, ".")) & grepl("\\.[0-9]{4}$", rn)
}

#' `custom.v` of the direct weights (`v_selection = "direct"`)
#'
#' Synth::synth() divides every predictor row by its standard deviation over
#' all units (treated and donors) and then chooses W to minimize
#' (X1 - X0 W)' V (X1 - X0 W) on the scaled rows. With V equal to each
#' outcome-year row's variance (normalized by synth()) and zero on the
#' covariates, this is the unscaled pre-period outcome SSR, sum_t (Y1t -
#' Y0t W)^2 over the fit years: the direct fit of Kaul et al. (2022, §3.1).
#' The row variances do not depend on which unit is treated, so the same
#' `custom.v` holds for every in-space placebo (Synth::synth_placebos()
#' swaps a donor and the treated unit). Requires the full outcome path: one
#' outcome row per fit year.
direct_custom_v <- function(stage, dataprep, dependent) {
  path <- outcome_year_rows(dataprep, dependent)
  years <- as.integer(sub("^.*\\.", "", rownames(dataprep$X1)[path]))
  if (!setequal(years, stage$optimize_years) || anyDuplicated(years)) {
    stop("direct weights need one outcome row per fit year.", call. = FALSE)
  }
  ifelse(path, apply(cbind(dataprep$X0, dataprep$X1), 1L, stats::var), 0)
}

#' Synth::synth() arguments of a fit besides the dataprep object
#'
#' `specification$optimizer`, plus `custom.v` where V is not searched: the
#' direct weights (`direct_custom_v()`) or the training V of
#' cross-validation. The same list is passed to Synth::synth_placebos().
synth_arguments <- function(specification, dataprep, dependent, custom_v = NULL) {
  if (specification$v_selection == "direct") {
    custom_v <- direct_custom_v(specification$stages$main, dataprep, dependent)
  }
  c(specification$optimizer, if (!is.null(custom_v)) list(custom.v = custom_v))
}

#' Attainable minimum of the outcome-path RMSPE over the fit years
#'
#' A diagnostic of the full-path fits. When every fit year of the outcome is
#' a predictor, the nested Synth problem (V chosen to minimize the outcome
#' MSPE, W given V) attains the direct minimum of ||Z1 - Z0 w||^2 over the
#' simplex (Kaul, Klößner, Pfeifer and Schieler 2022): V on the outcome
#' predictors alone reproduces it. The minimum is solved exactly with
#' LowRankQP (the solver of the Abadie-L'Hour code, 22_est_psc.R), to show
#' how close Synth's ipop solution comes. Returns list(rmspe, w) with the
#' donor weights in the column order of `Z0`, or NULL if the stage does not
#' contain the full outcome path or LowRankQP is not installed.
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
#'   pre-treatment year, `role` "predictor", plus the untargeted
#'   characteristics with `role` "untargeted"; synthetic weights = ADH Table 1, losses, the dataprep
#'   and synth objects of both stages, and `synth_args`, the main stage's
#'   Synth::synth() arguments for Synth::synth_placebos()).
fit_synth <- function(panel, specification,
                      treated = specification$treated_unit,
                      donors = specification$donors,
                      outcome = NULL, quiet = TRUE) {
  spec <- specification
  if (!identical(spec$estimator, "synth") ||
      !spec$v_selection %in% c("direct", "one_stage", "cross_validation")) {
    stop(spec$variant_id, ": fit_synth() needs estimator 'synth' with direct weights, one-stage ",
         "or cross-validated V.", call. = FALSE)
  }
  direct <- spec$v_selection == "direct"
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

  fits <- with_seed(seed = spec$seed, {
    dataprep.train <- NULL
    synth.train <- NULL
    custom_v <- NULL
    if (spec$v_selection == "cross_validation") {
      ## ADH: pick v by cross-validation
      # data setup for training model
      dataprep.train <- synth_dataprep(d, spec$stages$training, spec, dependent,
                                       treated_id, control_ids)
      # fit training model
      synth.train <- quietly(do.call(Synth::synth, c(list(data.prep.obj = dataprep.train),
                                                     spec$optimizer)), quiet)
      # v from training model for the main model
      custom_v <- as.numeric(synth.train$solution.v)
    }
    # data prep for main model
    dataprep.out <- synth_dataprep(d, spec$stages$main, spec, dependent,
                                   treated_id, control_ids)
    if (!is.null(dataprep.train) &&
        !identical(predictor_key(dataprep.train), predictor_key(dataprep.out))) {
      stop(label, ": training and main predictors differ in identity or order: ",
           paste(predictor_key(dataprep.train), collapse = ","), " vs ",
           paste(predictor_key(dataprep.out), collapse = ","), call. = FALSE)
    }
    ## Main model: one Synth::synth() call. One-stage V (ADH 2015, fn. 17;
    ## ADH 2010): Synth's V search minimizes the outcome MSPE over the whole
    ## pre-period. Direct weights (Kaul et al. 2022): custom.v of
    ## direct_custom_v(). Cross-validation: the training V.
    synth_args <- synth_arguments(spec, dataprep.out, dependent, custom_v)
    synth.out <- quietly(do.call(Synth::synth, c(list(data.prep.obj = dataprep.out), synth_args)),
                         quiet)
    list(dataprep.train = dataprep.train, synth.train = synth.train,
         dataprep.out = dataprep.out, synth.out = synth.out, synth_args = synth_args)
  })
  dataprep.out <- fits$dataprep.out
  synth.out <- fits$synth.out

  # Attainable minimum of the outcome-path fit (exact, LowRankQP): a
  # diagnostic for the fits that hold the full path (NULL otherwise).
  optimum <- if (spec$v_selection %in% c("direct", "one_stage")) {
    outcome_path_optimum(spec$stages$main, dataprep.out, dependent)
  }

  #### ADH: Table 2 (predictor balance)
  # Unrounded here; rounding belongs to the output stage.
  synth.tables <- Synth::synth.tab(dataprep.res = dataprep.out, synth.res = synth.out,
                                   round.digit = 15)
  # Pop weight: ADH replace synth.tab()'s unweighted "Sample Mean" by the
  # donor mean weighted with population in 1990 ("Rest of OECD Sample"). Here
  # the year is the last pre-treatment year (1988 in the base specification), as no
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
    donor_mean_pop_weighted = as.numeric(X0orig %*% Wpop),
    role = "predictor"
  )

  #### ADH: Table 1 (synthetic weights; ADH's regression-weight column is not
  #### reported, as it is undefined for the full outcome path)
  w <- as.numeric(synth.out$solution.w)
  w_ids <- suppressWarnings(as.integer(rownames(synth.out$solution.w)))
  if (!identical(w_ids, as.integer(control_ids)) ||
      !identical(as.integer(synth.tables$tab.w$unit.numbers), as.integer(control_ids))) {
    stop(label, ": Synth weights are not labelled by the ascending donor ids.", call. = FALSE)
  }
  if (any(w < -1e-7) || abs(sum(w) - 1) > 1e-5) {
    stop(label, ": Synth donor weights violate the simplex constraints.", call. = FALSE)
  }
  weights <- data.frame(
    unit = lookup$unit[match(control_ids, lookup$unit_id)],
    unit_id = control_ids,
    weight = w
  )

  # Untargeted characteristics (01_ `stage_covariates()`; user decision
  # 2026-10-05): reported in the balance table, never matched. Means over the
  # main stage's window (clipped to the available years, checked complete by
  # 13_ `check_panel()`), synthetic = the fit's donor weights.
  untargeted_rows <- lapply(spec$stages$main$untargeted, function(x) {
    sel <- d$year %in% x[[2L]]
    m <- tapply(d[[x[[1L]]]][sel], d$unit_id[sel], mean)
    v0 <- unname(m[as.character(control_ids)])
    v1 <- unname(m[as.character(treated_id)])
    if (anyNA(c(v0, v1)) || sum(sel) != length(x[[2L]]) * (length(control_ids) + 1L)) {
      stop(label, ": untargeted characteristic ", x[[1L]], " incomplete in ",
           format_year_set(x[[2L]]), ".", call. = FALSE)
    }
    data.frame(predictor = paste("untargeted", x[[1L]], min(x[[2L]]), max(x[[2L]]), sep = "."),
               treated = v1, synthetic = sum(v0 * w), donor_mean_pop_weighted = sum(v0 * Wpop),
               role = "untargeted")
  })
  balance <- do.call(rbind, c(list(balance), untargeted_rows))
  rownames(balance) <- NULL
  attr(balance, "pop_year") <- pop_year

  #### ADH: Figures 2 and 3 (treated and synthetic path, gap)
  synthY0 <- as.numeric(dataprep.out$Y0plot %*% w)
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
    stop(label, ": pre-period RMSPE differs from the fit's loss.", call. = FALSE)
  }
  # Full-path fits: the attainable pre-RMSPE, weights and path (diagnostic).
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
      # NA under "direct": its custom.v (synth_args) only undoes Synth's
      # scaling of the outcome rows and is not a chosen predictor weighting.
      v = data.frame(predictor = rownames(synth.tables$tab.v),
                     v_weight = if (direct) NA_real_ else as.numeric(synth.out$solution.v)),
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
      synth_args = fits$synth_args,
      dataprep_training = fits$dataprep.train,
      synth_training = fits$synth.train,
      dataprep_main = dataprep.out,
      synth_main = synth.out
    )
  )
}

# ---------------------------------------------------------------------------
# Script mode: the selection candidates of both arms on the full pre-period
# (nothing is written; V on covariates is NA under direct weights)
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  for (arm in names(arms)) for (variant in selection_candidates[[arm]]) {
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
