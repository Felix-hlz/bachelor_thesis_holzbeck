# Covariates and auxiliary outcomes: Abadie, Diamond, and Hainmueller (ADH) (2015) replication data.
#
# 1. ADH covariates (predictors of the base specification; MO auxiliary outcomes of arm 1)
#    File: Data/External/Abadie et al 2015/repgermany_updated.dta
#    Cite:
#      Abadie, A., Diamond, A. and Hainmueller, J. (2015). "Comparative Politics
#        and the Synthetic Control Method." American Journal of Political
#        Science 59(2), 495-510.
#      Hainmueller, J. (2014). "Replication Data for: Comparative Politics and
#        the Synthetic Control Method." Harvard Dataverse,
#        https://doi.org/10.7910/DVN/24714.
#      Abadie, A., Diamond, A. and Hainmueller, J. (2026). "Erratum: Comparative
#        Politics and the Synthetic Control Method", replication archive,
#        February 2026 (source of the `_updated` file: the original data plus
#        `pop` and `deflator_fred`; the erratum changes only labels and a
#        descriptive table, not the data used here).
#    Underlying sources as stated by the authors (cite these where a variable
#    is described in the thesis):
#      gdp       GDP per capita, PPP, current international USD: OECD National
#                Accounts (via OECD Health Database); West Germany: Statistisches
#                Bundesamt 2005 (AK VGR der Laender), converted with OECD PPPs.
#      trade     exports + imports, % of GDP: World Bank, WDI CD-ROM 2000.
#      infrate   CPI inflation, annual %: World Bank, WDI Database 2005.
#      industry  industry share of value added, % of GDP: World Bank, WDI 2005.
#      schooling secondary schooling attained, % of pop. 25+, every 5 years:
#                Barro and Lee (2000), CID Working Paper No. 42.
#      invest60/70/80  real domestic investment / real GDP, decade averages:
#                Barro and Lee (1994), "Data Set for a Panel of 138 Countries".
#                Stored as shares (invest60/70) and in percent (invest80).
#                Not used as predictors: the specifications
#                use the nominal GFCF share of GDP (`gfcf_share`, built in
#                13_build_panel.R) instead, because invest80 covers 1989.
#      pop       population, thousands: OECD Health Data 2006.
#      deflator_fred  US GDP deflator (USA rows only): BEA via FRED,
#                series A191RD3A086NBEA.
#
# 2. (Until 2026-11-10: Tian et al.'s OECD extract, Data/External/Tian et al
#    2026/, for the variants `mo_tian` and `mo_tian_1970`; both removed, user
#    decision. The files are untouched.)
#
# The folder name "Abadie et al 2015" is kept as delivered.
#
# Abadie et al do not document whether "West Germany" includes 
# West Berlin or not. The relevant variables should differ at most marginally 
# between these geographies, however.
# ADH covariates enter only as pre-treatment values, up to 1988 (README §9,
# pitfall 12). The rows are mapped to `treated_unit` so that 13_build_panel.R
# can join them to the StaLa series.
#
# This file defines functions only; it reads data when a function is called and
# writes nothing. External inputs are read-only. Every check stops the run on
# failure; nothing is dropped or coerced silently.
# Source R/00_setup.R and R/01_specifications.R first.

if (!exists("input_files") || !exists("treated_unit")) {
  stop("Source R/00_setup.R and R/01_specifications.R before R/12_data_covariates.R.",
       call. = FALSE)
}

# ---------------------------------------------------------------------------
# ADH (2015) covariates
# ---------------------------------------------------------------------------

# ADH country names and project unit codes (ISO3; West Germany = treated unit).
adh_units <- c(
  USA = "USA", UK = "GBR", Austria = "AUT", Belgium = "BEL", Denmark = "DNK",
  France = "FRA", `West Germany` = treated_unit, Italy = "ITA", Netherlands = "NLD",
  Norway = "NOR", Switzerland = "CHE", Japan = "JPN", Greece = "GRC",
  Portugal = "PRT", Spain = "ESP", Australia = "AUS", `New Zealand` = "NZL"
)

#' Concept, measurement and source of each ADH variable (codebook)
adh_variable_catalog <- data.frame(
  variable = c("gdp", "trade", "infrate", "industry", "schooling",
               "invest60", "invest70", "invest80", "pop", "deflator_fred"),
  concept = c(
    "GDP per capita", "trade openness (exports + imports)", "CPI inflation",
    "industry share of value added", "secondary schooling attained, population 25+",
    "investment rate, 1960s average", "investment rate, 1970s average",
    "investment rate, 1980s average", "population", "US GDP implicit price deflator"
  ),
  measure = c(
    "level, per capita; nominal, PPP, current international USD",
    "percent of GDP", "annual percent change", "percent of GDP",
    # Units as stored in the ADH file (checked 2026-09-29): invest60/70 are
    # shares (e.g. 0.33), invest80 is in percent (e.g. 27.0).
    "percent, observed every 5 years", rep("real investment / real GDP, share", 2L),
    "real investment / real GDP, percent",
    "level, thousands", "index (USA rows only)"
  ),
  underlying_source = c(
    "OECD National Accounts via OECD Health Database; West Germany: Statistisches Bundesamt 2005 (AK VGR der Laender), OECD PPPs",
    "World Bank WDI CD-ROM 2000", "World Bank WDI Database 2005", "World Bank WDI Database 2005",
    "Barro and Lee (2000), CID WP 42", rep("Barro and Lee (1994)", 3L),
    "OECD Health Data 2006", "BEA via FRED, A191RD3A086NBEA"
  ),
  stored = c(rep("annual", 4L), "every 5 years (1960, 1965, ...)",
             rep("one value per unit, on the 1980 row", 3L), "annual", "annual")
)

#' ADH covariates, one row per unit and year
#'
#' Keeps the ADH variable names, which the Synth stages in 01_specifications.R
#' refer to. `unit` is the project code, `adh_index` the ADH id. Checks the
#' structure that the specifications rely on: gdp, trade and infrate complete
#' 1970-1989 (Mult. Outcome auxiliary outcomes, README §9 pitfall 4), industry complete
#' 1971-1989, schooling at 1965-1985, invest60/70/80 once per unit on the 1980
#' row. Covariates are used before 1990 only.
read_adh_covariates <- function(units = c(treated_unit, donor_pool_adh16),
                                years = panel_start_year:post_end_year) {
  file <- input_file("adh_covariates")
  x <- foreign::read.dta(file)
  require_columns(x, c("index", "country", "year", adh_variable_catalog$variable),
                  "ADH covariates")

  unknown <- setdiff(unique(x$country), names(adh_units))
  if (length(unknown)) {
    stop("ADH covariates: unknown country name(s): ", paste(unknown, collapse = ", "),
         call. = FALSE)
  }
  x$year <- as.integer(x$year)
  x$unit <- unname(adh_units[x$country])

  # Decade averages: one value per unit, stored on the 1980 row.
  for (v in c("invest60", "invest70", "invest80")) {
    stored <- x$year[!is.na(x[[v]])]
    if (length(stored) != length(adh_units) || any(stored != 1980L)) {
      stop("ADH covariates: ", v, " is not stored once per unit on the 1980 row.",
           call. = FALSE)
    }
  }
  # Windows used by the base specification, the in-time placebo and the MO auxiliary outcomes.
  assert_no_missing(x, c("gdp", "trade", "infrate"), 1970:1989, "ADH covariates")
  assert_no_missing(x, "industry", 1971:1989, "ADH covariates")
  assert_no_missing(x, "schooling", seq(1965L, 1985L, 5L), "ADH covariates")

  out <- x[x$unit %in% units & x$year %in% years,
           c("unit", "year", "index", "country", adh_variable_catalog$variable)]
  names(out)[names(out) == "index"] <- "adh_index"
  names(out)[names(out) == "country"] <- "adh_country"
  out$adh_index <- as.integer(out$adh_index)
  out <- out[order(out$unit, out$year), ]
  rownames(out) <- NULL
  # ensure there is complete coverage for the necessary unit-year combos
  assert_panel_coverage(out, units, years, "ADH covariates")
  out
}

# ---------------------------------------------------------------------------
# Investment covariates (prepared inputs; user decision 2026-10-05, README §2)
# ---------------------------------------------------------------------------

# 3. Long-term interest rates: Data/Prepared/long_term_interest_rates_annual_
#    1970_1988.csv, written by 18_prepare_bond_yields.R from OECD Economic
#    Outlook 119 (IRL, 15 donors) and AMECO (ILN, West Germany D_W and Greece);
#    nominal, percent; Greece from 1973 (SOURCES.md §3.9). The real rate
#    (nominal minus ADH `infrate`) is built in 13_build_panel.R.
# 4. AMECO real GDP growth and unemployment (OVGD growth, ZUTN; SOURCES.md
#    §3.10): prepared by 19_prepare_ameco_macro.R into Data/Prepared/
#    ameco_macro_annual_1970_1988.csv from 2026-10-05; since later that day
#    neither is used (real GDP: item 5; unemployment dropped, user decision).
#    The script, its prepared file and the loader `read_ameco_macro()` were
#    removed on 2026-10-06 (user decision); the raw AMECO files stay. The
#    long-term rates of item 3 do not depend on them.
# Item 3 maps West Germany (D_W) to the treated unit; territorial equivalence
# to West10 is not established.
# 5. Real GDP (user decision 2026-10-05; `read_real_gdp()`): donors from OECD
#    SNA93 Table 1, B1_GE / V (constant prices, national base year), the table
#    and vintage of the arm-1 donor outcome P51 / V (11_ `read_sna93_donors()`);
#    West10 from StaLa, derived (10_ `build_stala_real_gdp()`), the vintage and
#    territory of the treated outcome. SNA93 starts in 1970, so growth starts
#    in 1971. Under SCM_TREATED_VINTAGE=rev2005 (since 2026-11-04) West10 comes
#    from VGRdL Revision 2005 (10_ `build_rev2005_real_gdp()`), again the
#    vintage of the treated outcome.

long_term_rates_file <- "long_term_interest_rates_annual_1970_1988.csv"

#' Prepared input of Data/Prepared, read-only; stops if it is missing
read_prepared_input <- function(file, producer) {
  path <- file.path(scm_root, "Data", "Prepared", file)
  if (!file.exists(path)) stop("Missing ", path, ". Run ", producer, " first.", call. = FALSE)
  utils::read.csv(path)
}

#' Nominal long-term interest rates, one row per observed unit and year
#'
#' 1970-1988 for West10 and the 16 ADH donors; Greece 1973-1988 (the only
#' absent unit-years).
read_long_term_rates <- function() {
  x <- read_prepared_input(long_term_rates_file, "R/18_prepare_bond_yields.R")
  require_columns(x, c("unit", "year", "long_term_interest_rate_pct"), long_term_rates_file)
  units <- c(treated_unit, donor_pool_adh16)
  assert_unique_keys(x, c("unit", "year"), long_term_rates_file)
  expected <- expand.grid(unit = units, year = 1970:1988, stringsAsFactors = FALSE)
  expected <- expected[!(expected$unit == "GRC" & expected$year < 1973L), ]
  if (!setequal(paste(x$unit, x$year), paste(expected$unit, expected$year)) ||
      anyNA(x$long_term_interest_rate_pct)) {
    stop(long_term_rates_file, ": expected complete 1970-1988 for every unit, Greece from 1973.",
         call. = FALSE)
  }
  data.frame(unit = x$unit, year = as.integer(x$year), long_term_rate = x$long_term_interest_rate_pct)
}

real_gdp_years <- 1970:1988

#' Real GDP of West10 and the ADH-16 donors, one row per unit and year
#' 1970-1988 (item 5 above)
#'
#' `real_gdp` in source units (West10: million EUR at 1995 prices, derived;
#' donors: national currency, millions, constant prices of the national base
#' year, constant within each donor) and `real_gdp_growth`, percent, from 1971.
read_real_gdp <- function() {
  # West10 of the active vintage (10_ `build_treated_real_gdp()`, since
  # 2026-11-04): StaLa (derived, million EUR at 1995 prices) by default,
  # Revision 2005 (chain-linked index, 1991 = 100) under rev2005. Growth and
  # the normalized index do not depend on the unit.
  w <- build_treated_real_gdp()
  w <- w[w$year %in% real_gdp_years, ]
  d <- read_sna93_donors("B1_GE", "V", donors = donor_pool_adh16, years = real_gdp_years)
  x <- rbind(data.frame(unit = treated_unit, year = w$year, real_gdp = w$value),
             data.frame(unit = d$unit, year = d$year, real_gdp = d$value))
  x <- x[order(x$unit, x$year), ]
  rownames(x) <- NULL
  assert_unique_keys(x, c("unit", "year"), "real GDP")
  assert_panel_coverage(x, c(treated_unit, donor_pool_adh16), real_gdp_years, "real GDP")
  assert_no_missing(x, "real_gdp", real_gdp_years, "real GDP")
  x$real_gdp_growth <- stats::ave(x$real_gdp, x$unit,
                                  FUN = function(v) c(NA, 100 * (v[-1L] / v[-length(v)] - 1)))
  x
}
