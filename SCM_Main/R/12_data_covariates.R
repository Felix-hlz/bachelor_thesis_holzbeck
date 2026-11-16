# Covariates of the panels: the ADH (2015) predictors, long-term interest
# rates and real GDP. Functions only; inputs are read-only.
#
# 1. ADH covariates: Data/External/Abadie et al 2015/repgermany_updated.dta.
#    Abadie, Diamond and Hainmueller (2015), "Comparative Politics and the
#    Synthetic Control Method", AJPS 59(2), 495-510; replication data
#    Hainmueller (2014), Harvard Dataverse, https://doi.org/10.7910/DVN/24714;
#    the `_updated` file is from the ADH (2026) erratum archive, which changes
#    labels and a descriptive table only. Sources as stated by ADH:
#      gdp        GDP per capita, PPP, current international USD: OECD National
#                 Accounts (OECD Health Database); West Germany: Statistisches
#                 Bundesamt 2005 (AK VGR der Laender), OECD PPPs
#      trade      exports + imports, % of GDP: World Bank, WDI CD-ROM 2000
#      infrate    CPI inflation, annual %: World Bank, WDI Database 2005
#      industry   industry share of value added, % of GDP: WDI 2005
#      schooling  secondary schooling attained, % of pop. 25+, every 5 years:
#                 Barro and Lee (2000), CID WP 42
#      pop        population, thousands: OECD Health Data 2006 (weights of the
#                 donor mean in the balance tables, not a predictor)
#    ADH's invest60/70/80 are not read: the investment covariate is the
#    nominal GFCF share of GDP (13_), since ADH's 1980s ratio covers 1989.
#    ADH do not document whether "West Germany" includes West Berlin; the
#    covariates enter as pre-treatment values only (README §9, pitfall 12).
# 2. Long-term interest rates (Data/Raw/Bond Yields; SOURCES.md §3.9):
#    OECD Economic Outlook 119, annual IRL (long-term government bond rate,
#    export of 2026-10-04) for the 15 donors other than Greece; European
#    Commission AMECO ILN (Spring 2026 extract) for West Germany (D_W, whose
#    equivalence to West10 is not established) and Greece (from 1973).
#    Nominal, percent, as published; a proxy for financing conditions. The
#    real rate is built in 13_.
# 3. Real GDP: donors OECD SNA93 Table 1, B1_GE / V (the table of the arm-1
#    donor outcome); West10 of the active vintage (10_
#    `build_treated_real_gdp()`). Growth starts in 1971.

adh_units <- c(
  USA = "USA", UK = "GBR", Austria = "AUT", Belgium = "BEL", Denmark = "DNK",
  France = "FRA", `West Germany` = treated_unit, Italy = "ITA", Netherlands = "NLD",
  Norway = "NOR", Switzerland = "CHE", Japan = "JPN", Greece = "GRC",
  Portugal = "PRT", Spain = "ESP", Australia = "AUS", `New Zealand` = "NZL"
)
adh_variables <- c("gdp", "trade", "infrate", "industry", "schooling", "pop")

#' ADH covariates, one row per unit and year, with the ADH variable names that
#' the Synth stages of 01_ use
read_adh_covariates <- function(units = c(treated_unit, donor_pool_adh16),
                                years = panel_start_year:post_end_year) {
  x <- foreign::read.dta(input_file("adh_covariates"))
  out <- data.frame(unit = unname(adh_units[x$country]), year = as.integer(x$year),
                    x[adh_variables])
  out <- out[out$unit %in% units & out$year %in% years, ]
  out <- out[order(out$unit, out$year), ]
  rownames(out) <- NULL
  assert_panel_coverage(out, units, years, "ADH covariates")
  out
}

#' Nominal long-term interest rates 1970-1988 in percent, one row per observed
#' unit and year (Greece has no value before 1973)
read_long_term_rates <- function(years = 1970:1988) {
  oecd <- utils::read.csv(input_file("oecd_eo119_long_term_rates"), check.names = FALSE)
  oecd <- oecd[oecd$MEASURE == "IRL" & oecd$FREQ == "A" & oecd$TIME_PERIOD %in% years &
                 oecd$REF_AREA %in% setdiff(donor_pool_adh16, "GRC"), ]
  ameco <- utils::read.csv(input_file("ameco_long_term_rates"), check.names = FALSE)
  ameco <- ameco[match(c("D_W.1.1.0.0.ILN", "GRC.1.1.0.0.ILN"), ameco$CODE), ]
  if (any(oecd$UNIT_MEASURE != "PO") || any(ameco$UNIT != "(%)")) {
    stop("Long-term rates: unexpected unit in the OECD or AMECO export.", call. = FALSE)
  }
  x <- rbind(
    data.frame(unit = oecd$REF_AREA, year = as.integer(oecd$TIME_PERIOD),
               long_term_rate = as.numeric(oecd$OBS_VALUE)),
    data.frame(unit = rep(c(treated_unit, "GRC"), each = length(years)), year = rep(years, 2L),
               long_term_rate = suppressWarnings(as.numeric(t(as.matrix(ameco[as.character(years)])))))
  )
  x <- x[!is.na(x$long_term_rate), ]
  x <- x[order(x$unit, x$year), ]
  rownames(x) <- NULL
  x
}

real_gdp_years <- 1970:1988

#' Real GDP of West10 and the ADH-16 donors, 1970-1988: `real_gdp` in source
#' units (West10: StaLa million EUR at 1995 prices, derived, or the
#' Revision-2005 index; donors: national currency, constant prices) and
#' `real_gdp_growth` in percent from 1971
read_real_gdp <- function() {
  w <- build_treated_real_gdp()
  w <- w[w$year %in% real_gdp_years, ]
  d <- read_sna93_donors("B1_GE", "V", donors = donor_pool_adh16, years = real_gdp_years)
  x <- rbind(data.frame(unit = treated_unit, year = w$year, real_gdp = w$value),
             data.frame(unit = d$unit, year = d$year, real_gdp = d$value))
  x <- x[order(x$unit, x$year), ]
  rownames(x) <- NULL
  assert_panel_coverage(x, c(treated_unit, donor_pool_adh16), real_gdp_years, "real GDP")
  x$real_gdp_growth <- stats::ave(x$real_gdp, x$unit,
                                  FUN = function(v) c(NA, 100 * (v[-1L] / v[-length(v)] - 1)))
  x
}
