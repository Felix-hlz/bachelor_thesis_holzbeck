# Reusable estimation and inference functions for the provisional baseline SCM.
#
# This module consumes an already prepared, balanced panel. It does not read or
# modify raw data, rebuild the outcome, or write analysis outputs. The two-stage
# fitting procedure follows the structure of Abadie, Diamond, and Hainmueller
# (2015): predictor weights (V) are learned in a training model and supplied to
# the main model, which estimates donor weights (W) over the full fit period.
# Source `pipeline_utils.R` and `validate_scm.R` before this module.

#' Return the provisional real-GFCF baseline specification
#'
#' The fit excludes 1989 and treats it as an anticipation diagnostic. The
#' intervention starts in 1990. Predictor weights are cross-validated by using
#' 1970-1978 predictors to fit 1979-1988 outcomes, then transferred to a main
#' model with 1979-1988 predictors and a 1970-1988 outcome-fit period.
#'
#' @return A named list containing all baseline design choices.
default_baseline_scm_spec <- function() {
  special <- function(variable, years) {
    list(variable, as.integer(years), "mean")
  }

  list(
    design_status = "Provisional baseline",
    outcome = "real_gfcf_index",
    treated_unit_code = "DEU_WEST",
    fit_years = 1970:1988,
    anticipation_year = 1989L,
    treatment_year = 1990L,
    post_years = 1990:2008,
    post_start_sensitivity = c(1990L, 1991L, 1992L),
    plot_years = 1970:2008,
    training = list(
      predictors = c("gdp", "trade", "infrate"),
      predictor_years = 1970:1978,
      optimize_years = 1979:1988,
      special_predictors = list(
        special("real_gfcf_index", 1970:1972),
        special("real_gfcf_index", 1973:1975),
        special("real_gfcf_index", 1976:1978),
        special("industry", 1971:1978),
        special("schooling", c(1970, 1975)),
        special("invest70", 1980)
      )
    ),
    main = list(
      predictors = c("gdp", "trade", "infrate"),
      predictor_years = 1979:1988,
      optimize_years = 1970:1988,
      special_predictors = list(
        special("real_gfcf_index", 1979:1981),
        special("real_gfcf_index", 1982:1984),
        special("real_gfcf_index", 1985:1988),
        special("industry", 1979:1988),
        special("schooling", c(1980, 1985)),
        special("invest80", 1980)
      )
    ),
    optimizer = list(
      Margin.ipop = 0.005,
      Sigf.ipop = 7,
      Bound.ipop = 6
    ),
    placebo_pre_rmspe_multiplier = 5,
    positive_weight_tolerance = 1e-3,
    random_seed = 2015L
  )
}

.format_year_set <- function(years) {
  years <- sort(unique(as.integer(years)))
  if (length(years) > 1L && identical(years, seq.int(min(years), max(years)))) {
    paste0(min(years), "-", max(years))
  } else {
    paste(years, collapse = ",")
  }
}

.format_special_predictor <- function(x) {
  paste0(x[[1L]], " [", .format_year_set(x[[2L]]), "; ", x[[3L]], "]")
}

#' Convert the provisional design to a flat configuration table
#'
#' @param spec A specification returned by [default_baseline_scm_spec()].
#' @return A two-column data frame suitable for a CSV audit trail.
baseline_scm_config_table <- function(spec = default_baseline_scm_spec()) {
  data.frame(
    setting = c(
      "design_status",
      "outcome",
      "treated_unit",
      "fit_period",
      "anticipation_diagnostic",
      "treatment_start",
      "post_period",
      "post_start_sensitivity",
      "training_predictor_period",
      "training_outcome_fit_period",
      "training_regular_predictors",
      "training_special_predictors",
      "main_predictor_period",
      "main_outcome_fit_period",
      "main_regular_predictors",
      "main_special_predictors",
      "placebo_pre_rmspe_multiplier",
      "positive_weight_tolerance",
      "random_seed"
    ),
    value = c(
      spec$design_status,
      spec$outcome,
      spec$treated_unit_code,
      .format_year_set(spec$fit_years),
      as.character(spec$anticipation_year),
      as.character(spec$treatment_year),
      .format_year_set(spec$post_years),
      paste(spec$post_start_sensitivity, collapse = ","),
      .format_year_set(spec$training$predictor_years),
      .format_year_set(spec$training$optimize_years),
      paste(spec$training$predictors, collapse = ","),
      paste(vapply(
        spec$training$special_predictors,
        .format_special_predictor,
        character(1L)
      ), collapse = "; "),
      .format_year_set(spec$main$predictor_years),
      .format_year_set(spec$main$optimize_years),
      paste(spec$main$predictors, collapse = ","),
      paste(vapply(
        spec$main$special_predictors,
        .format_special_predictor,
        character(1L)
      ), collapse = "; "),
      as.character(spec$placebo_pre_rmspe_multiplier),
      format(spec$positive_weight_tolerance, scientific = FALSE),
      as.character(spec$random_seed)
    ),
    stringsAsFactors = FALSE
  )
}

.prepare_synth_stage <- function(
    panel,
    stage_spec,
    outcome,
    treated_id,
    control_ids,
    plot_years) {
  Synth::dataprep(
    foo = panel,
    predictors = stage_spec$predictors,
    predictors.op = "mean",
    dependent = outcome,
    unit.variable = "unit_id",
    time.variable = "year",
    special.predictors = stage_spec$special_predictors,
    treatment.identifier = treated_id,
    controls.identifier = control_ids,
    time.predictors.prior = stage_spec$predictor_years,
    time.optimize.ssr = stage_spec$optimize_years,
    unit.names.variable = "country_name",
    time.plot = plot_years
  )
}

.scm_scalar <- function(x) {
  if (is.null(x) || length(x) == 0L) {
    return(NA_real_)
  }
  as.numeric(x)[1L]
}

.rmspe <- function(x) {
  sqrt(mean(x^2))
}

.summarize_scm_period <- function(path, years, label) {
  rows <- path$year %in% years
  if (!any(rows)) {
    stop("No path observations found for period `", label, "`.", call. = FALSE)
  }
  gap <- path$gap[rows]
  data.frame(
    period = label,
    first_year = min(path$year[rows]),
    last_year = max(path$year[rows]),
    observations = sum(rows),
    rmspe = .rmspe(gap),
    mae = mean(abs(gap)),
    mean_gap = mean(gap),
    cumulative_gap = sum(gap),
    stringsAsFactors = FALSE
  )
}

.extract_scm_weights <- function(data_prep, synth_fit, unit_lookup) {
  solution <- as.numeric(synth_fit$solution.w)
  unit_ids <- suppressWarnings(as.integer(rownames(synth_fit$solution.w)))
  if (length(unit_ids) != length(solution) || anyNA(unit_ids)) {
    unit_ids <- suppressWarnings(as.integer(colnames(data_prep$X0)))
  }
  if (length(unit_ids) != length(solution) || anyNA(unit_ids)) {
    stop("Could not recover donor identifiers from the Synth result.", call. = FALSE)
  }

  lookup_row <- match(unit_ids, unit_lookup$unit_id)
  if (anyNA(lookup_row)) {
    stop("Synth returned an unknown donor identifier.", call. = FALSE)
  }
  if (any(solution < -1e-7) || abs(sum(solution) - 1) > 1e-5) {
    stop("Synth donor weights violate the simplex constraints.", call. = FALSE)
  }

  out <- data.frame(
    unit_code = unit_lookup$unit_code[lookup_row],
    unit_id = unit_ids,
    country_name = unit_lookup$country_name[lookup_row],
    weight = solution,
    stringsAsFactors = FALSE
  )
  out[order(-out$weight, out$unit_code), , drop = FALSE]
}

.extract_predictor_balance <- function(data_prep, synth_fit) {
  solution_w <- as.numeric(synth_fit$solution.w)
  predictor_names <- rownames(data_prep$X1)
  if (is.null(predictor_names)) {
    predictor_names <- paste0("predictor_", seq_len(nrow(data_prep$X1)))
  }
  v <- as.numeric(synth_fit$solution.v)
  if (length(v) != length(predictor_names)) {
    stop("The Synth V weights do not align with the main-model predictors.", call. = FALSE)
  }

  data.frame(
    predictor = predictor_names,
    treated = as.numeric(data_prep$X1),
    synthetic = as.numeric(data_prep$X0 %*% solution_w),
    unweighted_donor_mean = rowMeans(data_prep$X0),
    v_weight = v,
    stringsAsFactors = FALSE
  )
}

#' Estimate one two-stage synthetic-control model
#'
#' @param panel Prepared and validated SCM panel.
#' @param spec Baseline specification.
#' @param treated_unit_code Unit to treat in this fit.
#' @param donor_unit_codes Units eligible for positive donor weights. If `NULL`,
#'   every other unit in the panel is used.
#' @return A structured object containing training and main fits, weights, the
#'   observed/synthetic path, predictor balance, and fit diagnostics.
estimate_scm_model <- function(
    panel,
    spec = default_baseline_scm_spec(),
    treated_unit_code = spec$treated_unit_code,
    donor_unit_codes = NULL) {
  validate_baseline_scm_panel(panel, spec)
  .estimate_scm_model_validated(
    panel = panel,
    spec = spec,
    treated_unit_code = treated_unit_code,
    donor_unit_codes = donor_unit_codes
  )
}

.estimate_scm_model_validated <- function(
    panel,
    spec,
    treated_unit_code,
    donor_unit_codes = NULL) {
  if (!requireNamespace("Synth", quietly = TRUE)) {
    stop(
      "Package `Synth` is required. Restore the existing renv environment before estimation.",
      call. = FALSE
    )
  }
  unit_lookup <- unique(panel[c("unit_code", "unit_id", "country_name")])
  unit_order <- unique(panel$unit_code)
  if (is.null(donor_unit_codes)) {
    donor_unit_codes <- setdiff(unit_order, treated_unit_code)
  }
  donor_unit_codes <- as.character(donor_unit_codes)
  if (!treated_unit_code %in% unit_lookup$unit_code) {
    stop("Unknown treated unit: ", treated_unit_code, call. = FALSE)
  }
  if (length(donor_unit_codes) < 2L || anyDuplicated(donor_unit_codes) ||
      treated_unit_code %in% donor_unit_codes) {
    stop("Donor codes must be unique, exclude the treated unit, and contain at least two units.", call. = FALSE)
  }
  missing_donors <- setdiff(donor_unit_codes, unit_lookup$unit_code)
  if (length(missing_donors) > 0L) {
    stop("Unknown donor unit(s): ", paste(missing_donors, collapse = ", "), call. = FALSE)
  }

  analysis_units <- c(treated_unit_code, donor_unit_codes)
  model_panel <- panel[panel$unit_code %in% analysis_units, , drop = FALSE]
  model_panel <- model_panel[
    order(match(model_panel$unit_code, analysis_units), model_panel$year),
    ,
    drop = FALSE
  ]
  treated_id <- unit_lookup$unit_id[match(treated_unit_code, unit_lookup$unit_code)]
  control_ids <- unit_lookup$unit_id[match(donor_unit_codes, unit_lookup$unit_code)]

  training_data <- .prepare_synth_stage(
    panel = model_panel,
    stage_spec = spec$training,
    outcome = spec$outcome,
    treated_id = treated_id,
    control_ids = control_ids,
    plot_years = spec$plot_years
  )
  set.seed(spec$random_seed + as.integer(treated_id))
  training_fit <- do.call(
    Synth::synth,
    c(list(data.prep.obj = training_data), spec$optimizer)
  )

  main_data <- .prepare_synth_stage(
    panel = model_panel,
    stage_spec = spec$main,
    outcome = spec$outcome,
    treated_id = treated_id,
    control_ids = control_ids,
    plot_years = spec$plot_years
  )
  learned_v <- as.numeric(training_fit$solution.v)
  if (length(learned_v) != nrow(main_data$X1) || anyNA(learned_v) ||
      any(!is.finite(learned_v))) {
    stop("Training-model V weights cannot be transferred to the main model.", call. = FALSE)
  }
  main_fit <- Synth::synth(
    data.prep.obj = main_data,
    custom.v = learned_v
  )

  observed <- as.numeric(main_data$Y1plot)
  synthetic <- as.numeric(main_data$Y0plot %*% main_fit$solution.w)
  if (length(observed) != length(spec$plot_years) ||
      length(synthetic) != length(spec$plot_years)) {
    stop("The Synth path does not match the declared plot years.", call. = FALSE)
  }
  path <- data.frame(
    year = as.integer(spec$plot_years),
    observed = observed,
    synthetic = synthetic,
    gap = observed - synthetic,
    period = ifelse(
      spec$plot_years %in% spec$fit_years,
      "fit",
      ifelse(spec$plot_years == spec$anticipation_year, "anticipation", "post")
    ),
    stringsAsFactors = FALSE
  )

  performance <- rbind(
    .summarize_scm_period(path, spec$fit_years, "fit_1970_1988"),
    .summarize_scm_period(path, spec$anticipation_year, "anticipation_1989"),
    do.call(rbind, lapply(spec$post_start_sensitivity, function(first_year) {
      years <- seq.int(first_year, max(spec$post_years))
      .summarize_scm_period(path, years, paste0("post_", first_year, "_2008"))
    }))
  )
  rownames(performance) <- NULL
  pre_rmspe <- performance$rmspe[performance$period == "fit_1970_1988"]
  post_rmspe <- performance$rmspe[performance$period == "post_1990_2008"]
  anticipation_gap <- path$gap[path$year == spec$anticipation_year]
  diagnostics <- data.frame(
    treated_unit_code = treated_unit_code,
    pre_rmspe = pre_rmspe,
    anticipation_gap = anticipation_gap,
    anticipation_absolute_gap = abs(anticipation_gap),
    post_rmspe = post_rmspe,
    post_pre_rmspe_ratio = post_rmspe / pre_rmspe,
    post_mean_gap = performance$mean_gap[performance$period == "post_1990_2008"],
    training_loss_v = .scm_scalar(training_fit$loss.v),
    training_loss_w = .scm_scalar(training_fit$loss.w),
    main_loss_v = .scm_scalar(main_fit$loss.v),
    main_loss_w = .scm_scalar(main_fit$loss.w),
    stringsAsFactors = FALSE
  )

  result <- list(
    treated_unit_code = treated_unit_code,
    treated_id = treated_id,
    donor_unit_codes = donor_unit_codes,
    training_data = training_data,
    training_fit = training_fit,
    main_data = main_data,
    main_fit = main_fit,
    weights = .extract_scm_weights(main_data, main_fit, unit_lookup),
    predictor_balance = .extract_predictor_balance(main_data, main_fit),
    path = path,
    performance = performance,
    diagnostics = diagnostics
  )
  class(result) <- c("baseline_scm_fit", "list")
  result
}

#' Estimate in-space placebos and calculate RMSPE-ratio inference
#'
#' Each unit is treated in turn and all other units, including West Germany for
#' donor-placebo fits, are eligible controls. This matches the in-space placebo
#' structure used in the Abadie et al. replication code.
#'
#' @param panel Prepared SCM panel.
#' @param spec Baseline specification.
#' @param baseline_model Optional already estimated West German baseline.
#' @return Placebo models, gaps, unit diagnostics, and unrestricted/restricted
#'   exact rank p-values.
run_in_space_placebos <- function(
    panel,
    spec = default_baseline_scm_spec(),
    baseline_model = NULL) {
  validate_baseline_scm_panel(panel, spec)
  .run_in_space_placebos_validated(panel, spec, baseline_model)
}

.run_in_space_placebos_validated <- function(
    panel,
    spec,
    baseline_model = NULL) {
  unit_order <- unique(panel$unit_code)
  unit_lookup <- unique(panel[c("unit_code", "country_name")])
  models <- setNames(vector("list", length(unit_order)), unit_order)

  for (unit in unit_order) {
    message("Estimating in-space SCM for ", unit, " ...")
    if (!is.null(baseline_model) && identical(unit, spec$treated_unit_code)) {
      models[[unit]] <- baseline_model
    } else {
      models[[unit]] <- .estimate_scm_model_validated(
        panel = panel,
        spec = spec,
        treated_unit_code = unit,
        donor_unit_codes = setdiff(unit_order, unit)
      )
    }
  }

  gaps <- data.frame(year = as.integer(spec$plot_years), check.names = FALSE)
  summary_rows <- vector("list", length(unit_order))
  for (i in seq_along(unit_order)) {
    unit <- unit_order[i]
    gaps[[unit]] <- models[[unit]]$path$gap
    diagnostics <- models[[unit]]$diagnostics
    summary_rows[[i]] <- data.frame(
      unit_code = unit,
      country_name = unit_lookup$country_name[match(unit, unit_lookup$unit_code)],
      pre_rmspe = diagnostics$pre_rmspe,
      anticipation_gap = diagnostics$anticipation_gap,
      post_rmspe = diagnostics$post_rmspe,
      post_pre_rmspe_ratio = diagnostics$post_pre_rmspe_ratio,
      post_mean_gap = diagnostics$post_mean_gap,
      stringsAsFactors = FALSE
    )
  }
  summary <- do.call(rbind, summary_rows)
  rownames(summary) <- NULL

  treated_row <- match(spec$treated_unit_code, summary$unit_code)
  treated_pre <- summary$pre_rmspe[treated_row]
  treated_ratio <- summary$post_pre_rmspe_ratio[treated_row]
  summary$pre_fit_eligible <-
    summary$pre_rmspe <= spec$placebo_pre_rmspe_multiplier * treated_pre
  summary$ratio_rank_all <- rank(
    -summary$post_pre_rmspe_ratio,
    ties.method = "min"
  )
  summary$ratio_rank_eligible <- NA_integer_
  summary$ratio_rank_eligible[summary$pre_fit_eligible] <- rank(
    -summary$post_pre_rmspe_ratio[summary$pre_fit_eligible],
    ties.method = "min"
  )

  eligible <- summary$pre_fit_eligible
  p_values <- data.frame(
    sample = c("all_units", "pre_fit_eligible_units"),
    threshold = c(
      "None",
      paste0("Pre-RMSPE <= ", spec$placebo_pre_rmspe_multiplier, " x treated pre-RMSPE")
    ),
    units = c(nrow(summary), sum(eligible)),
    units_at_least_as_extreme = c(
      sum(summary$post_pre_rmspe_ratio >= treated_ratio),
      sum(summary$post_pre_rmspe_ratio[eligible] >= treated_ratio)
    ),
    exact_rank_p_value = c(
      mean(summary$post_pre_rmspe_ratio >= treated_ratio),
      mean(summary$post_pre_rmspe_ratio[eligible] >= treated_ratio)
    ),
    stringsAsFactors = FALSE
  )

  list(models = models, gaps = gaps, summary = summary, p_values = p_values)
}

#' Re-estimate the baseline after omitting each positive-weight donor
#'
#' @param panel Prepared SCM panel.
#' @param baseline_model Estimated West German baseline.
#' @param spec Baseline specification.
#' @return Leave-one-out models, paths, and a diagnostic summary.
run_positive_weight_leave_one_out <- function(
    panel,
    baseline_model,
    spec = default_baseline_scm_spec()) {
  validate_baseline_scm_panel(panel, spec)
  .run_leave_one_out_validated(panel, baseline_model, spec)
}

.run_leave_one_out_validated <- function(panel, baseline_model, spec) {
  active_weights <- baseline_model$weights[
    baseline_model$weights$weight > spec$positive_weight_tolerance,
    ,
    drop = FALSE
  ]
  paths <- data.frame(
    year = baseline_model$path$year,
    observed = baseline_model$path$observed,
    baseline_synthetic = baseline_model$path$synthetic,
    check.names = FALSE
  )
  if (nrow(active_weights) == 0L) {
    return(list(
      models = list(),
      paths = paths,
      summary = data.frame()
    ))
  }

  models <- setNames(vector("list", nrow(active_weights)), active_weights$unit_code)
  summary_rows <- vector("list", nrow(active_weights))
  for (i in seq_len(nrow(active_weights))) {
    omitted <- active_weights$unit_code[i]
    message("Estimating leave-one-out SCM without ", omitted, " ...")
    model <- .estimate_scm_model_validated(
      panel = panel,
      spec = spec,
      treated_unit_code = spec$treated_unit_code,
      donor_unit_codes = setdiff(baseline_model$donor_unit_codes, omitted)
    )
    models[[omitted]] <- model
    paths[[paste0("without_", omitted)]] <- model$path$synthetic
    summary_rows[[i]] <- data.frame(
      omitted_unit_code = omitted,
      omitted_country_name = active_weights$country_name[i],
      baseline_weight = active_weights$weight[i],
      pre_rmspe = model$diagnostics$pre_rmspe,
      anticipation_gap = model$diagnostics$anticipation_gap,
      post_rmspe = model$diagnostics$post_rmspe,
      post_pre_rmspe_ratio = model$diagnostics$post_pre_rmspe_ratio,
      post_mean_gap = model$diagnostics$post_mean_gap,
      stringsAsFactors = FALSE
    )
  }

  list(
    models = models,
    paths = paths,
    summary = do.call(rbind, summary_rows)
  )
}

#' Run the complete provisional baseline analysis
#'
#' The panel is validated once, then passed to the baseline, in-space placebo,
#' and leave-one-out fitting helpers. Public component functions remain safe for
#' standalone use because they validate when called directly.
#'
#' @param panel Prepared SCM panel.
#' @param spec Baseline specification.
#' @return A list containing `baseline`, `placebos`, and `leave_one_out`.
run_baseline_scm_analysis <- function(
    panel,
    spec = default_baseline_scm_spec()) {
  validate_baseline_scm_panel(panel, spec)
  baseline <- .estimate_scm_model_validated(
    panel = panel,
    spec = spec,
    treated_unit_code = spec$treated_unit_code
  )
  placebos <- .run_in_space_placebos_validated(
    panel = panel,
    spec = spec,
    baseline_model = baseline
  )
  leave_one_out <- .run_leave_one_out_validated(
    panel = panel,
    baseline_model = baseline,
    spec = spec
  )
  list(
    baseline = baseline,
    placebos = placebos,
    leave_one_out = leave_one_out
  )
}
