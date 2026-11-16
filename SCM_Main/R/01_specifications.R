# Specifications of the SCM_Main analysis: arms, the base specification and
# the variant registry (README §2, §7).
#
# A specification is a plain list and the single source of truth for one run.
# Its choices (donors, timing, outcome measure, predictors, estimator) are set
# by the base specification and changed by variants through `modifyList()`
# deltas; its derived fields (windows, Synth stages, in-time placebo, panel
# id, output folder) are recomputed from the choices by
# `complete_specification()`. Estimator selection, robustness variants and
# the multiple-outcome designs are described in README §2.
#
# This file writes nothing. It reads Data/Prepared/trade_exposure_wdeu.csv
# (when `spill_trade` is built) and Output/[vintage_rev2005/]selection/
# selection.csv (when a variant is built on the selected candidate).
# Source R/00_setup.R first.


# ---------------------------------------------------------------------------
# Units, dates and treated vintage
# ---------------------------------------------------------------------------

treated_unit <- "DEW_WEST10"
# ADH (2015) donor pool (arm 1).
donor_pool_adh16 <- c(
  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
  "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA"
)
# The ADH donors with complete STAN branch series from 1976 (arm 2).
donor_pool_stan8 <- c("AUS", "AUT", "BEL", "ITA", "NLD", "NOR", "ESP", "USA")
reunification_year <- 1990L
# First treated year: 1989, the year the Wall fell (in November); the
# pre-period ends in 1988. `timing_1990` keeps the ADH date.
first_treated_year <- 1989L

# Treated vintage, set by the environment variable SCM_TREATED_VINTAGE:
#   - "stala" (default): StaLa BW delivery, ESVG 1995 before Revision 2005,
#     1995 prices, 1970-2002 (10_ `build_stala_series()`);
#   - "rev2005": VGRdL Revision 2005, chain-linked volumes, 1970-2008
#     (10_ `build_rev2005_series()`).
# Only the West10 series change; donors, covariates, interest rates and trade
# shares are shared. A "rev2005" run reads and writes its own prepared files
# and outputs (`prepared_root()`, `output_root()`).
treated_vintages <- c("stala", "rev2005")
treated_vintage <- Sys.getenv("SCM_TREATED_VINTAGE", unset = "stala")
if (!treated_vintage %in% treated_vintages) {
  stop("SCM_TREATED_VINTAGE must be one of ", paste(treated_vintages, collapse = ", "), ".",
       call. = FALSE)
}
# Last post-treatment year: 2002 with StaLa, whose series end there; 2006
# with Revision 2005, the last year with STAN data for all eight arm-2 donors
# (Australia ends in 2006), which also keeps the 2007-2008 financial crises
# out of the post-period.
post_end_year <- if (treated_vintage == "rev2005") 2006L else 2002L
# Shorter reporting window of the Revision-2005 run (40_ `tab_windows`):
# 1989-2002, the StaLa post-period. NA in the StaLa run.
report_sub_end_year <- if (treated_vintage == "rev2005") 2002L else NA_integer_
# West10's arm-1 series: GFCF (StaLa) or total new fixed assets (Revision
# 2005 has no West10 GFCF before 1991). Used in labels and notes.
arm1_treated_concept <- if (treated_vintage == "rev2005") "new fixed assets" else "GFCF"
# First panel year of the covariates (ADH schooling is observed every five
# years from 1960).
panel_start_year <- 1965L
# Treatment date of the `backdate` variant (Abadie 2021): 1984, the first
# validation year of the estimator selection's holdout, so backdating and
# holdout are one exercise (fit 1970-1983 or 1976-1983).
backdate_year <- 1984L

# ---------------------------------------------------------------------------
# Arms and outcome measures (README §1, §2.2)
# ---------------------------------------------------------------------------

arms <- list(
  gfcf_total = list(
    arm = "gfcf_total", number = 1L,
    label = if (treated_vintage == "rev2005") {
      "Arm 1: West10 real new fixed assets (donors: GFCF), OECD SNA93 donors"
    } else {
      "Arm 1: West10 real GFCF, OECD SNA93 donors"
    },
    donor_pool = donor_pool_adh16,
    start_year = 1970L,
    outcomes = "gfcf_total"
  ),
  new_assets_branch = list(
    arm = "new_assets_branch", number = 2L,
    label = "Arm 2: West10 real new fixed assets by branch, OECD STAN donors",
    donor_pool = donor_pool_stan8,
    start_year = 1976L,
    # The total is the sum of the three branches.
    outcomes = c("new_assets_total", "agriculture", "producing_industry", "services")
  )
)

arm_definition <- function(arm) {
  if (!arm %in% names(arms)) stop("Unknown arm: ", arm, call. = FALSE)
  arms[[arm]]
}

# The volume index is on the log scale: L = 100 * ln(I / 100), with I each
# unit's index (mean over `normalization_years` = 100; 00_ `log_index()`), as
# in Born et al. (2019). Gaps are in log points; in % of the synthetic control
# they are 100 * (exp(gap / 100) - 1). The nominal rate is not logged.
index_scale <- "log"
index_unit <- "log points"

#' Gap in percent of the synthetic control, year by year: on the log scale
#' 100 * (exp(gap / 100) - 1), on the level scale (the rate) 100 * gap / synthetic
relative_gap_percent <- function(gap, synthetic, scale) {
  if (scale == "log") 100 * (exp(gap / 100) - 1) else 100 * gap / synthetic
}

#' Concept, sources, price basis and scaling of an arm's outcome (metadata;
#' the loaders 10_/11_ implement it)
outcome_definition <- function(arm, measure) {
  a <- arm_definition(arm)
  rev <- treated_vintage == "rev2005"
  if (measure == "volume_index") {
    common <- list(
      variable = "investment_index",
      price_basis = "real",
      scale = index_scale,
      scaling = paste("log index, 100 * ln(index / 100), index = each unit's own mean over",
                      "normalization_years = 100 (base specification 1976-1978;",
                      "normalize_index, log_index)")
    )
    specific <- if (a$arm == "gfcf_total") {
      list(concept = if (rev) {
             "treated: total new fixed assets (Neue Anlagen); donors: GFCF"
           } else {
             "gross fixed capital formation (Bruttoanlageinvestitionen)"
           },
           treated_source = if (rev) {
             paste("VGRdL Revision 2005, total new fixed assets, chain-linked (r3b1 16.1",
                   "1970-1991, r1b3 6.1 from 1992; 10_ build_rev2005_series())")
           } else {
             "StaLa BW delivery, ESVG 1995 before Revision 2005, 1995 prices"
           },
           donor_source = "OECD SNA93 Table 1, P51, measure V (constant prices, national base year)")
    } else {
      list(concept = "treated: new fixed assets (Neue Anlagen); donors: GFCF by branch",
           treated_source = if (rev) {
             paste("VGRdL Revision 2005, Neue Anlagen by branch, chain-linked (r3b1 16.k",
                   "1970-1991, r1b3 6.k from 1992)")
           } else {
             "StaLa BW delivery, Neue Anlagen by branch, 1995 prices"
           },
           donor_source = paste("OECD STAN08BIS GFCK (volume, reference year 2000):",
                                "total 0199, agriculture 0105, producing industry 1041 + 4500,",
                                "services 5099"))
    }
  } else {
    common <- list(
      variable = "investment_rate",
      price_basis = "nominal",
      scale = "level",
      scaling = "percent of nominal GDP, not indexed"
    )
    specific <- if (a$arm == "gfcf_total") {
      list(concept = if (rev) {
             "treated: nominal total new fixed assets / nominal GDP; donors: nominal GFCF / nominal GDP"
           } else {
             "nominal GFCF / nominal GDP"
           },
           treated_source = if (rev) {
             paste("VGRdL Revision 2005 nominal total new fixed assets (r3b1 15.1, r1b3 2.1)",
                   "over Revision-2005 nominal GDP")
           } else {
             "StaLa BW nominal GFCF over same-vintage StaLa nominal GDP"
           },
           donor_source = "OECD SNA93 Table 1, P51 / C over B1_GE / C")
    } else {
      list(concept = "nominal new fixed assets by branch / nominal total GDP",
           treated_source = if (rev) {
             paste("VGRdL Revision 2005 nominal new fixed assets by branch over Revision-2005",
                   "nominal total GDP")
           } else {
             "StaLa BW nominal new fixed assets by branch over same-vintage StaLa nominal total GDP"
           },
           donor_source = "OECD STAN08BIS nominal GFCF by branch over OECD SNA93 B1_GE / C")
    }
  }
  c(list(measure = measure), common, specific)
}

#' Unit of a specification's gaps, for tables and axis labels
gap_unit <- function(spec) {
  if (spec$outcome_measure == "volume_index") {
    sprintf("log points (100 x ln(index / 100), index %s = 100)",
            format_year_set(spec$normalization_years))
  } else {
    "percentage points of nominal GDP"
  }
}

# ---------------------------------------------------------------------------
# Predictor windows
# ---------------------------------------------------------------------------

# Per start year: the covariates are averaged over the last 8 (start 1970) /
# 6 (start 1976) pre-treatment years (1981-1988 / 1983-1988 at the base date;
# the window moves with the treatment date), and the in-time placebo date
# (fit 1970-1979 / 1976-1982).
window_blocks <- list(
  "1970" = list(covariate_years = 8L, in_time_year = 1980L),
  "1976" = list(covariate_years = 6L, in_time_year = 1983L)
)

covariate_window <- function(last_pre, start_year, n) {
  seq.int(max(start_year, last_pre - n + 1L), last_pre)
}

#' Schooling points: the last two five-yearly observations before the stage's
#' last predictor year (ADH's rule in rep_updated.r; base date: 1980, 1985)
schooling_points <- function(last) utils::tail(seq.int(1960L, last - 1L, by = 5L), 2L)

#' A Synth special predictor: list(variable, years, operation)
special <- function(variable, years, op = "mean") list(variable, as.integer(years), op)

format_special <- function(x) {
  paste0(x[[1L]], " [", format_year_set(x[[2L]]), "; ", x[[3L]], "]")
}

# Covariate sets: "investment" (ADH's gdp, trade, infrate, industry and
# schooling, the nominal GFCF share of GDP `gfcf_share` in place of ADH's
# invest60/70/80, the real long-term interest rate and real GDP growth);
# "investment_without_invest" drops `gfcf_share` (variant `rate`, whose
# outcome it would equal).
covariate_base_set <- "investment"
investment_covariates <- c("real_long_rate", "real_gdp_growth")
# Years in which the investment covariates exist for every unit: Greece's
# long-term rate starts in 1973, real GDP growth in 1971; the prepared inputs
# end in 1988. Windows are clipped to these years (the arm-1 in-time placebo,
# `timing_1990`).
covariate_available_years <- list(
  real_long_rate = 1973:1988,
  real_gdp_growth = 1971:1988
)

#' Covariates of one stage whose predictor window is `years`: gdp, trade,
#' infrate and gfcf_share averaged by dataprep(), industry from 1971,
#' schooling at `schooling_points()`, the investment covariates over the
#' window clipped to their available years
stage_covariates <- function(set, years) {
  clipped <- function(v) special(v, intersect(as.integer(years), covariate_available_years[[v]]))
  list(
    regular = c("gdp", "trade", "infrate", if (set == covariate_base_set) "gfcf_share"),
    special = c(list(special("industry", years[years >= 1971L]),
                     special("schooling", schooling_points(max(years)))),
                lapply(investment_covariates, clipped))
  )
}

#' Output folder of the run, relative to Output/ (none for StaLa)
output_root <- function() {
  if (treated_vintage != "stala") paste0("vintage_", treated_vintage) else character()
}

#' Folder of the vintage's own panels, relative to Data/Prepared/ (none for
#' StaLa); trade shares and interest rates are shared
prepared_root <- function() {
  if (treated_vintage == "stala") character() else paste0("vintage_", treated_vintage)
}

prepared_file <- function(...) {
  do.call(file.path, as.list(c(scm_root, "Data", "Prepared", prepared_root(), ...)))
}

#' Post-period label of the run, e.g. "1989-2002"
post_period_label <- function(sep = "-") paste0(first_treated_year, sep, post_end_year)

#' Robustness-table column with every fit's mean gap over the post-period
mean_gap_column <- function() paste0("mean_gap_", post_period_label("_"))

#' Years and label of the shorter reporting window (`report_sub_end_year`)
sub_period_years <- function() {
  if (is.na(report_sub_end_year)) integer() else seq.int(first_treated_year, report_sub_end_year)
}
sub_period_label <- function(sep = "-") paste0(first_treated_year, sep, report_sub_end_year)

#' Relative path of an output folder of the run (Output/selection, Output/summary)
output_rel <- function(...) do.call(file.path, as.list(c("Output", output_root(), ...)))

#' The `k` five-year outcome blocks of the `blocks` form
#'
#' Counted back from the last fit year, most recent first, the oldest
#' truncated at the first fit year. A block equal to the normalization base
#' is dropped: it is about 0 for every unit on the log scale and carries no
#' information (only `donors_stan76` on `blocks3`).
outcome_block_windows <- function(fit_years, k, normalization_years = integer()) {
  last <- max(fit_years)
  first <- min(fit_years)
  blocks <- lapply(seq_len(k), function(i) {
    hi <- last - (i - 1L) * 5L
    if (hi < first) integer() else seq.int(max(first, hi - 4L), hi)
  })
  Filter(function(b) length(b) && !(length(normalization_years) &&
                                       setequal(b, normalization_years)), blocks)
}

#' Synth stage for one fit window
#'
#' `w`: fit years, covariate window and normalization years. The outcome
#' enters as one special predictor per fit year ("path") or as the blocks of
#' `outcome_block_windows()` ("blocks"), ahead of the covariates. V is chosen
#' by the outcome fit over the fit window (`one_stage`) or not at all
#' (`direct`).
synth_stages <- function(spec, w) {
  outcome <- outcome_definition(spec$arm, spec$outcome_measure)$variable
  stage <- stage_covariates(spec$covariates, w$main_years)
  outcome_windows <- if (spec$outcome_predictor == "path") {
    as.list(w$fit_years)
  } else {
    outcome_block_windows(w$fit_years, spec$outcome_blocks, w$normalization_years)
  }
  stage$special <- c(lapply(outcome_windows, function(y) special(outcome, y)), stage$special)
  v <- switch(
    spec$v_selection,
    one_stage = "chosen by the outcome fit over optimize_years (one stage; ADH 2010, ADH 2015 fn. 17)",
    direct = paste("none: W minimizes the outcome MSPE over optimize_years directly",
                   "(Kaul et al. 2022); covariates enter the balance table only")
  )
  list(main = c(stage, list(predictor_years = as.integer(w$main_years),
                            optimize_years = as.integer(w$fit_years), v = v)))
}

# ---------------------------------------------------------------------------
# Base specification and completion
# ---------------------------------------------------------------------------

# Estimator selection (Kaul et al. 2022, §6; 35_): candidates fitted on the
# years before `selection_cutoff`, validated on 1984-1988.
selection_cutoff <- 1984L
selection_candidates <- list(
  gfcf_total = c("full_path", "blocks1", "blocks2", "blocks3"),
  new_assets_branch = c("full_path", "blocks1")
)
candidates_of <- function(arm) selection_candidates[[arm]]
selection_rel <- function(...) output_rel("selection", ...)
# Arm 1 has a complement: one extra full run on the selection's runner-up.
complement_arms <- "gfcf_total"
# Arm 2 selects on its total; the selected estimator is applied to the branches.
selection_outcome <- c(gfcf_total = "gfcf_total", new_assets_branch = "new_assets_total")
# Candidates within 1% of the smallest validation RMSPE are tied; among tied
# candidates direct weights are preferred, then the first listed (35_).
selection_tie_tolerance <- 0.01

derived_fields <- c(
  "donors", "last_pre_year", "fit_years", "normalization_years", "post_years",
  "plot_years", "panel_years", "outcome_definition", "stages", "in_time", "panel_id",
  "output_dir", "v_search"
)

#' The base specification of an arm: the full-path design (README §2)
base_specification <- function(arm) {
  a <- arm_definition(arm)
  complete_specification(list(
    arm = a$arm,
    variant = "full_path",
    form = "full_path",
    variant_id = "full_path",
    checks = "full",
    estimator = "synth",
    treated_unit = treated_unit,
    donor_pool = a$donor_pool,
    excluded_donors = character(),
    outcomes = a$outcomes,
    outcome_measure = "volume_index",
    start_year = a$start_year,
    treatment_year = first_treated_year,
    post_end = post_end_year,
    # Normalization base of the volume index (each unit's mean = 100), inside
    # every fit window, including the in-time placebos' and the holdout's.
    normalization_base = 1976:1978,
    outcome_predictor = "path",
    outcome_blocks = NA_integer_,
    covariates = covariate_base_set,
    v_selection = "direct",
    # Arguments of every Synth::synth() and Synth::synth_placebos() call: the
    # ipop settings of ADH's rep_updated.r for W (within 0.014% of the exact
    # optimum of the direct weights) and optimx "All" for the V search.
    optimizer = list(Margin.ipop = 0.005, Sigf.ipop = 7, Bound.ipop = 6, optimxmethod = "All"),
    # One-stage V search (20_ `multistart_synth()`): Synth's own starts,
    # `starts` restarts from log-normal perturbations of its V (sizes cycling
    # over `log_sd`) and Synth's genoud search; the lowest pre-period MSPE is kept.
    v_multistart = list(starts = 10L, rounds = 1L, log_sd = c(1, 2, 3), genoud = TRUE),
    inference = list(
      placebo_statistic = "post/pre RMSPE ratio, all units",
      # ADH (2010) pre-period MSPE filter, reported by 30_; enters no p-value.
      plot_filter_pre_mspe_multiple = 5,
      # Donors above this weight get a leave-one-out run.
      relevant_weight = 0.01,
      conformal = TRUE,
      # Conformal inference of Chernozhukov, Wüthrich and Zhu (2021),
      # full-path design only (41_), at level 90%: moving-block joint test,
      # iid permutations (n_perm draws) as a check, per-year intervals on a
      # grid of effects (step in outcome units, `cwz_grid_margin` beyond the
      # post-period gaps). Solver type 2 (limSolve::lsei via quadprog): the
      # package default fails at many null values without a check.
      conformal_alpha = 0.10,
      cwz_n_perm = 5000L,
      cwz_grid_step = 0.1,
      cwz_grid_margin = 250,
      cwz_lsei_type = 2L
    ),
    multiout = list(),
    seed = analysis_seed
  ))
}

#' Recompute the derived fields of a specification from its choices
complete_specification <- function(spec) {
  spec[intersect(names(spec), derived_fields)] <- NULL
  b <- window_blocks[[as.character(spec$start_year)]]
  last_pre <- as.integer(spec$treatment_year) - 1L
  fit_years <- seq.int(spec$start_year, last_pre)

  spec$donors <- setdiff(spec$donor_pool, spec$excluded_donors)
  spec$last_pre_year <- last_pre
  spec$fit_years <- fit_years
  spec$normalization_years <- if (spec$outcome_measure == "volume_index") {
    as.integer(spec$normalization_base)
  } else {
    integer()
  }
  spec$post_years <- seq.int(spec$treatment_year, spec$post_end)
  spec$plot_years <- seq.int(spec$start_year, spec$post_end)
  spec$panel_years <- seq.int(panel_start_year, spec$post_end)
  spec$outcome_definition <- outcome_definition(spec$arm, spec$outcome_measure)
  # One-stage designs save their V search with the outputs.
  spec$v_search <- if (spec$v_selection == "one_stage") spec$v_multistart

  # In-time placebo: intervention moved to about the middle of the pre-period,
  # with the same normalization base (inside its fit years).
  in_time_fit <- seq.int(spec$start_year, b$in_time_year - 1L)
  spec$in_time <- list(
    treatment_year = b$in_time_year,
    last_pre_year = b$in_time_year - 1L,
    fit_years = in_time_fit,
    normalization_years = spec$normalization_years,
    post_years = seq.int(b$in_time_year, last_pre),
    plot_years = seq.int(spec$start_year, last_pre),
    panel_id = panel_id(spec$arm, spec$outcome_measure, spec$normalization_years)
  )

  if (spec$estimator == "synth") {
    spec$stages <- synth_stages(spec, list(
      fit_years = fit_years,
      main_years = covariate_window(last_pre, spec$start_year, b$covariate_years),
      normalization_years = spec$normalization_years
    ))
    spec$in_time$stages <- synth_stages(spec, list(
      fit_years = in_time_fit,
      main_years = covariate_window(b$in_time_year - 1L, spec$start_year, b$covariate_years),
      normalization_years = spec$normalization_years
    ))
  }

  spec$panel_id <- panel_id(spec$arm, spec$outcome_measure, spec$normalization_years)
  spec$output_dir <- do.call(file.path, as.list(c(output_root(), spec$arm, spec$variant_id)))
  spec
}

#' Id of the prepared panel: arm, outcome measure, normalization window and
#' vintage, e.g. "gfcf_total_logindex_1976-1978" or "new_assets_branch_rate_rev2005"
panel_id <- function(arm, outcome_measure, normalization_years) {
  paste(c(
    arm,
    if (outcome_measure == "volume_index") c("logindex", format_year_set(normalization_years)) else "rate",
    if (treated_vintage != "stala") treated_vintage
  ), collapse = "_")
}

# ---------------------------------------------------------------------------
# Variant registry (README §2.1, §2.2)
# ---------------------------------------------------------------------------

# Deltas of each form, applied before the variant's own delta.
form_deltas <- list(
  full_path = list(outcome_predictor = "path", v_selection = "direct"),
  blocks = list(outcome_predictor = "blocks", v_selection = "one_stage"),
  none = list(outcome_predictor = "none", covariates = "none", v_selection = "none")
)

#' The selected candidate of each arm (`column` "selected") or the best
#' candidate not selected ("runner_up"), from 35_'s selection.csv
selected_variants <- function(column = "selected") {
  path <- file.path(scm_root, selection_rel("selection.csv"))
  if (!file.exists(path)) stop("Missing ", path, ". Run R/35_estimator_selection.R first.", call. = FALSE)
  x <- utils::read.csv(path)
  stats::setNames(x[[column]], x$arm)
}

#' The complement of an arm: the selection's runner-up
complement_variant <- function(arm) selected_variants("runner_up")[[arm]]

#' Arm-variant pairs of an entry script's arguments
#'
#' "selected" (the default) stands for the selected candidate of each arm,
#' "complement" for the runner-up in the arms that have one, "arm:variant"
#' for one arm, and a bare variant id for every arm it is defined for.
run_targets <- function(args) {
  if (!length(args)) args <- "selected"
  out <- lapply(args, function(v) {
    if (identical(v, "selected")) {
      s <- selected_variants()
      data.frame(arm = names(s), variant = unname(s))
    } else if (identical(v, "complement")) {
      data.frame(arm = complement_arms, variant = vapply(complement_arms, complement_variant, ""))
    } else if (grepl(":", v, fixed = TRUE)) {
      parts <- strsplit(v, ":", fixed = TRUE)[[1L]]
      data.frame(arm = parts[1L], variant = parts[2L])
    } else {
      if (is.null(variant_registry[[v]])) stop("Unknown variant: ", v, call. = FALSE)
      data.frame(arm = intersect(names(arms), variant_registry[[v]]$arms), variant = v)
    }
  })
  out <- unique(do.call(rbind, out))
  rownames(out) <- NULL
  out
}

#' Donors of `pool` that are trade-exposed to West Germany (16_; README §5)
trade_exposed_donors <- function(pool) {
  exposure <- utils::read.csv(file.path(scm_root, "Data", "Prepared", "trade_exposure_wdeu.csv"))
  intersect(pool, exposure$donor[exposure$trade_exposed])
}

# Arm-2 series the multiple-outcome runs report but do not fit: `total_gfcf`
# (13_), West10's StaLa real GFCF against the donors' STAN total GFCF. Not in
# the Revision-2005 run, whose West10 total is new fixed assets.
multiout_reported_series <- if (treated_vintage == "rev2005") character() else "total_gfcf"

#' Multiple-outcome SCM delta (Sun, Ben-Michael and Feller 2025; 21_)
#'
#' One set of de-meaned weights fitted on the three branches and on the
#' `auxiliary` series (matched, not reported: the real GDP index of the
#' `_plus_gdp` designs); the total is reported with these weights.
multiout_delta <- function(combine_method, auxiliary = character()) {
  function(a) {
    list(
      estimator = "multiout",
      outcomes = c(a$outcomes, multiout_reported_series),
      multiout = list(
        combine_method = combine_method,
        fitted_outcomes = c("agriculture", "producing_industry", "services"),
        auxiliary_outcomes = auxiliary,
        fixedeff = TRUE
      )
    )
  }
}

#' One registry entry
#'
#' `form`: "full_path", "blocks", "none", or "candidate" for robustness
#' variants (`on_candidate`), whose delta is applied to the arm's selected
#' candidate and which take its form. `checks`: "full" = fit, in-space
#' placebos with the permutation test (30_), in-time placebo and
#' leave-one-out; "fit_only" = the main fit in the robustness table.
#' `delta(a)` receives the arm definition.
variant_entry <- function(arms, form, description, delta = function(a) list(),
                          checks = "fit_only", on_candidate = FALSE) {
  list(arms = arms, form = form, description = description, delta = delta, checks = checks,
       on_candidate = on_candidate)
}

both_arms <- names(arms)

#' The candidate the robustness variants of an arm are built on: the selected one
robustness_base <- function(arm) selected_variants()[[arm]]

#' A multiple-outcome design without the trade-exposed donors (`spill_trade` rule)
mo_spill_variant <- function(base_delta, base_id) {
  variant_entry(
    "new_assets_branch", "none",
    paste0("as ", base_id, " without the trade-exposed donors (spill_trade rule: AUT, BEL, NLD ",
           "excluded; 5 donors left)"),
    delta = function(a) c(base_delta(a), list(excluded_donors = trade_exposed_donors(a$donor_pool)))
  )
}

#' A `blocks` selection candidate with `k` outcome blocks
blocks_variant <- function(k, arms) {
  variant_entry(
    arms, "blocks",
    paste0("selection candidate: the ", k, " most recent five-year outcome average(s) before ",
           "the cutoff plus the covariates, V by the one-stage outcome fit over the whole ",
           "pre-period (optimx 'All' search)"),
    delta = function(a) list(outcome_blocks = as.integer(k)),
    checks = "full"
  )
}

variant_registry <- list(
  # Selection candidates (35_); the selected one is the arm's headline.
  full_path = variant_entry(
    both_arms, "full_path",
    paste("selection candidate: every pre-period outcome year, W minimizing the pre-treatment",
          "outcome fit directly (no V; Kaul et al. 2022); covariates in the balance table only"),
    checks = "full"
  ),
  blocks1 = blocks_variant(1L, both_arms),
  # Arm 1 only: arm 2's second block (1976-1978) is the normalization base.
  blocks2 = blocks_variant(2L, "gfcf_total"),
  blocks3 = blocks_variant(3L, "gfcf_total"),
  # Robustness variants of the selected candidate.
  donors_stan76 = variant_entry(
    "gfcf_total", "candidate",
    "GFCF against the STAN-8 donors from 1976 (bridge between the arms)",
    delta = function(a) list(donor_pool = donor_pool_stan8, start_year = 1976L),
    on_candidate = TRUE
  ),
  timing_1990 = variant_entry(
    both_arms, "candidate",
    "ADH timing: first treated year 1990 (pre-period ends 1989)",
    delta = function(a) list(treatment_year = reunification_year),
    on_candidate = TRUE
  ),
  backdate = variant_entry(
    both_arms, "candidate",
    paste("treatment date moved back to", backdate_year, "(Abadie 2021)"),
    delta = function(a) list(treatment_year = backdate_year),
    on_candidate = TRUE
  ),
  spill_trade = variant_entry(
    both_arms, "candidate",
    paste("spillover trade rule: donors with merchandise trade with West Germany",
          ">= 10% of donor GDP (mean 1984-1988) excluded (README §5)"),
    delta = function(a) list(excluded_donors = trade_exposed_donors(a$donor_pool)),
    checks = "full", on_candidate = TRUE
  ),
  rate = variant_entry(
    both_arms, "candidate",
    "nominal investment / nominal GDP; the investment covariate (gfcf_share) dropped",
    delta = function(a) list(outcome_measure = "nominal_rate",
                             covariates = paste0(covariate_base_set, "_without_invest")),
    checks = "full", on_candidate = TRUE
  ),
  # Arm-2 multiple-outcome designs (21_; Sun et al. 2025): concatenated,
  # averaged and combined weights (combined: Sun et al. §4.5, nu by their
  # heuristic), on the branches alone and with total real GDP as a matched series.
  mo_concat = variant_entry(
    "new_assets_branch", "none",
    paste("multiple-outcome SCM, concatenated weights (Sun et al. 2025; = Tian et al. 2026",
          "eq. 2.6), de-meaned; arm 2 the three branches, STAN-8, 1976-1988"),
    delta = multiout_delta("concat"), checks = "full"
  ),
  mo_avg = variant_entry(
    "new_assets_branch", "none",
    "multiple-outcome SCM, averaged weights (Sun et al. 2025), de-meaned; same series",
    delta = multiout_delta("avg"), checks = "full"
  ),
  mo_combined = variant_entry(
    "new_assets_branch", "none",
    paste("multiple-outcome SCM, combined weights (Sun et al. 2025, §4.5: argmin",
          "nu q_avg + (1 - nu) q_cat, nu = sqrt(q_avg / q_cat) at the concatenated weights;",
          "solved with augsynth 'avg_concat'), de-meaned; same series"),
    delta = multiout_delta("avg_concat"), checks = "full"
  ),
  mo_concat_plus_gdp = variant_entry(
    "new_assets_branch", "none",
    paste("as mo_concat plus total real GDP (index; SNA93 donors, StaLa West10) as a matched",
          "series, concatenated, de-meaned, STAN-8, 1976-1988"),
    delta = multiout_delta("concat", auxiliary = "real_gdp_index"), checks = "full"
  ),
  mo_avg_plus_gdp = variant_entry(
    "new_assets_branch", "none",
    "as mo_avg plus total real GDP (index) as a matched series, averaged, de-meaned",
    delta = multiout_delta("avg", auxiliary = "real_gdp_index"), checks = "full"
  ),
  mo_combined_plus_gdp = variant_entry(
    "new_assets_branch", "none",
    paste("as mo_combined plus total real GDP (index) as a matched series, combined weights",
          "(Sun et al.'s heuristic), de-meaned"),
    delta = multiout_delta("avg_concat", auxiliary = "real_gdp_index"), checks = "full"
  ),
  # The six designs without the trade-exposed donors (fit only).
  mo_concat_spill = mo_spill_variant(multiout_delta("concat"), "mo_concat"),
  mo_avg_spill = mo_spill_variant(multiout_delta("avg"), "mo_avg"),
  mo_combined_spill = mo_spill_variant(multiout_delta("avg_concat"), "mo_combined"),
  mo_concat_plus_gdp_spill = mo_spill_variant(
    multiout_delta("concat", auxiliary = "real_gdp_index"), "mo_concat_plus_gdp"),
  mo_avg_plus_gdp_spill = mo_spill_variant(
    multiout_delta("avg", auxiliary = "real_gdp_index"), "mo_avg_plus_gdp"),
  mo_combined_plus_gdp_spill = mo_spill_variant(
    multiout_delta("avg_concat", auxiliary = "real_gdp_index"), "mo_combined_plus_gdp"),
  # The branch rates (nominal branch investment / nominal total GDP), fitted
  # jointly; the rate panel has no total GFCF (fit only).
  mo_concat_rate = variant_entry(
    "new_assets_branch", "none",
    "as mo_concat on the investment rate (nominal investment / nominal GDP), 1976-1988",
    delta = function(a) modifyList(multiout_delta("concat")(a),
                                   list(outcome_measure = "nominal_rate", outcomes = a$outcomes))
  )
)

# ---------------------------------------------------------------------------
# Building specifications
# ---------------------------------------------------------------------------

#' Completed specification of one variant of an arm
#'
#' A robustness variant (`on_candidate`) is its delta applied to the selection
#' candidate `base`, by default the selected one (`robustness_base()`); 13_
#' passes `base = "full_path"` to build panels before the selection exists.
variant_specification <- function(arm, variant, base = NULL) {
  a <- arm_definition(arm)
  entry <- variant_registry[[variant]]
  if (!a$arm %in% entry$arms) stop(variant, " is not defined for arm ", a$arm, ".", call. = FALSE)
  if (entry$on_candidate) {
    candidate <- if (is.null(base)) robustness_base(a$arm) else base
    spec <- variant_specification(a$arm, candidate)
    spec[intersect(names(spec), derived_fields)] <- NULL
    spec$base <- candidate
  } else {
    spec <- modifyList(base_specification(a$arm), form_deltas[[entry$form]])
    spec$form <- entry$form
  }
  spec <- modifyList(spec, entry$delta(a))
  spec$variant <- variant
  spec$variant_id <- variant
  spec$checks <- entry$checks
  spec$description <- entry$description
  complete_specification(spec)
}

#' All specifications of an arm, named by variant id
arm_specifications <- function(arm, base = NULL) {
  ids <- names(variant_registry)[vapply(variant_registry, function(e) arm %in% e$arms, NA)]
  stats::setNames(lapply(ids, variant_specification, arm = arm, base = base), ids)
}

#' The in-time placebo of a specification (a run specification, not passed
#' through `complete_specification()` again)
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
# Saved runs
# ---------------------------------------------------------------------------

# Fields that fix what a run's saved numbers mean: estimator, sample, windows,
# panel and V search.
saved_specification_fields <- c(
  "variant_id", "arm", "estimator", "v_selection", "multiout", "outcome_measure", "panel_id",
  "treated_unit", "donors", "fit_years", "post_years", "plot_years", "treatment_year",
  "normalization_years", "v_search"
)

#' Fields in which a saved specification differs from `spec` (none if it
#' belongs to `spec`); the outcomes of `spec` must be among the saved ones
specification_differences <- function(saved, spec) {
  same <- vapply(saved_specification_fields, function(k) identical(saved[[k]], spec[[k]]), NA)
  c(saved_specification_fields[!same],
    if (!identical(saved$outcome_definition$scale, spec$outcome_definition$scale)) "outcome_definition$scale",
    if (!all(spec$outcomes %in% saved$outcomes)) "outcomes")
}

#' Stop unless a run's saved outputs belong to `spec`
#'
#' The readers of saved runs (30_, 40_, 14_) compare the current
#' specification with the snapshot run_headline.R saves next to the outputs
#' (`specification.rds`).
check_saved_specification <- function(spec) {
  dir <- file.path("Output", spec$output_dir)
  file <- file.path(scm_root, dir, "specification.rds")
  if (!file.exists(file)) stop(dir, ": no specification.rds; rerun run_headline.R.", call. = FALSE)
  differ <- specification_differences(readRDS(file), spec)
  if (length(differ)) {
    stop(dir, ": the saved outputs belong to another specification (differs in ",
         paste(differ, collapse = ", "), "). Rerun run_headline.R and 30_inference.R for ",
         spec$variant_id, ".", call. = FALSE)
  }
  invisible(TRUE)
}
