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
