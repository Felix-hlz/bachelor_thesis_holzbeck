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
#   - since 2026-10-12 (user decision, supervisor's advice) the one-stage V
#     search runs from several starting values (`multistart_synth()`): Synth's
#     own search plus perturbed restarts of the same optimx search, the best V
#     by pre-period MSPE kept; its placebos run through
#     `multistart_placebos()`, the package's placebo loop with that search;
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
# Multiple starts of the V search (user decision 2026-10-12; README §2.0)
# ---------------------------------------------------------------------------
#
# The supervisor's advice for the one-stage V designs: try several starting
# values and keep the best solution found by the pre-period MSPE.
# Synth::synth() searches V from two fixed starting values (equal weights and
# a regression-based V) and has no argument for others. `multistart_synth()`
# therefore runs Synth::synth() as before and then the same optimx search of
# Synth's own outer objective (`fn.V`: the pre-period outcome MSPE of the W
# that solves the inner problem for V, with the same ipop settings) from
# further starting values. The V with the smallest MSPE is passed back to
# Synth::synth() as `custom.v`, so W, the losses and every downstream object
# are Synth's. The result is never worse than Synth's own search, which is
# one of the starts.
#
# Starting values (`specification$v_multistart`, 01_): in each of `rounds`
# rounds, `starts` log-normal perturbations of the best V so far, V * exp(e)
# with e ~ N(0, log_sd^2) per predictor (the sds alternate), plus 1e-4 so
# that a zero weight can become positive, normalized to sum to one. Chosen in
# a scratch comparison (2026-10-12; README §2.0): random starts on the simplex
# and starts emphasizing one predictor never beat Synth's own two starts in
# arm-1 `blocks3`, perturbations of its solution did. The draws come from the
# specification's seed (`with_seed()`), so every fit of a specification,
# including each in-space placebo, gets the same perturbations of its own V.
#
# Synth::synth() exposes neither `fn.V` nor its donor swap for placebos, so
# internal functions of the pinned Synth 1.2.0 (renv.lock, GitHub commit
# b3e2eaa) are used; `synth_internal()` stops for another version.

#' An internal function of the pinned Synth 1.2.0
synth_internal <- function(name) {
  if (utils::packageVersion("Synth") != "1.2.0") {
    stop("The multiple-start V search uses internals of Synth 1.2.0 (renv.lock); found ",
         utils::packageVersion("Synth"), ".", call. = FALSE)
  }
  utils::getFromNamespace(name, "Synth")
}

#' Synth's scaled predictor matrices (as inside Synth::synth())
synth_scaled <- function(dataprep) {
  big <- cbind(dataprep$X0, dataprep$X1)
  divisor <- sqrt(apply(big, 1L, stats::var))
  scaled <- t(t(big) %*% (1 / divisor * diag(rep(dim(big)[1L], 1L))))
  list(X0 = scaled[, seq_len(ncol(dataprep$X0)), drop = FALSE], X1 = scaled[, ncol(scaled)],
       Z0 = dataprep$Z0, Z1 = dataprep$Z1)
}

#' Synth's optimx search of V from one starting value (as inside
#' Synth::synth()); returns the normalized V and its loss (pre-period MSPE)
v_search_from <- function(start, scaled, synth_args) {
  arg <- function(name) {
    if (!is.null(synth_args[[name]])) synth_args[[name]] else formals(Synth::synth)[[name]]
  }
  method <- eval(arg("optimxmethod"))
  res <- optimx::optimx(
    par = start, fn = synth_internal("fn.V"), gr = NULL, hess = NULL, method = method,
    itnmax = NULL, hessian = FALSE,
    control = list(kkt = FALSE, starttests = FALSE, dowarn = FALSE,
                   all.methods = sum(method %in% "All") == 1L),
    X0.scaled = scaled$X0, X1.scaled = scaled$X1, Z0 = scaled$Z0, Z1 = scaled$Z1,
    quadopt = eval(arg("quadopt")), margin.ipop = eval(arg("Margin.ipop")),
    sigf.ipop = eval(arg("Sigf.ipop")), bound.ipop = eval(arg("Bound.ipop")),
    cvxr_pars = list(), torch_pars = list()
  )
  best <- synth_internal("collect.optimx")(res, "min")
  v <- abs(as.numeric(unlist(best$par)))
  # `v_raw`: the searched point before normalization; as `custom.v` it gives
  # Synth::synth() exactly the V that `fn.V` evaluated (abs(par) / sum(abs(par))).
  list(v = v / sum(v), v_raw = v, loss = as.numeric(best$value))
}

#' Synth::synth() with multiple starts of the V search (header)
#'
#' `multistart`: list(starts, rounds, log_sd), or NULL / 0 starts for a plain
#' Synth::synth() call. Runs inside the caller's `with_seed()`. Returns the
#' synth() object of the best V, with `v_multistart`: one row per start
#' (round 0 = Synth's own two starts) with its loss and pre-RMSPE, the best
#' marked; a restart whose search failed has loss NA and its error message.
multistart_synth <- function(dataprep, synth_args, multistart = NULL) {
  so <- do.call(Synth::synth, c(list(data.prep.obj = dataprep), synth_args))
  if (is.null(multistart) || !multistart$starts || !is.null(synth_args$custom.v) ||
      isTRUE(synth_args$genoud)) {
    return(so)
  }
  scaled <- synth_scaled(dataprep)
  best <- list(v = as.numeric(so$solution.v), loss = as.numeric(so$loss.v))
  trace <- data.frame(round = 0L, start = 0L, log_sd = NA_real_, loss_v = best$loss, error = "")
  for (r in seq_len(multistart$rounds)) {
    centre <- best$v
    for (k in seq_len(multistart$starts)) {
      sd <- multistart$log_sd[(k - 1L) %% length(multistart$log_sd) + 1L]
      start <- centre * exp(stats::rnorm(length(centre), 0, sd)) + 1e-4
      # A start may lead the inner solver (ipop) into a singular system; optimx
      # catches such errors per method and prints them, but in case one
      # escapes, the restart is recorded as failed and skipped (a precaution
      # added 2026-10-12; no failed restart appears in the saved traces).
      res <- tryCatch(v_search_from(start / sum(start), scaled, synth_args), error = function(e) e)
      failed <- inherits(res, "error")
      trace <- rbind(trace, data.frame(round = r, start = k, log_sd = sd,
                                       loss_v = if (failed) NA_real_ else res$loss,
                                       error = if (failed) conditionMessage(res) else ""))
      if (!failed && res$loss < best$loss) best <- res
    }
  }
  trace$rmspe_pre <- sqrt(trace$loss_v)
  trace$best <- seq_len(nrow(trace)) == which.min(trace$loss_v)
  if (best$loss < as.numeric(so$loss.v)) {
    # Synth::synth() with the best V must reproduce its search value.
    final_fit <- function(v) {
      f <- tryCatch(do.call(Synth::synth, c(list(data.prep.obj = dataprep), synth_args, list(custom.v = v))),
                    error = function(e) e)
      if (!inherits(f, "error") && abs(as.numeric(f$loss.v) - best$loss) > 1e-10 * max(1, best$loss)) {
        f <- simpleError(sprintf("Synth's loss %.10g differs from the search value %.10g",
                                 as.numeric(f$loss.v), best$loss))
      }
      f
    }
    # The normalized V can differ from the evaluated one in the last digits,
    # enough for ipop to fail or to return another W on a near-singular
    # problem (seen 2026-10-14 in the AUT placebo of `38_` order 1); then the
    # searched point itself is passed, and if that also fails, Synth's own
    # solution is kept and the failure recorded. Runs that never reach these
    # fallbacks are unchanged by them.
    final <- final_fit(best$v)
    if (inherits(final, "error") && !is.null(best$v_raw)) final <- final_fit(best$v_raw)
    if (inherits(final, "error")) {
      trace$error[trace$best] <- paste("final fit with this V failed, Synth's own solution kept:",
                                       conditionMessage(final))
      trace$best <- seq_len(nrow(trace)) == 1L
    } else {
      so <- final
    }
  }
  so$v_multistart <- trace
  so
}

#' In-space placebos with the multiple-start V search
#'
#' Synth::synth_placebos() with `multistart_synth()` in place of its
#' Synth::synth() call: every donor is swapped into the treated slot by the
#' package's own swap (West10 takes its column), refitted, and summarized by
#' the package's MSPE summary, so the object is a `synth_placebos` object for
#' Synth::synth_mspe_test(). Each placebo is fitted under `with_seed(seed)`,
#' so all units get the same perturbations of their own V. A failed refit is
#' recorded as in the package. Each placebo also carries its `v_multistart`
#' table.
multistart_placebos <- function(synth_res, dataprep, treatment_time, synth_args, multistart, seed) {
  p <- synth_internal(".period_indices")(dataprep, treatment_time)
  summary_of <- synth_internal(".mspe_summary")
  swap <- synth_internal(".swap_donor_into_treated")
  donor_ids <- colnames(dataprep$X0)
  nn <- dataprep$names.and.numbers
  donor_names <- as.character(nn[match(as.character(donor_ids), as.character(nn[, 2L])), 1L])
  if (anyNA(donor_names) || any(!nzchar(donor_names))) {
    stop("multistart_placebos(): donor names not found in the dataprep object.", call. = FALSE)
  }
  real_gap <- as.numeric(dataprep$Y1plot) - as.numeric(dataprep$Y0plot %*% synth_res$solution.w)
  fits <- lapply(seq_along(donor_ids), function(i) {
    swapped <- swap(dataprep, i)
    err <- NA_character_
    fit <- tryCatch(with_seed(seed = seed, quietly(multistart_synth(swapped, synth_args, multistart))),
                    error = function(e) {
                      err <<- conditionMessage(e)
                      NULL
                    })
    if (is.null(fit)) {
      return(list(gap = rep(NA_real_, length(p$time_plot)), pre_mspe = NA_real_,
                  post_mspe = NA_real_, mspe_ratio = NA_real_, failed = TRUE,
                  error_message = err, fit = NULL, v_multistart = NULL))
    }
    gap <- as.numeric(swapped$Y1plot) - as.numeric(swapped$Y0plot %*% fit$solution.w)
    c(list(gap = gap), suppressWarnings(summary_of(gap, p$pre_idx, p$post_idx)),
      list(failed = FALSE, error_message = NA_character_, fit = NULL,
           v_multistart = fit$v_multistart))
  })
  names(fits) <- donor_names
  out <- list(treated = c(list(gap = real_gap), summary_of(real_gap, p$pre_idx, p$post_idx)),
              placebos = fits, time = p$time_plot, pre_idx = p$pre_idx, post_idx = p$post_idx,
              treatment_time = p$treatment_time, donor_names = donor_names,
              failed = vapply(fits, function(f) isTRUE(f$failed), logical(1L)))
  class(out) <- "synth_placebos"
  out
}

#' The specification's search with Synth's plain genoud instead (the
#' benchmark of the reliability step, 35_, and of the genoud rows of
#' run_robustness.R): genoud = TRUE, no multiple starts
genoud_specification <- function(spec) {
  spec$optimizer <- c(spec$optimizer, list(genoud = TRUE))
  spec$v_multistart <- NULL
  # The benchmark searches in the ascending order, as before 2026-11-07
  # (01_ `design_donor_orders`).
  spec$donor_order <- NULL
  spec
}

#' The multiple-start settings a specification's main fit uses: those of
#' `specification$v_multistart` for a one-stage V search, NULL otherwise
v_multistart_of <- function(spec) {
  if (identical(spec$v_selection, "one_stage")) spec$v_multistart
}

#' How a specification searches V, for tables
v_search_label <- function(spec) {
  if (spec$estimator != "synth") return("none (multiple-outcome SCM)")
  if (spec$v_selection == "direct") return("none (direct weights)")
  base <- if (isTRUE(spec$optimizer$genoud)) "genoud" else paste0("optimx '", spec$optimizer$optimxmethod, "'")
  m <- spec$v_multistart
  if (spec$v_selection != "one_stage" || isTRUE(spec$optimizer$genoud) || is.null(m) || !m$starts) {
    return(base)
  }
  out <- sprintf("%s, Synth's 2 starts + %d x %d perturbed restarts", base, m$rounds, m$starts)
  if (!is.null(spec$donor_order)) out <- paste0(out, ", fixed donor order")
  out
}

#' Permute the donor columns of a dataprep object (X0, Z0, Y0plot together)
#'
#' The data are unchanged; only the column order the optimizer sees differs.
#' Synth::dataprep() itself must be built in ascending id order (README §9,
#' pitfall 9). Used by 38_ (random donor orders) and by `fit_synth()` for a
#' design's fixed donor order (since 2026-11-07; moved here from 38_).
permute_donors <- function(dataprep, perm) {
  out <- dataprep
  for (m in c("X0", "Z0", "Y0plot")) out[[m]] <- dataprep[[m]][, perm, drop = FALSE]
  if (!identical(colnames(out$X0), colnames(out$Z0)) ||
      !identical(colnames(out$X0), colnames(out$Y0plot))) {
    stop("donor columns of X0, Z0 and Y0plot differ after permutation.", call. = FALSE)
  }
  out
}

#' Donor order of one fit of a specification with a fixed donor order
#'
#' `spec$donor_order` (01_ `design_donor_orders`) lists the design's donors.
#' A fit with another treated unit (an in-space placebo through fit_synth(),
#' 36_) puts the specification's treated unit (West10) where the placebo
#' unit stands, as Synth::synth_placebos() swaps it into that column; a fit
#' with fewer donors (leave-one-out, a robustness variant) keeps the relative
#' order. Returns NULL without a donor order.
donor_search_order <- function(spec, treated, donors) {
  ord <- spec$donor_order
  if (is.null(ord)) return(NULL)
  if (!identical(treated, spec$treated_unit)) {
    if (!treated %in% ord) {
      stop(spec$variant_id, ": treated unit ", treated, " is not in the donor order.", call. = FALSE)
    }
    ord[ord == treated] <- spec$treated_unit
  }
  ord <- ord[ord %in% donors]
  if (!setequal(ord, donors) || length(ord) != length(donors)) {
    stop(spec$variant_id, ": the donor order does not cover the fit's donors (",
         paste(setdiff(donors, ord), collapse = ", "), ").", call. = FALSE)
  }
  ord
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
  # The design's fixed donor order for the V search, NULL for ascending ids.
  search_order <- if (spec$v_selection == "one_stage") donor_search_order(spec, treated, donors)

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
    ## pre-period, since 2026-10-12 from several starting values
    ## (`multistart_synth()`). Direct weights (Kaul et al. 2022): custom.v of
    ## direct_custom_v(). Cross-validation: the training V.
    ## Fixed donor order of the design (since 2026-11-07; 01_
    ## `design_donor_orders`): the V search sees the donor columns in that
    ## order, as in 38_ `order_result()`; the weights are put back into the
    ## ascending order below. Without a donor order nothing changes.
    dataprep.search <- dataprep.out
    if (!is.null(search_order)) {
      perm <- match(search_order, lookup$unit[match(control_ids, lookup$unit_id)])
      dataprep.search <- permute_donors(dataprep.out, perm)
    }
    synth_args <- synth_arguments(spec, dataprep.search, dependent, custom_v)
    synth.search <- quietly(multistart_synth(dataprep.search, synth_args, v_multistart_of(spec)), quiet)
    synth.out <- synth.search
    if (!is.null(search_order)) {
      synth.out$solution.w <- synth.search$solution.w[as.character(control_ids), , drop = FALSE]
    }
    list(dataprep.train = dataprep.train, synth.train = synth.train,
         dataprep.out = dataprep.out, synth.out = synth.out, synth_args = synth_args,
         dataprep.search = if (!is.null(search_order)) dataprep.search,
         synth.search = if (!is.null(search_order)) synth.search)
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
      # Mean over the post years of the gap in % of the synthetic control
      # (01_ `relative_gap_percent()`: on the log scale 100 * (exp(gap / 100) - 1)).
      post_mean_relative_gap_percent = mean(relative_gap_percent(
        path$gap[post], path$synthetic[post], spec$outcome_definition$scale)),
      anticipation_gap = path$gap[path$period == "anticipation"],
      loss = data.frame(
        stage = c("training", "main"),
        loss_w = c(if (is.null(fits$synth.train)) NA_real_ else as.numeric(fits$synth.train$loss.w),
                   as.numeric(synth.out$loss.w)),
        loss_v = c(if (is.null(fits$synth.train)) NA_real_ else as.numeric(fits$synth.train$loss.v),
                   as.numeric(synth.out$loss.v))
      ),
      synth_args = fits$synth_args,
      # Multiple-start V search (one-stage V since 2026-10-12): the
      # settings, one row per start (round 0 = Synth's own two starts), and
      # the pre-RMSPE Synth's own starts reached; NULL / NA otherwise.
      v_multistart_settings = v_multistart_of(spec),
      v_multistart = synth.out$v_multistart,
      rmspe_pre_synth_starts = if (is.null(synth.out$v_multistart)) NA_real_ else
        synth.out$v_multistart$rmspe_pre[synth.out$v_multistart$round == 0L],
      dataprep_training = fits$dataprep.train,
      synth_training = fits$synth.train,
      dataprep_main = dataprep.out,
      synth_main = synth.out,
      # With a fixed donor order (since 2026-11-07): the donor order and the
      # dataprep and synth objects in that column order, from which
      # run_headline.R runs the in-space placebos (as 38_ does for an order);
      # NULL otherwise.
      donor_search_order = search_order,
      dataprep_search = fits$dataprep.search,
      synth_search = fits$synth.search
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
