# Treated unit: West10 (the ten old Laender without Berlin) investment and GDP
# in two vintages. Functions only; raw inputs are read-only.
#
# StaLa (default): the StaLa BW / AK VGRdL delivery, ESVG 1995 before Revision
# 2005, WZ 93, million EUR; 1970-1990 backcast (calculation status 2001) and
# 1991-2002 tables (status August 2004).
#   Real (1995 prices): total GFCF (historical sheet `BAI`, post-1991 table 2)
#   and new fixed assets (`NeuAnl_*`, tables 6.1-6.4).
#   Nominal: total GFCF (`BAI`, table 1), new fixed assets (`NeuAnl_*`,
#   tables 3.1-3.4) and GDP (`BIP`, R1B1 table 1.1).
#   Real GDP 1970-1990 (derived): nominal GDP x real / nominal GDP per
#   resident, summed over the ten Laender (1995 prices are additive).
# Revision 2005 (SCM_TREATED_VINTAGE=rev2005): VGRdL r3b1 (1970-1991, status
# August 2006), r1b3 (investment 1991-2008) and r1b1 (GDP 1991-2010, both
# August 2010); WZ 2003. New fixed assets, total and three branches, nominal
# (r3b1 15.k, r1b3 2.k) and real as a chain-linked West10 volume index
# (r3b1 16.k chained over the ten Laender with previous-year nominal weights
# to 1991, then the published West10 index of r1b3 6.k). Arm 1 uses the total
# (`gfcf_total`), since Revision 2005 has no West10 GFCF before 1991.
#
# Checks: the Laender add up to the published totals and West10 aggregates,
# the two Revision-2005 calculations agree in 1991, the chaining reproduces
# the published indices, and the StaLa branches add up to the total.

# Tolerance for sums of rounded published values (million EUR).
source_rounding_tolerance <- 0.05
# Columns of the ten old Laender: among the eleven western Laender of the
# historical tables (Berlin-West is the third) and among the sixteen Laender
# (alphabetical) of the post-1991 tables.
hist_west10 <- c(1L, 2L, 4:11)
post_west10 <- c(1L, 2L, 5L, 6L, 7L, 9L, 10L, 11L, 12L, 15L)

#' Rows of a sheet as a numeric matrix without the year column, years as row
#' names; stops unless column A holds `years` and every value is numeric
read_block <- function(key, sheet, range, years) {
  x <- as.data.frame(readxl::read_excel(input_file(key), sheet = sheet, range = range,
                                        col_names = FALSE, .name_repair = "unique_quiet"))
  values <- suppressWarnings(matrix(as.numeric(as.matrix(x[-1L])), nrow = nrow(x)))
  if (!identical(as.integer(x[[1L]]), as.integer(years)) || anyNA(values)) {
    stop(key, " sheet ", sheet, ": not the years ", format_year_set(years),
         " or non-numeric values.", call. = FALSE)
  }
  rownames(values) <- years
  values
}

#' Stop unless the columns `parts` add up to `total` in every row
check_sum <- function(parts, total, label) {
  d <- max(abs(rowSums(parts) - total))
  if (d >= source_rounding_tolerance) {
    stop(label, ": the parts differ from the published total by ", signif(d, 3), ".", call. = FALSE)
  }
  invisible(d)
}

# ---------------------------------------------------------------------------
# StaLa delivery
# ---------------------------------------------------------------------------

# Sheets per outcome: the historical workbook sheet and the post-1991 table at
# 1995 and at current prices; `aggregate`: the post-1991 workbook also has the
# macro-regional sheet "<table> (2)" with the published West10 column.
stala_catalog <- data.frame(
  outcome = c("gfcf_total", "new_assets_total", "agriculture", "producing_industry", "services",
              "gdp_total"),
  historical_sheet = c("BAI", "NeuAnl_insge", "NeuAnl_Landwirt", "NeuAnl_ProdGew", "NeuAnl_Dienstl",
                       "BIP"),
  real_sheet = c("2.", "6.1", "6.2", "6.3", "6.4", NA),
  nominal_sheet = c("1.", "3.1", "3.2", "3.3", "3.4", "1.1"),
  aggregate = c(TRUE, TRUE, FALSE, FALSE, FALSE, TRUE)
)

#' West10 of one StaLa outcome, 1970-2002, million EUR
stala_west10 <- function(i, price_basis) {
  o <- stala_catalog[i, ]
  gdp <- o$outcome == "gdp_total"
  hist_key <- if (gdp) "stala_gdp_nominal_1970_1990" else paste0("stala_invest_", price_basis, "_1970_1990")
  post_key <- if (gdp) "stala_gdp_1991_2002" else "stala_invest_1991_2002"
  post_sheet <- o[[paste0(price_basis, "_sheet")]]
  # 1970-1990: eleven western Laender and the former federal territory.
  h <- read_block(hist_key, o$historical_sheet, "A7:M27", 1970:1990)
  check_sum(h[, 1:11], h[, 12], paste("StaLa", o$historical_sheet))
  # 1991-2002: sixteen Laender and Germany.
  p <- read_block(post_key, post_sheet, "A6:R17", 1991:2002)
  check_sum(p[, 1:16], p[, 17], paste("StaLa", post_sheet))
  if (o$aggregate) {
    published <- read_block(post_key, paste(post_sheet, "(2)"), "A6:F17", 1991:2002)[, 2L]
    check_sum(p[, post_west10], published, paste("StaLa", post_sheet, "West10"))
  }
  data.frame(outcome = o$outcome, year = 1970:2002,
             value = c(rowSums(h[, hist_west10]), rowSums(p[, post_west10])),
             source_block = rep(c("historical_1970_1990", "post_1991_2002"), c(21L, 12L)))
}

#' StaLa West10 series, 1970-2002: the five investment outcomes at 1995 prices
#' (`real`) or with total GDP at current prices (`nominal`), million EUR
build_stala_series <- function(price_basis = c("real", "nominal")) {
  price_basis <- match.arg(price_basis)
  rows <- which(!is.na(stala_catalog[[paste0(price_basis, "_sheet")]]))
  out <- do.call(rbind, lapply(rows, stala_west10, price_basis = price_basis))
  out$level_unit <- if (price_basis == "real") "million EUR, 1995 prices" else "million EUR, current prices"
  # The three branches add up to the new-assets total.
  pick <- function(o) out$value[out$outcome == o]
  check_sum(cbind(pick("agriculture"), pick("producing_industry"), pick("services")),
            pick("new_assets_total"), "StaLa branches")
  out
}

#' StaLa West10 real GDP 1970-1990, million EUR at 1995 prices (derived: each
#' Land's nominal GDP x real / nominal GDP per resident)
build_stala_real_gdp <- function() {
  nominal <- read_block("stala_gdp_nominal_1970_1990", "BIP", "A7:M27", 1970:1990)
  check_sum(nominal[, 1:11], nominal[, 12], "StaLa BIP")
  per_resident_nominal <- read_block("stala_gdp_pc_nominal_1970_1990", "BIP_je_Einw", "A7:M27", 1970:1990)
  per_resident_real <- read_block("stala_gdp_pc_real_1970_1990", "BIP_je Einw", "A7:M27", 1970:1990)
  real <- nominal[, hist_west10] * per_resident_real[, hist_west10] / per_resident_nominal[, hist_west10]
  data.frame(year = 1970:1990, value = rowSums(real))
}

# ---------------------------------------------------------------------------
# VGRdL Revision 2005
# ---------------------------------------------------------------------------

rev2005_years <- 1970:2008
# Tolerance of the chain validation, pp of annual growth.
rev2005_chain_tolerance_pp <- 1e-3

#' r3b1 block 1970-1991: eleven western Laender and the former territory (B:M)
rev2005_hist <- function(sheet, rows) {
  read_block("vgrdl_rev2005_r3b1", sheet, sprintf("A%d:M%d", min(rows), max(rows)), 1970:1991)
}

#' r1b3/r1b1 block: sixteen Laender, Germany and the macro regions (B:W); the
#' published West10 ("alte Bundeslaender ohne Berlin") is column 19
rev2005_post <- function(key, sheet, rows, years) {
  read_block(key, sheet, sprintf("A%d:W%d", min(rows), max(rows)), years)
}

#' Chain-linked aggregate of component volume indices with previous-year
#' nominal weights (annual overlap); first year = 1
rev2005_chain <- function(volume, nominal) {
  n <- nrow(volume)
  link <- rowSums(nominal[-n, , drop = FALSE] * volume[-1L, , drop = FALSE] /
                    volume[-n, , drop = FALSE]) / rowSums(nominal[-n, , drop = FALSE])
  cumprod(c(1, link))
}

rev2005_growth <- function(x) 100 * diff(log(as.numeric(x)))

#' Stop unless the chained index has the growth of the published index
check_chain <- function(chained, published, label) {
  d <- max(abs(rev2005_growth(chained) - rev2005_growth(published)))
  if (d > rev2005_chain_tolerance_pp) {
    stop(label, ": the chaining does not reproduce the published index (", signif(d, 3), " pp).",
         call. = FALSE)
  }
}

#' West10 at current prices, 1970-2008: the ten Laender of r3b1 to 1991, the
#' published West10 column of the post-1991 workbook from 1992
rev2005_nominal_west10 <- function(hist_sheet, post_key, post_sheet, post_rows, post_years) {
  h <- rev2005_hist(hist_sheet, 6:27)
  p <- rev2005_post(post_key, post_sheet, post_rows, post_years)
  check_sum(h[, 1:11], h[, 12], paste("r3b1", hist_sheet))
  check_sum(p[, post_west10], p[, 19L], paste(post_key, post_sheet))
  check_sum(t(h["1991", hist_west10]), p["1991", 19L], paste("common year 1991,", hist_sheet))
  c(rowSums(h[, hist_west10]), p[as.character(1992:max(rev2005_years)), 19L])
}

#' West10 chain-linked volume index (1991 = 100), 1970-2008
rev2005_volume_west10 <- function(k) {
  hv <- rev2005_hist(paste0("16.", k), 28:49)
  hn <- rev2005_hist(paste0("15.", k), 6:27)
  pv <- rev2005_post("vgrdl_rev2005_r1b3", paste0("6.", k), 24:41, 1991:2008)
  pn <- rev2005_post("vgrdl_rev2005_r1b3", paste0("2.", k), 6:23, 1991:2008)
  check_chain(rev2005_chain(hv[, 1:11], hn[, 1:11]), hv[, 12], paste("r3b1 16.", k))
  check_chain(rev2005_chain(pv[, post_west10], pn[, post_west10]), pv[, 19L], paste("r1b3 6.", k))
  w <- rev2005_chain(hv[, hist_west10], hn[, hist_west10])
  c(100 * w / w[length(w)], 100 * pv[as.character(1992:2008), 19L] / pv["1991", 19L])
}

#' Revision-2005 West10 series, 1970-2008: new fixed assets (total, branches,
#' and the total as arm 1's `gfcf_total`), as a volume index (`real`) or in
#' million EUR with total GDP (`nominal`)
build_rev2005_series <- function(price_basis = c("real", "nominal")) {
  price_basis <- match.arg(price_basis)
  outcomes <- c("new_assets_total", "agriculture", "producing_industry", "services")
  values <- lapply(seq_along(outcomes), function(k) {
    if (price_basis == "real") rev2005_volume_west10(k) else
      rev2005_nominal_west10(paste0("15.", k), "vgrdl_rev2005_r1b3", paste0("2.", k), 6:23, 1991:2008)
  })
  names(values) <- outcomes
  values <- c(list(gfcf_total = values$new_assets_total), values)
  if (price_basis == "nominal") {
    values$gdp_total <- rev2005_nominal_west10("1.1", "vgrdl_rev2005_r1b1", "1.1", 6:25, 1991:2010)
  }
  data.frame(outcome = rep(names(values), each = length(rev2005_years)),
             year = rep(rev2005_years, length(values)), value = unname(unlist(values)),
             level_unit = if (price_basis == "real") {
               "chain-linked volume index, 1991 = 100 (VGRdL Revision 2005)"
             } else {
               "million EUR, current prices (VGRdL Revision 2005)"
             })
}

#' Revision-2005 West10 real GDP 1970-1991 (index 1991 = 100): r3b1 5.1
#' chained over the ten Laender with 1.1 weights
build_rev2005_real_gdp <- function() {
  hv <- rev2005_hist("5.1", 28:49)
  hn <- rev2005_hist("1.1", 6:27)
  check_chain(rev2005_chain(hv[, 1:11], hn[, 1:11]), hv[, 12], "r3b1 5.1")
  w <- rev2005_chain(hv[, hist_west10], hn[, hist_west10])
  data.frame(year = 1970:1991, value = 100 * w / w[length(w)])
}

# ---------------------------------------------------------------------------
# The series of the active vintage (01_ `treated_vintage`)
# ---------------------------------------------------------------------------

build_treated_series <- function(price_basis = c("real", "nominal")) {
  if (treated_vintage == "rev2005") build_rev2005_series(price_basis) else build_stala_series(price_basis)
}

build_treated_real_gdp <- function() {
  if (treated_vintage == "rev2005") build_rev2005_real_gdp() else build_stala_real_gdp()
}
