# Prepared panels: treated series (10_), donor series (11_) and ADH covariates
# (12_) joined into one long panel per panel id (README §7).
#
# A panel depends only on the arm, the outcome measure and the normalization
# window, which is what `panel_id()` in 01_specifications.R encodes. Each panel
# therefore holds
#   - all outcomes of the arm and every donor of the arm's pool, so variants that
#     drop donors (no_shock, spill_trade, donors_stan76, leave-one-out) or
#     pick outcomes (mo_*) share one panel and select from it at estimation;
#   - the years `panel_start_year`-`post_end_year` (1965-2002): outcomes from the
#     arm's first data year (1970 / 1976), covariates from 1965 (the in-time
#     placebo uses schooling 1965).
# Exception (`panel_scope()`, 2026-10-05): a specification that starts before
# its arm's first data year (`mo_concat_1970`, `mo_avg_1970`: arm 2 from 1970,
# STAN-7) gets its own panel, `panel_id()` "_from<year>", with its own donor
# pool and outcomes from its start year.
# One row per outcome, unit and year. Columns: outcome, unit, unit_id, year,
# level_unit, the ADH predictors, ADH `pop` (population in thousands; not a
# predictor, only the weights of ADH's "Rest of OECD Sample" column in Table 2,
# see 20_est_synth.R), the investment covariate `gfcf_share` and, by outcome
# measure (README §2.2):
#   - volume_index: level_real (source units) and investment_index (real
#     volume index, own normalization window = 100; since 2026-10-24 on the
#     log scale of 01_ `index_scale`: 100 * ln(index / 100), log points, panel
#     id "..._logindex_..."; `scale_index()`). real_gdp_index and total_gfcf
#     below are on the same scale. The column names are kept under both scales;
#     the panel attribute `panel_info$index_scale` records the scale;
#   - nominal_rate: investment_nominal and gdp_nominal (source units) and
#     investment_rate = 100 * investment_nominal / gdp_nominal (percent of
#     nominal total GDP; branches also over total GDP), not indexed.
#
# Investment covariates (user decision 2026-10-05; README §2, SOURCES.md
# §3.9-§3.10), 1970-1988 only, NA in all other panel years:
#   - long_term_rate: nominal long-term interest rate (18_prepare_bond_yields.R;
#     OECD EO 119 IRL for 15 donors, AMECO ILN for West Germany and Greece;
#     Greece from 1973);
#   - real_long_rate = long_term_rate - infrate (ADH CPI inflation of the same
#     year): an ex-post real rate, complete 1973-1988 (1970-1988 except Greece);
#   - real_gdp_growth: real GDP growth, percent, complete 1971-1988
#     (12_ `read_real_gdp()`: donors OECD SNA93 B1_GE / V, West10 StaLa,
#     derived; until 2026-10-05 AMECO OVGD, 1970-1988);
#   - real_gdp_index: real GDP, each unit's mean over the panel's
#     normalization window = 100, on the same index scale as the volume-index
#     outcome (log since 2026-10-24); complete
#     1970-1988 in volume-index panels, NA in rate panels; an auxiliary series
#     of the arm-1 multiple-outcome run `mo_concat_gdp` (2026-10-05);
#   - unemployment_rate (AMECO, balance only): dropped later on 2026-10-05
#     (user decision); no longer in the panels.
# Arm 2, volume-index panels only (since 2026-10-08, user decision):
#   - total_gfcf: total GFCF, each unit's normalization window = 100, on the
#     outcome's index scale (log since 2026-10-24). West10:
#     StaLa real GFCF, the arm-1 treated series; donors: their STAN total GFCF,
#     the levels of `new_assets_total`. Complete from the panel's first outcome
#     year to 2002. A reported, unfitted series of the multiple-outcome runs
#     (01_ `multiout_reported_series`), never a predictor. Not in arm-1 or rate
#     panels.
#
# ADH covariates are kept as published for all years, including the treated
# unit's post-1990 values. CAUTION: for the treated
# unit (the ADH "West Germany" row) values from 1990 on are unreliable and must
# not be used as predictors or reported as effects (README §9, pitfalls 5, 12):
#   - they are affected by the treatment (first treated year 1989, the year
#     the Wall fell; the pre-period ends in 1988);
#   - the row mixes territories after 1990: `pop` is unified Germany from 1991,
#     `gdp` stays West German (Berlin undocumented), and `trade`, `infrate`,
#     `industry` and `schooling` are national series whose territory ADH do not
#     document (possibly unified Germany);
#   - none of them is West10.
# ADH (2015) use post-1990 values only for `gdp`, their outcome; the other
# post-1990 covariates enter no window, table or figure of rep_updated.r.
# No predictor window in 01_specifications.R reaches 1990. The multiple-outcome
# variant of arm 1 uses gdp, infrate and trade as auxiliary outcomes; their
# post-1990 treated values must not be reported as effects. The ADH file also
# has gaps after 1990: treated trade 1991-2002, treated
# infrate 2000-2002 and treated industry 1990-2002 are missing; donor trade
# ends in 1998. They stay NA in the panel.
#
# Rate sources: treated StaLa nominal investment over same-vintage StaLa
# nominal GDP; arm-1 donors SNA93 P51/C over B1_GE/C; arm-2 donors STAN08BIS
# nominal GFCF (units) over SNA93 B1_GE/C (millions, rescaled).
#
# Investment covariate `gfcf_share` (replaces ADH invest60/70/80, whose 1980s
# ratio covers 1989, a treated year): 100 * nominal
# GFCF / nominal GDP, the total economy, in every panel of both arms. West10:
# StaLa nominal GFCF over same-vintage StaLa nominal GDP (not OECD, whose
# Germany is not West10); donors: OECD SNA93 P51/C over B1_GE/C. It is the
# arm-1 rate outcome and is complete 1970-2002 (NA before 1970). A regular
# predictor, averaged over each stage's window (01_specifications.R). Unlike
# ADH's Barro-Lee ratio it is nominal and covers GFCF only (levels lower;
# correlation with invest80 across the arm-1 units 0.84). Revision-2005 run
# (since 2026-11-05): West10's numerator is total new fixed assets (01_
# `arm1_treated_concept`), the donors' still GFCF.
#
# Use:
#   build_panels()        every panel of the registry -> Data/Prepared/<panel_id>.rds
#   load_panel(spec)      read and check the panel of one specification
#   build_tian_outcomes() Tian et al.'s outcomes 1985-1988 -> Data/Prepared/
#                         tian_outcomes_1985-1988.csv (variant `mo_tian`)
# or run as a script (both builders): Rscript SCM_Main/R/13_build_panel.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R")) {
    source_module(f)
  }
}
if (!exists("build_treated_series") || !exists("read_sna93_donors") ||
    !exists("read_adh_covariates")) {
  stop("Source R/00_setup.R, 01_specifications.R, 10_, 11_ and 12_ before R/13_build_panel.R.",
       call. = FALSE)
}

# Treated vintage (01_ `treated_vintage`, since 2026-11-04). Under "rev2005"
# every West10 series of the panels comes from VGRdL Revision 2005 (10_
# `build_treated_series()`, `build_treated_real_gdp()`), the panels run to
# `post_end_year` (2006) and are written to Data/Prepared/vintage_rev2005/
# with ids ending in "_rev2005" (01_ `panel_id()`, `prepared_root()`). The
# default ("stala") panels are built exactly as before.
# Last year of ADH covariates in the panels: 2002, the default panels' last
# year. The ADH file ends in 2003, so the Revision-2005 panels (to 2006) carry
# no ADH values after 2002; covariates are used before 1989 only.
adh_covariate_end_year <- 2002L
treated_label <- if (treated_vintage == "rev2005") "VGRdL Revision 2005" else "StaLa"

# ADH predictor columns carried in the panel. invest60/70/80 are carried as
# published but no longer used by the Synth stages (01_specifications.R).
adh_predictors <- c("gdp", "trade", "infrate", "industry", "schooling",
                    "invest60", "invest70", "invest80")
# Further ADH columns carried in the panel but never used as predictors:
# `pop` weights the donor mean of ADH Table 2 (rep_updated.r, `Wpop`).
adh_panel_extras <- "pop"

#' The investment covariate `gfcf_share` of every unit and year (see header):
#' 100 * nominal GFCF / nominal GDP, from the arm-1 nominal levels
gfcf_share_covariate <- function(levels = arm_levels("gfcf_total", "nominal_rate")) {
  out <- data.frame(unit = levels$unit, year = levels$year,
                    gfcf_share = 100 * levels$investment_nominal / levels$gdp_nominal)
  assert_unique_keys(out, c("unit", "year"), "gfcf_share")
  if (anyNA(out$gfcf_share) || any(out$gfcf_share <= 0 | out$gfcf_share >= 100)) {
    stop("gfcf_share: missing or implausible values.", call. = FALSE)
  }
  out
}

#' Units and first outcome year of a specification's panel
#'
#' The arm's donor pool and first data year; a specification that starts
#' earlier (`mo_*_1970`) uses its own donor pool from its start year, so the
#' raw-data checks still require complete series for every unit.
panel_scope <- function(spec) {
  a <- arm_definition(spec$arm)
  if (spec$start_year < a$start_year) {
    list(start_year = spec$start_year, donor_pool = spec$donor_pool)
  } else {
    list(start_year = a$start_year, donor_pool = a$donor_pool)
  }
}

#' Outcome levels of one arm, treated unit and donors, one row per outcome,
#' unit and year over the arm's data years
#'
#' Real levels (`level_real`) for the volume index; nominal investment and
#' nominal total GDP (`investment_nominal`, `gdp_nominal`) for the rate.
#' `start_year` and `donor_pool` default to the arm's (`panel_scope()`).
arm_levels <- function(arm, measure = "volume_index",
                       start_year = arm_definition(arm)$start_year,
                       donor_pool = arm_definition(arm)$donor_pool) {
  a <- arm_definition(arm) # determine arm's outcomes, door pool, and time window
  a$start_year <- start_year
  a$donor_pool <- donor_pool
  years <- a$start_year:post_end_year
  units <- c(treated_unit, a$donor_pool)
  nominal <- measure == "nominal_rate"

  # West10 of the active vintage (10_ `build_treated_series()`; StaLa by
  # default, with the units recorded since 2026-09-26).
  s <- build_treated_series(if (nominal) "nominal" else "real")
  keep <- s$outcome %in% a$outcomes & s$year %in% years
  if (nominal) {
    gdp <- s[s$outcome == "gdp_total", ]
    treated <- data.frame(outcome = s$outcome[keep], unit = treated_unit,
                          year = s$year[keep],
                          investment_nominal = s$value[keep],
                          gdp_nominal = gdp$value[match(s$year[keep], gdp$year)],
                          level_unit = s$level_unit[keep])
  } else {
    treated <- data.frame(outcome = s$outcome[keep], unit = treated_unit,
                          year = s$year[keep],
                          level_real = s$value[keep],
                          level_unit = s$level_unit[keep])
  }

  if (!nominal && a$arm == "gfcf_total") {
    d <- read_sna93_donors(donors = a$donor_pool, years = years)
    donors <- data.frame(outcome = "gfcf_total", unit = d$unit, year = d$year,
                         level_real = d$value,
                         level_unit = paste0(d$currency, " x 10^", d$unit_mult,
                                             ", constant ", d$base_year, " prices"))
  } else if (!nominal) {
    d <- read_stan_donors(donors = a$donor_pool, years = years)
    donors <- data.frame(outcome = d$outcome, unit = d$unit, year = d$year,
                         level_real = d$value,
                         level_unit = "national currency, volumes, reference year 2000")
  } else {
    # Nominal GDP from SNA93, rescaled to national currency units.
    g <- read_sna93_donors("B1_GE", "C", donors = a$donor_pool, years = years)
    g$units <- g$value * 10^g$unit_mult
    p <- read_sna93_donors("P51", "C", donors = a$donor_pool, years = years)
    p$units <- p$value * 10^p$unit_mult
    if (a$arm == "gfcf_total") {
      d <- data.frame(outcome = "gfcf_total", unit = p$unit, year = p$year, value = p$units)
    } else {
      d <- read_stan_donors("GFCF", donors = a$donor_pool, years = years)
      # Currency guard: STAN nominal total GFCF must be close to SNA93 P51/C
      t <- d[d$outcome == "new_assets_total", ]
      ratio <- t$value / p$units[match(paste(t$unit, t$year), paste(p$unit, p$year))]
      if (anyNA(ratio) || any(ratio < 0.9 | ratio > 1.1)) {
        stop("STAN nominal GFCF and SNA93 P51/C differ by more than 10%: currency or ",
             "unit mismatch.", call. = FALSE)
      }
    }
    m <- match(paste(d$unit, d$year), paste(g$unit, g$year))
    donors <- data.frame(outcome = d$outcome, unit = d$unit, year = d$year,
                         investment_nominal = d$value, gdp_nominal = g$units[m],
                         level_unit = paste0(g$currency[m], ", units, current prices"))
  }

  out <- rbind(treated, donors)
  for (o in a$outcomes) {
    assert_panel_coverage(out[out$outcome == o, ], units, years, paste(a$arm, o, "levels"))
  }
  value_cols <- setdiff(names(out), c("outcome", "unit", "year", "level_unit"))
  assert_no_missing(out, value_cols, years, paste(a$arm, "levels"))
  out
}

#' West10 real GFCF, the arm-1 treated series, for the arm-2 column
#' `total_gfcf`: StaLa (million EUR at 1995 prices, 1970-2002). Under rev2005
#' it returns total new fixed assets (10_ `build_rev2005_series()`), but no
#' panel uses it there since 2026-11-05 (`has_total_gfcf` in build_panel())
west10_real_gfcf <- function() {
  s <- build_treated_series("real")
  s <- s[s$outcome == "gfcf_total", ]
  data.frame(year = s$year, level_real = s$value)
}

#' A volume index on the project's index scale (01_ `index_scale`): the index
#' itself ("level") or 100 * ln(index / 100) ("log", since 2026-10-24;
#' 00_ `log_index()`, which stops on a non-positive value)
scale_index <- function(index) {
  if (index_scale == "log") log_index(index) else index
}

#' The prepared panel of one specification (not written)
#'
#' `levels`, `share` and the other inputs can be passed in so that several
#' panels read the raw files only once.
build_panel <- function(spec, levels = NULL,
                        share = gfcf_share_covariate(), rates = read_long_term_rates(),
                        gdp = read_real_gdp(), gfcf_west10 = west10_real_gfcf()) {
  a <- arm_definition(spec$arm)
  scope <- panel_scope(spec)
  a[names(scope)] <- scope
  if (is.null(levels)) levels <- arm_levels(spec$arm, spec$outcome_measure, a$start_year, a$donor_pool)
  units <- c(treated_unit, a$donor_pool)
  years <- spec$panel_years
  label <- paste("panel", spec$panel_id)

  # Full grid; expand.grid varies year fastest, so rows are already ordered by
  # outcome, unit and year.
  # expand.grid creates every combination of year, unit, and outcome
  panel <- expand.grid(year = years, unit = units, outcome = a$outcomes,
                       stringsAsFactors = FALSE)[c("outcome", "unit", "year")]
  panel$unit_id <- match(panel$unit, units)

  # Outcome levels and the outcome variable.
  # match() finds the corresponding levels row for each grid row using outcome, unit, and year
  m <- match(paste(panel$outcome, panel$unit, panel$year),
             paste(levels$outcome, levels$unit, levels$year))
  if (sum(!is.na(m)) != nrow(levels)) {
    stop(label, ": outcome levels outside the panel grid.", call. = FALSE)
  }
  for (col in setdiff(names(levels), c("outcome", "unit", "year"))) {
    panel[[col]] <- levels[[col]][m]
  }
  variable <- spec$outcome_definition$variable
  if (spec$outcome_measure == "volume_index") {
    panel[[variable]] <- NA_real_
    for (o in a$outcomes) {
      for (u in units) {
        rows <- panel$outcome == o & panel$unit == u & !is.na(panel$level_real)
        panel[[variable]][rows] <- scale_index(normalize_index(
          panel$level_real[rows], panel$year[rows], spec$normalization_years
        ))
      }
    }
  } else {
    panel[[variable]] <- 100 * panel$investment_nominal / panel$gdp_nominal
  }

  # ADH covariates as published. The treated unit's values from 1990 on are
  # unreliable (territory, treatment; see header) and should not be used.
  # Since 2026-11-04 only up to `adh_covariate_end_year` (the default panels'
  # last year, so they are unchanged); later Revision-2005 panel years stay NA.
  cov_years <- years[years <= adh_covariate_end_year]
  cov <- read_adh_covariates(units = units, years = cov_years)
  m <- match(paste(panel$unit, panel$year), paste(cov$unit, cov$year))
  if (anyNA(m[panel$year %in% cov_years])) stop(label, ": unit-years without ADH covariates.", call. = FALSE)
  panel[c(adh_predictors, adh_panel_extras)] <- cov[m, c(adh_predictors, adh_panel_extras)]

  # Investment covariate: complete from 1970 for every unit of the arm.
  m <- match(paste(panel$unit, panel$year), paste(share$unit, share$year))
  panel$gfcf_share <- share$gfcf_share[m]
  assert_no_missing(panel, "gfcf_share", 1970L:post_end_year, paste(label, "gfcf_share"))

  # Investment covariates (header): 1970-1988 only, NA elsewhere.
  key <- paste(panel$unit, panel$year)
  panel$long_term_rate <- rates$long_term_rate[match(key, paste(rates$unit, rates$year))]
  panel$real_long_rate <- panel$long_term_rate - panel$infrate
  m <- match(key, paste(gdp$unit, gdp$year))
  panel$real_gdp_growth <- gdp$real_gdp_growth[m]
  # Real GDP index over the panel's normalization window, per unit (each
  # unit-year once in `gdp`, so the window is checked by normalize_index()).
  panel$real_gdp_index <- NA_real_
  if (spec$outcome_measure == "volume_index") {
    gdp$real_gdp_index <- NA_real_
    for (u in unique(gdp$unit)) {
      r <- gdp$unit == u
      gdp$real_gdp_index[r] <- scale_index(normalize_index(gdp$real_gdp[r], gdp$year[r],
                                                           spec$normalization_years))
    }
    panel$real_gdp_index <- gdp$real_gdp_index[m]
    assert_no_missing(panel, "real_gdp_index", 1970L:1988L, paste(label, "real_gdp_index"))
  }
  late <- panel$year > 1988L
  if (any(!is.na(unlist(panel[late, c("long_term_rate", "real_gdp_growth", "real_gdp_index")])))) {
    stop(label, ": investment covariates after 1988.", call. = FALSE)
  }
  assert_no_missing(panel, "real_long_rate", 1973L:1988L, paste(label, "real_long_rate"))
  assert_no_missing(panel[panel$unit != "GRC", ], "real_long_rate", 1970L:1988L,
                    paste(label, "real_long_rate"))
  assert_no_missing(panel, "real_gdp_growth", 1971L:1988L, paste(label, "real_gdp_growth"))

  # Arm-2 total GFCF (header; 2026-10-08): West10 StaLa GFCF, donors' STAN total.
  # Not in the Revision-2005 run (01_ `multiout_reported_series`, 2026-11-05).
  has_total_gfcf <- spec$arm == "new_assets_branch" && spec$outcome_measure == "volume_index" &&
    "total_gfcf" %in% multiout_reported_series$new_assets_branch
  if (has_total_gfcf) {
    data_years <- a$start_year:post_end_year
    w <- gfcf_west10[gfcf_west10$year %in% data_years, ]
    d <- levels[levels$outcome == "new_assets_total" & levels$unit != treated_unit, ]
    tg <- rbind(data.frame(unit = treated_unit, year = w$year, level_real = w$level_real),
                data.frame(unit = d$unit, year = d$year, level_real = d$level_real))
    assert_unique_keys(tg, c("unit", "year"), paste(label, "total_gfcf"))
    assert_panel_coverage(tg, units, data_years, paste(label, "total_gfcf"))
    tg$index <- NA_real_
    for (u in units) {
      r <- tg$unit == u
      tg$index[r] <- scale_index(normalize_index(tg$level_real[r], tg$year[r],
                                                 spec$normalization_years))
    }
    panel$total_gfcf <- tg$index[match(key, paste(tg$unit, tg$year))]
    assert_no_missing(panel, "total_gfcf", data_years, paste(label, "total_gfcf"))
  }

  # Structure: every outcome x unit x year once, outcomes complete over the
  # arm's data years. Validate these results:
  rownames(panel) <- NULL
  assert_unique_keys(panel, c("outcome", "unit", "year"), label)
  for (o in a$outcomes) {
    assert_panel_coverage(panel[panel$outcome == o, ], units, years, paste(label, o))
  }
  assert_no_missing(panel, variable, a$start_year:post_end_year, label)

  attr(panel, "panel_id") <- spec$panel_id
  attr(panel, "panel_info") <- list(
    arm = spec$arm,
    outcome_definition = spec$outcome_definition,
    normalization_years = spec$normalization_years,
    # Scale of investment_index, real_gdp_index and total_gfcf (since
    # 2026-10-24): "log" = 100 * ln(index / 100), "level" = the index; NA in
    # rate panels.
    index_scale = if (spec$outcome_measure == "volume_index") index_scale else NA_character_,
    outcome_years = a$start_year:post_end_year,
    covariates = paste("ADH (2015) replication data as published; treated-unit values",
                       "from", first_treated_year, "on are unreliable (territory,",
                       "treatment) and must not be used (README §9, pitfalls 5, 12).",
                       if (treated_vintage == "rev2005") {
                         paste0("gfcf_share: 100 * nominal investment / nominal GDP; West10: ",
                                "total new fixed assets from ", treated_label,
                                " (no West10 GFCF before 1991; 2026-11-05),")
                       } else {
                         paste0("gfcf_share: 100 * nominal GFCF / nominal GDP, West10 from ",
                                treated_label, ",")
                       },
                       "donors from OECD SNA93 P51/C over B1_GE/C.",
                       "long_term_rate (OECD EO 119 IRL / AMECO ILN), real_long_rate =",
                       "long_term_rate - infrate: 1970-1988 only (Greece from 1973;",
                       "West Germany and Greece rates from AMECO ILN). real_gdp_growth",
                       "(from 1971) and",
                       "real_gdp_index (volume-index panels): OECD SNA93 B1_GE/V for the",
                       if (treated_vintage == "rev2005") {
                         paste("donors, VGRdL Revision 2005 West10 real GDP (chain-linked) for the",
                               "treated unit; ADH values only to", adh_covariate_end_year)
                       } else {
                         "donors, StaLa West10 real GDP (derived) for the treated unit"
                       })
  )
  if (treated_vintage != "stala") attr(panel, "panel_info")$treated_vintage <- treated_vintage
  if (has_total_gfcf) {
    attr(panel, "panel_info")$total_gfcf <- paste(
      "total GFCF, own normalization window = 100 (on the panel's index_scale):",
      if (treated_vintage == "rev2005") {
        "West10 VGRdL Revision 2005 real GFCF (chain-linked; 10_ build_rev2005_series()),"
      } else {
        "West10 StaLa real GFCF (1995 prices),"
      },
      "donors STAN08BIS total GFCF (GFCK, industry 0199); reported, not fitted, by the",
      "multiple-outcome runs (2026-10-08)")
  }
  panel
}

#' Stop unless the panel covers every window a specification uses
#'
#' Checks every outcome x unit x year once over the years the specification
#' uses (since 2026-11-01), the outcome over the plot years, every Synth
#' predictor over its window and the multiple-outcome auxiliary series over
#' the fit years (the last check existed only in this description until
#' 2026-11-01), for the specification's treated unit, donors and outcomes.
check_panel <- function(panel, spec) {
  if (!identical(attr(panel, "panel_id"), spec$panel_id)) {
    stop(spec$variant_id, ": panel is ", attr(panel, "panel_id"), ", expected ",
         spec$panel_id, ".", call. = FALSE)
  }
  label <- paste(spec$variant_id, "on", spec$panel_id)
  # The panel's index scale must be the specification's (panels written before
  # 2026-10-24 carry no `index_scale` and are on the level scale).
  if (spec$outcome_measure == "volume_index") {
    panel_scale <- attr(panel, "panel_info")$index_scale
    if (is.null(panel_scale)) panel_scale <- "level"
    if (!identical(panel_scale, spec$outcome_definition$scale)) {
      stop(label, ": panel is on the ", panel_scale, " scale, the specification on the ",
           spec$outcome_definition$scale, " scale.", call. = FALSE)
    }
  }
  units <- c(spec$treated_unit, spec$donors)
  # Grid (since 2026-11-01, external code review): build_panel() asserts it
  # before writing; checked again on load because assert_no_missing() does not
  # see an absent unit-year, and 21_ `series_match_years()` would silently drop
  # such a year from a multiple-outcome fit.
  used_years <- sort(unique(c(spec$plot_years, unlist(lapply(spec$stages, function(s) {
    c(if (length(s$regular)) s$predictor_years,
      unlist(lapply(c(s$special, s$untargeted), `[[`, 2L)))
  })))))
  grid <- panel[panel$unit %in% units & panel$year %in% used_years, ]
  assert_unique_keys(grid, c("outcome", "unit", "year"), label)
  for (o in unique(panel$outcome)) {
    assert_panel_coverage(grid[grid$outcome == o, ], units, used_years, paste(label, o))
  }
  x <- panel[panel$outcome %in% spec$outcomes & panel$unit %in% units, ]
    #Check the outcome is not missing
  assert_no_missing(x, spec$outcome_definition$variable, spec$plot_years, label)
  # Reported multiple-outcome series that are panel columns (`total_gfcf`).
  extra <- setdiff(spec$outcomes, unique(panel$outcome))
  if (length(extra)) {
    if (!all(extra %in% names(panel))) {
      stop(label, ": no panel column for ", paste(setdiff(extra, names(panel)), collapse = ", "),
           ".", call. = FALSE)
    }
    y <- panel[panel$outcome == panel$outcome[1L] & panel$unit %in% units, ]
    assert_no_missing(y, extra, spec$plot_years, label)
  }
  # Multiple-outcome auxiliary series that are panel columns (ADH columns,
  # `real_gdp_index`), over the fit years, from the rows 21_ `series_matrix()`
  # reads them from. Tian et al.'s outcomes come from their own file, checked
  # in load_tian_outcomes(), and are matched on the years they cover.
  if (identical(spec$estimator, "multiout")) {
    aux <- setdiff(spec$multiout$auxiliary_outcomes, tian_outcome_variables)
    if (length(aux)) {
      y <- panel[panel$outcome == panel$outcome[1L] & panel$unit %in% units, ]
      assert_no_missing(y, aux, spec$fit_years, label)
    }
  }
  # check all regular predictors are available for predictor years, and all special predictors
  # are available in their specific time windows
  for (s in spec$stages) {
    if (length(s$regular)) assert_no_missing(x, s$regular, s$predictor_years, label)
    for (sp in s$special) assert_no_missing(x, sp[[1L]], sp[[2L]], label)
    for (sp in s$untargeted) assert_no_missing(x, sp[[1L]], sp[[2L]], label)
  }
  invisible(TRUE)
}

#' Build and write every panel the specifications need
#'
#' Covers each specification and its in-time placebo. Each distinct panel is
#' built once and checked against every run that uses it. Returns one row per
#' panel.
build_panels <- function(specs = NULL) {
  # Default: every specification of both arms that can run. "todo" variants
  # (estimators not implemented yet) are left out. The robustness variants are
  # built on `full_path` here, so that panels can be built before the
  # estimator selection (35_) exists: the panel id does not depend on the base
  # candidate, and the full path's windows contain every candidate's. Each run
  # checks its panel again when it loads it (`load_panel()`).
  if (is.null(specs)) {
    specs <- unlist(lapply(names(arms), arm_specifications,
                           statuses = c("ready", "optional", "conditional", "reference"),
                           base = "full_path"),
                    recursive = FALSE)
  }
  # Each specification also needs the panel of its in-time placebo (the same
  # panel under a fixed base; the placebo's own fit years under "pre_period").
  # Cross-validation references may have no in-time placebo.
  has_in_time <- vapply(specs, function(s) !is.null(s$in_time), logical(1L))
  runs <- c(specs, lapply(specs[has_in_time], in_time_specification))
  ids <- vapply(runs, `[[`, "", "panel_id")

  # Raw levels once per arm and outcome measure: reading the StaLa and OECD
  # files is the slow part, and all panels of one arm and measure share them.
  # `levels` is filled lazily inside the loop below (hence `<<-`).
  level_key <- function(s) {
    scope <- panel_scope(s)
    paste(s$arm, s$outcome_measure, scope$start_year, paste(scope$donor_pool, collapse = ","))
  }
  levels <- list()
  # The investment covariate comes from the arm-1 nominal levels, read once
  # (and reused by the arm-1 rate panel).
  arm1_rate <- level_key(list(arm = "gfcf_total", outcome_measure = "nominal_rate",
                              start_year = arms$gfcf_total$start_year))
  levels[[arm1_rate]] <- arm_levels("gfcf_total", "nominal_rate")
  share <- gfcf_share_covariate(levels[[arm1_rate]])
  rates <- read_long_term_rates()
  gdp <- read_real_gdp()
  gfcf_west10 <- west10_real_gfcf()

  # One iteration per distinct panel id; several runs usually share a panel.
  rows <- lapply(unique(ids), function(id) {
    users <- runs[ids == id]
    first <- users[[1L]]
    key <- level_key(first)
    if (is.null(levels[[key]])) {
      scope <- panel_scope(first)
      levels[[key]] <<- arm_levels(first$arm, first$outcome_measure, scope$start_year,
                                   scope$donor_pool)
    }
    # The panel depends only on its id, so any user can build it.
    panel <- build_panel(first, levels[[key]], share, rates, gdp, gfcf_west10)
    # Check it against every run that will read it (outcomes, predictor
    # windows, donors), so nothing is written that some run cannot use.
    for (s in users) check_panel(panel, s)
    # Write only after all checks have passed; write_rds_file() refuses paths
    # outside Data/Prepared and Output.
    # The vintage's own folder (01_ `prepared_root()`; none by default).
    path <- do.call(prepared_path, as.list(c(prepared_root(), paste0(id, ".rds"))))
    write_rds_file(panel, path)
    # One summary row: which runs use this panel.
    data.frame(panel_id = id, rows = nrow(panel),
               used_by = paste(unique(vapply(users, function(s) {
                 paste0(s$variant_id, if (identical(s$run_type, "placebo_time")) " (in-time)")
               }, "")), collapse = ", "))
  })
  # Print panel ids and row counts; the full table (with used_by) is returned.
  out <- do.call(rbind, rows)
  message(paste(utils::capture.output(print(out[c("panel_id", "rows")], row.names = FALSE)),
                collapse = "\n"))
  invisible(out)
}

#' Read the prepared panel of a specification and check it against the spec
load_panel <- function(spec) {
  path <- prepared_file(paste0(spec$panel_id, ".rds"))
  if (!file.exists(path)) {
    stop("Missing prepared panel ", path, ". Run build_panels() first",
         if (treated_vintage != "stala") paste0(" with SCM_TREATED_VINTAGE=", treated_vintage), ".",
         call. = FALSE)
  }
  panel <- readRDS(path)
  check_panel(panel, spec)
  panel
}

# ---------------------------------------------------------------------------
# Tian et al.'s outcomes (multiple-outcome variant `mo_tian`)
# ---------------------------------------------------------------------------

# Kept apart from the panels: Tian's OECD extract covers 1985-1990 only, and
# only `mo_tian` uses it. One row per unit (West10 + ADH-16) and year
# 1985-1988, one column per outcome (12_ `tian_matching_catalog`). The treated
# row holds Tian's "West Germany" (DEU) values, not West10 (README §9,
# pitfall 12). Missing OECD values stay NA.
tian_outcomes_file <- "tian_outcomes_1985-1988.csv"

#' Build and write Data/Prepared/tian_outcomes_1985-1988.csv
build_tian_outcomes <- function() {
  x <- tian_matching_variables()
  if (!identical(sort(unique(x$year)), 1985:1988)) {
    stop("Tian outcomes: expected the years 1985-1988.", call. = FALSE)
  }
  missing <- which(is.na(x[tian_outcome_variables]), arr.ind = TRUE)
  if (nrow(missing)) {
    message("Tian outcomes: missing in the OECD extract (left NA): ",
            paste(sprintf("%s %s %d", tian_outcome_variables[missing[, "col"]],
                          x$unit[missing[, "row"]], x$year[missing[, "row"]]),
                  collapse = "; "))
  }
  write_csv_file(x, prepared_path(tian_outcomes_file))
  invisible(x)
}

#' Read and check the prepared Tian outcomes
load_tian_outcomes <- function() {
  path <- file.path(scm_root, "Data", "Prepared", tian_outcomes_file)
  if (!file.exists(path)) {
    stop("Missing ", path, ". Run build_tian_outcomes() (13_build_panel.R) first.", call. = FALSE)
  }
  x <- utils::read.csv(path)
  require_columns(x, c("unit", "year", tian_outcome_variables), tian_outcomes_file)
  assert_unique_keys(x, c("unit", "year"), tian_outcomes_file)
  assert_panel_coverage(x, c(treated_unit, donor_pool_adh16), 1985:1988, tian_outcomes_file)
  x
}

if (sys.nframe() == 0L) {
  build_panels()
  # Tian et al.'s outcomes do not depend on the treated vintage; the shared
  # file is written by the default run only (since 2026-11-04).
  if (treated_vintage == "stala") build_tian_outcomes()
}
