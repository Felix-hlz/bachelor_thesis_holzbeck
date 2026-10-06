# Prepare annual real GDP growth and the unemployment rate from AMECO.
#
# Read-only inputs (local AMECO all-CSV extract in Data/Raw/Bond Yields/
# ameco0_csv; European Commission, Spring 2026 release according to
# SOURCES.md §3.9):
#   AMECO6.CSV, OVGD: gross domestic product at 2020 reference levels
#     (constant prices, national currency, Mrd), code <unit>.1.1.0.0.OVGD;
#   AMECO1.CSV, ZUTN: unemployment rate, total, percent of the active
#     population (Member States: Eurostat definition), code
#     <unit>.1.0.0.0.ZUTN.
# Units: AMECO D_W (West Germany) is mapped to the treated-unit code
# DEW_WEST10; its territorial equivalence to West10 (without West Berlin) is
# not established (SOURCES.md §3.10). The 16 ADH donors keep their ISO3 codes.
#
# Transformations (user decision 2026-10-05: covariates of the investment
# set, README §2):
#   real_gdp_growth_pct = 100 * (OVGD_t / OVGD_{t-1} - 1), total GDP (not per
#     capita): the accelerator variable. Computed from the 1969 level on, so it
#     is complete 1970-1988;
#   unemployment_rate_pct = ZUTN as published. Not a predictor; reported in the
#     balance table as an untargeted characteristic (user decision 2026-10-05).
#     AMECO marks Great Britain 1970 and Norway 1971 as missing (":"), so it
#     is complete 1972-1988.
# No interpolation or imputation. Years 1970-1988 only: the first treated year
# is 1989, and no predictor window reaches it.
#
# Output: Data/Prepared/ameco_macro_annual_1970_1988.csv, one row per unit and
# year (17 units x 19 years), with the source codes. Read by
# 12_data_covariates.R (`read_ameco_macro()`).
# Run from the repository root:
#   Rscript SCM_Main/R/19_prepare_ameco_macro.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
}
if (!exists("scm_root")) stop("Source R/00_setup.R before R/19_prepare_ameco_macro.R.", call. = FALSE)

ameco_macro_file <- "ameco_macro_annual_1970_1988.csv"
ameco_macro_years <- 1970:1988
ameco_units <- c(DEW_WEST10 = "D_W", AUS = "AUS", AUT = "AUT", BEL = "BEL", DNK = "DNK",
                 FRA = "FRA", GRC = "GRC", ITA = "ITA", JPN = "JPN", NLD = "NLD", NZL = "NZL",
                 NOR = "NOR", PRT = "PRT", ESP = "ESP", CHE = "CHE", GBR = "GBR", USA = "USA")

#' One AMECO series for the project units, long format (unit, year, value)
read_ameco_series <- function(file, code, years) {
  # AMECO marks missing values as ":" (and NA after conversion).
  a <- utils::read.csv(file, check.names = FALSE, na.strings = c("NA", ":"))
  require_columns(a, c("CODE", "COUNTRY", "TITLE", "UNIT", as.character(years)), basename(file))
  a <- a[a$CODE %in% paste0(ameco_units, code), ]
  ameco <- sub("[.].*$", "", a$CODE)
  if (!setequal(ameco, ameco_units) || anyDuplicated(ameco)) {
    stop(basename(file), " ", code, ": expected exactly one row per unit.", call. = FALSE)
  }
  out <- do.call(rbind, lapply(seq_len(nrow(a)), function(i) {
    v <- suppressWarnings(as.numeric(unlist(a[i, as.character(years)])))
    data.frame(unit = names(ameco_units)[match(ameco[i], ameco_units)], year = years, value = v,
               source_code = a$CODE[i], source_unit = a$UNIT[i])
  }))
  attr(out, "title") <- unique(a$TITLE)
  out
}

prepare_ameco_macro <- function() {
  gdp <- read_ameco_series(input_file("ameco_real_gdp"), ".1.1.0.0.OVGD",
                           c(min(ameco_macro_years) - 1L, ameco_macro_years))
  unemp <- read_ameco_series(input_file("ameco_unemployment"), ".1.0.0.0.ZUTN", ameco_macro_years)
  if (anyNA(gdp$value) || any(gdp$value <= 0)) stop("OVGD: missing or non-positive levels.", call. = FALSE)
  gdp <- gdp[order(gdp$unit, gdp$year), ]
  growth <- do.call(rbind, lapply(split(gdp, gdp$unit), function(g) {
    data.frame(unit = g$unit[-1L], year = g$year[-1L],
               real_gdp_growth_pct = 100 * (g$value[-1L] / g$value[-nrow(g)] - 1),
               gdp_source_code = g$source_code[-1L])
  }))
  m <- match(paste(growth$unit, growth$year), paste(unemp$unit, unemp$year))
  out <- data.frame(unit = growth$unit, year = growth$year,
                    real_gdp_growth_pct = growth$real_gdp_growth_pct,
                    unemployment_rate_pct = unemp$value[m],
                    gdp_source_code = growth$gdp_source_code,
                    unemployment_source_code = unemp$source_code[m],
                    source = "European Commission AMECO, Spring 2026 (local ameco0_csv)")
  out <- out[order(match(out$unit, names(ameco_units)), out$year), ]
  rownames(out) <- NULL

  # Validation: codes, grid, keys, missing values (only GBR 1970 and NOR 1971
  # unemployment).
  assert_unique_keys(out, c("unit", "year"), ameco_macro_file)
  assert_panel_coverage(out, names(ameco_units), ameco_macro_years, ameco_macro_file)
  assert_no_missing(out, "real_gdp_growth_pct", ameco_macro_years, ameco_macro_file)
  missing_u <- out[is.na(out$unemployment_rate_pct), c("unit", "year")]
  if (!setequal(paste(missing_u$unit, missing_u$year), c("GBR 1970", "NOR 1971"))) {
    stop(ameco_macro_file, ": unexpected missing unemployment values: ",
         paste(missing_u$unit, missing_u$year, collapse = ", "), call. = FALSE)
  }
  if (any(abs(out$real_gdp_growth_pct) > 15) ||
      any(out$unemployment_rate_pct < 0 | out$unemployment_rate_pct > 30, na.rm = TRUE)) {
    stop(ameco_macro_file, ": implausible values.", call. = FALSE)
  }
  out
}

if (sys.nframe() == 0L) {
  rel <- file.path("Data", "Prepared", ameco_macro_file)
  assert_outputs_writable(rel)
  out <- prepare_ameco_macro()
  write_csv_file(out, prepared_path(ameco_macro_file))
  message(sprintf("%s: %d rows, %d units, %d-%d", ameco_macro_file, nrow(out),
                  length(unique(out$unit)), min(out$year), max(out$year)))
  s <- aggregate(cbind(real_gdp_growth_pct, unemployment_rate_pct) ~ unit,
                 out[out$year %in% 1981:1988, ], mean)
  print(s, digits = 3, row.names = FALSE)
}
