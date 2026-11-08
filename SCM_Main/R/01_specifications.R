# Specifications for the SCM_Main analysis: arms, the base specification of
# each arm and the variant registry (README §2, §7).
#
# A specification is a plain list and the single source of truth for one run.
# It holds two kinds of fields:
#   - choices: set by the base specification and changed by variants through
#     `modifyList()` deltas (donors, timing, outcome measure, predictors,
#     V selection, estimator settings);
#   - derived fields (`derived_fields`): recomputed from the choices by
#     `complete_specification()` every time (windows, Synth stages, in-time
#     placebo, panel id, output folder). A delta may not set them, so a
#     changed choice can never leave stale windows behind.
#
# Design (README §2; the history of each decision is in project_context.md):
#   - first treated year 1989 (supervisor's decision), so the pre-period and
#     every predictor window end in 1988;
#   - the estimator is chosen among candidates by a pre-treatment holdout
#     (Kaul, Klößner, Pfeifer and Schieler 2022, §6; user decision
#     2026-10-01; 35_estimator_selection.R): each candidate is fitted on the
#     years before `selection_cutoff` (1984), the one with the smallest RMSPE
#     over 1984-1988 is selected and refitted on the whole pre-period;
#   - candidate `full_path` (id `baseline` until 2026-10-04), form `full_path`: every pre-period year of the
#     outcome, no V search: W minimizes the pre-period outcome MSPE directly
#     (`v_selection = "direct"`). With the full path the nested Synth problem
#     reaches the same W whatever the covariates (Kaul et al. 2022, §3.1), so
#     the covariates enter the balance table only;
#   - candidates `blocks1` to `blocks3`, form `blocks`: the k most recent
#     five-year outcome averages before the cutoff (`outcome_block_windows()`)
#     plus the covariates, V by Synth's one-stage search on the whole
#     pre-period outcome fit (ADH 2010; ADH 2015 fn. 17), searched with
#     optimx "All" (`optimizer`). Arm 2 has `blocks1` only: its second training block would be
#     1976-1978, the normalization base (constant 100; under the log scale
#     since 2026-10-24 about 0, see `outcome_block_windows()`);
#   - superseded on 2026-10-01: `adh_cv` (ADH 2015 cross-validation; Klößner
#     et al. 2018), kept buildable for the archive, and `two_avg` (two outcome
#     averages, Synth's default search), removed on 2026-10-06 (user decision:
#     the estimator selection made it unnecessary).
# Every variant is a delta against the base specification, applied after the
# form's own delta. Robustness variants (`on_candidate` in the registry:
# `no_shock`, `donors_stan76`, `timing_1990`, `backdate`, `spill_trade`,
# `rate`) are deltas of a selection candidate instead: by default the arm's
# selected candidate (`robustness_base()`; user decision 2026-10-06), any other
# candidate on request (`variant_specification(..., base = )`). Until
# 2026-10-06 they were deltas of `base_specification(arm)` (the full path).
#
# Covariates (all designs): gdp, trade, infrate, industry and schooling from
# the ADH (2015) data, plus the nominal GFCF share of GDP (`gfcf_share`, built
# in 13_build_panel.R from StaLa for West10 and OECD SNA93 for the donors),
# which replaces ADH's invest60/70/80: ADH's 1980s ratio covers 1989, a
# treated year. Since 2026-10-05 (user decision; set "investment", the
# default) also the two core determinants of investment missing from ADH's
# growth-predictor set: the real long-term interest rate (cost of capital)
# and real GDP growth (accelerator), averaged over the same windows. ADH's
# original set stays available: environment variable SCM_COVARIATES=adh
# (`covariate_base_set`), with outputs under Output/covariates_adh/. Under
# "adh" the two investment covariates are reported in the balance table as
# untargeted characteristics, never matched (the AMECO unemployment rate was
# reported the same way until it was dropped later on 2026-10-05).
#
# This file writes nothing. It reads only Data/Prepared/shock_countries.csv
# (when the `no_shock` variant is built), Data/Prepared/trade_exposure_wdeu.csv
# (when `spill_trade` is built) and Output/selection/selection.csv (when a
# robustness variant is built on the selected candidate, the default; since
# 2026-10-06). Under SCM_TREATED_VINTAGE=rev2005 (since 2026-11-04) the
# shock-country list comes from Data/Prepared/vintage_rev2005/ and
# selection.csv from Output/vintage_rev2005/selection/ (`prepared_root()`,
# `output_root()`). Source R/00_setup.R first.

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
# The STAN-8 donors with complete STAN branch series from 1970: all but AUT,
# which has none in 1970-1975 (audit 2026-10-05). Variants `mo_concat_1970`,
# `mo_avg_1970` (user decision 2026-10-05: a longer arm-2 pre-period at the
# cost of Austria).
donor_pool_stan7 <- setdiff(donor_pool_stan8, "AUT")
reunification_year <- 1990L
# First treated year of every specification (supervisor's decision): 1989,
# the year the Wall fell (in November). The pre-period therefore ends in 1988;
# `timing_1990` keeps the ADH date.
first_treated_year <- 1989L

# Treated vintage (user request 2026-11-04: an additional, complete run on
# VGRdL Revision 2005 next to the StaLa delivery, which stays the default and
# is never overwritten; README §1, "Treated vintage"):
#   - "stala" (default): StaLa BW delivery, ESVG 1995 before Revision 2005,
#     fixed 1995 prices, 1970-2002 (10_ `build_stala_series()`);
#   - "rev2005": VGRdL Revision 2005, chain-linked volumes (r3b1, calculation
#     status August 2006, 1970-1991; r1b3/r1b1, August 2010, 1991-2008;
#     10_ `build_rev2005_series()`). Every West10 series switches (investment
#     real and nominal, GDP nominal and real); the donors, ADH covariates,
#     interest rates and trade shares are the same as in the default run.
# Set by the environment variable SCM_TREATED_VINTAGE ("stala" if unset), e.g.
# in PowerShell
#   $env:SCM_TREATED_VINTAGE = "rev2005"; Rscript SCM_Main/R/13_build_panel.R
# A "rev2005" run reads and writes only its own prepared files
# (Data/Prepared/vintage_rev2005/, `prepared_root()`) and outputs
# (Output/vintage_rev2005/, `output_root()`). One exception (2026-11-08):
# 40_'s overview figure also reads the default run's arm-1 `full_path` and
# `blocks3` outputs, read-only (40_ `stala_specification()`).
treated_vintages <- c("stala", "rev2005")
treated_vintage <- Sys.getenv("SCM_TREATED_VINTAGE", unset = "stala")
if (!treated_vintage %in% treated_vintages) {
  stop("SCM_TREATED_VINTAGE must be one of ", paste(treated_vintages, collapse = ", "), ".",
       call. = FALSE)
}
# Last post-treatment year of every specification: 2002 with StaLa, whose
# series end there. Revision 2005 runs to 2008, but the analysis ends in 2006
# (assessed 2026-11-04): Australia's STAN series end in 2006 and Italy's
# industry volumes (1041) in 2007, so arm 2 keeps its eight donors only
# through 2006; and with 2007-2008 in the post-period the shock-country rule
# (README §5; 15_) flags 12 of the 16 ADH donors (crises of 2007-2008), against
# Japan alone through 2006. One end year for both arms keeps every table and
# label of a run on one post-period.
post_end_year <- if (treated_vintage == "rev2005") 2006L else 2002L
# Shorter reporting window inside the post-period (user decision 2026-11-07:
# "Use the full period until 2006 but implement such that I can also report
# the results until 2002"). The Revision-2005 run estimates and reports
# 1989-2006 as before; 40_ adds 1989-2002 versions of the main result tables
# (mean gaps and permutation ranks recomputed from the saved paths, which the
# post-period does not affect). 2002 is the default run's end year, so both
# runs can be compared over the same window, and 1989-2002 has the 14 post
# years of ADH (2015, 1990-2003). NA in the default run, whose post-period
# already ends in 2002.
report_sub_end_year <- if (treated_vintage == "rev2005") 2002L else NA_integer_
# West10's arm-1 series (outcome id `gfcf_total` in both vintages): StaLa GFCF
# by default; under Revision 2005 total new fixed assets (user decision
# 2026-11-05: "use the pure Neue Anlagen series for the 2005 revision"; 10_
# `build_rev2005_series()`), since Revision 2005 has no West10 GFCF before
# 1991. The same series is West10's numerator of the arm-1 rate and of the
# covariate `gfcf_share`. Used in labels and notes.
arm1_treated_concept <- if (treated_vintage == "rev2005") "new fixed assets" else "GFCF"
# First panel year of the covariates (ADH schooling is observed from 1960).
panel_start_year <- 1965L

# Treatment date of the `backdate` variant (Abadie 2021), by start year.
# Until 2026-10-28: chosen to leave six / three pseudo-post years before 1989,
# 1983 for a 1970 start (arm 1), 1986 for a 1976 start (arm 2 and the arm-1
# robustness `donors_stan76`). Earlier on 2026-10-28 (user decision): 1985
# for both starts, 15 fit years (1970-1984) as in ADH's (2015) in-time
# placebo. Later on 2026-10-28 (user decision): 1984 for both starts, the
# first validation year of the estimator selection's holdout (35_
# `selection_cutoff`), so the backdating and the holdout are one exercise:
# fit 1970-1983 (14 years) or 1976-1983 (8). The backdated fits are also the
# thesis's combined in-time-placebo/backdating figure (48_backdate.R,
# 40_outputs.R).
backdate_years <- c("1970" = 1984L, "1976" = 1984L)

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

# Scale of the volume index (user decision 2026-10-24; README §1):
#   - "log" (since 2026-10-24): L = 100 * ln(I / 100), where I is the index
#     with each unit's mean over `normalization_years` = 100 (00_ `log_index()`),
#     as in Born et al. (2019), who normalize real GDP to its own 1995 mean and
#     take logs in their SCM code (`SCM_Main.m`, l. 29). Gaps are in log
#     points; the gap in % of the synthetic control is 100 * (exp(gap / 100) - 1)
#     (`relative_gap_percent()`). Back-transformed, the synthetic control is a
#     weighted geometric mean of the donors' indices;
#   - "level" (until 2026-10-24): the index I itself; gaps in index points.
# To switch back to the index in levels, set "level" and rerun from
# 13_build_panel.R (the level panels are kept in Data/Prepared; code and
# outputs of the last level run: Archive/level_index_2026-10-24/).
# The panel columns keep their names under both scales (`investment_index`,
# `real_gdp_index`, `total_gfcf`); the scale is recorded in the panel id
# ("logindex" / "index"), the panel metadata, `outcome_definition()$scale`
# and every unit label (`gap_unit()`). The nominal rate is never logged.
index_scales <- c("log", "level")
index_scale <- "log"
if (!index_scale %in% index_scales) {
  stop("index_scale must be one of ", paste(index_scales, collapse = ", "), ".", call. = FALSE)
}

#' Short unit of the volume index's gaps: "log points" or "index points"
index_unit <- function(scale = index_scale) {
  if (scale == "log") "log points" else "index points"
}

#' Gap in percent of the synthetic control, year by year
#'
#' `scale` is `spec$outcome_definition$scale`. Level outcomes (the index in
#' levels, the nominal rate): 100 * gap / synthetic. Log index: the treated
#' and synthetic indices relate as exp(gap / 100), so 100 * (exp(gap / 100) - 1);
#' this is the same quantity, computed after back-transforming both paths.
relative_gap_percent <- function(gap, synthetic, scale) {
  if (length(scale) != 1L || !scale %in% index_scales) {
    stop("relative_gap_percent(): unknown scale '", paste(scale, collapse = ","), "'.", call. = FALSE)
  }
  if (scale == "log") 100 * (exp(gap / 100) - 1) else 100 * gap / synthetic
}

#' Concept, sources, price basis and scaling of an arm's outcome
#'
#' Metadata only; the loaders (10_/11_) implement it. `volume_index` is the
#' base specification's measure; `nominal_rate` is the appendix variant `rate`.
#' `scale`: `index_scale` for the volume index, "level" for the rate.
outcome_definition <- function(arm, measure) {
  a <- arm_definition(arm)
  measure <- match.arg(measure, outcome_measures)
  if (measure == "volume_index") {
    common <- list(
      variable = "investment_index",
      price_basis = "real",
      scale = index_scale,
      scaling = if (index_scale == "log") {
        paste("log index, 100 * ln(index / 100), index = each unit's own mean over",
              "normalization_years = 100 (base specification 1976-1978;",
              "normalize_index, log_index)")
      } else {
        paste("index, each unit's own mean over normalization_years = 100",
              "(base specification 1976-1978; normalize_index)")
      }
    )
    specific <- if (a$arm == "gfcf_total") {
      list(concept = if (treated_vintage == "rev2005") {
             "treated: total new fixed assets (Neue Anlagen); donors: GFCF"
           } else {
             "gross fixed capital formation (Bruttoanlageinvestitionen)"
           },
           treated_source = if (treated_vintage == "rev2005") {
             paste("VGRdL Revision 2005, total new fixed assets, chain-linked (r3b1 16.1",
                   "1970-1991, r1b3 6.1 from 1992; 10_ build_rev2005_series(); user decision",
                   "2026-11-05)")
           } else {
             "StaLa BW delivery, ESVG 1995 before Revision 2005, 1995 prices"
           },
           donor_source = "OECD SNA93 Table 1, P51, measure V (constant prices, national base year)")
    } else {
      list(concept = "treated: new fixed assets (Neue Anlagen); donors: GFCF by branch",
           treated_source = if (treated_vintage == "rev2005") {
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
      list(concept = if (treated_vintage == "rev2005") {
             "treated: nominal total new fixed assets / nominal GDP; donors: nominal GFCF / nominal GDP"
           } else {
             "nominal GFCF / nominal GDP"
           },
           treated_source = if (treated_vintage == "rev2005") {
             paste("VGRdL Revision 2005 nominal total new fixed assets (r3b1 15.1, r1b3 2.1)",
                   "over Revision-2005 nominal GDP")
           } else {
             "StaLa BW nominal GFCF over same-vintage StaLa nominal GDP"
           },
           donor_source = "OECD SNA93 Table 1, P51 / C over B1_GE / C")
    } else {
      list(concept = "nominal new fixed assets by branch / nominal total GDP",
           treated_source = if (treated_vintage == "rev2005") {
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
  if (spec$outcome_measure == "volume_index" && spec$outcome_definition$scale == "log") {
    sprintf("log points (100 x ln(index / 100), index %s = 100)",
            format_year_set(spec$normalization_years))
  } else if (spec$outcome_measure == "volume_index") {
    sprintf("index points (%s = 100)", format_year_set(spec$normalization_years))
  } else {
    "percentage points of nominal GDP"
  }
}

# ---------------------------------------------------------------------------
# Predictor windows
# ---------------------------------------------------------------------------

# Per start year:
#   - the ADH cross-validation windows of Alternative 1 (`adh_cv`): training
#     window (ADH 2015: 1971-1980) and first validation year; the validation
#     window, which is also the main-stage predictor window, runs from there
#     to the last pre-treatment year (1981-1988 / 1983-1988);
#   - `covariate_years`: the one-stage designs average the covariates over the
#     last 8 (start 1970) / 6 (start 1976) pre-treatment years, which equals
#     the cross-validation main window at the base specification's date and shifts with
#     the treatment date (`backdate`, in-time placebo, holdout);
#   - the in-time placebo date (fit 1970-1979 / 1976-1982).
# `industry` starts in 1971 for the donors; schooling is observed every five
# years.
window_blocks <- list(
  "1970" = list(train_years = 1971:1980, validation_start = 1981L,
                covariate_years = 8L, in_time_year = 1980L),
  "1976" = list(train_years = 1976:1982, validation_start = 1983L,
                covariate_years = 6L, in_time_year = 1983L)
)

#' Covariate window of a one-stage design: the last `n` pre-treatment years,
#' not before the start year
covariate_window <- function(last_pre, start_year, n) {
  seq.int(max(start_year, last_pre - n + 1L), last_pre)
}

#' Schooling points of a stage: the last two five-yearly observations before
#' the stage's last predictor year, ADH's rule (rep_updated.r: 1970/1975 for
#' the training window ending 1980, 1980/1985 for the main window ending
#' 1990). Baseline (ending 1988): 1980/1985.
schooling_points <- function(last) utils::tail(seq.int(1960L, last - 1L, by = 5L), 2L)

#' A Synth special predictor: list(variable, years, operation)
special <- function(variable, years, op = "mean") list(variable, as.integer(years), op)

format_special <- function(x) {
  paste0(x[[1L]], " [", format_year_set(x[[2L]]), "; ", x[[3L]], "]")
}

# Covariate sets (user decision 2026-10-05):
#   - "investment" (default): ADH's set (below) plus `real_long_rate` (nominal
#     long-term interest rate minus ADH CPI inflation, ex post) and
#     `real_gdp_growth` (total GDP; donors OECD SNA93 B1_GE / V, West10 StaLa,
#     derived; AMECO until 2026-10-05), the cost of capital and the
#     accelerator;
#   - "adh": ADH's set as used until 2026-10-04 (gdp, trade, infrate,
#     gfcf_share, industry, schooling);
#   - "<set>_without_invest" drops `gfcf_share` (variant `rate`, whose outcome
#     it would equal); "none" has no covariates.
# The base set of every run comes from the environment variable
# SCM_COVARIATES ("investment" if unset), so every entry script can be run
# with ADH's original set, e.g. in PowerShell
#   $env:SCM_COVARIATES = "adh"; Rscript SCM_Main/R/35_estimator_selection.R
# Runs with another base set write to Output/covariates_<set>/
# (`output_root()`), never over the default results.
covariate_base_sets <- c("investment", "adh")
covariate_base_set <- Sys.getenv("SCM_COVARIATES", unset = "investment")
if (!covariate_base_set %in% covariate_base_sets) {
  stop("SCM_COVARIATES must be one of ", paste(covariate_base_sets, collapse = ", "), ".",
       call. = FALSE)
}
covariate_sets <- c(covariate_base_sets, paste0(covariate_base_sets, "_without_invest"), "none")
investment_covariates <- c("real_long_rate", "real_gdp_growth")
# Characteristics reported in the balance table but never matched (user
# decision 2026-10-05: unemployment is not a predictor). Since later on
# 2026-10-05 none (user decision: the AMECO unemployment rate is dropped; the
# "adh" set still reports the two investment covariates as untargeted).
untargeted_characteristics <- character()

# Years in which a covariate of the investment set or an untargeted
# characteristic is observed for every unit (13_build_panel.R): the prepared
# inputs end in 1988; Greece's long-term rate starts in 1973 and real GDP
# growth in 1971 (SNA93 levels start in 1970). No window uses 1970 or 1971.
# A stage's window is
# clipped to these years, so the arm-1 in-time placebo (window 1972-1979)
# averages the real rate over 1973-1979 for every unit and `timing_1990`
# (1982-1989) stops at 1988. The windows of the main fits (1981-1988 /
# 1983-1988) and of the selection training (1976-1983 / 1978-1983) are not
# clipped. The clipped years appear in the predictor names.
covariate_available_years <- list(
  real_long_rate = 1973:1988,
  real_gdp_growth = 1971:1988
)

#' A special predictor of `variable` over `years` clipped to its available years
clipped_special <- function(variable, years) {
  kept <- intersect(as.integer(years), covariate_available_years[[variable]])
  if (!length(kept)) {
    stop(variable, ": no available year in the window ", format_year_set(years), ".", call. = FALSE)
  }
  special(variable, kept)
}

#' Covariates of one stage whose predictor window is `years`
#'
#' Regular predictors are averaged over the window by `dataprep()`: ADH gdp,
#' trade and infrate and the nominal GFCF share of GDP (`gfcf_share`, which
#' replaces ADH invest60/70/80). industry is averaged
#' over the window from 1971, schooling taken at `schooling_points()`; under
#' "investment" the real long-term rate and real GDP growth are averaged over
#' the window clipped to their available years (`covariate_available_years`).
#' The rate variant drops the investment-share covariate (README §2.2).
#' `untargeted`: characteristics over the same (clipped) window that enter the
#' balance table only: under "adh" the two investment covariates, so that
#' both sets report the same characteristics (`untargeted_characteristics`
#' is empty since the AMECO unemployment rate was dropped, 2026-10-05).
stage_covariates <- function(set, years) {
  if (set == "none") return(list(regular = character(), special = list(), untargeted = list()))
  base <- sub("_without_invest$", "", set)
  list(
    regular = c("gdp", "trade", "infrate", if (!grepl("_without_invest$", set)) "gfcf_share"),
    special = c(list(special("industry", years[years >= 1971L]),
                     special("schooling", schooling_points(max(years)))),
                if (base == "investment") lapply(investment_covariates, clipped_special, years = years)),
    untargeted = lapply(c(if (base == "adh") investment_covariates, untargeted_characteristics),
                        clipped_special, years = years)
  )
}

#' Output folder of the run, relative to Output/: none for the default
#' (StaLa, covariate set "investment"); "vintage_rev2005" for the
#' Revision-2005 run; "covariates_<set>" for another covariate set (below the
#' vintage folder when both are set)
output_root <- function() {
  c(if (treated_vintage != "stala") paste0("vintage_", treated_vintage),
    if (covariate_base_set != "investment") paste0("covariates_", covariate_base_set))
}

#' Folder of the vintage's own prepared files, relative to Data/Prepared/ (none
#' for the default): the panels and the shock-country list. The other prepared
#' inputs (trade shares, interest rates, Tian et al.'s outcomes) do not depend
#' on the treated series and are shared.
prepared_root <- function() {
  if (treated_vintage == "stala") character() else paste0("vintage_", treated_vintage)
}

#' Path of a vintage-specific prepared file (read side; 00_ `prepared_path()`
#' creates folders for writing)
prepared_file <- function(...) {
  do.call(file.path, as.list(c(scm_root, "Data", "Prepared", prepared_root(), ...)))
}

#' Post-period label of the run, e.g. "1989-2002" (StaLa) or "1989-2006"
#' (Revision 2005), with `sep` between the years
post_period_label <- function(sep = "-") paste0(first_treated_year, sep, post_end_year)

#' Name of the robustness-table column with every fit's mean gap over the
#' run's post-period: "mean_gap_1989_2002" in the default run
mean_gap_column <- function() paste0("mean_gap_", post_period_label("_"))

#' Years of the shorter reporting window (`report_sub_end_year`), e.g.
#' 1989:2002 in the Revision-2005 run; integer(0) when the run has none
sub_period_years <- function() {
  if (is.na(report_sub_end_year)) integer() else seq.int(first_treated_year, report_sub_end_year)
}

#' Label of the shorter reporting window, e.g. "1989-2002", with `sep`
sub_period_label <- function(sep = "-") paste0(first_treated_year, sep, report_sub_end_year)

#' Relative path of an output folder that belongs to no single specification
#' (Output/selection, Output/summary), under the covariate set's root
output_rel <- function(...) do.call(file.path, as.list(c("Output", output_root(), ...)))

# Length of the outcome blocks of the `blocks` form (years).
outcome_block_length <- 5L

#' The `k` outcome blocks of the `blocks` form for a fit window
#'
#' Five-year averages counted back from the last fit year, most recent first,
#' the oldest truncated at the first fit year and an empty one omitted. Under
#' the selection cutoff (last fit year 1983) arm 1 has 1979-1983, 1974-1978,
#' 1970-1973; the full pre-period (1988) 1984-1988, 1979-1983, 1974-1978 for
#' k <= 3, so the 1970-1973 block of the full pre-period is never a predictor
#' (it still enters the outcome fit that chooses V). The in-time placebo
#' truncates in the same way (arm 1, fit to 1979: 1975-1979, 1970-1974).
#' A block that equals the normalization base (`normalization_years`) is
#' dropped (since 2026-10-06): it is 100 for every unit, so it cannot affect W,
#' and Synth cannot scale a constant predictor. Under the log scale (since
#' 2026-10-24) the block's mean is 100 x mean(ln(I / 100)), which is about 0
#' (at most 0, by Jensen's inequality) and differs across units only by the
#' curvature of the log within the base years; the rule is kept: such a block
#' carries no pre-treatment information about the paths. This happens only on a 1976
#' start with k = 3 (1976-1978; `donors_stan76` on `blocks3`) and changes no
#' design that ran before.
outcome_block_windows <- function(fit_years, k, block_length = outcome_block_length,
                                  normalization_years = integer()) {
  last <- max(fit_years)
  first <- min(fit_years)
  blocks <- lapply(seq_len(k), function(i) {
    hi <- last - (i - 1L) * block_length
    if (hi < first) integer() else seq.int(max(first, hi - block_length + 1L), hi)
  })
  blocks <- Filter(function(b) length(b) && !(length(normalization_years) &&
                                                 setequal(b, normalization_years)), blocks)
  if (!length(blocks)) stop("No outcome block left in ", format_year_set(fit_years), ".", call. = FALSE)
  blocks
}

#' Synth stages for one fit window
#'
#' `w` gives the fit years, the main stage's covariate window, the
#' normalization years (for `outcome_block_windows()`) and, for
#' cross-validation, the training window. The main stage's predictor window
#' doubles as the training stage's validation window (ADH 2015). Without
#' cross-validation there is no training stage and V is chosen by the outcome
#' fit over the whole fit window (or not at all: `v_selection = "direct"`).
#' The outcome enters as one average over the stage's predictor window
#' ("average"), one special predictor per fit year ("path") or the blocks of
#' `outcome_block_windows()` ("blocks"), ahead of the covariates.
synth_stages <- function(spec, w) {
  outcome <- outcome_definition(spec$arm, spec$outcome_measure)$variable
  make_stage <- function(predictor_years, optimize_years, v) {
    stage <- stage_covariates(spec$covariates, predictor_years)
    if (spec$outcome_predictor == "average") {
      stage$regular <- c(outcome, stage$regular)
    } else if (spec$outcome_predictor == "path") {
      stage$special <- c(lapply(w$fit_years, function(y) special(outcome, y)), stage$special)
    } else if (spec$outcome_predictor == "blocks") {
      stage$special <- c(lapply(outcome_block_windows(w$fit_years, spec$outcome_blocks,
                                                      normalization_years = w$normalization_years),
                                function(b) special(outcome, b)),
                         stage$special)
    }
    c(stage, list(predictor_years = as.integer(predictor_years),
                  optimize_years = as.integer(optimize_years), v = v))
  }
  main <- make_stage(
    w$main_years, w$fit_years,
    v = switch(
      spec$v_selection,
      cross_validation = "custom.v from the training stage; W matches the predictors, optimize_years only report the loss",
      one_stage = "chosen by the outcome fit over optimize_years (one stage; ADH 2010, ADH 2015 fn. 17)",
      direct = paste("none: W minimizes the outcome MSPE over optimize_years directly",
                     "(Kaul et al. 2022); covariates enter the balance table only"),
      identity ="identity on standardized predictors (penalized SC, authors' code); not chosen"
    )
  )
  if (spec$v_selection != "cross_validation") return(list(main = main))
  training <- make_stage(
    w$train_years, w$main_years,
    v = "chosen by the outcome fit over optimize_years (the validation window)"
  )
  list(training = training, main = main)
}

# ---------------------------------------------------------------------------
# Baseline and completion
# ---------------------------------------------------------------------------

estimators <- c("synth", "multiout", "psc", "sdid")
# Objectives of the multiple-outcome SCM (21_est_mult_outcomes.R; Sun et al.
# 2025): concatenated, averaged and combined weights.
multiout_combine_methods <- c("concat", "avg", "avg_concat")
forms <- c("full_path", "blocks", "averaged", "none")
outcome_predictor_types <- c("path", "blocks", "average", "none")
# "direct": no V; W minimizes the pre-period outcome MSPE of the full path
# (`full_path`). "one_stage": Synth's numerical minimization of the pre-period
# outcome MSPE over V (`blocks`). "cross_validation":
# ADH (2015) training/main stages (superseded `adh_cv`). "identity" is
# reserved for penalized SC, whose authors never optimize V.
v_selection_methods <- c("direct", "one_stage", "cross_validation", "identity", "none")

# Estimator selection (Kaul et al. 2022, §6; user decisions 2026-10-01;
# 35_estimator_selection.R): candidates fitted with the first treated year
# moved to `selection_cutoff`, so every window ends in 1983; the validation
# years are `selection_cutoff` to the last pre-treatment year (1984-1988).
selection_cutoff <- 1984L
selection_candidates <- list(
  gfcf_total = c("full_path", "blocks1", "blocks2", "blocks3"),
  new_assets_branch = c("full_path", "blocks1")
)
# Rate selection (user decisions 2026-10-06; 35_ with the argument `rate`):
# the same estimator selection for the outcome of the variant `rate` (nominal
# investment / nominal GDP, without the investment covariate), with the same
# candidates plus arm-2 `blocks2`. For the index that candidate is excluded
# only because its second training block equals the normalization base; the
# rate is not normalized. Results in Output/selection/rate/.
selection_candidates_rate <- list(
  gfcf_total = c("full_path", "blocks1", "blocks2", "blocks3"),
  new_assets_branch = c("full_path", "blocks1", "blocks2")
)
selection_measures <- c("volume_index", "nominal_rate")

#' Selection candidates of an arm for the index ("volume_index") or the rate
candidates_of <- function(arm, measure = "volume_index") {
  if (!measure %in% selection_measures) stop("Unknown selection measure: ", measure, call. = FALSE)
  if (measure == "nominal_rate") selection_candidates_rate[[arm]] else selection_candidates[[arm]]
}

#' Relative output folder of a selection run (index or rate)
selection_rel <- function(measure = "volume_index", ...) {
  output_rel("selection", if (measure == "nominal_rate") "rate", ...)
}
# Arm 2 selects on its total; the selected estimator is applied to the branches.
selection_outcome <- c(gfcf_total = "gfcf_total", new_assets_branch = "new_assets_total")
# Ties (user decision 2026-10-02; README §2.0): candidates whose validation
# RMSPE is within this relative tolerance of the smallest are tied; the
# tolerance was the one 30_inference.R allowed between Synth's and the exact
# (LowRankQP) solution until 2026-10-02.
# Among tied candidates the tie is broken on economic grounds: a candidate
# whose donor weights can respond to the covariates (any V selection other
# than "direct") is preferred, then the first listed. First run: arm 1
# `blocks3` reached the full path's training weights exactly (validation
# RMSPE 14.3429 for both, relative difference 1.5e-7), so `blocks3` is
# selected by this rule.
# Since 2026-10-05 (user decision): 1%. A candidate within 1% of the smallest
# validation RMSPE is tied, because a difference that small over five
# validation years is not evidence; economic reasoning (the tie-break above)
# should then decide. Until then 1e-4, a solver-precision tolerance (now
# `fit_equivalence_tolerance`).
selection_tie_tolerance <- 0.01
# Numerical equivalence of two fits of the same design (relative pre-RMSPE):
# the threshold of the MSCMT optimality check's decision rule (37_; user
# decision 2026-10-02) and of the reliability step of the estimator selection
# (35_; user decision 2026-10-05). 1e-4 until later on 2026-10-05, then 1%
# (user decision: a better optimum counts as material only if it improves the
# pre-RMSPE by more than 1%, the same tolerance as the selection ties).
fit_equivalence_tolerance <- 0.01
# Statuses say whether and when a variant is built; `checks` says which
# checks it gets ("full" or "fit_only"); see `variant_entry()`.
check_levels <- c("full", "fit_only")
# Estimators that use Synth's predictor structure (and V).
predictor_estimators <- c("synth", "psc")

derived_fields <- c(
  "donors", "last_pre_year", "fit_years", "normalization_years", "post_years",
  "anticipation_years_reported", "plot_years", "panel_years", "outcome_definition",
  "stages", "in_time", "panel_id", "output_dir"
)
identity_fields <- c("arm", "variant", "form", "variant_id", "section", "status",
                     "checks", "description", "note", "base")

#' The base specification of an arm, the full-path design (README §2), completed; a selection
#' candidate and the base of every variant
base_specification <- function(arm) {
  a <- arm_definition(arm)
  complete_specification(list(
    arm = a$arm,
    variant = "full_path",
    form = "full_path",
    variant_id = "full_path",
    section = "main",
    status = "ready",
    checks = "full",
    description = variant_registry$full_path$description,
    note = variant_registry$full_path$note,
    estimator = "synth",
    treated_unit = treated_unit,
    donor_pool = a$donor_pool,
    excluded_donors = character(),
    outcomes = a$outcomes,
    outcome_measure = "volume_index",
    start_year = a$start_year,
    # The first treated year entered in the estimation: 1989; moved by
    # `backdate` and `timing_1990`.
    treatment_year = first_treated_year,
    # Years right before `treatment_year` left out of the fit and reported
    # separately (no variant uses this at present).
    anticipation_years = integer(),
    post_end = post_end_year,
    # Normalization base of the volume index: each unit's mean over these
    # years = 100, in both Synth stages. A common anchor for both arms inside
    # every fit window, including the in-time placebos' and the 1985
    # holdout's, that ends before either cross-validation window (so the
    # training predictors carry no validation information). "pre_period"
    # normalizes over the whole fit window (no registered variant since the
    # `norm_preperiod` variant was removed on 2026-09-30; README §2.5).
    normalization_base = 1976:1978,
    outcome_predictor = "path",
    # Number of outcome blocks of the `blocks` form (unused otherwise).
    outcome_blocks = NA_integer_,
    # With the full path the covariates only enter the balance table
    # (`v_selection = "direct"`).
    # Covariate set (user decision 2026-10-05): "investment" unless
    # SCM_COVARIATES selects ADH's original set ("adh").
    covariates = covariate_base_set,
    v_selection = "direct",
    # Optimizer arguments of every Synth::synth() call and of the in-space
    # placebos (Synth::synth_placebos()), identical everywhere (user
    # decisions 2026-10-02):
    #   - the ipop settings of ADH's rep_updated.r for W. Synth's defaults
    #     (Margin 5e-4, Sigf 5, Bound 10) solved the direct weights up to 2.4%
    #     above the exact optimum and changed the arm-2 estimator selection;
    #     these settings stay within 0.014%;
    #   - optimx "All" for the V search, which runs every optimx method from
    #     Synth's two starting values, a superset of the default Nelder-Mead
    #     and BFGS (the default alone stopped above it in 8 of 23 runs).
    optimizer = list(Margin.ipop = 0.005, Sigf.ipop = 7, Bound.ipop = 6, optimxmethod = "All"),
    # Multiple starts of the one-stage V search (user decision 2026-10-12,
    # following the supervisor's advice to try several starting values and
    # keep the best solution by pre-period MSPE; 20_ `multistart_synth()`):
    # after Synth's own search (its two starting values), `rounds` rounds of
    # `starts` restarts of the same optimx search from log-normal
    # perturbations of the best V so far (sds alternating over `log_sd`).
    # Used by every fit with `v_selection = "one_stage"` (main fits,
    # placebos, leave-one-out, robustness, the estimator selection); unused
    # under direct weights.
    v_multistart = list(starts = 8L, rounds = 2L, log_sd = c(0.5, 1)),
    inference = list(
      # ADH permutation: post/pre RMSPE ratio over all units.
      placebo_statistic = "post/pre RMSPE ratio, all units",
      # Pre-period MSPE filter (ADH 2010), used only for the spaghetti plots.
      plot_filter_pre_mspe_multiple = 5,
      # A donor counts as relevant if its weight exceeds this value: it then
      # gets a leave-one-out run, and a shock-country donor above it triggers
      # the Japan rule (run_robustness.R). 1% since 2026-10-21 (user decision);
      # until then 0.001, named `loo_weight_tolerance`. Tables still print
      # weights from 0.001.
      relevant_weight = 0.01,
      conformal = TRUE,
      # Level of the Synth 1.2-0 prediction band (39_conformal_band.R; user
      # decision 2026-10-04): 90%. With 13 pre-period years (arm 2) a 95%
      # band is infinite.
      conformal_alpha = 0.10,
      # Conformal inference of Chernozhukov, Wüthrich and Zhu (2021) with
      # scinference, full-path design only (41_conformal_cwz.R; user decision
      # 2026-10-04), at conformal_alpha. Joint test of no effect in all post
      # years with moving-block permutations (the package default); iid
      # permutations (n_perm draws, seeded) as a check. Per-year intervals by
      # test inversion on a grid of effects: step in outcome units, reaching
      # `cwz_grid_margin` beyond the post-period gaps on both sides (the
      # intervals reach up to about 140 index points below the gap).
      cwz_n_perm = 5000L,
      cwz_grid_step = 0.1,
      cwz_grid_margin = 250,
      # Solver of the package's SC fit (its `lsei_type` argument): 2 =
      # limSolve::lsei via quadprog::solve.QP. The default 1 (Fortran lsei)
      # fails at many null values (IsError, negative weights down to -18),
      # which the package does not check; the failed fits split the accepted
      # sets into spurious pieces far from the gap. Type 2: no failure in
      # 42,070 grid fits of the five outcomes (2026-10-04).
      cwz_lsei_type = 2L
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
    # V cannot be transferred with the full outcome path (README §2.5).
    if (spec$outcome_predictor == "path" && spec$v_selection == "cross_validation") {
      stop(spec$variant_id, ": the full outcome path requires one-stage V.", call. = FALSE)
    }
  } else if (spec$v_selection != "none" || spec$outcome_predictor != "none") {
    stop(spec$variant_id, ": ", spec$estimator, " uses neither V nor Synth predictors.",
         call. = FALSE)
  }
  # The declared form must match the predictor structure, so that no run is
  # labelled with a form it does not use (README §2).
  form_ok <- switch(
    spec$form,
    full_path = spec$outcome_predictor == "path" &&
      spec$v_selection %in% c("direct", "identity"),
    blocks = spec$outcome_predictor == "blocks" && spec$v_selection == "one_stage" &&
      length(spec$outcome_blocks) == 1L && !is.na(spec$outcome_blocks) &&
      spec$outcome_blocks %in% 1:3,
    averaged = spec$outcome_predictor == "average" && spec$v_selection == "cross_validation",
    none = !uses_predictors
  )
  if (!form_ok) {
    stop(spec$variant_id, ": form '", spec$form, "' does not match outcome_predictor '",
         spec$outcome_predictor, "', v_selection '", spec$v_selection, "' and estimator '",
         spec$estimator, "'.", call. = FALSE)
  }
  if (spec$v_selection == "direct" && (spec$estimator != "synth" || spec$outcome_predictor != "path")) {
    stop(spec$variant_id, ": direct weights need estimator 'synth' with the full path.", call. = FALSE)
  }
  o <- spec$optimizer
  if (!is.list(o) || (length(o) && (is.null(names(o)) || any(!nzchar(names(o))))) ||
      any(c("data.prep.obj", "custom.v") %in% names(o))) {
    stop(spec$variant_id, ": `optimizer` must be a named list of Synth::synth() arguments ",
         "(without data.prep.obj and custom.v).", call. = FALSE)
  }
  m <- spec$v_multistart
  if (!is.null(m) && (!is.list(m) || !setequal(names(m), c("starts", "rounds", "log_sd")) ||
                      length(m$starts) != 1L || length(m$rounds) != 1L ||
                      !is.numeric(c(m$starts, m$rounds)) || m$starts < 0 || m$rounds < 0 ||
                      !length(m$log_sd) || any(!is.finite(m$log_sd) | m$log_sd <= 0))) {
    stop(spec$variant_id, ": `v_multistart` must be list(starts, rounds, log_sd) with ",
         "non-negative counts and positive sds.", call. = FALSE)
  }
  # Estimator-specific checks for penalized SC and SDID are added with their
  # estimators (22_, 23_; the registry entries are "todo").
  # Multiple-outcome runs may also report the arm's unfitted series
  # (`multiout_reported_series`, 2026-10-08).
  reported_extra <- if (identical(spec$estimator, "multiout")) multiout_reported_series[[spec$arm]]
  if (!length(spec$outcomes) || !all(spec$outcomes %in% c(a$outcomes, reported_extra))) {
    stop(spec$variant_id, ": outcomes must be a subset of the arm's outcomes",
         if (length(reported_extra)) " and of its reported multiple-outcome series", ".",
         call. = FALSE)
  }
  if (spec$estimator == "multiout") {
    # 21_est_mult_outcomes.R: at least two fitted series; auxiliary series are
    # annual ADH columns of the panel or Tian et al.'s outcomes.
    mo <- spec$multiout
    fitted <- c(mo$fitted_outcomes, mo$auxiliary_outcomes)
    if (length(mo$combine_method) != 1L || !mo$combine_method %in% multiout_combine_methods ||
        !is.logical(mo$fixedeff) || length(mo$fixedeff) != 1L || is.na(mo$fixedeff) ||
        !length(mo$fitted_outcomes) || !all(mo$fitted_outcomes %in% a$outcomes) ||
        !all(mo$auxiliary_outcomes %in% c("gdp", "infrate", "trade", "industry",
                                          "real_gdp_index", tian_outcome_variables)) ||
        length(fitted) < 2L || anyDuplicated(fitted)) {
      stop(spec$variant_id, ": invalid multiout settings.", call. = FALSE)
    }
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
  cross_validation <- spec$v_selection == "cross_validation"
  if (b$in_time_year > last_pre ||
      (cross_validation && last_pre - b$validation_start < 2L)) {
    stop(spec$variant_id, ": pre-period ending ", last_pre, " is too short for the windows.",
         call. = FALSE)
  }
  fit_years <- seq.int(spec$start_year, last_pre)

  spec$donors <- donors
  spec$last_pre_year <- last_pre
  spec$fit_years <- fit_years
  spec$normalization_years <- normalization_years(spec, fit_years)
  spec$post_years <- seq.int(treatment_year, spec$post_end)
  spec$anticipation_years_reported <- anticipation
  spec$plot_years <- seq.int(spec$start_year, spec$post_end)
  spec$panel_years <- seq.int(panel_start_year, spec$post_end)
  spec$outcome_definition <- outcome_definition(spec$arm, spec$outcome_measure)

  # In-time placebo: intervention moved to about the middle of the pre-period;
  # nothing after the last pre-treatment year enters. The placebo uses the
  # specification's normalization base, which must lie inside its fit years
  # (1976-1978 lies inside 1970-1979 and 1976-1982), so
  # no year after the placebo date enters any unit's scale. Under "pre_period"
  # the base is the placebo's own fit years, not the full pre-period: with the
  # full pre-period, treated and synthetic series would both average exactly
  # 100 there (the weights sum to 1), so the mean placebo gap after the
  # placebo date would mechanically equal minus the mean gap before it.
  in_time_fit <- seq.int(spec$start_year, b$in_time_year - 1L)
  in_time_normalization <- if (spec$outcome_measure != "volume_index") {
    integer()
  } else if (identical(spec$normalization_base, "pre_period")) {
    in_time_fit
  } else {
    spec$normalization_years
  }
  if (!all(in_time_normalization %in% in_time_fit)) {
    stop(spec$variant_id, ": normalization base ", format_year_set(in_time_normalization),
         " lies outside the in-time placebo's fit years ", format_year_set(in_time_fit), ".",
         call. = FALSE)
  }
  spec$in_time <- list(
    treatment_year = b$in_time_year,
    last_pre_year = b$in_time_year - 1L,
    fit_years = in_time_fit,
    normalization_years = in_time_normalization,
    post_years = seq.int(b$in_time_year, last_pre),
    plot_years = seq.int(spec$start_year, last_pre),
    panel_id = panel_id(spec$arm, spec$outcome_measure, in_time_normalization, spec$start_year)
  )

  if (uses_predictors) {
    # Cross-validation: fixed ADH-style windows (main = validation window).
    # One stage: covariates over the last `covariate_years` pre-treatment years.
    main_years <- if (cross_validation) {
      seq.int(b$validation_start, last_pre)
    } else {
      covariate_window(last_pre, spec$start_year, b$covariate_years)
    }
    spec$stages <- synth_stages(spec, list(
      fit_years = fit_years, train_years = b$train_years, main_years = main_years,
      normalization_years = spec$normalization_years
    ))
    check_stage_windows(spec$stages, fit_years, spec$variant_id)
    problem <- normalization_base_problem(spec, spec$stages, spec$normalization_years)
    if (!is.null(problem)) stop(spec$variant_id, ": ", problem, call. = FALSE)
    if (cross_validation) {
      # Alternative 1 has no in-time placebo: under
      # the 1976-1978 base a cross-validated placebo is not defined (the base
      # would reach its validation window), and the design is reported for its
      # fit only.
      spec$in_time <- NULL
    } else {
      spec$in_time$stages <- synth_stages(spec, list(
        fit_years = in_time_fit,
        main_years = covariate_window(b$in_time_year - 1L, spec$start_year, b$covariate_years),
        normalization_years = in_time_normalization
      ))
      check_stage_windows(spec$in_time$stages, in_time_fit, paste(spec$variant_id, "in-time"))
      in_time_problem <- normalization_base_problem(spec, spec$in_time$stages, in_time_normalization)
      if (!is.null(in_time_problem)) stop(spec$variant_id, " in-time: ", in_time_problem, call. = FALSE)
    }
  }

  spec$panel_id <- panel_id(spec$arm, spec$outcome_measure, spec$normalization_years,
                            spec$start_year)
  spec$output_dir <- do.call(file.path, as.list(c(output_root(), spec$arm, spec$variant_id)))
  spec
}

#' Normalization window of the volume index
#'
#' `normalization_base` holds years (base specification 1976-1978) or "pre_period" (the
#' whole fit window; no registered variant since 2026-09-30). The base must
#' lie inside the fit window, so no post-treatment value enters any unit's
#' scale. The nominal rate is not indexed.
normalization_years <- function(spec, fit_years) {
  if (spec$outcome_measure != "volume_index") return(integer())
  base <- spec$normalization_base
  if (identical(base, "pre_period")) return(fit_years)
  base <- as.integer(base)
  if (!length(base) || anyNA(base) || !identical(base, seq.int(min(base), max(base))) ||
      !all(base %in% fit_years)) {
    stop(spec$variant_id, ": normalization_base must be consecutive years inside the fit ",
         "window ", format_year_set(fit_years), ".", call. = FALSE)
  }
  base
}

#' Why a normalization base is incompatible with a set of Synth stages (NULL if
#' it is compatible)
#'
#' An outcome predictor averaged exactly over the base is 100 for every unit
#' and so constant (under the log scale about 0 and nearly constant; treated
#' the same way); this covers a one-year base with the full path and a block
#' that equals the base. Under cross-validated V the base must also end before
#' the validation window (the main stage's predictor window); otherwise the
#' training predictors carry validation-window information, and it must not
#' equal the training window. "pre_period" (whole fit window; no registered variant)
#' is exempt: it is only used with one-stage V, which has no training stage.
normalization_base_problem <- function(spec, stages, base) {
  if (spec$outcome_measure != "volume_index" || identical(spec$normalization_base, "pre_period")) {
    return(NULL)
  }
  outcome <- spec$outcome_definition$variable
  for (s in stages) {
    for (x in s$special) {
      if (identical(x[[1L]], outcome) && setequal(x[[2L]], base)) {
        return(paste0("the outcome predictor over ", format_year_set(base),
                      " equals the normalization base and is constant (100; about 0 ",
                      "under the log scale)."))
      }
    }
  }
  training <- stages$training
  if (!is.null(training)) {
    if (max(base) >= min(stages$main$predictor_years)) {
      return(paste0("normalization base ", format_year_set(base), " reaches the validation window ",
                    format_year_set(stages$main$predictor_years), "."))
    }
    if (setequal(base, training$predictor_years)) {
      return("normalization base equals the training window; the training outcome average would be 100.")
    }
  }
  NULL
}

#' Id of the prepared panel: arm, outcome measure (with the index scale) and
#' normalization window
#'
#' An index panel exists once per scale and normalization window, e.g.
#' "gfcf_total_logindex_1976-1978" for the arm-1 base specification under the
#' log scale ("gfcf_total_index_1976-1978" under the level scale, the only
#' scale until 2026-10-24). A specification that starts before its arm's
#' first data year has its own panel (its donor pool from its start year; 13_
#' `panel_scope()`), marked "_from<year>", e.g.
#' "new_assets_branch_logindex_1976-1978_from1970".
panel_id <- function(arm, outcome_measure, normalization_years,
                     start_year = arm_definition(arm)$start_year) {
  paste(c(
    arm,
    if (outcome_measure == "volume_index") {
      c(if (index_scale == "log") "logindex" else "index", format_year_set(normalization_years))
    } else {
      "rate"
    },
    if (start_year < arm_definition(arm)$start_year) paste0("from", start_year),
    # The treated vintage (since 2026-11-04): none for StaLa, "rev2005" otherwise.
    if (treated_vintage != "stala") treated_vintage
  ), collapse = "_")
}

#' Predictor and loss windows lie inside the fit window
#'
#' Schooling is exempt from the window check: it is observed every five years
#' (ADH), so its points may lie before the fit window (1965 for a 1970 start),
#' but never after its last year. Under cross-validation the training window
#' must also end before the validation window.
check_stage_windows <- function(stages, fit_years, label) {
  exempt <- "schooling"
  for (name in names(stages)) {
    s <- stages[[name]]
    for (x in s$special) {
      if (x[[1L]] == "schooling" && any(x[[2L]] > max(fit_years))) {
        stop(label, ", ", name, " stage: ", x[[1L]], " lies after the fit window ending ",
             max(fit_years), ".", call. = FALSE)
      }
    }
    years <- c(s$optimize_years,
               if (length(s$regular)) s$predictor_years,
               unlist(lapply(s$special, function(x) if (!x[[1L]] %in% exempt) x[[2L]])),
               unlist(lapply(s$untargeted, `[[`, 2L)))
    if (!all(years %in% fit_years)) {
      stop(label, ", ", name, " stage: windows reach outside ", format_year_set(fit_years), ".",
           call. = FALSE)
    }
  }
  if (!is.null(stages$training)) {
    if (!identical(stages$training$optimize_years, stages$main$predictor_years)) {
      stop(label, ": the validation window must equal the main predictor window.", call. = FALSE)
    }
    if (max(stages$training$predictor_years) >= min(stages$main$predictor_years)) {
      stop(label, ": the training window must end before the validation window.", call. = FALSE)
    }
  }
  invisible(TRUE)
}

# ---------------------------------------------------------------------------
# Variant registry (README §2.1, §2.2)
# ---------------------------------------------------------------------------

# Deltas applied for each form before the variant's own delta.
form_deltas <- list(
  full_path = list(outcome_predictor = "path", v_selection = "direct"),
  # The number of blocks is set by the variant (`blocks_variant()`).
  blocks = list(outcome_predictor = "blocks", v_selection = "one_stage"),
  # ADH (2015) cross-validation.
  averaged = list(outcome_predictor = "average", v_selection = "cross_validation"),
  none = list(outcome_predictor = "none", covariates = "none", v_selection = "none")
)

#' The selected candidate of each arm, named by arm
#'
#' Reads Output/selection/selection.csv (index) or
#' Output/selection/rate/selection.csv (rate, since 2026-10-06), written by
#' 35_estimator_selection.R, and checks it against the candidates.
selected_variants <- function(measure = "volume_index") {
  path <- file.path(scm_root, selection_rel(measure, "selection.csv"))
  if (!file.exists(path)) {
    stop("Missing ", path, ". Run R/35_estimator_selection.R",
         if (measure == "nominal_rate") " rate", " first.", call. = FALSE)
  }
  x <- utils::read.csv(path)
  require_columns(x, c("arm", "selected"), "selection.csv")
  if (!setequal(x$arm, names(selection_candidates)) || anyDuplicated(x$arm) ||
      !all(mapply(function(a, v) v %in% candidates_of(a, measure), x$arm, x$selected))) {
    stop("selection.csv: expected one selected candidate per arm.", call. = FALSE)
  }
  stats::setNames(x$selected, x$arm)
}

#' Arm-variant pairs of an entry script's arguments
#'
#' A variant id runs in every arm it is defined for, "arm:variant" in that arm
#' only; "selected" (the default) stands for the selected candidate of each
#' arm (`selected_variants()`). "selected_rate" (since 2026-10-06) stands for
#' the variant `rate` on the rate selection's candidate of each arm
#' (`selected_variants("nominal_rate")`), in column `base`; where that is the
#' index's selected candidate, `base` stays NA and the run is plain `rate`.
#' "<arm>:<variant>_on_<candidate>" (since 2026-10-12) builds a variant on a
#' candidate (`on_candidate`) on that candidate, e.g.
#' "gfcf_total:spill_trade_on_blocks3" (the id and output folder of
#' `variant_specification(base = )`); `base` holds the candidate. Only scripts
#' that pass `base` on may accept it (`allow_base`).
run_targets <- function(args, allow_base = FALSE) {
  if (!length(args)) args <- "selected"
  out <- list()
  for (v in args) {
    if (grepl(":", v, fixed = TRUE)) {
      parts <- strsplit(v, ":", fixed = TRUE)[[1L]]
      # "<arm>:<variant>_on_<candidate>" (since 2026-10-12): a variant on a
      # candidate other than the selected one, e.g. gfcf_total:rate_on_blocks3.
      # The candidate is validated by variant_specification(), against the
      # candidates of the variant's outcome measure (the rate also allows
      # arm-2 `blocks2`); until 2026-10-21 it was checked here against the
      # index candidates only, which rejected new_assets_branch:rate_on_blocks2.
      on <- if (length(parts) == 2L) regmatches(parts[2L], regexec("^(.+)_on_(.+)$", parts[2L]))[[1L]]
      base <- NA_character_
      if (length(on) == 3L && isTRUE(variant_registry[[on[2L]]]$on_candidate)) {
        parts[2L] <- on[2L]
        base <- on[3L]
      }
      if (length(parts) != 2L || !parts[1L] %in% names(arms) ||
          is.null(variant_registry[[parts[2L]]]) || !parts[1L] %in% variant_registry[[parts[2L]]]$arms) {
        stop("Unknown arm:variant target: ", v, call. = FALSE)
      }
      out[[length(out) + 1L]] <- data.frame(arm = parts[1L], variant = parts[2L], base = base)
    } else if (identical(v, "selected")) {
      s <- selected_variants()
      out[[length(out) + 1L]] <- data.frame(arm = names(s), variant = unname(s), base = NA_character_)
    } else if (identical(v, "selected_rate")) {
      s <- selected_variants("nominal_rate")
      own <- s != selected_variants()[names(s)]
      out[[length(out) + 1L]] <- data.frame(arm = names(s), variant = "rate",
                                            base = ifelse(own, unname(s), NA_character_))
    } else {
      if (is.null(variant_registry[[v]])) stop("Unknown variant: ", v, call. = FALSE)
      a <- intersect(names(arms), variant_registry[[v]]$arms)
      out[[length(out) + 1L]] <- data.frame(arm = a, variant = rep(v, length(a)), base = NA_character_)
    }
  }
  out <- unique(do.call(rbind, out))
  rownames(out) <- NULL
  if (!allow_base && any(!is.na(out$base))) {
    stop("A target on a non-default base candidate (selected_rate, <arm>:<variant>_on_<candidate>) ",
         "is accepted only by run_headline.R and R/30_inference.R.", call. = FALSE)
  }
  out
}

#' Donors of `pool` in the shock-country list (README §5)
#'
#' Reads the list written by R/15_shock_countries.R (IMF systemic crisis
#' reaching the post-treatment period 1989-2002 with output loss above 10%). The resolved codes enter the
#' specification, so a changed list changes the specification hash.
shock_donors <- function(pool) {
  # The vintage's own list (since 2026-11-04): the rule depends on the
  # post-period, which ends in 2006 in the Revision-2005 run.
  path <- prepared_file("shock_countries.csv")
  if (!file.exists(path)) {
    stop("Missing ", path, ". Run R/15_shock_countries.R first",
         if (treated_vintage != "stala") paste0(" with SCM_TREATED_VINTAGE=", treated_vintage), ".",
         call. = FALSE)
  }
  if (treated_vintage != "stala") {
    window <- utils::read.csv(prepared_file("shock_window.csv"))
    if (!identical(as.integer(window$post_end), post_end_year)) {
      stop(path, " was built for a post-period ending in ", window$post_end, ", not ",
           post_end_year, ". Rerun R/15_shock_countries.R.", call. = FALSE)
    }
  }
  shock <- utils::read.csv(path)
  require_columns(shock, c("iso3_adh16", "adh16_donor"), "shock_countries.csv")
  codes <- shock$iso3_adh16[shock$adh16_donor %in% TRUE]
  if (anyNA(codes) || !all(codes %in% donor_pool_adh16)) {
    stop("shock_countries.csv: invalid ADH-16 codes.", call. = FALSE)
  }
  intersect(pool, codes)
}

#' Donors of `pool` that are trade-exposed to West Germany (README §5)
#'
#' Reads the table written by R/16_trade_exposure.R: (exports to + imports from
#' West Germany) / donor GDP, mean over 1984-1988, at or above 10 percent. The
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

# Tian, Lee and Panchenko's (2026) nine matching outcomes of their German
# application (Germany.R, Table 2), as columns of the prepared file
# Data/Prepared/tian_outcomes_1985-1988.csv (12_ `tian_matching_variables()`,
# 13_ `build_tian_outcomes()`). Variant `mo_tian`.
tian_outcome_variables <- c(
  "tian_social_exp_private", "tian_energy_per_gdp", "tian_electricity_pc",
  "tian_patents_pc", "tian_gdp_growth", "tian_cpi_inflation", "tian_trade_openness",
  "tian_tax_revenue", "tian_gdp_pc"
)

# Series that the multiple-outcome runs of an arm report but never fit, beyond
# the arm's outcomes (user decision 2026-10-08: "total GFCF along with total
# Neue Anlagen should both be displayed as reported but unfitted outcomes").
# Arm 2: `total_gfcf`, a column of the arm-2 volume-index panels (13_):
# West10's StaLa real GFCF (the arm-1 treated series) against the donors'
# STAN total GFCF, the donor series of `new_assets_total`. The concept-matched
# counterpart of the Neue Anlagen total (README §2.0, concept drift).
# Not in the Revision-2005 run (user decision 2026-11-05): its West10 arm-1
# series is total new fixed assets, so `total_gfcf` would repeat the total.
multiout_reported_series <- list(gfcf_total = character(),
                                 new_assets_branch = if (treated_vintage == "rev2005") character() else "total_gfcf")

#' Multiple-outcome SCM delta (Tian, Lee and Panchenko 2026; Sun, Ben-Michael
#' and Feller 2025; 21_est_mult_outcomes.R; README §3, §9)
#'
#' `outcomes` are the reported outcomes (every outcome of the arm and, since
#' 2026-10-08, the arm's `multiout_reported_series`); the weights
#' are fitted on `fitted_outcomes` and `auxiliary_outcomes`, each in the fit
#' years in which every unit has it. Fitted: GFCF (arm 1) or the three branches
#' (arm 2; the total is their sum, reported with the branch weights, not
#' fitted). Auxiliary: `auxiliary` if given (`mo_concat_gdp`), Tian et al.'s
#' nine outcomes if `tian` (`mo_tian`), otherwise ADH gdp, infrate and trade
#' in arm 1 (superseded 2026-10-05) and none in arm 2. `start_year`/
#' `donor_pool` for the 1970 designs.
multiout_delta <- function(combine_method, tian = FALSE, start_year = NULL, donor_pool = NULL,
                           auxiliary = NULL) {
  aux_given <- auxiliary
  function(a) {
    fitted <- if (a$arm == "gfcf_total") "gfcf_total" else c("agriculture", "producing_industry", "services")
    auxiliary <- if (!is.null(aux_given)) {
      aux_given
    } else if (tian) {
      tian_outcome_variables
    } else if (a$arm == "gfcf_total") {
      # Annual ADH series over the fit years (1970-1988); fitted only, their
      # treated values after 1988 are not effects (pitfall 5).
      c("gdp", "infrate", "trade")
    } else {
      character()
    }
    c(list(
      estimator = "multiout",
      outcomes = c(a$outcomes, multiout_reported_series[[a$arm]]),
      multiout = list(
        combine_method = combine_method,
        fitted_outcomes = fitted,
        auxiliary_outcomes = auxiliary,
        # De-meaned estimators: Sun et al. eq. (1); Tian et al. Online
        # Appendix B.1 and their Sweden application (pitfall 2). With Tian's
        # outcomes levels, as in Germany.R (user decision 2026-10-05): over
        # four years de-meaning would remove the cross-country levels these
        # outcomes carry.
        fixedeff = !tian
      )
    ), if (!is.null(start_year)) list(start_year = start_year),
    if (!is.null(donor_pool)) list(donor_pool = donor_pool))
  }
}

#' One registry entry
#'
#' `section` and `status` may be named by arm. Status: "ready" (fully
#' specified), "open" (a design choice awaits the user), "optional" (only if
#' time and space allow), "conditional" (runs only if its trigger holds),
#' "reference" (fitted and documented only; not used for results),
#' "superseded" (replaced by the estimator selection of 2026-10-01; buildable
#' for the diagnostics and the archive, not run), "rate_only" (a selection
#' candidate built only as a base of `rate` for the rate selection; since
#' 2026-10-06), "todo" (cannot be built yet). `checks` (README §2.1): "full"
#' = fit, ADH Tables 1-2, in-space placebos with the permutation test
#' (30_inference.R), in-time placebo and leave-one-out; "fit_only" = the main
#' fit, reported in the robustness table. `delta(a)` receives the arm definition.
#' `on_candidate = TRUE` (robustness variants): the delta is applied to a
#' selection candidate (`robustness_base()`), whose form the variant takes;
#' `forms` is then "candidate".
variant_entry <- function(arms, section, forms, description, delta = function(a) list(),
                          status = "ready", checks = "fit_only", note = "", on_candidate = FALSE) {
  if (!checks %in% check_levels) stop("Unknown checks: ", checks, call. = FALSE)
  if (on_candidate && !identical(forms, "candidate")) {
    stop("A variant on a candidate has forms = 'candidate'.", call. = FALSE)
  }
  list(arms = arms, section = section, forms = forms, description = description,
       delta = delta, status = status, checks = checks, note = note, on_candidate = on_candidate)
}

both_arms <- names(arms)

#' The selection candidate the robustness variants of an arm are built on by
#' default: the arm's selected candidate (`selected_variants()`, from
#' Output/selection/selection.csv; user decision 2026-10-06), so the variants
#' follow the headline when the selection changes. Currently arm 1 `blocks3`,
#' arm 2 `full_path`. Until 2026-10-06 always `full_path`.
robustness_base <- function(arm) selected_variants()[[arm]]

#' Registry entry of an arm-2 multiple-outcome variant without the
#' trade-exposed donors (`spill_trade` rule, README §5; user request
#' 2026-10-08): the base variant's delta plus `excluded_donors`
mo_spill_variant <- function(base_delta, base_id) {
  variant_entry(
    "new_assets_branch", "appendix", "none",
    paste0("as ", base_id, " without the trade-exposed donors (spill_trade rule: AUT, BEL, NLD ",
           "excluded; 5 donors left)"),
    delta = function(a) c(base_delta(a), list(excluded_donors = trade_exposed_donors(a$donor_pool))),
    note = paste("limited decisive power: the rule removes the donors that carry most of the MO",
                 "weight and leaves 5 donors (user 2026-10-08)")
  )
}

#' Registry entry of a `blocks` candidate with `k` outcome blocks
blocks_variant <- function(k, arms) {
  variant_entry(
    arms, "main", "blocks",
    paste0("selection candidate: the ", k, " most recent five-year outcome average(s) before ",
           "the cutoff plus the covariates, V by the one-stage outcome fit over the whole ",
           "pre-period (optimx 'All' search)"),
    delta = function(a) list(outcome_blocks = as.integer(k)),
    checks = "full",
    note = "full checks are run for the selected candidate only (user decision 2026-10-01)"
  )
}

variant_registry <- list(
  # --- Main text (README §2.1) ---
  # Selection candidates (35_estimator_selection.R); the selected one is the
  # headline of its arm.
  full_path = variant_entry(
    both_arms, "main", "full_path",
    paste("selection candidate: every pre-period outcome year, W minimizing the pre-treatment",
          "outcome fit directly (no V; Kaul et al. 2022); covariates in the balance table only"),
    checks = "full",
    note = paste("equals the attainable optimum of the earlier full-path-plus-covariates design;",
                 "base of the robustness variants where selected (robustness_base())")
  ),
  blocks1 = blocks_variant(1L, both_arms),
  # Arm 1 for the index; arm 2's second training block (1976-1978) equals the
  # normalization base and is constant (100; about 0 under the log scale
  # since 2026-10-24). In arm 2 status "rate_only"
  # (since 2026-10-06): built only as a base of `rate` for the rate selection
  # (`selection_candidates_rate`), never by `arm_specifications()`.
  blocks2 = modifyList(blocks_variant(2L, both_arms), list(
    status = c(gfcf_total = "ready", new_assets_branch = "rate_only"),
    note = paste("full checks are run for the selected candidate only (user decision 2026-10-01);",
                 "arm 2: candidate of the rate selection only (2026-10-06)")
  )),
  blocks3 = blocks_variant(3L, "gfcf_total"),
  # `two_avg` (superseded Alternative 2: two outcome averages 1976-1984 and
  # 1985-1988 plus the covariates, Synth's default V search) was removed on
  # 2026-10-06 (user decision): the estimator selection, whose `blocks`
  # candidates are its systematic successor, made it unnecessary.
  adh_cv = variant_entry(
    both_arms, "main", "averaged",
    paste("superseded Alternative 1: as close to ADH (2015) as possible; cross-validation with",
          "one outcome average, training 1971-1980 / 1976-1982, validation and main window",
          "1981-1988 / 1983-1988"),
    status = "superseded",
    note = paste("dropped 2026-10-01: V transferred between stages can be ambiguous (Kloessner",
                 "et al. 2018); replaced by the estimator selection")
  ),
  no_shock = variant_entry(
    both_arms, "main", "candidate",
    "shock-country donors excluded (README §5)",
    delta = function(a) list(excluded_donors = shock_donors(a$donor_pool)),
    # Japan rule (README §2.1): run only for a reported arm-1 West10 fit that
    # gives JPN a weight above `inference$relevant_weight`; otherwise the
    # thesis states JPN's zero weight.
    status = "conditional",
    note = "arm 1: JPN; arm 2: no STAN-8 donor qualifies, so the variant equals its base candidate",
    on_candidate = TRUE
  ),
  # On `blocks3` the third block (1976-1978) equals the normalization base
  # and is dropped (`outcome_block_windows()`), so two blocks remain.
  donors_stan76 = variant_entry(
    "gfcf_total", "main", "candidate",
    "GFCF against the STAN-8 donors from 1976 (bridge between the arms)",
    delta = function(a) list(donor_pool = donor_pool_stan8, start_year = 1976L),
    on_candidate = TRUE
  ),
  timing_1990 = variant_entry(
    both_arms, "main", "candidate",
    "ADH timing: first treated year 1990 (pre-period ends 1989)",
    delta = function(a) list(treatment_year = reunification_year),
    on_candidate = TRUE
  ),
  backdate = variant_entry(
    both_arms, "main", "candidate",
    # Built from `backdate_years`, so it cannot go stale again (it said
    # 1983/1986 until 2026-11-01, after the date had moved to 1985, then 1984).
    paste("treatment date moved back (Abadie 2021):",
          paste(backdate_years, "with start", names(backdate_years), collapse = ", ")),
    delta = function(a) list(treatment_year = backdate_year(a$start_year)),
    on_candidate = TRUE
  ),
  # The single spillover check; Austria is covered by leave-one-out where it
  # has weight (README §2.1).
  spill_trade = variant_entry(
    both_arms, "main", "candidate",
    paste("spillover trade rule: donors with merchandise trade with West Germany",
          ">= 10% of donor GDP (mean 1984-1988) excluded (README §5)"),
    delta = function(a) list(excluded_donors = trade_exposed_donors(a$donor_pool)),
    checks = "full",
    note = "arm 1 drops AUT, BEL, CHE, NLD; arm 2 drops AUT, BEL, NLD (5 donors left); DNK borderline",
    on_candidate = TRUE
  ),
  # Headline form only: the variant changes the outcome measure, not the
  # design, and is compared with the headline. In arm 1 the dropped covariate
  # would equal the outcome. A short entry in the main text.
  rate = variant_entry(
    both_arms, "main", "candidate",
    "nominal investment / nominal GDP; the investment covariate (gfcf_share) dropped",
    delta = function(a) list(outcome_measure = "nominal_rate",
                             covariates = paste0(covariate_base_set, "_without_invest")),
    checks = "full",
    note = "headline form only",
    on_candidate = TRUE
  ),
  # 21_est_mult_outcomes.R: weights from augsynth::augsynth_multiout() (Sun et
  # al.'s package; user decision 2026-10-05), plain SCM. Since 2026-10-08
  # (user request: leave-one-out and basic inference) the three arm-2
  # estimators `mo_concat`, `mo_avg`, `mo_combined` get the full checks
  # (run_headline.R `run_multiout_full()`, 30_inference.R); the arm-1 entries
  # of `mo_concat`/`mo_avg` stay superseded and are not run. Arm 2 fits the three
  # branches; the total is reported with the branch weights, not fitted.
  # Arm 1 (GFCF + ADH gdp, infrate, trade) superseded on 2026-10-05 (user
  # decision): not requested; inflation shares little of GFCF's factor
  # structure, and `mo_avg` averaged GFCF with inflation; arm 1 keeps
  # `mo_tian`. (ADH's nominal gdp is mostly a common trend; real GDP does
  # share GFCF's structure, README §2.2.)
  mo_concat = variant_entry(
    both_arms, c(gfcf_total = "appendix", new_assets_branch = "main"), "none",
    paste("multiple-outcome SCM, concatenated weights (Sun et al. 2025; = Tian et al. 2026",
          "eq. 2.6), de-meaned; arm 2 the three branches, STAN-8, 1976-1988"),
    delta = multiout_delta("concat"),
    status = c(gfcf_total = "superseded", new_assets_branch = "ready"),
    checks = "full",
    note = "arm 2: the total is reported with the branch weights, not fitted"
  ),
  mo_avg = variant_entry(
    both_arms, c(gfcf_total = "appendix", new_assets_branch = "main"), "none",
    "multiple-outcome SCM, averaged weights (Sun et al. 2025), de-meaned; same series",
    delta = multiout_delta("avg"),
    status = c(gfcf_total = "superseded", new_assets_branch = "ready"),
    checks = "full",
    note = "arm 2: the total is reported with the branch weights, not fitted"
  ),
  # Arm-1 multiple-outcome run with related outcomes that share GFCF's factor
  # structure (user decision 2026-10-05; README §2.2): real GDP, measured like
  # the outcome (`real_gdp_index`, 13_), and ADH trade openness; inflation
  # excluded (no shared structure), concatenated only (averaging trade with
  # GFCF fails the same-direction requirement, Sun et al. Assumption 4).
  mo_concat_gdp = variant_entry(
    "gfcf_total", "appendix", "none",
    paste("multiple-outcome SCM, concatenated weights, de-meaned: GFCF plus real GDP",
          "(index, SNA93 donors / StaLa West10) and trade openness, 1970-1988"),
    delta = multiout_delta("concat", auxiliary = c("real_gdp_index", "trade")),
    note = "replaces the superseded arm-1 mo_concat / mo_avg (GFCF + ADH gdp, infrate, trade)"
  ),
  # Sun et al.'s (2025, §4.5) combined-weights sensitivity for the main arm-2
  # design (user decision 2026-10-05): nu by their heuristic (21_; since
  # 2026-10-08 as printed, sqrt(q_avg / q_cat), on their unsquared objective).
  mo_combined = variant_entry(
    "new_assets_branch", "main", "none",
    paste("multiple-outcome SCM, combined weights (Sun et al. 2025, §4.5: argmin",
          "nu q_avg + (1 - nu) q_cat, nu = sqrt(q_avg / q_cat) at the concatenated weights;",
          "solved with augsynth 'avg_concat'), de-meaned; same series"),
    delta = multiout_delta("avg_concat"),
    checks = "full",
    note = "sensitivity of mo_concat / mo_avg"
  ),
  # Arm-2 multiple-outcome runs with total real GDP as an additional matched
  # series (user decisions 2026-10-08): matched only, i.e. GDP enters the
  # weights over the fit years and its post-1988 path is not reported; total
  # real GDP as an index (`real_gdp_index`, 1976-1978 = 100 like the outcomes,
  # so levels play no role; SNA93 B1_GE/V donors, StaLa West10); no trade; new
  # variants beside the branch-only `mo_concat`/`mo_avg`/`mo_combined`; no
  # inclusion rule fixed. Averaging is admissible under Sun et al.'s
  # Assumption 4 (GDP and investment both procyclical); agriculture's common
  # component runs against GDP's (README §4).
  mo_concat_plus_gdp = variant_entry(
    "new_assets_branch", "main", "none",
    paste("as mo_concat plus total real GDP (index; SNA93 donors, StaLa West10) as a matched",
          "series, concatenated, de-meaned, STAN-8, 1976-1988"),
    delta = multiout_delta("concat", auxiliary = "real_gdp_index"),
    checks = "full",
    note = "GDP matched only, not reported; role open (no inclusion rule, user 2026-10-08)"
  ),
  mo_avg_plus_gdp = variant_entry(
    "new_assets_branch", "main", "none",
    "as mo_avg plus total real GDP (index) as a matched series, averaged, de-meaned",
    delta = multiout_delta("avg", auxiliary = "real_gdp_index"),
    checks = "full",
    note = "GDP matched only, not reported; role open (no inclusion rule, user 2026-10-08)"
  ),
  mo_combined_plus_gdp = variant_entry(
    "new_assets_branch", "main", "none",
    paste("as mo_combined plus total real GDP (index) as a matched series, combined weights",
          "(Sun et al.'s heuristic), de-meaned"),
    delta = multiout_delta("avg_concat", auxiliary = "real_gdp_index"),
    checks = "full",
    note = "GDP matched only, not reported; role open (no inclusion rule, user 2026-10-08)"
  ),
  # The six arm-2 MO estimators without the trade-exposed donors (`spill_trade`
  # rule, README §5; user request 2026-10-08). Limited decisive power: the rule
  # removes AUT, BEL and NLD, which carry most of the MO weight, and leaves 5
  # donors. Fit only.
  mo_concat_spill = mo_spill_variant(multiout_delta("concat"), "mo_concat"),
  mo_avg_spill = mo_spill_variant(multiout_delta("avg"), "mo_avg"),
  mo_combined_spill = mo_spill_variant(multiout_delta("avg_concat"), "mo_combined"),
  mo_concat_plus_gdp_spill = mo_spill_variant(
    multiout_delta("concat", auxiliary = "real_gdp_index"), "mo_concat_plus_gdp"),
  mo_avg_plus_gdp_spill = mo_spill_variant(
    multiout_delta("avg", auxiliary = "real_gdp_index"), "mo_avg_plus_gdp"),
  mo_combined_plus_gdp_spill = mo_spill_variant(
    multiout_delta("avg_concat", auxiliary = "real_gdp_index"), "mo_combined_plus_gdp"),
  # Longer arm-2 pre-period without Austria (user decision 2026-10-05): STAN-7
  # from 1970, own panel (`panel_id()`). `mo_concat_noaut` separates the effect
  # of dropping AUT from that of the six added years. Full checks (placebos,
  # leave-one-out, permutation test; 8 units, smallest p 1/8) since 2026-10-25
  # (user request: they are main-section variants); fit only until then.
  mo_concat_1970 = variant_entry(
    "new_assets_branch", "main", "none",
    "as mo_concat, STAN-7 (AUT dropped: no STAN data 1970-1975), 1970-1988",
    delta = multiout_delta("concat", start_year = 1970L, donor_pool = donor_pool_stan7),
    checks = "full",
    note = "arm 2: the total is reported with the branch weights, not fitted"
  ),
  mo_avg_1970 = variant_entry(
    "new_assets_branch", "main", "none",
    "as mo_avg, STAN-7 (AUT dropped: no STAN data 1970-1975), 1970-1988",
    delta = multiout_delta("avg", start_year = 1970L, donor_pool = donor_pool_stan7),
    checks = "full",
    note = "arm 2: the total is reported with the branch weights, not fitted"
  ),
  mo_concat_noaut = variant_entry(
    "new_assets_branch", "appendix", "none",
    "bridge: as mo_concat without AUT, 1976-1988 (between mo_concat and mo_concat_1970)",
    delta = function(a) c(multiout_delta("concat")(a), list(excluded_donors = "AUT")),
    status = "reference"
  ),
  # Tian et al.'s German exercise: their nine outcomes (their data replace
  # ADH's where both have a variable: CPI inflation instead of `infrate`) plus
  # the arm's investment series, concatenated, in levels. Each series is
  # matched in the pre-treatment years in which every unit has it (Tian et al.
  # Online Appendix B.3.2; user decision 2026-10-05: the longest possible
  # window): GFCF 1970-1988 / branches 1976-1988, Tian's outcomes 1985-1988
  # (their OECD extract starts in 1985).
  # Arm 2 moved from the main section to the appendix on 2026-10-08 (user
  # decision: "appendix or not at all"; whether it is reported is open).
  mo_tian = variant_entry(
    both_arms, "appendix", "none",
    paste("multiple-outcome SCM on Tian et al.'s (2026) nine outcomes plus GFCF (arm 1) or",
          "the three branches (arm 2), concatenated weights, levels; investment series over",
          "the whole pre-period, Tian's outcomes over 1985-1988"),
    delta = multiout_delta("concat", tian = TRUE),
    note = paste("no in-time placebo or backdating (Tian's data start in 1985); private social",
                 "expenditure matched in 1985 and 1988 only (NOR missing 1986-1987); until",
                 "2026-10-05 arm 1 only, with GFCF matched over 1985-1988 only")
  ),
  # `mo_tian` on the Austria-free 1970 design of `mo_concat_1970` (user
  # decision 2026-10-06): branches over 1970-1988 with the STAN-7 donors;
  # Tian's outcomes still over 1985-1988, so only the branch part is longer.
  mo_tian_1970 = variant_entry(
    "new_assets_branch", "appendix", "none",
    "as mo_tian, STAN-7 (AUT dropped: no STAN data 1970-1975), branches over 1970-1988",
    delta = multiout_delta("concat", tian = TRUE, start_year = 1970L, donor_pool = donor_pool_stan7),
    note = "no in-time placebo or backdating (Tian's data start in 1985); the total is reported with the branch weights, not fitted"
  ),
  # --- Appendix (README §2.2) ---
  # Penalized SC follows the authors' code (Abadie and L'Hour 2021; pensynth,
  # SOURCES.md §4.4; README §9 pitfall 11):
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
    # Not implemented yet (22_est_psc.R does not exist).
    status = "todo",
    # Transfer choices for one aggregate treated unit: gaps pooled over donors
    # and post years; all donors in the leave-one-out; lambda re-selected by
    # the same rule in every placebo and leave-one-out run (the paper's
    # permutation test holds lambda fixed).
    note = paste("lambda re-selected by the same rule in every placebo and LOO run;",
                 "arm 2 optional; README §9 pitfall 11")
  ),
  sdid = variant_entry(
    both_arms, "appendix", "none",
    "synthetic DiD (synthdid); report the time weights",
    delta = function(a) list(estimator = "sdid"),
    # Only if time and space allow; not implemented yet (23_est_sdid.R).
    status = "todo"
  ),
  outcome_only = variant_entry(
    both_arms, "appendix", "full_path",
    "full outcome path without covariates",
    delta = function(a) list(covariates = "none"),
    status = "superseded",
    note = paste("since 2026-10-01 the full path itself is outcome-only (direct W); this variant",
                 "only drops the covariates from the balance table")
  )
)

# ---------------------------------------------------------------------------
# Building specifications
# ---------------------------------------------------------------------------

per_arm <- function(x, arm) if (length(x) > 1L || !is.null(names(x))) unname(x[[arm]]) else x

#' Variant id: the variant name, with the form appended for variants that run
#' on more than one form (none at present).
variant_id <- function(variant, form) {
  entry <- variant_registry[[variant]]
  if (length(entry$forms) > 1L && form != entry$forms[[1L]]) paste0(variant, "_", form) else variant
}

# Donor column order of a V-search design (user decision 2026-11-07, "Yes,
# use the better one"; README §10). Synth's V search can stop at different
# local optima depending on the order of the donor columns (38_). In the
# Revision-2005 run the project's multiple-start search of arm-1 `blocks3`
# stops at pre-RMSPE 3.1147 (mean gap 1989-2006 -4.72), while donor order 7
# of 38_, genoud and donor orders 2 and 10 reach a better optimum (2.7508,
# -0.67). Following the supervisor's rule of 2026-10-12 ("several starting
# values, the best solution by pre-period MSPE"), applied over every search
# run, `blocks3` in that run searches V with its donor columns in order 7
# (Output/vintage_rev2005/gfcf_total/blocks3/inference/
# donor_order_check.csv, order 7). Every fit of the design uses it: the main
# fit, the in-time placebo, the in-space placebos (each placebo donor's
# column takes West10, as Synth::synth_placebos() swaps it), leave-one-out
# and the robustness variants built on `blocks3`, each restricted to its own
# donors in this relative order (20_ `donor_search_order()`). Not used by the
# estimator selection (35_ evaluates every candidate in the ascending order,
# so the headline choice is unchanged) or by the genoud benchmark
# (20_ `genoud_specification()`). The default StaLa run has no donor order:
# its canonical fit is already the best of its ten donor orders.
design_donor_orders <- list(
  rev2005 = list(gfcf_total = list(
    blocks3 = c("AUT", "GRC", "BEL", "AUS", "ESP", "NOR", "FRA", "CHE", "JPN", "GBR", "NZL", "PRT",
                "USA", "DNK", "NLD", "ITA")
  ))
)

#' Donor order of a design in this run (NULL: ascending unit ids)
design_donor_order <- function(arm, variant) {
  design_donor_orders[[treated_vintage]][[arm]][[variant]]
}

#' Completed specification of one variant in one form
#'
#' `form` defaults to the variant's first form. A "todo" variant stops.
#' A variant on a candidate (`on_candidate`) is its delta applied to the
#' selection candidate `base` and takes the candidate's form; `base` defaults
#' to `robustness_base(arm)`, the selected candidate. Given explicitly, the
#' candidate is appended to the id ("timing_1990_on_full_path"), so the run
#' gets its own output folder.
variant_specification <- function(arm, variant, form = NULL, base = NULL) {
  a <- arm_definition(arm)
  entry <- variant_registry[[variant]]
  if (is.null(entry)) stop("Unknown variant: ", variant, call. = FALSE)
  if (!a$arm %in% entry$arms) stop(variant, " is not defined for arm ", a$arm, ".", call. = FALSE)
  on_candidate <- isTRUE(entry$on_candidate)
  if (on_candidate && !is.null(form)) {
    stop(variant, " takes the form of its base candidate; pass `base`.", call. = FALSE)
  }
  if (!on_candidate && !is.null(base)) stop(variant, " is not built on a candidate.", call. = FALSE)
  if (!on_candidate) {
    if (is.null(form)) form <- entry$forms[[1L]]
    if (!form %in% entry$forms) stop(variant, " has no form '", form, "'.", call. = FALSE)
  }
  status <- per_arm(entry$status, a$arm)
  if (status == "todo") stop(variant, " cannot be built yet (status todo).", call. = FALSE)

  delta <- entry$delta(a)
  reserved <- intersect(names(delta), c(derived_fields, identity_fields))
  if (length(reserved)) {
    stop(variant, ": a delta may not set ", paste(reserved, collapse = ", "), ".", call. = FALSE)
  }
  if (on_candidate) {
    candidate <- if (is.null(base)) robustness_base(a$arm) else base
    # `rate` may also sit on the rate selection's extra candidates (arm-2 `blocks2`).
    allowed <- candidates_of(a$arm, if (is.null(delta$outcome_measure)) "volume_index" else delta$outcome_measure)
    if (length(candidate) != 1L || !candidate %in% allowed) {
      stop(variant, ": base must be a selection candidate of ", a$arm, " (",
           paste(allowed, collapse = ", "), ").", call. = FALSE)
    }
    spec <- variant_specification(a$arm, candidate)
    spec[intersect(names(spec), derived_fields)] <- NULL
    form <- spec$form
  } else {
    spec <- modifyList(base_specification(a$arm), form_deltas[[form]])
  }
  spec <- modifyList(spec, delta)
  # A design's donor order (`design_donor_orders`); variants on a candidate
  # keep their candidate's (NULL removes the field).
  if (!on_candidate) spec$donor_order <- design_donor_order(a$arm, variant)
  spec$base <- if (on_candidate) candidate else NULL
  spec$variant <- variant
  spec$form <- form
  spec$variant_id <- if (!on_candidate) {
    variant_id(variant, form)
  } else if (is.null(base)) {
    variant
  } else {
    paste0(variant, "_on_", base)
  }
  spec$section <- per_arm(entry$section, a$arm)
  spec$status <- status
  spec$checks <- entry$checks
  spec$description <- entry$description
  spec$note <- entry$note
  complete_specification(spec)
}

#' All specifications of an arm, named by variant id
#'
#' Filters by section and status; the default builds what is ready to run.
#' `base`: the candidate of the variants on a candidate (default: the
#' selected one, `robustness_base()`).
arm_specifications <- function(arm, sections = c("main", "appendix"), statuses = "ready",
                               base = NULL) {
  a <- arm_definition(arm)
  specs <- list()
  for (variant in names(variant_registry)) {
    entry <- variant_registry[[variant]]
    if (!a$arm %in% entry$arms) next
    if (!per_arm(entry$section, a$arm) %in% sections) next
    if (!per_arm(entry$status, a$arm) %in% statuses) next
    if (isTRUE(entry$on_candidate)) {
      spec <- variant_specification(a$arm, variant, base = base)
      specs[[spec$variant_id]] <- spec
      next
    }
    for (form in entry$forms) {
      spec <- variant_specification(a$arm, variant, form)
      specs[[spec$variant_id]] <- spec
    }
  }
  specs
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
  if (is.null(p)) {
    stop(spec$variant_id, ": no in-time placebo (cross-validation reference whose base reaches ",
         "the placebo's validation window).", call. = FALSE)
  }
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
# Saved runs
# ---------------------------------------------------------------------------

# Fields that fix what a run's saved numbers mean: estimator, sample, windows
# and panel. The panel id carries the outcome measure, the index scale, the
# normalization window and the start year (`panel_id()`).
saved_specification_fields <- c(
  "variant_id", "arm", "estimator", "v_selection", "multiout", "outcome_measure", "panel_id",
  "treated_unit", "donors", "fit_years", "post_years", "plot_years", "treatment_year",
  "normalization_years",
  # Since 2026-11-07 (`design_donor_orders`); NULL, and so unchanged, for every
  # run without a donor order and every snapshot written before.
  "donor_order"
)

#' Stop unless a run's saved outputs belong to `spec`
#'
#' The readers of saved runs (30_, 40_, 46_, 14_) rebuild the specification
#' from the current settings. Since 2026-11-01 (external code review) they
#' compare it with the snapshot that run_headline.R saves next to the outputs
#' (`specification.rds`), so that results are not read under other settings,
#' e.g. log-index gaps under `index_scale = "level"`. The fields
#' `saved_specification_fields` and the index scale must be identical; the
#' outcomes of `spec` must be among the saved ones (40_ `plot_view()` narrows
#' them for the figures). Snapshots written before 2026-10-24 carry no
#' `outcome_definition$scale` and are on the level scale; the nominal rate
#' always is (the five rate snapshots of 2026-10-13 to 2026-10-24).
check_saved_specification <- function(spec) {
  dir <- file.path("Output", spec$output_dir)
  file <- file.path(scm_root, dir, "specification.rds")
  if (!file.exists(file)) {
    stop(dir, ": no specification.rds; rerun run_headline.R for ", spec$variant_id, ".",
         call. = FALSE)
  }
  saved <- readRDS(file)
  scale_of <- function(s) if (is.null(s$outcome_definition$scale)) "level" else s$outcome_definition$scale
  same <- vapply(saved_specification_fields, function(k) identical(saved[[k]], spec[[k]]),
                 logical(1L))
  differ <- c(saved_specification_fields[!same],
              if (!identical(scale_of(saved), scale_of(spec))) "outcome_definition$scale",
              if (!all(spec$outcomes %in% saved$outcomes)) "outcomes")
  if (length(differ)) {
    stop(dir, ": the saved outputs belong to another specification (differs in ",
         paste(differ, collapse = ", "), "). Rerun run_headline.R and 30_inference.R for ",
         spec$variant_id, " before reading them.", call. = FALSE)
  }
  invisible(TRUE)
}
