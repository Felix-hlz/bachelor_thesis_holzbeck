# Specifications for the SCM_Main analysis: arms, the baseline specification of
# each arm and the variant registry (README §2, §7).
#
# A specification is a plain list and the single source of truth for one run.
# It holds two kinds of fields:
#   - choices: set by the baseline and changed by variants through
#     `modifyList()` deltas (donors, timing, outcome measure, predictors,
#     V selection, estimator settings);
#   - derived fields (`derived_fields`): recomputed from the choices by
#     `complete_specification()` every time (windows, Synth stages, in-time
#     placebo, panel id, output folder). A delta may not set them, so a
#     changed choice can never leave stale windows behind.
#
# The baseline is the ADH (2015) design in two forms (README §2):
#   - averaged (`baseline`): one pre-period average of the outcome plus the
#     ADH covariates, V by ADH cross-validation (training stage, V passed to
#     the main stage through `custom.v`);
#   - full path (`full_path`): every pre-period year of the outcome plus the
#     ADH covariates, V by one-stage fit over the whole pre-period.
# `baseline_specification(arm)` returns the averaged form. Every variant is a
# delta against it, applied after the form's own delta.
#
# The windows of the averaged form are those of the predecessor
# `SCM_Analysis_GCFC/StaLa_Baseline/Code/00_config.R`, so that Milestone 1
# (README §8) reproduces its headline numbers.
#
# This file writes nothing. It reads only Data/Prepared/shock_countries.csv
# (when the `no_shock` variant is built) and Data/Prepared/trade_exposure_wdeu.csv
# (when `spill_trade` is built). Source R/00_setup.R first.

if (!exists("scm_root") || !exists("analysis_seed")) {
  stop("Source R/00_setup.R before R/01_specifications.R.", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Units and dates
# ---------------------------------------------------------------------------

treated_unit <- "DEW_WEST10"

# ADH (2015) donor pool (arm 1).
donor_pool_adh16 <- c(
  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
  "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA"
)
# The ADH donors with complete STAN branch series from 1976 (arm 2).
donor_pool_stan8 <- c("AUS", "AUT", "BEL", "ITA", "NLD", "NOR", "ESP", "USA")
# Direct neighbours of West Germany in the ADH pool (spillover stage B, README §4).
neighbour_donors <- c("AUT", "BEL", "CHE", "DNK", "FRA", "NLD")

reunification_year <- 1990L
post_end_year <- 2002L
# First panel year: the in-time placebo's training stage uses schooling 1965.
panel_start_year <- 1965L

# Treatment date of the `backdate` variant (Abadie 2021), by start year (user
# decision 2026-09-25): 1984 for a 1970 start (arm 1), 1987 for a 1976 start
# (arm 2 and the arm-1 robustness `donors_stan76`).
backdate_years <- c("1970" = 1984L, "1976" = 1987L)

backdate_year <- function(start_year) {
  year <- backdate_years[as.character(start_year)]
  if (is.na(year)) stop("No backdate year for start year ", start_year, ".", call. = FALSE)
  unname(year)
}

# ---------------------------------------------------------------------------
# Arms and outcome measures (README §1, §2.2)
# ---------------------------------------------------------------------------

arms <- list(
  gfcf_total = list(
    arm = "gfcf_total", number = 1L,
    label = "Arm 1: West10 real GFCF, OECD SNA93 donors",
    donor_pool = donor_pool_adh16,
    start_year = 1970L,
    outcomes = "gfcf_total"
  ),
  new_assets_branch = list(
    arm = "new_assets_branch", number = 2L,
    label = "Arm 2: West10 real new fixed assets by branch, OECD STAN donors",
    donor_pool = donor_pool_stan8,
    start_year = 1976L,
    # The total is the sum of the three branches (StaLa 1995 prices are additive).
    outcomes = c("new_assets_total", "agriculture", "producing_industry", "services")
  )
)

#' Arm definition from its id ("gfcf_total", "new_assets_branch") or number (1, 2)
arm_definition <- function(arm) {
  if (is.numeric(arm)) {
    hit <- names(arms)[vapply(arms, function(a) a$number == arm, logical(1L))]
    if (length(hit) != 1L) stop("Unknown arm number: ", arm, call. = FALSE)
    arm <- hit
  }
  if (!is.character(arm) || length(arm) != 1L || !arm %in% names(arms)) {
    stop("Unknown arm: ", paste(arm, collapse = ", "), call. = FALSE)
  }
  arms[[arm]]
}

outcome_measures <- c("volume_index", "nominal_rate")

#' Concept, sources, price basis and scaling of an arm's outcome
#'
#' Metadata only; the loaders (10_/11_) implement it. `volume_index` is the
#' baseline; `nominal_rate` is the appendix variant `rate`.
outcome_definition <- function(arm, measure) {
  a <- arm_definition(arm)
  measure <- match.arg(measure, outcome_measures)
  if (measure == "volume_index") {
    common <- list(
      variable = "investment_index",
      price_basis = "real",
      scaling = "index, own pre-period mean = 100 (normalize_index over normalization_years)"
    )
    specific <- if (a$arm == "gfcf_total") {
      list(concept = "gross fixed capital formation (Bruttoanlageinvestitionen)",
           treated_source = "StaLa BW delivery, ESVG 1995 before Revision 2005, 1995 prices",
           donor_source = "OECD SNA93 Table 1, P51, measure V (constant prices, national base year)")
    } else {
      list(concept = "treated: new fixed assets (Neue Anlagen); donors: GFCF by branch",
           treated_source = "StaLa BW delivery, Neue Anlagen by branch, 1995 prices",
           donor_source = paste("OECD STAN08BIS GFCK (volume, reference year 2000):",
                                "total 0199, agriculture 0105, producing industry 1041 + 4500,",
                                "services 5099"))
    }
  } else {
    common <- list(
      variable = "investment_rate",
      price_basis = "nominal",
      scaling = "percent of nominal GDP, not indexed"
    )
    specific <- if (a$arm == "gfcf_total") {
      list(concept = "nominal GFCF / nominal GDP",
           treated_source = "StaLa BW nominal GFCF over same-vintage StaLa nominal GDP",
           donor_source = "OECD SNA93 Table 1, P51 / C over B1_GE / C")
    } else {
      list(concept = "nominal new fixed assets by branch / nominal total GDP",
           treated_source = "StaLa BW nominal new fixed assets by branch over same-vintage StaLa nominal total GDP",
           donor_source = "OECD STAN08BIS nominal GFCF by branch over OECD SNA93 B1_GE / C")
    }
  }
  c(list(measure = measure), common, specific)
}

# ---------------------------------------------------------------------------
# Predictor windows (ported from StaLa_Baseline, README §8 Milestone 1)
# ---------------------------------------------------------------------------

# Per start year: the training block, the first validation year (the
# validation window, which is also the main-stage predictor window, runs from
# here to the last pre-treatment year), and the in-time placebo. `industry`
# starts in 1971 for the donors. Schooling is observed every five years;
# invest60/70/80 are decade averages stored on the 1980 row, as in ADH.
window_blocks <- list(
  "1970" = list(
    train_years = 1970:1978, train_industry = 1971:1978, train_schooling = c(1970L, 1975L),
    validation_start = 1979L,
    in_time_year = 1980L, in_time_train_years = 1970:1974, in_time_train_industry = 1971:1974
  ),
  "1976" = list(
    train_years = 1976:1981, train_industry = 1976:1981, train_schooling = c(1975L, 1980L),
    validation_start = 1982L,
    in_time_year = 1983L, in_time_train_years = 1976:1978, in_time_train_industry = 1976:1978
  )
)
main_schooling <- c(1980L, 1985L)
in_time_train_schooling <- c(1965L, 1970L)
in_time_main_schooling <- c(1970L, 1975L)

#' A Synth special predictor: list(variable, years, operation)
special <- function(variable, years, op = "mean") list(variable, as.integer(years), op)

format_special <- function(x) {
  paste0(x[[1L]], " [", format_year_set(x[[2L]]), "; ", x[[3L]], "]")
}

covariate_sets <- c("adh", "adh_without_invest", "none")

#' ADH covariates of one stage
#'
#' Regular predictors are averaged over the stage's predictor window by
#' `dataprep()`. The rate variant drops invest60/70/80 (README §2.2).
adh_covariates <- function(set, industry_years, schooling_years, invest_variable) {
  if (set == "none") return(list(regular = character(), special = list()))
  list(
    regular = c("gdp", "trade", "infrate"),
    special = c(
      list(special("industry", industry_years), special("schooling", schooling_years)),
      if (set == "adh") list(special(invest_variable, 1980L))
    )
  )
}

#' Synth stages for one fit window
#'
#' `w` gives the fit years, the training and main predictor windows and the
#' covariate years. The main stage's predictor window doubles as the training
#' stage's validation window (ADH 2015). Under one-stage V there is no training
#' stage and V is chosen by the outcome fit over the whole fit window. The
#' full-path form adds one special predictor per fit year, ahead of the
#' covariates, and keeps the main stage's covariate windows.
synth_stages <- function(spec, w) {
  outcome <- outcome_definition(spec$arm, spec$outcome_measure)$variable
  make_stage <- function(predictor_years, industry_years, schooling_years, invest_variable,
                         optimize_years, v) {
    stage <- adh_covariates(spec$covariates, industry_years, schooling_years, invest_variable)
    if (spec$outcome_predictor == "average") {
      stage$regular <- c(outcome, stage$regular)
    } else if (spec$outcome_predictor == "path") {
      stage$special <- c(lapply(w$fit_years, function(y) special(outcome, y)), stage$special)
    }
    c(stage, list(predictor_years = as.integer(predictor_years),
                  optimize_years = as.integer(optimize_years), v = v))
  }
  main <- make_stage(
    w$main_years, w$main_years, w$main_schooling, w$main_invest, w$fit_years,
    v = switch(
      spec$v_selection,
      cross_validation = "custom.v from the training stage; W matches the predictors, optimize_years only report the loss",
      one_stage = "chosen by the outcome fit over optimize_years (one stage; ADH 2010, ADH 2015 fn. 17)",
      identity = "identity on standardized predictors (penalized SC, authors' code); not chosen"
    )
  )
  if (spec$v_selection != "cross_validation") return(list(main = main))
  training <- make_stage(
    w$train_years, w$train_industry, w$train_schooling, w$train_invest, w$main_years,
    v = "chosen by the outcome fit over optimize_years (the validation window)"
  )
  list(training = training, main = main)
}

# ---------------------------------------------------------------------------
# Baseline and completion
# ---------------------------------------------------------------------------

estimators <- c("synth", "multiout", "psc", "sdid")
forms <- c("averaged", "full_path", "none")
outcome_predictor_types <- c("average", "path", "none")
# "identity" is reserved for penalized SC, whose authors never optimize V.
v_selection_methods <- c("cross_validation", "one_stage", "identity", "none")
# Estimators that use Synth's predictor structure (and V).
predictor_estimators <- c("synth", "psc")

derived_fields <- c(
  "donors", "last_pre_year", "fit_years", "normalization_years", "post_years",
  "anticipation_years_reported", "plot_years", "panel_years", "outcome_definition",
  "stages", "in_time", "panel_id", "output_dir"
)
identity_fields <- c("arm", "variant", "form", "variant_id", "section", "status",
                     "description", "note")

#' The averaged baseline of an arm (README §2), completed
baseline_specification <- function(arm) {
  a <- arm_definition(arm)
  complete_specification(list(
    arm = a$arm,
    variant = "baseline",
    form = "averaged",
    variant_id = "baseline",
    section = "main",
    status = "ready",
    description = variant_registry$baseline$description,
    note = variant_registry$baseline$note,
    estimator = "synth",
    treated_unit = treated_unit,
    donor_pool = a$donor_pool,
    excluded_donors = character(),
    outcomes = a$outcomes,
    outcome_measure = "volume_index",
    start_year = a$start_year,
    # The date entered in the estimation (moved by `backdate`); reunification
    # itself stays `reunification_year`.
    treatment_year = reunification_year,
    # Years right before `treatment_year` left out of the fit and reported
    # separately (`timing_ant89`).
    anticipation_years = integer(),
    post_end = post_end_year,
    outcome_predictor = "average",
    covariates = "adh",
    v_selection = "cross_validation",
    # Replication settings of rep_updated.r for every stage that chooses V; the
    # main stage under custom.v uses Synth defaults.
    optimizer = list(Margin.ipop = 0.005, Sigf.ipop = 7, Bound.ipop = 6),
    inference = list(
      # ADH permutation: post/pre RMSPE ratio over all units.
      placebo_statistic = "post/pre RMSPE ratio, all units",
      # Pre-period MSPE filter (ADH 2010), used only for the spaghetti plots.
      plot_filter_pre_mspe_multiple = 5,
      # Leave-one-out drops each donor with a weight above this value.
      loo_weight_tolerance = 1e-3,
      conformal = TRUE
    ),
    multiout = list(),
    psc = list(),
    seed = analysis_seed
  ))
}

#' Recompute the derived fields of a specification and check its choices
complete_specification <- function(spec) {
  spec[intersect(names(spec), derived_fields)] <- NULL
  a <- arm_definition(spec$arm)
  for (field in c("estimator", "form", "outcome_measure", "outcome_predictor",
                  "covariates", "v_selection")) {
    allowed <- switch(field, estimator = estimators, form = forms,
                      outcome_measure = outcome_measures,
                      outcome_predictor = outcome_predictor_types,
                      covariates = covariate_sets, v_selection = v_selection_methods)
    if (length(spec[[field]]) != 1L || !spec[[field]] %in% allowed) {
      stop(spec$variant_id, ": invalid ", field, " '", paste(spec[[field]], collapse = ","),
           "'.", call. = FALSE)
    }
  }

  # Estimator and predictor structure.
  uses_predictors <- spec$estimator %in% predictor_estimators
  if (uses_predictors) {
    if (spec$v_selection == "none") stop(spec$variant_id, ": Synth needs a V selection.", call. = FALSE)
    if (spec$outcome_predictor == "none" && spec$covariates == "none") {
      stop(spec$variant_id, ": no predictors.", call. = FALSE)
    }
    # V cannot be transferred with the full outcome path (README §2.4).
    if (spec$outcome_predictor == "path" && spec$v_selection == "cross_validation") {
      stop(spec$variant_id, ": the full outcome path requires one-stage V.", call. = FALSE)
    }
    if ((spec$estimator == "psc") != (spec$v_selection == "identity")) {
      stop(spec$variant_id, ": V = identity belongs to penalized SC only, and penalized SC ",
           "uses V = identity.", call. = FALSE)
    }
  } else if (spec$v_selection != "none" || spec$outcome_predictor != "none") {
    stop(spec$variant_id, ": ", spec$estimator, " uses neither V nor Synth predictors.",
         call. = FALSE)
  }
  # The declared form must match the predictor structure, so that no run is
  # labelled with a form it does not use (README §2).
  form_ok <- switch(
    spec$form,
    averaged = spec$outcome_predictor == "average",
    full_path = spec$outcome_predictor == "path" &&
      spec$v_selection %in% c("one_stage", "identity"),
    none = !uses_predictors
  )
  if (!form_ok) {
    stop(spec$variant_id, ": form '", spec$form, "' does not match outcome_predictor '",
         spec$outcome_predictor, "', v_selection '", spec$v_selection, "' and estimator '",
         spec$estimator, "'.", call. = FALSE)
  }
  if (spec$estimator == "multiout") {
    mo <- spec$multiout
    if (!isTRUE(mo$combine_method %in% c("concat", "avg")) || !identical(mo$progfunc, "None") ||
        !isTRUE(mo$scm) || !isTRUE(mo$fixedeff)) {
      stop(spec$variant_id, ": multiout needs combine_method concat/avg, progfunc 'None', ",
           "scm and fixedeff TRUE (README §9, pitfalls 1-2).", call. = FALSE)
    }
  }
  if (!length(spec$outcomes) || !all(spec$outcomes %in% a$outcomes)) {
    stop(spec$variant_id, ": outcomes must be a subset of the arm's outcomes.", call. = FALSE)
  }

  # Donors: the pool may change (donors_stan76); exclusions must name pool members.
  unknown <- setdiff(spec$excluded_donors, spec$donor_pool)
  if (length(unknown)) {
    stop(spec$variant_id, ": excluded donor(s) not in the pool: ",
         paste(unknown, collapse = ", "), call. = FALSE)
  }
  if (!all(spec$donor_pool %in% donor_pool_adh16) || anyDuplicated(spec$donor_pool)) {
    stop(spec$variant_id, ": donor pool must be distinct ADH-16 donors.", call. = FALSE)
  }
  donors <- setdiff(spec$donor_pool, spec$excluded_donors)
  if (length(donors) < 2L) stop(spec$variant_id, ": fewer than two donors.", call. = FALSE)

  # Timing. Anticipation years must sit directly before the treatment date.
  anticipation <- sort(as.integer(spec$anticipation_years))
  treatment_year <- as.integer(spec$treatment_year)
  if (treatment_year > reunification_year) {
    stop(spec$variant_id, ": treatment date after ", reunification_year, ".", call. = FALSE)
  }
  last_pre <- treatment_year - 1L - length(anticipation)
  if (length(anticipation) &&
      !identical(anticipation, seq.int(last_pre + 1L, treatment_year - 1L))) {
    stop(spec$variant_id, ": anticipation years must directly precede the treatment date.",
         call. = FALSE)
  }
  b <- window_blocks[[as.character(spec$start_year)]]
  if (is.null(b)) stop(spec$variant_id, ": no windows for start year ", spec$start_year, call. = FALSE)
  if (last_pre - b$validation_start < 3L || b$in_time_year > last_pre) {
    stop(spec$variant_id, ": pre-period ending ", last_pre, " is too short for the windows.",
         call. = FALSE)
  }
  fit_years <- seq.int(spec$start_year, last_pre)

  spec$donors <- donors
  spec$last_pre_year <- last_pre
  spec$fit_years <- fit_years
  spec$normalization_years <- if (spec$outcome_measure == "volume_index") fit_years else integer()
  spec$post_years <- seq.int(treatment_year, spec$post_end)
  spec$anticipation_years_reported <- anticipation
  spec$plot_years <- seq.int(spec$start_year, spec$post_end)
  spec$panel_years <- seq.int(panel_start_year, spec$post_end)
  spec$outcome_definition <- outcome_definition(spec$arm, spec$outcome_measure)

  # In-time placebo: intervention moved to about the middle of the pre-period;
  # nothing after the last pre-treatment year enters. The index is normalized
  # over the placebo's own fit years, not the full pre-period: with the full
  # pre-period, treated and synthetic series would both average exactly 100
  # there (the weights sum to 1), so the mean placebo gap after the placebo
  # date would mechanically equal minus the mean gap before it.
  in_time_fit <- seq.int(spec$start_year, b$in_time_year - 1L)
  in_time_main <- seq.int(max(b$in_time_train_years) + 1L, b$in_time_year - 1L)
  in_time_normalization <- if (spec$outcome_measure == "volume_index") in_time_fit else integer()
  spec$in_time <- list(
    treatment_year = b$in_time_year,
    last_pre_year = b$in_time_year - 1L,
    fit_years = in_time_fit,
    normalization_years = in_time_normalization,
    post_years = seq.int(b$in_time_year, last_pre),
    plot_years = seq.int(spec$start_year, last_pre),
    panel_id = panel_id(spec$arm, spec$outcome_measure, in_time_normalization)
  )

  if (uses_predictors) {
    main_years <- seq.int(b$validation_start, last_pre)
    spec$stages <- synth_stages(spec, list(
      fit_years = fit_years,
      train_years = b$train_years, train_industry = b$train_industry,
      train_schooling = b$train_schooling, train_invest = "invest70",
      main_years = main_years, main_schooling = main_schooling, main_invest = "invest80"
    ))
    spec$in_time$stages <- synth_stages(spec, list(
      fit_years = in_time_fit,
      train_years = b$in_time_train_years, train_industry = b$in_time_train_industry,
      train_schooling = in_time_train_schooling, train_invest = "invest60",
      main_years = in_time_main, main_schooling = in_time_main_schooling, main_invest = "invest70"
    ))
    check_stage_windows(spec$stages, fit_years, spec$variant_id)
    check_stage_windows(spec$in_time$stages, in_time_fit, paste(spec$variant_id, "in-time"))
  }

  spec$panel_id <- panel_id(spec$arm, spec$outcome_measure, spec$normalization_years)
  spec$output_dir <- file.path(spec$arm, spec$variant_id)
  spec
}

#' Id of the prepared panel: arm, outcome measure and normalization window
#'
#' An index panel exists once per normalization window, e.g.
#' "gfcf_total_index_1970-1989" for the arm-1 baseline and
#' "gfcf_total_index_1970-1979" for its in-time placebo.
panel_id <- function(arm, outcome_measure, normalization_years) {
  paste(c(
    arm,
    if (outcome_measure == "volume_index") c("index", format_year_set(normalization_years)) else "rate"
  ), collapse = "_")
}

#' Predictor and loss windows lie inside the fit window
#'
#' Schooling and invest60/70/80 are exempt: they are fixed observation points
#' taken as in ADH, not windows of the fit.
check_stage_windows <- function(stages, fit_years, label) {
  exempt <- c("schooling", "invest60", "invest70", "invest80")
  for (name in names(stages)) {
    s <- stages[[name]]
    years <- c(s$optimize_years,
               if (length(s$regular)) s$predictor_years,
               unlist(lapply(s$special, function(x) if (!x[[1L]] %in% exempt) x[[2L]])))
    if (!all(years %in% fit_years)) {
      stop(label, ", ", name, " stage: windows reach outside ", format_year_set(fit_years), ".",
           call. = FALSE)
    }
  }
  if (!is.null(stages$training) &&
      !identical(stages$training$optimize_years, stages$main$predictor_years)) {
    stop(label, ": the validation window must equal the main predictor window.", call. = FALSE)
  }
  invisible(TRUE)
}

# ---------------------------------------------------------------------------
# Variant registry (README §2.1, §2.2)
# ---------------------------------------------------------------------------

# Deltas applied for each form before the variant's own delta.
form_deltas <- list(
  averaged = list(outcome_predictor = "average"),
  full_path = list(outcome_predictor = "path", v_selection = "one_stage"),
  none = list(outcome_predictor = "none", covariates = "none", v_selection = "none")
)

#' Donors of `pool` in the shock-country list (README §5)
#'
#' Reads the list written by R/15_shock_countries.R (IMF systemic crisis
#' reaching 1990-2002 with output loss above 10%). The resolved codes enter the
#' specification, so a changed list changes the specification hash.
shock_donors <- function(pool) {
  path <- file.path(scm_root, "Data", "Prepared", "shock_countries.csv")
  if (!file.exists(path)) {
    stop("Missing ", path, ". Run R/15_shock_countries.R first.", call. = FALSE)
  }
  shock <- utils::read.csv(path)
  require_columns(shock, c("iso3_adh16", "adh16_donor"), "shock_countries.csv")
  codes <- shock$iso3_adh16[shock$adh16_donor %in% TRUE]
  if (anyNA(codes) || !all(codes %in% donor_pool_adh16)) {
    stop("shock_countries.csv: invalid ADH-16 codes.", call. = FALSE)
  }
  intersect(pool, codes)
}

#' Donors of `pool` that are trade-exposed to West Germany (README §4)
#'
#' Reads the table written by R/16_trade_exposure.R: (exports to + imports from
#' West Germany) / donor GDP, mean over 1985-1989, at or above 10 percent. The
#' resolved codes enter the specification, so a changed table changes the
#' specification hash.
trade_exposed_donors <- function(pool) {
  path <- file.path(scm_root, "Data", "Prepared", "trade_exposure_wdeu.csv")
  if (!file.exists(path)) {
    stop("Missing ", path, ". Run R/16_trade_exposure.R first.", call. = FALSE)
  }
  exposure <- utils::read.csv(path)
  require_columns(exposure, c("donor", "trade_exposed"), "trade_exposure_wdeu.csv")
  if (!setequal(exposure$donor, donor_pool_adh16) || anyDuplicated(exposure$donor) ||
      !is.logical(exposure$trade_exposed) || anyNA(exposure$trade_exposed)) {
    stop("trade_exposure_wdeu.csv: expected one row per ADH-16 donor with a logical ",
         "`trade_exposed` flag.", call. = FALSE)
  }
  intersect(pool, exposure$donor[exposure$trade_exposed])
}

#' Multiple-outcome SCM delta (Sun, Ben-Michael and Feller 2025; README §3, §9)
multiout_delta <- function(combine_method) {
  function(a) {
    if (a$arm == "gfcf_total") {
      outcomes <- "gfcf_total"
      auxiliary <- c("gdp", "infrate", "trade")
    } else {
      outcomes <- c("agriculture", "producing_industry", "services")
      auxiliary <- character()
    }
    list(
      estimator = "multiout",
      outcomes = outcomes,
      multiout = list(
        combine_method = combine_method,
        # Pure MO-SCM, not the package default ridge augmentation (pitfall 1).
        progfunc = "None",
        scm = TRUE,
        # De-meaned estimators as in Sun et al. eq. (1) (pitfall 2).
        fixedeff = TRUE,
        # Annual ADH series, 1970-1989; post values not reported (pitfall 5).
        auxiliary_outcomes = auxiliary,
        reported_outcomes = outcomes
      )
    )
  }
}

#' One registry entry
#'
#' `section` and `status` may be named by arm. Status: "ready" (fully
#' specified), "open" (a design choice awaits the user), "optional" (only if
#' time and space allow), "conditional" (runs only if its trigger holds),
#' "todo" (cannot be built yet). `delta(a)` receives the arm definition.
variant_entry <- function(arms, section, forms, description, delta = function(a) list(),
                          status = "ready", note = "") {
  list(arms = arms, section = section, forms = forms, description = description,
       delta = delta, status = status, note = note)
}

both_arms <- names(arms)
synth_forms <- c("averaged", "full_path")

variant_registry <- list(
  # --- Main text (README §2.1) ---
  baseline = variant_entry(
    both_arms, "main", synth_forms,
    paste("ADH (2015) design. Averaged form: one pre-period outcome average plus ADH",
          "covariates, V by ADH cross-validation. Full-path form: every pre-period outcome",
          "year plus ADH covariates, V by one-stage fit"),
    note = "full_path: report the V shares (Kaul et al. 2022); footnote README §2.4"
  ),
  v_onestage = variant_entry(
    both_arms, "main", "averaged",
    "averaged form with V by fit over the whole pre-period (ADH 2015 fn. 17)",
    delta = function(a) list(v_selection = "one_stage"),
    note = "not run on the full-path form, where it equals full_path"
  ),
  no_shock = variant_entry(
    both_arms, "main", synth_forms,
    "shock-country donors excluded (README §5)",
    delta = function(a) list(excluded_donors = shock_donors(a$donor_pool)),
    note = "arm 2: no STAN-8 donor qualifies, so the variant equals the baseline"
  ),
  donors_stan76 = variant_entry(
    "gfcf_total", "main", synth_forms,
    "GFCF against the STAN-8 donors from 1976 (bridge between the arms)",
    delta = function(a) list(donor_pool = donor_pool_stan8, start_year = 1976L)
  ),
  timing_ant89 = variant_entry(
    both_arms, "main", synth_forms,
    "1989 treated as anticipation year (pre-period and normalization end 1988)",
    delta = function(a) list(anticipation_years = 1989L)
  ),
  backdate = variant_entry(
    both_arms, "main", synth_forms,
    "treatment date moved back (Abadie 2021): 1984 with start 1970, 1987 with start 1976",
    delta = function(a) list(treatment_year = backdate_year(a$start_year))
  ),
  no_aut = variant_entry(
    both_arms, "main", synth_forms,
    "Austria excluded (main spillover candidate)",
    delta = function(a) list(excluded_donors = "AUT"),
    note = "arm 2: coincides with the leave-one-out run without AUT"
  ),
  spill_neighbours = variant_entry(
    "gfcf_total", "main", synth_forms,
    "spillover stage B: all direct neighbours excluded (AUT, BEL, CHE, DNK, FRA, NLD)",
    delta = function(a) list(excluded_donors = intersect(a$donor_pool, neighbour_donors))
  ),
  spill_trade = variant_entry(
    both_arms, "main", synth_forms,
    paste("spillover trade rule: donors with merchandise trade with West Germany",
          ">= 10% of donor GDP (mean 1985-1989) excluded (README §4)"),
    delta = function(a) list(excluded_donors = trade_exposed_donors(a$donor_pool)),
    note = "arm 1 drops AUT, BEL, CHE, NLD; arm 2 drops AUT, BEL, NLD (5 donors left); DNK borderline"
  ),
  mo_concat = variant_entry(
    both_arms, c(gfcf_total = "appendix", new_assets_branch = "main"), "none",
    "multiple-outcome SCM, concatenated objective (augsynth_multiout)",
    delta = multiout_delta("concat")
  ),
  mo_avg = variant_entry(
    both_arms, c(gfcf_total = "appendix", new_assets_branch = "main"), "none",
    "multiple-outcome SCM, averaged objective (augsynth_multiout)",
    delta = multiout_delta("avg")
  ),
  # --- Appendix (README §2.2) ---
  rate = variant_entry(
    both_arms, "appendix", "averaged",
    "nominal investment / nominal GDP; invest60/70/80 dropped as predictors",
    delta = function(a) list(outcome_measure = "nominal_rate", covariates = "adh_without_invest"),
    # Averaged form only (user decision 2026-09-25, "for now"): the variant
    # changes the outcome measure, not the design, and is compared with the
    # averaged baseline. For a full-path run as well, set the forms to
    # `synth_forms` (README §2).
    note = "averaged form only (user decision 2026-09-25); full path can be added via synth_forms"
  ),
  # Penalized SC follows the authors' code (Abadie and L'Hour 2021; pensynth,
  # SOURCES.md §4.4; README §9 pitfall 12). User decisions 2026-09-25:
  #   - full-path form: the paper's application and the authors' aggregate
  #     example match every pre-treatment outcome value as a separate
  #     predictor, never an average;
  #   - V = identity on standardized predictors; with one treated unit the
  #     paper's "SD among the treated" is replaced by the SD across all units;
  #   - lambda by leave-one-out over the controls, as in the paper.
  psc = variant_entry(
    both_arms, "appendix", "full_path",
    "penalized SC (Abadie and L'Hour 2021), authors' code; full outcome path plus ADH covariates",
    delta = function(a) list(
      estimator = "psc",
      v_selection = "identity",
      psc = list(
        # Each predictor divided by its SD across the treated unit and the
        # donors, without centring (as Synth::synth scales predictors). Computed
        # once on the full sample, as the paper scales once before its
        # leave-one-out.
        standardization = "sd_all_units",
        # The paper's grid (examples/EXB_Lalonde.R).
        lambda_grid = c(0, 0.00001, 0.01, 0.1, 0.15, seq(0.25, 5, 0.1)),
        # Each donor in turn plays the treated unit and gets a penalized
        # synthetic control from the other donors (the treated unit excluded).
        # Its placebo effects are its gaps over the run's post years; they are
        # pooled over donors and years. All donors enter: the paper's restriction
        # to about 170 matched controls only limited computing time.
        lambda_selection = "leave_one_out_donors",
        # Primary: RMSE-optimal lambda; the bias-optimal lambda (smallest
        # absolute mean placebo effect) is reported as well. Ties: the smallest
        # lambda, as in the paper.
        lambda_criterion = "rmse",
        lambda_report_also = "bias",
        lambda_ties = "smallest",
        # wsoll1.R with LowRankQP (method "LU"); TZero() zeroes weights below
        # this tolerance and rescales.
        solver = "LowRankQP",
        weight_tolerance = 1e-6
      )
    ),
    status = c(gfcf_total = "ready", new_assets_branch = "optional"),
    # Transfer choices for one aggregate treated unit, confirmed by the user
    # 2026-09-25: gaps pooled over donors and post years; all donors in the
    # leave-one-out; lambda re-selected by the same rule in every placebo and
    # leave-one-out run (the paper's permutation test holds lambda fixed).
    note = paste("lambda re-selected by the same rule in every placebo and LOO run",
                 "(user decision 2026-09-25); README §9 pitfall 12")
  ),
  sdid = variant_entry(
    both_arms, "appendix", "none",
    "synthetic DiD (synthdid); report the time weights",
    delta = function(a) list(estimator = "sdid"),
    status = "optional"
  ),
  outcome_only = variant_entry(
    "gfcf_total", "appendix", "full_path",
    "full outcome path without covariates",
    delta = function(a) list(covariates = "none"),
    status = "conditional",
    note = "only if full_path puts non-negligible V weight on the covariates"
  )
)

# ---------------------------------------------------------------------------
# Building specifications
# ---------------------------------------------------------------------------

per_arm <- function(x, arm) if (length(x) > 1L || !is.null(names(x))) unname(x[[arm]]) else x

#' Variant id: the variant name, with "_full_path" for the full-path form of
#' variants that run on both forms. The baseline's forms are `baseline` and
#' `full_path`.
variant_id <- function(variant, form) {
  entry <- variant_registry[[variant]]
  if (variant == "baseline") return(if (form == "full_path") "full_path" else "baseline")
  if (length(entry$forms) > 1L && form == "full_path") paste0(variant, "_full_path") else variant
}

#' Completed specification of one variant in one form
#'
#' `form` defaults to the variant's first form. A "todo" variant stops.
variant_specification <- function(arm, variant, form = NULL) {
  a <- arm_definition(arm)
  entry <- variant_registry[[variant]]
  if (is.null(entry)) stop("Unknown variant: ", variant, call. = FALSE)
  if (!a$arm %in% entry$arms) stop(variant, " is not defined for arm ", a$arm, ".", call. = FALSE)
  if (is.null(form)) form <- entry$forms[[1L]]
  if (!form %in% entry$forms) stop(variant, " has no form '", form, "'.", call. = FALSE)
  status <- per_arm(entry$status, a$arm)
  if (status == "todo") stop(variant, " cannot be built yet (status todo).", call. = FALSE)

  delta <- entry$delta(a)
  reserved <- intersect(names(delta), c(derived_fields, identity_fields))
  if (length(reserved)) {
    stop(variant, ": a delta may not set ", paste(reserved, collapse = ", "), ".", call. = FALSE)
  }
  spec <- modifyList(baseline_specification(a$arm), form_deltas[[form]])
  spec <- modifyList(spec, delta)
  spec$variant <- variant
  spec$form <- form
  spec$variant_id <- variant_id(variant, form)
  spec$section <- per_arm(entry$section, a$arm)
  spec$status <- status
  spec$description <- entry$description
  spec$note <- entry$note
  complete_specification(spec)
}

#' All specifications of an arm, named by variant id
#'
#' Filters by section and status; the default builds what is ready to run.
arm_specifications <- function(arm, sections = c("main", "appendix"), statuses = "ready") {
  a <- arm_definition(arm)
  specs <- list()
  for (variant in names(variant_registry)) {
    entry <- variant_registry[[variant]]
    if (!a$arm %in% entry$arms) next
    if (!per_arm(entry$section, a$arm) %in% sections) next
    if (!per_arm(entry$status, a$arm) %in% statuses) next
    for (form in entry$forms) {
      spec <- variant_specification(a$arm, variant, form)
      specs[[spec$variant_id]] <- spec
    }
  }
  specs
}

#' Overview of the registry: one row per arm, variant and form
variant_table <- function() {
  rows <- list()
  for (variant in names(variant_registry)) {
    entry <- variant_registry[[variant]]
    for (arm in entry$arms) {
      for (form in entry$forms) {
        rows[[length(rows) + 1L]] <- data.frame(
          arm = arm, variant = variant, form = form, variant_id = variant_id(variant, form),
          section = per_arm(entry$section, arm), status = per_arm(entry$status, arm),
          description = entry$description, note = entry$note
        )
      }
    }
  }
  out <- do.call(rbind, rows)
  assert_unique_keys(out, c("arm", "variant_id"), "variant_table")
  out
}

# ---------------------------------------------------------------------------
# Derived run specifications (used by inference and falsification)
# ---------------------------------------------------------------------------

#' The in-time placebo of a specification
#'
#' The intervention date, last pre-treatment year, fit and post windows, Synth
#' stages and the normalization window move; the index panel is therefore the
#' placebo's own (`panel_id`), normalized over its fit years (see
#' `complete_specification()`). The result is a run specification and is not
#' passed through `complete_specification()` again.
in_time_specification <- function(spec) {
  p <- spec$in_time
  spec$run_type <- "placebo_time"
  spec$treatment_year <- p$treatment_year
  spec$last_pre_year <- p$last_pre_year
  spec$normalization_years <- p$normalization_years
  spec$panel_id <- p$panel_id
  spec$fit_years <- p$fit_years
  spec$post_years <- p$post_years
  spec$plot_years <- p$plot_years
  spec$anticipation_years_reported <- integer()
  if (!is.null(p$stages)) spec$stages <- p$stages
  spec$in_time <- NULL
  spec
}

#' A specification with additional donors excluded (leave-one-out)
without_donors <- function(spec, donors) {
  spec$excluded_donors <- union(spec$excluded_donors, donors)
  complete_specification(spec)
}

# ---------------------------------------------------------------------------
# Record
# ---------------------------------------------------------------------------

#' Flatten a specification to a two-column table (written next to outputs)
specification_table <- function(spec) {
  flatten <- function(x, prefix) {
    if (is.list(x) && length(x) == 3L && is.null(names(x)) && is.character(x[[1L]]) &&
        is.integer(x[[2L]])) {
      return(stats::setNames(format_special(x), prefix))
    }
    if (is.list(x)) {
      if (identical(names(x), NULL) && length(x) && all(vapply(x, is.list, logical(1L)))) {
        return(stats::setNames(paste(vapply(x, format_special, character(1L)), collapse = "; "),
                               prefix))
      }
      parts <- lapply(names(x), function(n) flatten(x[[n]], if (nzchar(prefix)) paste(prefix, n, sep = ".") else n))
      return(unlist(parts))
    }
    value <- if (is.integer(x) && length(x) > 1L) format_year_set(x) else paste(x, collapse = ",")
    stats::setNames(value, prefix)
  }
  flat <- flatten(spec, "")
  data.frame(setting = names(flat), value = unname(flat))
}
