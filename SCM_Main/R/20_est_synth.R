##########################################################################
# Classic synthetic control estimator (Synth), following the replication code
# of Abadie, Diamond and Hainmueller (2015, AJPS 59(2); rep_updated.r in
# Data/External; Synth package, ADH 2011, JSS). Blocks marked "## ADH: ..."
# follow the named part of rep_updated.r. Differences (README §2, §7, §9):
#   - `fit_synth(panel, spec, treated, donors)` runs the ADH steps for any
#     treated unit and donor set, so main fits, placebos, leave-one-out and
#     variants share one code path; windows and predictors come from the
#     prepared panel (13_) and the specification (01_ `spec$stages`);
#   - every design is one Synth::synth() call, which the package's
#     Synth::synth_placebos() reruns with the same arguments;
#   - `full_path` (v_selection "direct"): no V search (`direct_custom_v()`);
#   - `blocks` (v_selection "one_stage"): Synth's V search with multiple
#     starts and, separately, genoud (`multistart_synth()`); its placebos run
#     through `multistart_placebos()` on parallel R processes;
#   - ADH Tables 1-2 are returned as data; figures are drawn by 40_.
# Functions only: they read the prepared panel and write nothing.
##########################################################################

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

#' `Synth::dataprep()` of rep_updated.r with the ADH values replaced by the
#' stage's predictors and windows (01_ `synth_stages()`)
synth_dataprep <- function(d, stage, specification, dependent, treated_id, control_ids) {
  Synth::dataprep(
    foo = d,
    predictors = stage$regular,
    predictors.op = "mean",
    dependent = dependent,
    unit.variable = "unit_id",
    time.variable = "year",
    special.predictors = stage$special,
    treatment.identifier = treated_id,
    controls.identifier = control_ids,
    time.predictors.prior = stage$predictor_years,
    time.optimize.ssr = stage$optimize_years,
    unit.names.variable = "unit",
    time.plot = specification$plot_years
  )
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
#' outcome row per fit year (Synth names them `special.<dependent>.<year>`).
direct_custom_v <- function(dataprep, dependent) {
  rn <- rownames(dataprep$X1)
  path <- startsWith(rn, paste0("special.", dependent, ".")) & grepl("\\.[0-9]{4}$", rn)
  ifelse(path, apply(cbind(dataprep$X0, dataprep$X1), 1L, stats::var), 0)
}

#' Run `expr` and drop what Synth prints to the console
quietly <- function(expr) {
  utils::capture.output(value <- expr)
  value
}

# ---------------------------------------------------------------------------
# The one-stage V search (README §3)
# ---------------------------------------------------------------------------
#
# `multistart_synth()` runs two independent searches of Synth's outer
# objective (`fn.V`: the pre-period outcome MSPE of the W that solves the
# inner problem for V, with the same ipop settings) and keeps the lower loss:
#   1. Synth::synth()'s own search from its two starting values, then the same
#      optimx search restarted from `starts` log-normal perturbations of that
#      V (V * exp(e), e ~ N(0, log_sd^2) per predictor, + 1e-4, normalized).
#      The draws come from the caller's seed, so every fit of a specification,
#      each in-space placebo included, gets the same perturbations of its own V;
#   2. Synth::synth(genoud = TRUE), Synth's global genetic search polished by
#      optimx, under its own seed. A search that fails is recorded and skipped.
# A winning restart's V is passed back to Synth::synth() as `custom.v`, so W,
# the losses and every downstream object are Synth's. `fn.V` and the
# placebos' donor swap are internals of the pinned Synth 1.2.0 (renv.lock);
# `synth_internal()` stops for another version.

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
  list(v = v / sum(v), loss = as.numeric(best$value))
}

#' Synth::synth() with the one-stage V search
#'
#' `multistart`: list(starts, log_sd), or NULL for a plain Synth::synth()
#' call. The restarts draw from the caller's `with_seed()`; genoud runs under
#' its own `with_seed(seed)`. Returns the synth() object of the best V, with
#' `v_multistart`: one row per search (`search` "synth" for Synth's own two
#' starts, "restart", "genoud") with its loss and pre-RMSPE, the best marked; a
#' search that failed has loss NA and its error message.
multistart_synth <- function(dataprep, synth_args, multistart = NULL, seed = analysis_seed) {
  so <- do.call(Synth::synth, c(list(data.prep.obj = dataprep), synth_args))
  if (is.null(multistart)) return(so)
  row <- function(search, start, log_sd, res) {
    failed <- inherits(res, "error")
    data.frame(search = search, start = start, log_sd = log_sd,
               loss_v = if (failed) NA_real_ else res$loss, error = if (failed) conditionMessage(res) else "")
  }
  # 1. Restarts around Synth's own V.
  scaled <- synth_scaled(dataprep)
  best <- list(v = as.numeric(so$solution.v), loss = as.numeric(so$loss.v))
  centre <- best$v
  trace <- row("synth", 0L, NA_real_, best)
  restart <- NULL
  for (k in seq_len(multistart$starts)) {
    sd <- multistart$log_sd[(k - 1L) %% length(multistart$log_sd) + 1L]
    start <- centre * exp(stats::rnorm(length(centre), 0, sd)) + 1e-4
    # A start may lead the inner solver (ipop) into a singular system; a
    # search that raises an error is recorded as failed and skipped.
    res <- tryCatch(v_search_from(start / sum(start), scaled, synth_args), error = function(e) e)
    trace <- rbind(trace, row("restart", k, sd, res))
    if (!inherits(res, "error") && res$loss < best$loss) best <- restart <- res
  }
  # 2. Genoud, independently of the restarts.
  genoud <- tryCatch(with_seed(seed = seed, do.call(Synth::synth, c(
    list(data.prep.obj = dataprep), synth_args, list(genoud = TRUE)))), error = function(e) e)
  trace <- rbind(trace, row("genoud", NA_integer_, NA_real_,
                            if (inherits(genoud, "error")) genoud else list(loss = as.numeric(genoud$loss.v))))
  if (inherits(genoud, "error")) genoud <- NULL
  trace$rmspe_pre <- sqrt(trace$loss_v)
  trace$best <- seq_len(nrow(trace)) == which.min(trace$loss_v)
  # 3. The search with the lowest loss is kept; a winning restart's V goes
  # back to Synth::synth() (custom.v) for the fit object.
  winner <- trace$search[trace$best]
  if (winner == "restart") {
    so <- do.call(Synth::synth, c(list(data.prep.obj = dataprep), synth_args, list(custom.v = restart$v)))
  }
  if (winner == "genoud") so <- genoud
  so$v_multistart <- trace
  so
}

#' In-space placebos with the one-stage V search
#'
#' Synth::synth_placebos() with `multistart_synth()` in place of its
#' Synth::synth() call: every donor is swapped into the treated slot by the
#' package's own swap (West10 takes its column), refitted, and summarized by
#' the package's MSPE summary, so the object is a `synth_placebos` object for
#' Synth::synth_mspe_test(). Each placebo is fitted under `with_seed(seed)`,
#' so all units get the same perturbations of their own V, and the placebos
#' run on parallel R processes (00_ `parallel_lapply()`, SCM_WORKERS) with
#' the same results as in sequence. A failed refit is recorded as in the
#' package. Each placebo also carries its `v_multistart` table.
multistart_placebos <- function(synth_res, dataprep, treatment_time, synth_args, multistart, seed) {
  # Evaluated here: the parallel processes receive the values, not promises
  # that point to the caller's environment.
  force(synth_args)
  force(multistart)
  force(seed)
  p <- synth_internal(".period_indices")(dataprep, treatment_time)
  summary_of <- synth_internal(".mspe_summary")
  donor_ids <- colnames(dataprep$X0)
  nn <- dataprep$names.and.numbers
  donor_names <- as.character(nn[match(as.character(donor_ids), as.character(nn[, 2L])), 1L])
  real_gap <- as.numeric(dataprep$Y1plot) - as.numeric(dataprep$Y0plot %*% synth_res$solution.w)
  fit_placebo <- function(i) {
    swapped <- synth_internal(".swap_donor_into_treated")(dataprep, i)
    err <- NA_character_
    fit <- tryCatch(with_seed(seed = seed, quietly(multistart_synth(swapped, synth_args, multistart, seed))),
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
  }
  fits <- parallel_lapply(seq_along(donor_ids), fit_placebo,
                          export = c("multistart_synth", "v_search_from", "synth_internal", "synth_scaled",
                                     "quietly", "with_seed", "analysis_seed"))
  names(fits) <- donor_names
  out <- list(treated = c(list(gap = real_gap), summary_of(real_gap, p$pre_idx, p$post_idx)),
              placebos = fits, time = p$time_plot, pre_idx = p$pre_idx, post_idx = p$post_idx,
              treatment_time = p$treatment_time, donor_names = donor_names,
              failed = vapply(fits, function(f) isTRUE(f$failed), logical(1L)))
  class(out) <- "synth_placebos"
  out
}

#' How a specification searches V, for tables
v_search_label <- function(spec) {
  if (spec$estimator != "synth") return("none (multiple-outcome SCM)")
  if (spec$v_selection == "direct") return("none (direct weights)")
  sprintf("optimx '%s', Synth's 2 starts + %d perturbed restarts; separately genoud; best kept",
          spec$optimizer$optimxmethod, spec$v_multistart$starts)
}

# ---------------------------------------------------------------------------
# Estimator
# ---------------------------------------------------------------------------

#' Fit the classic synthetic control of one outcome (ADH 2015)
#'
#' `specification`: a completed specification with `estimator = "synth"`, or
#' a run specification of `in_time_specification()` or `without_donors()`.
#' `treated`, `donors`: in-space placebos pass a donor as treated and may
#' include West10 among the donors, as ADH do. `outcome`: needed only with
#' several outcomes (arm 2); Synth fits each separately. Returns the shared
#' estimator interface (README §7): `weights` (ADH Table 1), `path` (year,
#' treated, synthetic, gap, period), `rmspe_pre`, `rmspe_post` and `extra`
#' (V, predictor balance = ADH Table 2, post-period summaries, the V-search
#' trace, the dataprep and synth objects and `synth_args`, the Synth::synth()
#' arguments for Synth::synth_placebos()).
fit_synth <- function(panel, specification,
                      treated = specification$treated_unit,
                      donors = specification$donors,
                      outcome = NULL) {
  spec <- specification
  direct <- spec$v_selection == "direct"
  if (is.null(outcome)) outcome <- spec$outcomes
  donors <- as.character(donors)
  dependent <- spec$outcome_definition$variable
  label <- paste0(spec$variant_id, " [", outcome, ", treated ", treated, "]")

  # Data of this fit: one outcome, the treated unit and its donors, ordered by
  # unit id and year.
  d <- panel[panel$outcome == outcome & panel$unit %in% c(treated, donors), , drop = FALSE]
  d <- as.data.frame(d[order(d$unit_id, d$year), , drop = FALSE])
  rownames(d) <- NULL

  lookup <- unique(d[c("unit", "unit_id")])
  treated_id <- lookup$unit_id[lookup$unit == treated]
  # Synth::dataprep() labels the X0/Y0 columns in the order of
  # controls.identifier, so donors go in ascending id order (README §9, pitfall 6).
  control_ids <- sort(lookup$unit_id[match(donors, lookup$unit)])

  dataprep.out <- synth_dataprep(d, spec$stages$main, spec, dependent, treated_id, control_ids)
  ## Main model: one Synth::synth() call, with the same arguments for
  ## Synth::synth_placebos(). Direct weights (Kaul et al. 2022): custom.v of
  ## direct_custom_v(). One-stage V (ADH 2010; ADH 2015, fn. 17): the V
  ## search of `multistart_synth()` with the settings `spec$v_search`.
  synth_args <- c(spec$optimizer,
                  if (direct) list(custom.v = direct_custom_v(dataprep.out, dependent)))
  synth.out <- with_seed(seed = spec$seed,
                         quietly(multistart_synth(dataprep.out, synth_args, spec$v_search, spec$seed)))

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
  balance <- data.frame(
    predictor = rownames(synth.tables$tab.pred),
    treated = unname(synth.tables$tab.pred[, "Treated"]),
    synthetic = unname(synth.tables$tab.pred[, "Synthetic"]),
    donor_mean_pop_weighted = as.numeric(dataprep.out$X0 %*% Wpop),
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
  weights <- data.frame(
    unit = lookup$unit[match(control_ids, lookup$unit_id)],
    unit_id = control_ids,
    weight = w
  )

  #### ADH: Figures 2 and 3 (treated and synthetic path, gap)
  synthY0 <- as.numeric(dataprep.out$Y0plot %*% w)
  Y1 <- as.numeric(dataprep.out$Y1plot)
  path <- data.frame(
    year = as.integer(spec$plot_years),
    treated = Y1,
    synthetic = synthY0,
    gap = Y1 - synthY0,
    period = ifelse(spec$plot_years %in% spec$fit_years, "pre",
                    ifelse(spec$plot_years %in% spec$post_years, "post", "other"))
  )

  #### ADH: Figure 5 (pre- and post-treatment RMSPE)
  pre <- path$period == "pre"
  post <- path$period == "post"
  rmspe_pre <- rmspe(path$gap[pre])
  rmspe_post <- rmspe(path$gap[post])

  list(
    outcome = outcome,
    weights = weights,
    path = path,
    rmspe_pre = rmspe_pre,
    rmspe_post = rmspe_post,
    extra = list(
      # NA under "direct": its custom.v (synth_args) only undoes Synth's
      # scaling of the outcome rows and is not a chosen predictor weighting.
      v = data.frame(predictor = rownames(synth.tables$tab.v),
                     v_weight = if (direct) NA_real_ else as.numeric(synth.out$solution.v)),
      balance = balance,
      rmspe_ratio = rmspe_post / rmspe_pre,
      post_mean_gap = mean(path$gap[post]),
      # Mean over the post years of the gap in % of the synthetic control
      # (01_ `relative_gap_percent()`: on the log scale 100 * (exp(gap / 100) - 1)).
      post_mean_relative_gap_percent = mean(relative_gap_percent(
        path$gap[post], path$synthetic[post], spec$outcome_definition$scale)),
      synth_args = synth_args,
      # One-stage V search: one row per search (NULL otherwise).
      v_multistart = synth.out$v_multistart,
      dataprep_main = dataprep.out,
      synth_main = synth.out
    )
  )
}
