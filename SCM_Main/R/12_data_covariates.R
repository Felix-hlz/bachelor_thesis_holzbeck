# Covariates and auxiliary outcomes: Abadie, Diamond, and Hainmueller (ADH) (2015) replication data and the OECD
# General Statistics extract of Tian, Lee and Panchenko (2026).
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
# 2. Tian et al. OECD extract (multiple-outcome SCM: Tian et al.'s nine
#    outcomes of their German application, 1985-1988, variant `mo_tian`;
#    `tian_matching_variables()`)
#    File: Data/External/Tian et al 2026/Data_Germany/all.xlsx, byte-identical
#    (MD5 436a1e01...) to the replication package in
#    External/Replication Package Tian et al 2026/3-replication-package/.
#    Cite:
#      Tian, W., Lee, S. and Panchenko, V. (2026). "Synthetic Controls with
#        Multiple Outcomes." Econometrics Journal 29(3), 343-359,
#        https://doi.org/10.1093/ectj/utag005 (replication package, file
#        Data_Germany/all.xlsx).
#      OECD, General Statistics, 1985-1990, https://stats.oecd.org/, as
#        extracted by Tian et al. The package gives no retrieval date or
#        release for this file.
#    Caveats:
#      - 1985-1990 only, so it cannot cover the 1970-1988 (1976-1988)
#        pre-periods of the arms;
#      - values are as published: `power` gives the multiplier, and some
#        subjects are growth rates (e.g. "Gross fixed capital formation" is a
#        growth rate, not a level).
#
# The folder names "Abadie et al 2015" and "Tian et al 2026" are kept as
# delivered.
#
# Neither Abadie et al nor Tian et al document whether "West Germany" includes 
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
# Tian, Lee and Panchenko (2026): OECD General Statistics 1985-1990
# ---------------------------------------------------------------------------

tian_years <- 1985:1990

#' Tian et al. OECD extract, one row per unit, subject and year (as published)
#'
#' `value` is the published number. Multiply by 10^`power` for base units, and
#' read `unit_measure` (e.g. a growth rate) before using a subject as an
#' outcome. DEU is mapped to `treated_unit`.
read_tian_oecd <- function() {
  file <- optional_input("tian_all")
  x <- as.data.frame(readxl::read_excel(file, sheet = "all", col_types = "text"))
  require_columns(x, c("SUB", "Subject", "LOCATION", "Country", "YEA", "Year",
                       "Unit Code", "Unit", "PowerCode Code", "Reference Period",
                       "Value", "Flags"), "Tian OECD extract")

  expected_units <- c("DEU", donor_pool_adh16)
  if (!setequal(unique(x$LOCATION), expected_units)) {
    stop("Tian OECD extract: locations are not ADH-16 plus DEU.", call. = FALSE)
  }
  if (!all(x$Year %in% as.character(tian_years))) {
    stop("Tian OECD extract: years outside ", format_year_set(tian_years), ".", call. = FALSE)
  }
  # One label, unit, multiplier and reference period per subject code.
  subject_meta <- unique(x[c("SUB", "Subject", "Unit Code", "PowerCode Code",
                             "Reference Period")])
  if (anyDuplicated(subject_meta$SUB) || anyDuplicated(subject_meta$Subject)) {
    stop("Tian OECD extract: a subject has more than one label, unit or multiplier.",
         call. = FALSE)
  }

  value <- suppressWarnings(as.numeric(x$Value))
  if (anyNA(value) || any(!is.finite(value))) {
    stop("Tian OECD extract: non-numeric or missing values.", call. = FALSE)
  }
  out <- data.frame(
    unit = ifelse(x$LOCATION == "DEU", treated_unit, x$LOCATION),
    year = as.integer(x$Year),
    subject_code = x$SUB,
    subject = x$Subject,
    value = value,
    unit_measure = x$Unit,
    power = as.integer(x$`PowerCode Code`),
    reference_period = x$`Reference Period`,
    flag = x$Flags
  )
  out <- out[order(out$subject_code, out$unit, out$year), ]
  rownames(out) <- NULL
  assert_unique_keys(out, c("subject_code", "unit", "year"), "Tian OECD extract")
  out
}

#' Coverage of each subject: which could serve as an outcome over 1985-1990
#'
#' `complete` means all 17 units in every year 1985-1990.
tian_subject_catalog <- function(tian = read_tian_oecd()) {
  all_units <- c(treated_unit, donor_pool_adh16)
  rows <- lapply(split(tian, tian$subject_code), function(s) {
    data.frame(
      subject_code = s$subject_code[1L],
      subject = s$subject[1L],
      unit_measure = s$unit_measure[1L],
      power = s$power[1L],
      reference_period = s$reference_period[1L],
      n_units = length(unique(s$unit)),
      years = format_year_set(s$year),
      complete = nrow(s) == length(all_units) * length(tian_years),
      n_flagged = sum(!is.na(s$flag))
    )
  })
  out <- do.call(rbind, rows)
  out <- out[order(!out$complete, out$subject), ]
  rownames(out) <- NULL
  out
}

#' Selected subjects as columns, one row per unit and year
#'
#' Columns are named `tian_<subject code>` so that they cannot be confused with
#' the ADH variables. Stops if a subject is unknown or not complete for the
#' requested units and years.
tian_outcomes_wide <- function(tian, subject_codes,
                               units = c(treated_unit, donor_pool_adh16),
                               years = tian_years) {
  unknown <- setdiff(subject_codes, tian$subject_code)
  if (length(unknown)) {
    stop("Unknown Tian subject code(s): ", paste(unknown, collapse = ", "), call. = FALSE)
  }
  out <- expand.grid(unit = units, year = years, stringsAsFactors = FALSE)
  for (code in subject_codes) {
    s <- tian[tian$subject_code == code & tian$unit %in% units & tian$year %in% years, ]
    assert_panel_coverage(s, units, years, paste("Tian subject", code))
    out[[paste0("tian_", tolower(code))]] <- s$value[match(paste(out$unit, out$year),
                                                           paste(s$unit, s$year))]
  }
  out <- out[order(out$unit, out$year), ]
  rownames(out) <- NULL
  assert_panel_coverage(out, units, years, "Tian outcomes (wide)")
  out
}

#' Tian et al.'s nine matching outcomes (Germany.R, Table 2) and their
#' construction. Names as in `tian_outcome_variables` (01_specifications.R).
#' `subject` is the all.xlsx label Germany.R selects; GDP per capita and trade
#' openness come from Tian's repgermany file (the original ADH data, identical
#' to repgermany_updated.dta in these columns), as in Germany.R.
tian_matching_catalog <- data.frame(
  variable = tian_outcome_variables,
  germany_r_label = c(
    "Private social expenditure", "Total primary energy supply per unit of GDP",
    "Electricity generation", "Triadic patent families", "Real GDP growth",
    "CPI: all items", "Trade openness", "Total tax revenue", "GDP per capita"
  ),
  subject = c(
    "Private social expenditure", "Total primary energy supply per unit of GDP",
    "Electricity generation", "Triadic patent families", "Real GDP growth",
    "CPI: all items", NA, "Total tax revenue", NA
  ),
  construction = c(
    "percent of GDP, as published", "toe per unit of GDP, as published",
    "published value / Population levels (published values; Germany.R)",
    "published value / Population levels (published values; Germany.R)",
    "growth rate, percent, as published", "growth rate, percent, as published",
    "repgermany `trade`: exports + imports, percent of GDP",
    "percent of GDP, as published",
    "repgermany `gdp`: GDP per capita, PPP, current international USD"
  )
)

#' Tian et al.'s nine matching outcomes, one row per unit and year
#'
#' Built as in Germany.R, for the pre-treatment years of Tian's extract
#' (1985-1988 with first treated year 1989), not for 1989 alone. Values the
#' OECD extract does not have stay NA (private social expenditure: NOR
#' 1986-1987); 21_est_mult_outcomes.R matches each outcome in the years in
#' which every unit has it. Tian's CPI inflation replaces ADH `infrate` in
#' the variant that uses these outcomes (`mo_tian`).
tian_matching_variables <- function(years = tian_years[tian_years < first_treated_year],
                                    tian = read_tian_oecd()) {
  units <- c(treated_unit, donor_pool_adh16)
  out <- expand.grid(unit = units, year = as.integer(years), stringsAsFactors = FALSE)
  key <- paste(out$unit, out$year)
  published <- function(subject) {
    s <- tian[tian$subject == subject, ]
    if (!nrow(s)) stop("Tian OECD extract: no subject '", subject, "'.", call. = FALSE)
    s$value[match(key, paste(s$unit, s$year))]
  }
  population <- published("Population levels")
  if (anyNA(population)) stop("Tian OECD extract: population missing.", call. = FALSE)

  # Tian's repgermany (original ADH data), as read by Germany.R.
  rep <- utils::read.csv(optional_input("tian_repgermany"))
  require_columns(rep, c("country", "year", "gdp", "trade"), "Tian repgermany")
  rep$unit <- unname(adh_units[rep$country])
  if (anyNA(rep$unit)) stop("Tian repgermany: unknown country names.", call. = FALSE)
  rep_row <- match(key, paste(rep$unit, rep$year))

  for (i in seq_len(nrow(tian_matching_catalog))) {
    v <- tian_matching_catalog$variable[i]
    out[[v]] <- switch(
      v,
      tian_electricity_pc = published("Electricity generation") / population,
      tian_patents_pc = published("Triadic patent families") / population,
      tian_trade_openness = rep$trade[rep_row],
      tian_gdp_pc = rep$gdp[rep_row],
      published(tian_matching_catalog$subject[i])
    )
  }
  out <- out[order(out$unit, out$year), ]
  rownames(out) <- NULL
  assert_unique_keys(out, c("unit", "year"), "Tian matching outcomes")
  assert_panel_coverage(out, units, years, "Tian matching outcomes")
  # The treated unit must be observed in every year and variable.
  treated_missing <- anyNA(out[out$unit == treated_unit, tian_outcome_variables])
  if (treated_missing) stop("Tian matching outcomes: treated unit has missing values.", call. = FALSE)
  out
}
