# Validation at the boundary between the prepared panel and SCM estimation.
#
# The complete analysis workflow calls `validate_baseline_scm_panel()` once.
# Standalone public estimators call it themselves before entering their private
# fitting helpers. Source-specific transformation checks remain in preparation
# and merge modules, where their assumptions are easiest to audit.

.special_predictor_variables <- function(stage_spec) {
  vapply(stage_spec$special_predictors, `[[`, character(1L), 1L)
}

.validate_stage_coverage <- function(data, stage_spec, stage_name, unit_codes) {
  variable_years <- c(
    setNames(
      rep(
        list(as.integer(stage_spec$predictor_years)),
        length(stage_spec$predictors)
      ),
      stage_spec$predictors
    ),
    lapply(stage_spec$special_predictors, function(x) as.integer(x[[2L]]))
  )
  names(variable_years) <- c(
    stage_spec$predictors,
    .special_predictor_variables(stage_spec)
  )

  for (i in seq_along(variable_years)) {
    variable <- names(variable_years)[i]
    years <- variable_years[[i]]
    for (unit in unit_codes) {
      rows <- data$unit_code == unit & data$year %in% years
      observed_years <- data$year[rows & !is.na(data[[variable]])]
      missing_years <- setdiff(years, observed_years)
      if (length(missing_years) > 0L) {
        stop(
          stage_name, " predictor `", variable, "` is missing for ", unit,
          " in year(s): ", paste(missing_years, collapse = ", "),
          call. = FALSE
        )
      }
      values <- data[[variable]][rows]
      if (!is.numeric(values) || any(!is.finite(values))) {
        stop(
          stage_name, " predictor `", variable,
          "` must be finite numeric data.",
          call. = FALSE
        )
      }
    }
  }

  invisible(TRUE)
}

#' Validate the prepared panel against the baseline estimation design
#'
#' @param panel Prepared panel from `scm_real_gfcf_build.rds`.
#' @param spec Baseline specification.
#' @return The panel invisibly when all checks pass.
validate_baseline_scm_panel <- function(
    panel,
    spec = default_baseline_scm_spec()) {
  .require_project_function(
    "default_baseline_scm_spec",
    file.path("R", "estimate_scm.R")
  )
  if (!is.data.frame(panel)) {
    stop("`panel` must be a data frame.", call. = FALSE)
  }

  stage_variables <- unique(c(
    spec$training$predictors,
    spec$main$predictors,
    .special_predictor_variables(spec$training),
    .special_predictor_variables(spec$main)
  ))
  required <- unique(c(
    "unit_code", "unit_id", "country_name", "year", spec$outcome,
    stage_variables
  ))
  .require_columns(panel, required, "SCM panel")
  .assert_complete_unique_keys(panel, c("unit_code", "year"), "SCM panel")

  if (!is.numeric(panel$unit_id) || anyNA(panel$unit_id)) {
    stop("`unit_id` must be complete numeric data for Synth.", call. = FALSE)
  }
  if (!is.numeric(panel$year) || anyNA(panel$year)) {
    stop("`year` must be complete numeric data for Synth.", call. = FALSE)
  }
  if (anyNA(panel$unit_code) || anyNA(panel$country_name)) {
    stop("Unit codes and country names must be complete.", call. = FALSE)
  }

  unit_lookup <- unique(panel[c("unit_code", "unit_id", "country_name")])
  duplicate_identifier <-
    anyDuplicated(unit_lookup$unit_code) ||
    anyDuplicated(unit_lookup$unit_id) ||
    anyDuplicated(unit_lookup$country_name)
  if (duplicate_identifier) {
    stop(
      "Unit codes, numeric identifiers, and names must map one-to-one.",
      call. = FALSE
    )
  }
  if (!spec$treated_unit_code %in% unit_lookup$unit_code) {
    stop("The treated unit is absent from the panel.", call. = FALSE)
  }
  if (nrow(unit_lookup) < 3L) {
    stop(
      "At least one treated unit and two donor units are required.",
      call. = FALSE
    )
  }

  required_years <- sort(unique(c(
    spec$plot_years,
    spec$fit_years,
    spec$anticipation_year,
    spec$post_years,
    spec$training$predictor_years,
    spec$training$optimize_years,
    spec$main$predictor_years,
    spec$main$optimize_years,
    unlist(lapply(spec$training$special_predictors, `[[`, 2L)),
    unlist(lapply(spec$main$special_predictors, `[[`, 2L))
  )))
  for (unit in unit_lookup$unit_code) {
    unit_years <- panel$year[panel$unit_code == unit]
    missing_years <- setdiff(required_years, unit_years)
    if (length(missing_years) > 0L) {
      stop(
        "Panel years missing for ", unit, ": ",
        paste(missing_years, collapse = ", "),
        call. = FALSE
      )
    }
  }

  outcome <- panel[[spec$outcome]]
  outcome_rows <- panel$year %in% spec$plot_years
  invalid_outcome <-
    !is.numeric(outcome) ||
    anyNA(outcome[outcome_rows]) ||
    any(!is.finite(outcome[outcome_rows]))
  if (invalid_outcome) {
    stop(
      "The baseline outcome must be complete finite numeric data.",
      call. = FALSE
    )
  }

  main_years_match <- identical(
    sort(as.integer(spec$fit_years)),
    sort(as.integer(spec$main$optimize_years))
  )
  if (!main_years_match) {
    stop(
      "The main optimization years must equal the declared fit years.",
      call. = FALSE
    )
  }
  if (spec$anticipation_year %in% c(spec$fit_years, spec$post_years)) {
    stop(
      "The anticipation year must be separate from fit and post periods.",
      call. = FALSE
    )
  }
  if (min(spec$post_years) != spec$treatment_year) {
    stop(
      "The post period must begin in the declared treatment year.",
      call. = FALSE
    )
  }
  training_predictor_count <-
    length(spec$training$predictors) +
    length(spec$training$special_predictors)
  main_predictor_count <-
    length(spec$main$predictors) +
    length(spec$main$special_predictors)
  if (training_predictor_count != main_predictor_count) {
    stop(
      paste(
        "Training and main models must have the same number of predictors",
        "so V can be transferred."
      ),
      call. = FALSE
    )
  }

  .validate_stage_coverage(
    panel,
    spec$training,
    "Training",
    unit_lookup$unit_code
  )
  .validate_stage_coverage(
    panel,
    spec$main,
    "Main",
    unit_lookup$unit_code
  )
  invisible(panel)
}
