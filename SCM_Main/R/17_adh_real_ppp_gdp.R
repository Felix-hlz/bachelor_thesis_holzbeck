# Derived total real PPP GDP from the ADH (2015) erratum replication data.
#
# Source: Data/External/Abadie et al 2015/repgermany_updated.dta, a byte-identical
# copy of the February 2026 erratum archive's input. The deflation block below
# is copied verbatim from Archive/External/Abadie et al 2015 Replication Data/
# rep_updated_real_PPP_ex_ante.r, lines 26-35. ADH construct real GDP per capita;
# total GDP and its growth rate below are project-derived, not ADH variables.
#
# gdp: current PPP international USD per person (ADH); pop: thousands of people
# (OECD Health Data 2006); deflator_fred: US GDP implicit price deflator (BEA
# via FRED, A191RD3A086NBEA), rebased to 1990 = 100 by the copied code.
# Total GDP is in millions of approximate constant-1990 PPP international USD.
# The separately sourced population may not be the exact denominator used in
# ADH's GDP-per-capita series. The ADH West Germany geography is not proven to
# equal the project's West10 territory. Only years through 1988 are returned:
# the project's first treated year is 1989, and ADH's population switches to
# unified Germany in 1991.
#
# This file defines functions only. It reads the external input without writing
# data or changing the SCM specification. From the repository root:
#   source("SCM_Main/R/17_adh_real_ppp_gdp.R")
#   gdp <- read_adh_real_ppp_gdp()

adh_real_ppp_gdp_input <- function() {
  candidates <- file.path(
    c("SCM_Main", "."), "Data", "External", "Abadie et al 2015",
    "repgermany_updated.dta"
  )
  found <- candidates[file.exists(candidates)]
  if (length(found) != 1L) {
    stop("Locate the ADH input from the repository root or SCM_Main; found ",
         length(found), " candidate paths.", call. = FALSE)
  }
  normalizePath(found, winslash = "/", mustWork = TRUE)
}

#' Return ADH-derived real total PPP GDP and annual growth before treatment
#'
#' `years` may be a subset of 1960:1988. Growth is computed on the complete
#' source panel first, so requesting 1970 includes growth from 1969 to 1970.
#' The 1960 growth value is intentionally NA because 1959 is unavailable.
read_adh_real_ppp_gdp <- function(years = 1960:1988,
                                  path = adh_real_ppp_gdp_input()) {
  if (!requireNamespace("foreign", quietly = TRUE)) {
    stop("The project R library needs foreign.", call. = FALSE)
  }
  if (!file.exists(path)) stop("Missing ADH input: ", path, call. = FALSE)
  if (!is.numeric(years) || !length(years) || anyNA(years) ||
      any(years != as.integer(years)) || anyDuplicated(years) ||
      any(!years %in% 1960:1988)) {
    stop("years must be distinct whole years in 1960:1988.", call. = FALSE)
  }

  d <- foreign::read.dta(path)
  required <- c("index", "country", "year", "gdp", "pop", "deflator_fred")
  absent <- setdiff(required, names(d))
  if (length(absent)) stop("ADH input missing: ", paste(absent, collapse = ", "),
                           call. = FALSE)
  expected_countries <- c(
    "USA", "UK", "Austria", "Belgium", "Denmark", "France",
    "West Germany", "Italy", "Netherlands", "Norway", "Switzerland",
    "Japan", "Greece", "Portugal", "Spain", "Australia", "New Zealand"
  )
  source_years <- 1960:2003
  if (!setequal(unique(d$country), expected_countries) ||
      !setequal(unique(d$year), source_years) ||
      nrow(d) != length(expected_countries) * length(source_years) ||
      anyDuplicated(d[c("country", "year")]) ||
      anyDuplicated(unique(d[c("index", "country")])$index)) {
    stop("ADH input has unexpected units, years, or duplicate keys.",
         call. = FALSE)
  }
  if (anyNA(d$gdp) || anyNA(d$pop) ||
      any(!is.finite(d$gdp)) || any(!is.finite(d$pop)) ||
      any(d$gdp <= 0) || any(d$pop <= 0)) {
    stop("ADH GDP per capita and population must be finite and positive.",
         call. = FALSE)
  }
  us_def <- d[d$country == "USA", c("year", "deflator_fred")]
  if (!setequal(us_def$year, source_years) || anyDuplicated(us_def$year) ||
      anyNA(us_def$deflator_fred) || any(!is.finite(us_def$deflator_fred)) ||
      any(us_def$deflator_fred <= 0)) {
    stop("ADH US deflator must cover 1960:2003 with positive values.",
         call. = FALSE)
  }

  gdp_pc_current_ppp_usd <- d$gdp
  # Same one-to-many year join as ADH's dplyr::left_join(), without requiring
  # dplyr to load merely for this single, already checked deflator lookup.
  left_join <- function(x, y, by) {
    if (!identical(by, "year") || anyDuplicated(y[[by]]) ||
        !all(x[[by]] %in% y[[by]])) {
      stop("ADH deflator join needs one matching row per year.", call. = FALSE)
    }
    x$deflator <- y$deflator[match(x[[by]], y[[by]])]
    x
  }

  # ADH ex-ante deflation block, copied exactly from their replication script.
  # deflate GDP
  def <- d[d$country=="USA",c("year","deflator_fred")]
  def$deflator <- def$deflator_fred

  # rebase so 1990 is base year 
  def$deflator <-(def$deflator / def$deflator[def$year==1990])*100

  # turn PPP current into PPP real 1990 USD
  d <- left_join(d, def[,c("deflator","year")], by = c("year"))
  d$gdp = (d$gdp / d$deflator) * 100

  if (nrow(d) != length(expected_countries) * length(source_years) ||
      anyDuplicated(d[c("country", "year")]) ||
      anyNA(d$deflator) || anyNA(d$gdp) ||
      !setequal(unique(d$country), expected_countries) ||
      !setequal(unique(d$year), source_years)) {
    stop("ADH deflator join changed coverage, keys, or produced missing values.",
         call. = FALSE)
  }

  d$gdp_pc_current_ppp_usd <- gdp_pc_current_ppp_usd
  d$gdp_pc_real_ppp_1990_usd <- d$gdp
  d$gdp_total_real_ppp_1990_million_usd <- d$gdp * d$pop / 1000
  d <- d[order(d$country, d$year), ]
  d$gdp_total_real_growth_pct <- NA_real_
  for (country in expected_countries) {
    at <- which(d$country == country)
    if (length(at) != length(source_years) ||
        !all(d$year[at] == source_years)) {
      stop("Unexpected year order or missing year for ", country, ".",
           call. = FALSE)
    }
    value <- d$gdp_total_real_ppp_1990_million_usd[at]
    d$gdp_total_real_growth_pct[at[-1L]] <-
      100 * (value[-1L] / value[-length(value)] - 1)
  }

  out <- d[d$year %in% years,
           c("index", "country", "year", "gdp_pc_current_ppp_usd",
             "pop", "deflator", "gdp_pc_real_ppp_1990_usd",
             "gdp_total_real_ppp_1990_million_usd",
             "gdp_total_real_growth_pct")]
  names(out)[names(out) == "pop"] <- "pop_thousands"
  names(out)[names(out) == "deflator"] <- "us_gdp_deflator_1990_100"
  rownames(out) <- NULL
  if (nrow(out) != length(expected_countries) * length(years) ||
      anyDuplicated(out[c("country", "year")]) ||
      !setequal(unique(out$country), expected_countries) ||
      !setequal(unique(out$year), years) ||
      anyNA(out$gdp_total_real_ppp_1990_million_usd) ||
      any(!is.finite(out$gdp_total_real_ppp_1990_million_usd)) ||
      anyNA(out$gdp_total_real_growth_pct[out$year > 1960]) ||
      any(!is.finite(out$gdp_total_real_growth_pct[out$year > 1960]))) {
    stop("Derived ADH GDP output failed coverage or value checks.",
         call. = FALSE)
  }
  out
}
