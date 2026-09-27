# Donor outcomes: OECD SNA93 (arm 1) and OECD STAN08BIS (arm 2).
#
# Arm 1: total GFCF, SNA93 Table 1, transaction P51, measure V (constant prices,
#   national base year), ADH-16 donors, 1970-2002.
# Arm 2: GFCF by branch, STAN08BIS (ISIC Rev. 3, SNA93), variable GFCK (volumes,
#   reference year 2000), STAN-8 donors, 1976-2002:
#   total 0199, agriculture 0105, producing industry 1041 + 4500, services 5099.
#   GFCK is chain-linked and not additive, so producing industry is aggregated
#   with the STAN procedure (see `aggregate_volumes()`); the other three
#   branches are published directly.
#
# Use old SNA93 vintage because this is better comparable to the West German series
#
# Values are levels in national currency (millions for SNA93, units for STAN).
# The index scaling is applied later by `normalize_index()`.
#
# This file defines functions only; it reads data when a function is called and
# writes nothing. Raw inputs are read-only. Every check stops the run on failure.
# Source R/00_setup.R and R/01_specifications.R first.

if (!exists("input_files") || !exists("arms")) {
  stop("Source R/00_setup.R and R/01_specifications.R before R/11_data_donors.R.",
       call. = FALSE)
}

#' Arm 1 donors: one SNA93 Table 1 series per donor and year
#'
#' The defaults give real GFCF (P51 / V). `transact = "P51"` or `"B1_GE"` with
#' `measure = "C"` give the nominal series of the `rate` variant.
read_sna93_donors <- function(transact = "P51", measure = "V",
                              donors = donor_pool_adh16,
                              years = arms$gfcf_total$start_year:post_end_year) {
  x <- utils::read.csv(input_files[["oecd_sna93"]], check.names = FALSE)
  x <- x[x$TRANSACT == transact & x$MEASURE == measure &
           x$LOCATION %in% donors & x$TIME_PERIOD %in% years, ]

  out <- data.frame(
    unit = x$LOCATION,
    year = as.integer(x$TIME_PERIOD),
    value = x$OBS_VALUE,
    currency = x$UNIT_MEASURE,
    unit_mult = x$UNIT_MULT,
    base_year = x$BASE_PER,
    source = paste0("OECD SNA93 Table 1, ", transact, " / ", measure)
  )
  out <- out[order(out$unit, out$year), ]
  rownames(out) <- NULL

  assert_panel_coverage(out, donors, years, "SNA93 donors")
  assert_no_missing(out, "value", years, "SNA93 donors")
  if (any(out$value <= 0)) stop("SNA93 donor values must be positive.", call. = FALSE)
  # One currency, multiplier and base year per donor, so the index is not broken.
  for (col in c("currency", "unit_mult", "base_year")) {
    if (any(tapply(out[[col]], out$unit, function(v) length(unique(v))) != 1L)) {
      stop("SNA93 donors: ", col, " changes within a donor.", call. = FALSE)
    }
  }
  out
}

#' Aggregate the volumes of several components
#'
#' Chain-linked volumes are not additive. OECD STAN aggregates them following
#' national practice (Horvat and Webb 2020, "The OECD STAN Database for
#' industrial analysis", OECD STI Working Papers 2020/10,
#' https://dx.doi.org/10.1787/ece98fd3-en, section 5.2 step 7 and Annex 6):
#'   "laspeyres" (default; Annex 6):
#'     1. sum the components at current prices (CP);
#'     2. previous-year-price series per component: PYP_t = K_t / K_(t-1) * CP_(t-1);
#'     3. sum the PYP series (they are additive);
#'     4. chain: QI_first = 1, QI_t = QI_(t-1) * PYP_t / CP_(t-1) (aggregates),
#'        K_t = QI_t / QI_ref * CP_ref, with ref the reference year.
#'   "fisher" (United States, section 5.2 step 7): each link is the geometric
#'     mean of the Laspeyres link above and the Paasche link
#'     CP_t / sum(CP_t * K_(t-1) / K_t).
#'   "sum": plain sum, for fixed-base volumes, which are additive.
#' `cp` and `k` are year x component matrices (current prices and volumes) with
#' rows in year order; `ref` is the row of the reference year.
aggregate_volumes <- function(cp, k, ref, method = "laspeyres") {
  if (method == "sum") return(rowSums(k))
  n <- nrow(cp)
  cp_sum <- rowSums(cp)
  growth <- k[-1, , drop = FALSE] / k[-n, , drop = FALSE]
  laspeyres <- rowSums(growth * cp[-n, , drop = FALSE]) / cp_sum[-n]
  paasche <- cp_sum[-1] / rowSums(cp[-1, , drop = FALSE] / growth)
  link <- if (method == "fisher") sqrt(laspeyres * paasche) else laspeyres
  qi <- cumprod(c(1, link))
  qi / qi[ref] * cp_sum[ref]
}

# Aggregation method per donor; the rest use "laspeyres". Checked on the STAN08BIS
# file: for ESP the published volumes are additive (1014 + 1537 +
# 4041 = 1041 and the four branches = 0199 exactly), i.e. fixed-base; for USA a
# Fisher chain reproduces the published 1041 from its components (gap < 1e-5),
# Laspeyres does not (0.7%).
stan_aggregation <- c(ESP = "sum", USA = "fisher")

# STAN08BIS industry codes of the arm-2 outcomes. Producing industry is
# C10T41 (industry including energy) plus C45 (construction).
stan_branches <- data.frame(
  outcome = c("new_assets_total", "agriculture", "producing_industry",
              "producing_industry", "services"),
  ind = c("0199", "0105", "1041", "4500", "5099")
)

#' Arm 2 donors: STAN08BIS series by branch, donor and year
#'
#' The default is real GFCF (GFCK). `variable = "GFCF"` gives the nominal
#' branch series of the `rate` variant; at current prices producing industry is
#' a plain sum. Both variables are read because the volume aggregation needs the
#' current-price weights.
read_stan_donors <- function(variable = "GFCK",
                             donors = donor_pool_stan8,
                             years = arms$new_assets_branch$start_year:post_end_year,
                             reference_year = 2000L) {
  x <- utils::read.csv(input_files[["oecd_stan08bis"]], check.names = FALSE,
                       colClasses = c(IND = "character"))
  x <- x[x$VAR %in% c("GFCF", "GFCK") & x$COU %in% donors &
           x$IND %in% stan_branches$ind & x$TIME_PERIOD %in% years, ]

  # Every variable x donor x industry x year once.
  assert_unique_keys(x, c("VAR", "COU", "IND", "TIME_PERIOD"), "STAN raw rows")
  expected_rows <- 2L * length(donors) * nrow(stan_branches) * length(years)
  if (nrow(x) != expected_rows) {
    stop("STAN donors: ", nrow(x), " rows, expected ", expected_rows, ".", call. = FALSE)
  }
  if (anyNA(x$OBS_VALUE) || any(x$OBS_VALUE <= 0)) {
    stop("STAN donors: missing or non-positive values.", call. = FALSE)
  }
  if (any(x$UNIT_MEASURE != "NATCUR") || any(x$UNIT_MULT != 0)) {
    stop("STAN donors: unexpected unit or multiplier.", call. = FALSE)
  }
  if (any(x$BASE_PER[x$VAR == "GFCK"] != as.character(reference_year))) {
    stop("STAN donors: GFCK reference year is not ", reference_year, ".", call. = FALSE)
  }
  x <- x[order(x$VAR, x$COU, x$IND, x$TIME_PERIOD), ]
  x$outcome <- stan_branches$outcome[match(x$IND, stan_branches$ind)]

  # Total, agriculture and services as published.
  direct <- x[x$VAR == variable & x$outcome != "producing_industry", ]
  out <- data.frame(unit = direct$COU, year = as.integer(direct$TIME_PERIOD),
                    outcome = direct$outcome, value = direct$OBS_VALUE)

  # Producing industry = 1041 + 4500, per donor. (need to combine these two industry codes such that they are comparable to the 
  # German industry series)
  series <- function(var, d) {
    cbind(x$OBS_VALUE[x$VAR == var & x$COU == d & x$IND == "1041"],
          x$OBS_VALUE[x$VAR == var & x$COU == d & x$IND == "4500"])
  }
  for (d in donors) {
    cp <- series("GFCF", d) #current-price components
    value <- if (variable == "GFCF") {
      rowSums(cp)
    } else {
      method <- if (d %in% names(stan_aggregation)) stan_aggregation[[d]] else "laspeyres"
      aggregate_volumes(cp, series("GFCK", d), ref = match(reference_year, years), method)
    }
    out <- rbind(out, data.frame(unit = d, year = years,
                                 outcome = "producing_industry", value = value))
  }

  out$currency <- "national currency, units"
  out$base_year <- if (variable == "GFCK") as.character(reference_year) else ""
  out$source <- paste0("OECD STAN08BIS, ", variable)
  out <- out[order(out$outcome, out$unit, out$year), ]
  rownames(out) <- NULL

  for (o in unique(stan_branches$outcome)) {
    assert_panel_coverage(out[out$outcome == o, ], donors, years, paste("STAN donors,", o))
  }
  out
}
