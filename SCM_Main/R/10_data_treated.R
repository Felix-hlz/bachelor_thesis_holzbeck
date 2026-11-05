# Treated unit: West10 investment and GDP from the StaLa BW / AK VGRdL delivery.
#
# West10 = the ten old Laender excluding all Berlin, ESVG 1995 before
#   Revision 2005, WZ 93, million EUR.
#   Real (constant 1995 prices; volume-index outcomes):
#   * total GFCF: historical sheet `BAI`, post-1991 table 2; (Bruttoanlageinvestitionen are the equivalent to GFCF)
#   * new fixed assets: historical sheets `NeuAnl_*`, post-1991 tables 6.1-6.4.
#   Nominal (current prices; numerators and denominator of the `rate` variant):
#   * total GFCF: historical `BAI` (BAI_NAnl_jew.xls), post-1991 table 1;
#   * new fixed assets: historical `NeuAnl_*`, post-1991 tables 3.1-3.4;
#   * GDP: historical `BIP` (BIP_BWS_jew.xls), post-1991 R1B1 table 1.1.
#   Real GDP 1970-1990 (derived; covariate `real_gdp_growth` and the series
#   `real_gdp_index`, 2026-10-05): `build_stala_real_gdp()`, from nominal GDP
#   and GDP per resident at current and 1995 prices (BIP_jew_pro_Kopf.xls,
#   BIP_kon_pro_Kopf.xls).
#
# This file defines functions only; it reads data when `build_stala_series()`
# is called and writes nothing. Raw inputs are read-only. Every check stops the
# run on failure; nothing is dropped or coerced silently.
# Source R/00_setup.R and R/01_specifications.R first.

if (!exists("input_files") || !exists("treated_unit")) {
  stop("Source R/00_setup.R and R/01_specifications.R before R/10_data_treated.R.",
       call. = FALSE)
}

# Set max. rounding tolerance to 0.05 mio. EUR
source_rounding_tolerance <- 0.05

# Sheets of the StaLa workbooks per outcome. Where the post-1991 workbook also
# publishes the macro-regional aggregate sheet (`... (2)`), the West10 Land sum
# is checked against it. `*_file` are keys of `input_files` (00_setup.R).
invest_post_status <- "Calculation status August 2004 (Reihe 1 Band 3, edition December 2004)"
stala_outcome_catalog <- data.frame(
  outcome = c("gfcf_total", "new_assets_total", "agriculture", "producing_industry", "services"),
  treated_concept = c(
    "gross fixed capital formation",
    rep("new fixed assets", 4L)
  ),
  historical_sheet = c("BAI", "NeuAnl_insge", "NeuAnl_Landwirt", "NeuAnl_ProdGew", "NeuAnl_Dienstl"),
  post_sheet = c("2.", "6.1", "6.2", "6.3", "6.4"),
  post_aggregate_sheet = c("2. (2)", "6.1 (2)", NA, NA, NA),
  historical_file = "stala_invest_real_1970_1990",
  post_file = "stala_invest_1991_2002",
  post_status = invest_post_status
)

# Nominal series (current prices) for the `rate` variant: the same five
# investment outcomes plus total GDP, the denominator of every rate (README §2.2).
stala_nominal_catalog <- data.frame(
  outcome = c(stala_outcome_catalog$outcome, "gdp_total"),
  treated_concept = c(stala_outcome_catalog$treated_concept, "gross domestic product"),
  historical_sheet = c(stala_outcome_catalog$historical_sheet, "BIP"),
  post_sheet = c("1.", "3.1", "3.2", "3.3", "3.4", "1.1"),
  post_aggregate_sheet = c("1. (2)", "3.1 (2)", NA, NA, NA, "1.1 (2)"),
  historical_file = c(rep("stala_invest_nominal_1970_1990", 5L), "stala_gdp_nominal_1970_1990"),
  post_file = c(rep("stala_invest_1991_2002", 5L), "stala_gdp_1991_2002"),
  post_status = c(rep(invest_post_status, 5L),
                  "Calculation status August 2004/February 2005 (Reihe 1 Band 1)")
)

# Title text that identifies the price basis of a sheet, and the value column.
stala_price_marker <- c(real = "1995", nominal = "jeweiligen Preisen")
stala_value_column <- c(real = "west10_million_eur_1995", nominal = "west10_million_eur_current")

clean_label <- function(x) gsub("[^a-z]", "", iconv(tolower(x), to = "ASCII//TRANSLIT"))

normalize_historical_label <- function(x) {
  gsub("ue", "u", gsub("oe", "o", gsub("ae", "a", clean_label(x))))
}

numeric_matrix <- function(x, label) {
  result <- suppressWarnings(matrix(as.numeric(as.matrix(x)), nrow = nrow(x)))
  if (anyNA(result) || any(!is.finite(result))) {
    stop("Non-numeric or missing value in ", label, call. = FALSE)
  }
  result
}

expected_historical_labels <- c(
  "Jahr", "Baden-Wuerttemberg", "Bayern", "Berlin-West", "Bremen", "Hamburg",
  "Hessen", "Niedersachsen", "Nordrhein-Westfalen", "Rheinland-Pfalz",
  "Saarland", "Schleswig-Holstein", "Frueheres Bundesgebiet"
)

#' Read one sheet of the historical 1970-1990 block
#'
#' Columns 2-12 are the eleven western Laender including Berlin-West, column 13
#' is the former federal territory. West10 excludes Berlin-West (column 4).
#' `file` is a key of `input_files`; `price_basis` ("real" or "nominal") is
#' checked against the sheet title. Returns the West10 sum in `value`.
read_stala_historical <- function(sheet, outcome, file = "stala_invest_real_1970_1990",
                                  price_basis = "real") {
  file <- input_file(file)
  header <- readxl::read_excel(
    file, sheet = sheet, range = "A3:M3", col_names = FALSE, .name_repair = "unique_quiet"
  )
  if (!identical(
    unname(normalize_historical_label(unlist(header))),
    normalize_historical_label(expected_historical_labels)
  )) {
    stop("Unexpected header layout in historical sheet ", sheet, call. = FALSE)
  }
  unit_cell <- unlist(readxl::read_excel(
    file, sheet = sheet, range = "A5", col_names = FALSE, .name_repair = "unique_quiet"
  ))
  if (!grepl("mill", clean_label(unit_cell)) || !grepl("eur", clean_label(unit_cell))) {
    stop("Historical sheet ", sheet, " is not in million EUR.", call. = FALSE)
  }
  title <- unlist(readxl::read_excel(
    file, sheet = sheet, range = "A1:B1", col_names = FALSE, .name_repair = "unique_quiet"
  ))
  if (!any(grepl(stala_price_marker[[price_basis]], title))) {
    stop("Historical sheet ", sheet, " is not at ", price_basis, " prices.", call. = FALSE)
  }
  x <- readxl::read_excel(
    file, sheet = sheet, range = "A7:M27", col_names = FALSE, .name_repair = "unique_quiet"
  )
  if (!identical(as.integer(x[[1L]]), 1970:1990)) {
    stop("Historical sheet ", sheet, " does not cover 1970-1990.", call. = FALSE)
  }
  values <- numeric_matrix(x[2:13], paste0("historical sheet ", sheet))
  reconciliation <- rowSums(values[, 1:11, drop = FALSE]) - values[, 12]
  if (max(abs(reconciliation)) >= source_rounding_tolerance) {
    stop("Historical Land reconciliation failed: ", sheet, call. = FALSE)
  }
  data.frame(
    outcome = outcome,
    year = 1970:1990,
    value = rowSums(values[, c(1, 2, 4:11), drop = FALSE]),
    source_file = basename(file),
    source_sheet = sheet,
    source_cells = "B7:C27 + E7:L27 (Berlin-West D excluded)",
    source_block = "historical_1970_1990",
    calculation_status = "Backcast, calculation status 2001 (StaLa reply of 2026-09-17)",
    check_land_sum_vs_published = max(abs(reconciliation)),
    check_west10_vs_published_aggregate = NA_real_
  )
}

#' Read one sheet of the 1991-2002 block
#'
#' The Laender table has sixteen Laender and Germany. Where the workbook also
#' publishes the macro-regional aggregate sheet (`... (2)`), the West10 Land sum
#' is checked against its "alte Bundeslaender ohne Berlin" column. `file`,
#' `price_basis` and the return value as in `read_stala_historical()`.
read_stala_post <- function(sheet, outcome, aggregate_sheet = NA_character_,
                            file = "stala_invest_1991_2002", price_basis = "real",
                            status = invest_post_status) {
  file <- input_file(file)
  header <- unlist(readxl::read_excel(
    file, sheet = sheet, range = "A3:R3", col_names = FALSE, .name_repair = "unique_quiet"
  ))
  expected_fragments <- c(
    "Jahr", "Baden", "Bayern", "Berlin", "Branden", "Bremen", "Hamburg",
    "Hessen", "Mecklenburg", "Nieder", "Nordrhein", "Rheinland", "Saarland",
    "Sachsen", "Sachsen-Anhalt", "Schleswig", "Th", "Deutschland"
  )
  if (length(header) != 18L || !all(mapply(
    function(value, fragment) grepl(clean_label(fragment), clean_label(value), fixed = TRUE),
    header, expected_fragments
  ))) {
    stop("Unexpected header layout in post-1991 sheet ", sheet, call. = FALSE)
  }
  meta <- unlist(readxl::read_excel(
    file, sheet = sheet, range = "A1:B5", col_names = FALSE, .name_repair = "unique_quiet"
  ))
  if (!any(grepl(stala_price_marker[[price_basis]], meta)) ||
      !any(grepl("mill", clean_label(meta)))) {
    stop("Post-1991 sheet ", sheet, " is not in million EUR at ", price_basis, " prices.",
         call. = FALSE)
  }
  x <- readxl::read_excel(
    file, sheet = sheet, range = "A6:R17", col_names = FALSE, .name_repair = "unique_quiet"
  )
  if (!identical(as.integer(x[[1L]]), 1991:2002)) {
    stop("Post-1991 sheet ", sheet, " does not cover 1991-2002.", call. = FALSE)
  }
  values <- numeric_matrix(x[2:18], paste0("post-1991 sheet ", sheet))
  west10_columns <- c(1, 2, 5, 6, 7, 9, 10, 11, 12, 15)
  west10 <- rowSums(values[, west10_columns, drop = FALSE])
  reconciliation <- rowSums(values[, 1:16, drop = FALSE]) - values[, 17]
  if (max(abs(reconciliation)) >= source_rounding_tolerance) {
    stop("Post-1991 Land reconciliation failed: ", sheet, call. = FALSE)
  }

  aggregate_difference <- NA_real_
  if (!is.na(aggregate_sheet)) {
    agg_header <- unlist(readxl::read_excel(
      file, sheet = aggregate_sheet, range = "A3:F3", col_names = FALSE,
      .name_repair = "unique_quiet"
    ))
    if (!grepl("alte", agg_header[3L]) || !grepl("ohne Berlin", agg_header[3L])) {
      stop("Unexpected aggregate layout in sheet ", aggregate_sheet, call. = FALSE)
    }
    agg <- readxl::read_excel(
      file, sheet = aggregate_sheet, range = "A6:F17", col_names = FALSE,
      .name_repair = "unique_quiet"
    )
    if (!identical(as.integer(agg[[1L]]), 1991:2002)) {
      stop("Aggregate sheet ", aggregate_sheet, " does not cover 1991-2002.", call. = FALSE)
    }
    published_west10 <- numeric_matrix(agg[3L], aggregate_sheet)[, 1L]
    aggregate_difference <- max(abs(west10 - published_west10))
    if (aggregate_difference >= source_rounding_tolerance) {
      stop("West10 Land sum does not match the published aggregate in ", aggregate_sheet,
           call. = FALSE)
    }
  }

  data.frame(
    outcome = outcome,
    year = 1991:2002,
    value = west10,
    source_file = basename(file),
    source_sheet = sheet,
    source_cells = "B6:C17, F6:H17, J6:M17, P6:P17 (ten old Laender)",
    source_block = "post_1991_2002",
    calculation_status = status,
    check_land_sum_vs_published = max(abs(reconciliation)),
    check_west10_vs_published_aggregate = aggregate_difference
  )
}

#' West10 series in million EUR, 1970-2002
#'
#' `price_basis = "real"`: the five investment outcomes at constant 1995 prices
#' (column `west10_million_eur_1995`). `"nominal"`: the five investment
#' outcomes and total GDP at current prices (`west10_million_eur_current`),
#' for the `rate` variant.
build_stala_series <- function(price_basis = c("real", "nominal"), catalog = NULL) {
  price_basis <- match.arg(price_basis)
  if (is.null(catalog)) {
    catalog <- if (price_basis == "real") stala_outcome_catalog else stala_nominal_catalog
  }
  parts <- lapply(seq_len(nrow(catalog)), function(i) {
    rbind(
      read_stala_historical(catalog$historical_sheet[i], catalog$outcome[i],
                            catalog$historical_file[i], price_basis),
      read_stala_post(
        catalog$post_sheet[i], catalog$outcome[i],
        catalog$post_aggregate_sheet[i], catalog$post_file[i], price_basis,
        catalog$post_status[i]
      )
    )
  })
  series <- do.call(rbind, parts)
  rownames(series) <- NULL
  series$unit_code <- treated_unit
  series$geography <- "West10: ten old Laender excluding all Berlin (fixed territory)"
  series$price_basis <- if (price_basis == "real") {
    "Constant 1995 prices, million EUR"
  } else {
    "Current prices, million EUR"
  }
  series$accounting_framework <- "ESVG 1995 before Revision 2005; WZ 93 / NACE Rev. 1"
  series$treated_concept <- catalog$treated_concept[match(series$outcome, catalog$outcome)]

  assert_unique_keys(series, c("outcome", "year"), "StaLa West10 series")
  if (nrow(series) != nrow(catalog) * 33L ||
      !all(tapply(series$year, series$outcome, function(y) identical(sort(y), 1970:2002)))) {
    stop("StaLa series do not cover 1970-2002 for every outcome.", call. = FALSE)
  }
  if (any(series$value <= 0)) {
    stop("StaLa West10 values must be positive.", call. = FALSE)
  }

  # The three broad branches must add up to the new-assets total in every year
  # (both price bases are additive: 1995 prices are fixed-base).
  total <- series$value[series$outcome == "new_assets_total"]
  branch_sum <- Reduce(`+`, lapply(
    c("agriculture", "producing_industry", "services"),
    function(o) series$value[series$outcome == o]
  ))
  additivity <- max(abs(total - branch_sum))
  if (additivity >= source_rounding_tolerance) {
    stop("Broad branches do not reconcile to the new-assets total.", call. = FALSE)
  }
  names(series)[names(series) == "value"] <- stala_value_column[[price_basis]]
  attr(series, "branch_additivity_max_difference") <- additivity
  series
}

# ---------------------------------------------------------------------------
# West10 real GDP (derived; user decision 2026-10-05)
# ---------------------------------------------------------------------------

# The 1970-1990 GDP files hold GDP by Land at current prices and GDP per
# resident at current and at 1995 prices, but no real GDP level (SOURCES.md
# §1, "Baden-Württemberg statistical-office investment extracts", GDP
# companion). Real GDP of a Land is therefore derived as
# nominal GDP x (real / nominal GDP per resident), which equals real GDP per
# resident x the population implied by the nominal tables. West10 is the sum
# over the ten Laender without Berlin-West (1995 prices are fixed-base, so
# additive). Checks: the same derivation through GDP per employed person, and
# the 11-Land sum against the former federal territory's own figures.

#' One historical GDP table (A3:M27): columns 2-12 the eleven western Laender
#' including Berlin-West, column 13 the former federal territory. `unit` is the
#' expected unit cell after `clean_label()` ("milleur" or "eur").
read_stala_gdp_table <- function(file, sheet, unit, price_basis) {
  path <- input_file(file)
  read <- function(range) {
    readxl::read_excel(path, sheet = sheet, range = range, col_names = FALSE,
                       .name_repair = "unique_quiet")
  }
  if (!identical(unname(normalize_historical_label(unlist(read("A3:M3")))),
                 normalize_historical_label(expected_historical_labels))) {
    stop("Unexpected header layout in GDP sheet ", sheet, call. = FALSE)
  }
  if (!identical(unname(clean_label(unlist(read("A5")))), unit)) {
    stop("GDP sheet ", sheet, " is not in the expected unit (", unit, ").", call. = FALSE)
  }
  if (!any(grepl(stala_price_marker[[price_basis]], unlist(read("A1:B1"))))) {
    stop("GDP sheet ", sheet, " is not at ", price_basis, " prices.", call. = FALSE)
  }
  x <- read("A7:M27")
  if (!identical(as.integer(x[[1L]]), 1970:1990)) {
    stop("GDP sheet ", sheet, " does not cover 1970-1990.", call. = FALSE)
  }
  values <- numeric_matrix(x[2:13], paste0("GDP sheet ", sheet))
  if (any(values <= 0)) stop("GDP sheet ", sheet, ": non-positive values.", call. = FALSE)
  values
}

#' West10 real GDP 1970-1990, million EUR at 1995 prices (derived; see above)
build_stala_real_gdp <- function() {
  nominal <- read_stala_gdp_table("stala_gdp_nominal_1970_1990", "BIP", "milleur", "nominal")
  per_resident_nominal <- read_stala_gdp_table("stala_gdp_pc_nominal_1970_1990", "BIP_je_Einw", "eur", "nominal")
  per_resident_real <- read_stala_gdp_table("stala_gdp_pc_real_1970_1990", "BIP_je Einw", "eur", "real")
  per_worker_nominal <- read_stala_gdp_table("stala_gdp_pc_nominal_1970_1990", "BIP_je ET", "eur", "nominal")
  per_worker_real <- read_stala_gdp_table("stala_gdp_pc_real_1970_1990", "BIP_je ET ", "eur", "real")
  laender <- 1:11
  west10 <- c(1, 2, 4:11)  # column 3 is Berlin-West
  land_sum <- max(abs(rowSums(nominal[, laender]) - nominal[, 12]))
  if (land_sum >= source_rounding_tolerance) {
    stop("Nominal GDP: Land sum differs from the former federal territory.", call. = FALSE)
  }
  real <- nominal[, laender] * per_resident_real[, laender] / per_resident_nominal[, laender]
  via_workers <- max(abs(real / (nominal[, laender] * per_worker_real[, laender] /
                                   per_worker_nominal[, laender]) - 1))
  territory <- nominal[, 12] * per_resident_real[, 12] / per_resident_nominal[, 12]
  via_territory <- max(abs(rowSums(real) / territory - 1))
  if (via_workers > 1e-6 || via_territory > 1e-6) {
    stop("Real GDP derivation: checks differ by more than 1e-6 (relative).", call. = FALSE)
  }
  data.frame(
    year = 1970:1990,
    west10_million_eur_1995 = rowSums(real[, west10]),
    derivation = "sum over the ten Laender of nominal GDP x real / nominal GDP per resident",
    check_route_employed_max_rel = via_workers,
    check_land_sum_vs_territory_max_rel = via_territory,
    calculation_status = "Backcast, calculation status 2001; ESVG 1995 before Revision 2005"
  )
}

# ---------------------------------------------------------------------------
# Treated vintage "rev2005": VGRdL Revision 2005 (user request 2026-11-04)
# ---------------------------------------------------------------------------
#
# West10 under VGRdL Revision 2005, used only by the additional run selected
# with SCM_TREATED_VINTAGE=rev2005 (01_ `treated_vintage`). Workbooks (00_
# input registry): r3b1 = `vgrdl_r3b1_bs2006.xlsx` (backcast 1970-1991 of the
# eleven western Laender, results of Revision 2005, calculation status August
# 2006), r1b3 = `vgrdl_r1b3_bs2010_0.xlsx` (investment 1991-2008, August 2010)
# and r1b1 = `vgrdl_r1b1_bs2010_0.xlsx` (GDP 1991-2010, August 2010); WZ 2003.
# Price-adjusted values are chain-linked (previous-year prices) and therefore
# not additive. A West10 volume index is chained from the ten Laender with
# previous-year nominal weights (annual overlap) up to 1991, where the r3b1
# block ends; from 1992 it follows the published West10 column ("alte
# Bundeslaender ohne Berlin") of r1b3/r1b1. The 1990/91 step thus lies inside
# one calculation; the two calculations meet at 1991/92, and their common year
# 1991 is checked at current prices.
# Series (README §1, "Treated vintage"):
#   - real (chain-linked volume index, 1991 = 100): new fixed assets, total and
#     three branches (r3b1 16.k with 15.k weights; r1b3 6.k); GFCF (arm 1):
#     Revision 2005 has no West10 GFCF before 1991, so up to 1991 the
#     new-assets index times StaLa's real GFCF / new-assets ratio (the only
#     West10 split of the two before 1991), from 1992 the growth of r1b3
#     table 5 (GFCF, chain-linked);
#   - nominal (million EUR): new fixed assets (r3b1 15.k; r1b3 2.k); GFCF from
#     1991 r1b3 table 1, before 1991 new fixed assets times StaLa's nominal
#     ratio, rescaled to Revision 2005's own ratio in 1991 so that the series
#     is continuous there; GDP (r3b1 1.1; r1b1 1.1);
#   - real GDP (covariate `real_gdp_growth`, series `real_gdp_index`;
#     1970-1991): r3b1 5.1 chained with 1.1 weights.
# The default run never calls these functions (`build_treated_series()`).

rev2005_data_years <- 1970:2008
# Chain validation against the published aggregates, pp of annual growth.
rev2005_chain_tolerance_pp <- 1e-3
# Columns of the ten old Laender without Berlin: r3b1 (B:L, Berlin-West is the
# third) and r1b3/r1b1 (B:Q, the sixteen Laender alphabetically).
rev2005_hist_west10 <- c(1L, 2L, 4:11)
rev2005_post_west10 <- c(1L, 2L, 5L, 6L, 7L, 9L, 10L, 11L, 12L, 15L)
rev2005_new_assets <- data.frame(
  outcome = c("new_assets_total", "agriculture", "producing_industry", "services"),
  table = 1:4,
  branch_text = c("Insgesamt", "Land- und Forstwirtschaft", "Produzierendes Gewerbe",
                  "Dienstleistungsbereiche")
)
rev2005_status <- paste("VGRdL Revision 2005: r3b1 calculation status August 2006 (1970-1991),",
                        "r1b3/r1b1 August 2010 (from 1992)")

rev2005_cells <- function(key, sheet, range) {
  as.data.frame(readxl::read_excel(input_file(key), sheet = sheet, range = range,
                                   col_names = FALSE, .name_repair = "unique_quiet"))
}

#' Stop unless the title block (A1:B5) of a sheet contains every fragment
rev2005_check_title <- function(key, sheet, fragments) {
  meta <- paste(unlist(rev2005_cells(key, sheet, "A1:B5")), collapse = " | ")
  missing <- fragments[!vapply(fragments, grepl, logical(1L), x = meta, fixed = TRUE)]
  if (length(missing)) {
    stop("VGRdL sheet ", sheet, " (", key, ") lacks the expected text: ",
         paste(missing, collapse = "; "), call. = FALSE)
  }
  invisible(TRUE)
}

#' Stop unless `cell` holds the label of the expected block (e.g. the index)
rev2005_check_label <- function(key, sheet, cell, text) {
  x <- unlist(rev2005_cells(key, sheet, paste0(cell, ":", cell)))
  if (!length(x) || is.na(x[1L]) || !grepl(text, x[1L], fixed = TRUE)) {
    stop("VGRdL sheet ", sheet, " (", key, "): ", cell, " is not '", text, "'.", call. = FALSE)
  }
  invisible(TRUE)
}

#' Rows of an r3b1 sheet: the eleven western Laender (B:L) and the former
#' territory (M), years as row names
rev2005_hist_block <- function(sheet, rows, years) {
  key <- "vgrdl_rev2005_r3b1"
  header <- unlist(rev2005_cells(key, sheet, "A3:M3"))
  if (!identical(unname(normalize_historical_label(header)),
                 normalize_historical_label(expected_historical_labels))) {
    stop("Unexpected header layout in VGRdL r3b1 sheet ", sheet, call. = FALSE)
  }
  x <- rev2005_cells(key, sheet, sprintf("A%d:M%d", min(rows), max(rows)))
  if (!identical(as.integer(x[[1L]]), as.integer(years))) {
    stop("VGRdL r3b1 sheet ", sheet, ": rows ", min(rows), "-", max(rows), " are not the years ",
         format_year_set(years), ".", call. = FALSE)
  }
  values <- numeric_matrix(x[2:13], paste("VGRdL r3b1 sheet", sheet))
  if (any(values <= 0)) stop("VGRdL r3b1 sheet ", sheet, ": non-positive values.", call. = FALSE)
  dimnames(values) <- list(years, c(sprintf("land_%02d", 1:11), "former_territory"))
  values
}

#' Rows of an r1b3 or r1b1 sheet: the sixteen Laender, Germany and the
#' East-West aggregates (B:W), years as row names; column "west10" is "alte
#' Bundeslaender ohne Berlin"
rev2005_post_block <- function(key, sheet, rows, years) {
  header <- unlist(rev2005_cells(key, sheet, "A3:W3"))
  fragments <- c("Jahr", "Baden", "Bayern", "Berlin", "Branden", "Bremen", "Hamburg", "Hessen",
                 "Mecklenburg", "Nieder", "Nordrhein", "Rheinland", "Saarland", "Sachsen",
                 "Sachsen-Anhalt", "Schleswig", "Th", "Deutschland")
  ok <- length(header) == 23L && all(mapply(
    function(value, fragment) grepl(clean_label(fragment), clean_label(value), fixed = TRUE),
    header[1:18], fragments
  )) && grepl("alte", header[20L]) && grepl("ohne Berlin", header[20L])
  if (!isTRUE(ok)) stop("Unexpected header layout in VGRdL sheet ", sheet, " (", key, ").", call. = FALSE)
  x <- rev2005_cells(key, sheet, sprintf("A%d:W%d", min(rows), max(rows)))
  if (!identical(as.integer(x[[1L]]), as.integer(years))) {
    stop("VGRdL sheet ", sheet, " (", key, "): rows ", min(rows), "-", max(rows),
         " are not the years ", format_year_set(years), ".", call. = FALSE)
  }
  values <- numeric_matrix(x[2:23], paste("VGRdL sheet", sheet, key))
  if (any(values <= 0)) stop("VGRdL sheet ", sheet, " (", key, "): non-positive values.", call. = FALSE)
  dimnames(values) <- list(years, c(sprintf("land_%02d", 1:16), "germany", "west_incl_berlin",
                                    "west10", "east_incl_berlin", "east5", "germany_2"))
  values
}

#' Chain-linked aggregate of component volume indices with previous-year
#' nominal weights (annual overlap, Laspeyres); rows are consecutive years.
#' Returns the aggregate index with the first year = 1.
rev2005_chain <- function(volume, nominal) {
  n <- nrow(volume)
  if (n < 2L || !identical(dim(volume), dim(nominal)) || anyNA(volume) || anyNA(nominal)) {
    stop("rev2005_chain(): invalid input.", call. = FALSE)
  }
  link <- rowSums(nominal[-n, , drop = FALSE] * volume[-1L, , drop = FALSE] /
                    volume[-n, , drop = FALSE]) / rowSums(nominal[-n, , drop = FALSE])
  cumprod(c(1, link))
}

rev2005_growth <- function(x) 100 * diff(log(as.numeric(x)))

#' West10 at current prices, 1970-2008: the ten Laender of r3b1 to 1991, the
#' published West10 column of `post_key` from 1992. Checks the Land sums
#' against the published aggregates and the common year 1991.
rev2005_nominal_west10 <- function(hist_sheet, post_key, post_sheet, post_rows, post_years,
                                   title_hist, title_post) {
  rev2005_check_title("vgrdl_rev2005_r3b1", hist_sheet, title_hist)
  rev2005_check_title(post_key, post_sheet, title_post)
  h <- rev2005_hist_block(hist_sheet, 6:27, 1970:1991)
  p <- rev2005_post_block(post_key, post_sheet, post_rows, post_years)
  checks <- c(
    land_sum_r3b1 = max(abs(rowSums(h[, 1:11]) - h[, "former_territory"])),
    land_sum_post = max(abs(rowSums(p[, rev2005_post_west10]) - p[, "west10"])),
    common_year_1991 = abs(sum(h["1991", rev2005_hist_west10]) - p["1991", "west10"])
  )
  if (any(checks >= source_rounding_tolerance)) {
    stop("VGRdL ", hist_sheet, " / ", post_sheet, ": Land sums or the common year 1991 differ by ",
         signif(max(checks), 3), " million EUR.", call. = FALSE)
  }
  value <- c(rowSums(h[, rev2005_hist_west10]), p[as.character(1992:max(rev2005_data_years)), "west10"])
  list(value = stats::setNames(unname(value), rev2005_data_years), checks = checks)
}

#' West10 chain-linked volume index (1991 = 100), 1970-2008, of a series with
#' an r3b1 block (`hist_volume`, `hist_nominal`) and an r1b3 block
#' (`post_volume`, `post_nominal`). Validation: the same chaining reproduces
#' the published former-territory index (eleven Laender, r3b1) and the
#' published West10 index (ten Laender, r1b3).
rev2005_volume_west10 <- function(hist_volume, hist_nominal, post_volume, post_nominal,
                                  title_volume, title_nominal) {
  r3 <- "vgrdl_rev2005_r3b1"
  r1 <- "vgrdl_rev2005_r1b3"
  rev2005_check_title(r3, hist_volume, title_volume)
  rev2005_check_title(r3, hist_nominal, title_nominal)
  rev2005_check_title(r1, post_volume, title_volume)
  rev2005_check_title(r1, post_nominal, title_nominal)
  rev2005_check_label(r3, hist_volume, "A27", "Index (1991 = 100)")
  rev2005_check_label(r1, post_volume, "A23", "Index (2000 = 100)")
  hv <- rev2005_hist_block(hist_volume, 28:49, 1970:1991)
  hn <- rev2005_hist_block(hist_nominal, 6:27, 1970:1991)
  pv <- rev2005_post_block(r1, post_volume, 24:41, 1991:2008)
  pn <- rev2005_post_block(r1, post_nominal, 6:23, 1991:2008)
  checks <- c(
    chain_former_territory_pp = max(abs(rev2005_growth(rev2005_chain(hv[, 1:11], hn[, 1:11])) -
                                          rev2005_growth(hv[, "former_territory"]))),
    chain_west10_post_pp = max(abs(rev2005_growth(rev2005_chain(pv[, rev2005_post_west10],
                                                                pn[, rev2005_post_west10])) -
                                     rev2005_growth(pv[, "west10"])))
  )
  if (any(checks > rev2005_chain_tolerance_pp)) {
    stop("VGRdL ", hist_volume, " / ", post_volume, ": the chaining does not reproduce the ",
         "published aggregates (", signif(max(checks), 3), " pp).", call. = FALSE)
  }
  w <- rev2005_chain(hv[, rev2005_hist_west10], hn[, rev2005_hist_west10])
  index <- c(100 * w / w[length(w)],
             100 * pv[as.character(1992:2008), "west10"] / pv["1991", "west10"])
  list(index = stats::setNames(unname(index), rev2005_data_years), checks = checks)
}

#' West10 GFCF at constant prices, 1991-2008 (r1b3 table 5, published West10
#' column, as an index 1991 = 100), with the ten-Laender chain validation
rev2005_gfcf_volume_post <- function() {
  r1 <- "vgrdl_rev2005_r1b3"
  rev2005_check_title(r1, "5.", "Bruttoanlageinvestitionen (preisbereinigt, verkettet)")
  rev2005_check_title(r1, "1.", c("Bruttoanlageinvestitionen in jeweiligen Preisen", "Mill. Euro"))
  rev2005_check_label(r1, "5.", "A23", "Index (2000 = 100)")
  pv <- rev2005_post_block(r1, "5.", 24:41, 1991:2008)
  pn <- rev2005_post_block(r1, "1.", 6:23, 1991:2008)
  check <- max(abs(rev2005_growth(rev2005_chain(pv[, rev2005_post_west10], pn[, rev2005_post_west10])) -
                     rev2005_growth(pv[, "west10"])))
  if (check > rev2005_chain_tolerance_pp) {
    stop("VGRdL r1b3 table 5: the chaining does not reproduce the published West10 index (",
         signif(check, 3), " pp).", call. = FALSE)
  }
  list(index = stats::setNames(100 * unname(pv[, "west10"]) / pv["1991", "west10"], 1991:2008),
       nominal = stats::setNames(unname(pn[, "west10"]), 1991:2008),
       nominal_land_sum = max(abs(rowSums(pn[, rev2005_post_west10]) - pn[, "west10"])),
       check = c(chain_west10_gfcf_pp = check))
}

#' StaLa's West10 GFCF / new-assets ratio, 1970-2002, at one price basis
stala_gfcf_new_assets_ratio <- function(price_basis) {
  s <- build_stala_series(price_basis)
  v <- function(o) {
    x <- s[s$outcome == o, ]
    stats::setNames(x[[stala_value_column[[price_basis]]]], x$year)[as.character(1970:2002)]
  }
  v("gfcf_total") / v("new_assets_total")
}

#' West10 series under Revision 2005, 1970-2008, in the layout of
#' `build_treated_series()`: outcome, year, value, level_unit, source,
#' calculation_status; the checks are in attribute "checks"
build_rev2005_series <- function(price_basis = c("real", "nominal")) {
  price_basis <- match.arg(price_basis)
  years <- rev2005_data_years
  ratio <- stala_gfcf_new_assets_ratio(price_basis)
  checks <- list()
  values <- list()
  for (i in seq_len(nrow(rev2005_new_assets))) {
    o <- rev2005_new_assets$outcome[i]
    k <- rev2005_new_assets$table[i]
    branch <- rev2005_new_assets$branch_text[i]
    if (price_basis == "real") {
      r <- rev2005_volume_west10(paste0("16.", k), paste0("15.", k), paste0("6.", k), paste0("2.", k),
                                 c("Neue Anlagen (preisbereinigt, verkettet)", branch),
                                 c("Neue Anlagen in jeweiligen Preisen", "Mill. Euro", branch))
      values[[o]] <- r$index
    } else {
      r <- rev2005_nominal_west10(paste0("15.", k), "vgrdl_rev2005_r1b3", paste0("2.", k), 6:23,
                                  1991:2008, c("Neue Anlagen in jeweiligen Preisen", "Mill. Euro", branch),
                                  c("Neue Anlagen in jeweiligen Preisen", "Mill. Euro", branch))
      values[[o]] <- r$value
    }
    checks[[o]] <- r$checks
  }
  na <- values$new_assets_total
  pre <- as.character(1970:1991)
  gfcf <- rev2005_gfcf_volume_post()
  if (price_basis == "real") {
    # Up to 1991: the new-assets index times StaLa's real ratio; from 1992 the
    # growth of the published West10 GFCF (table 5). Index, so no rescaling.
    up_to_1991 <- na[pre] * ratio[pre]
    later <- up_to_1991[["1991"]] * gfcf$index[as.character(1992:2008)] / gfcf$index[["1991"]]
    g <- c(up_to_1991, later)
    values$gfcf_total <- stats::setNames(100 * unname(g) / g[["1991"]], years)
  } else {
    # From 1991 the published GFCF (table 1); before 1991 new fixed assets
    # times StaLa's nominal ratio, rescaled to Revision 2005's own 1991 ratio.
    if (gfcf$nominal_land_sum >= source_rounding_tolerance) {
      stop("VGRdL r1b3 table 1: the ten Laender do not add up to West10.", call. = FALSE)
    }
    own_1991 <- gfcf$nominal[["1991"]] / na[["1991"]]
    before <- as.character(1970:1990)
    values$gfcf_total <- stats::setNames(
      c(unname(na[before] * ratio[before] * own_1991 / ratio[["1991"]]),
        unname(gfcf$nominal[as.character(1991:2008)])), years)
    gdp <- rev2005_nominal_west10("1.1", "vgrdl_rev2005_r1b1", "1.1", 6:25, 1991:2010,
                                  c("Bruttoinlandsprodukt in jeweiligen Preisen", "Mill. Euro"),
                                  c("Bruttoinlandsprodukt in jeweiligen Preisen", "Mill. Euro"))
    values$gdp_total <- gdp$value
    checks$gdp_total <- gdp$checks
  }
  checks$gfcf_total <- c(gfcf$check, gfcf_nominal_land_sum = gfcf$nominal_land_sum)
  outcomes <- c("gfcf_total", rev2005_new_assets$outcome, if (price_basis == "nominal") "gdp_total")
  unit <- if (price_basis == "real") "chain-linked volume index, 1991 = 100 (VGRdL Revision 2005)" else
    "million EUR, current prices (VGRdL Revision 2005)"
  out <- do.call(rbind, lapply(outcomes, function(o) {
    data.frame(outcome = o, year = years, value = unname(values[[o]][as.character(years)]),
               level_unit = unit,
               source = if (o == "gfcf_total") {
                 if (price_basis == "real") "1970-1991 r3b1 16.1 x StaLa real GFCF/new-assets ratio; from 1992 r1b3 table 5" else
                   "1970-1990 r3b1 15.1 x StaLa nominal ratio (rescaled to the 1991 ratio); from 1991 r1b3 table 1"
               } else if (o == "gdp_total") "r3b1 1.1 (1970-1991); r1b1 1.1 (from 1992)" else
                 if (price_basis == "real") "r3b1 16.k chained over the ten Laender (1970-1991); r1b3 6.k (from 1992)" else
                   "r3b1 15.k, ten Laender (1970-1991); r1b3 2.k (from 1992)",
               calculation_status = rev2005_status)
  }))
  assert_unique_keys(out, c("outcome", "year"), "Revision-2005 West10 series")
  if (anyNA(out$value) || any(out$value <= 0) ||
      !all(tapply(out$year, out$outcome, function(y) identical(sort(y), years)))) {
    stop("Revision-2005 West10 series incomplete or non-positive.", call. = FALSE)
  }
  attr(out, "checks") <- checks
  out
}

#' West10 real GDP under Revision 2005, 1970-1991 (index 1991 = 100): r3b1 5.1
#' chained over the ten Laender with 1.1 weights; validated against the
#' published former-territory index
build_rev2005_real_gdp <- function() {
  r3 <- "vgrdl_rev2005_r3b1"
  rev2005_check_title(r3, "5.1", "Bruttoinlandsprodukt (preisbereinigt, verkettet)")
  rev2005_check_title(r3, "1.1", c("Bruttoinlandsprodukt in jeweiligen Preisen", "Mill. Euro"))
  rev2005_check_label(r3, "5.1", "A27", "Index (1991 = 100)")
  hv <- rev2005_hist_block("5.1", 28:49, 1970:1991)
  hn <- rev2005_hist_block("1.1", 6:27, 1970:1991)
  check <- max(abs(rev2005_growth(rev2005_chain(hv[, 1:11], hn[, 1:11])) -
                     rev2005_growth(hv[, "former_territory"])))
  if (check > rev2005_chain_tolerance_pp) {
    stop("VGRdL r3b1 5.1: the chaining does not reproduce the former territory (", signif(check, 3),
         " pp).", call. = FALSE)
  }
  w <- rev2005_chain(hv[, rev2005_hist_west10], hn[, rev2005_hist_west10])
  out <- data.frame(year = 1970:1991, value = 100 * w / w[length(w)])
  attr(out, "checks") <- c(chain_former_territory_pp = check)
  out
}

# ---------------------------------------------------------------------------
# The treated series of the active vintage (since 2026-11-04)
# ---------------------------------------------------------------------------

#' West10 series of the active vintage (01_ `treated_vintage`): outcome, year,
#' value, level_unit. Default: the StaLa series of `build_stala_series()`, in
#' the units 13_ has always recorded.
build_treated_series <- function(price_basis = c("real", "nominal")) {
  price_basis <- match.arg(price_basis)
  if (treated_vintage == "rev2005") return(build_rev2005_series(price_basis))
  s <- build_stala_series(price_basis)
  data.frame(outcome = s$outcome, year = s$year, value = s[[stala_value_column[[price_basis]]]],
             level_unit = if (price_basis == "real") "million EUR, 1995 prices" else
               "million EUR, current prices")
}

#' West10 real GDP of the active vintage: year, value (StaLa: million EUR at
#' 1995 prices, derived, 1970-1990; Revision 2005: index 1991 = 100, 1970-1991)
build_treated_real_gdp <- function() {
  if (treated_vintage == "rev2005") return(build_rev2005_real_gdp())
  g <- build_stala_real_gdp()
  data.frame(year = g$year, value = g$west10_million_eur_1995)
}
