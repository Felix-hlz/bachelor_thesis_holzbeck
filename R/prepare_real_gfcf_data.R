# Source-specific preparation for the real-GFCF SCM panel.
#
# Required source order in a main script:
#   source(file.path("R", "pipeline_utils.R"))
#   source(file.path("R", "load_raw_data.R"))
#   source(file.path("R", "load_external_data.R"))
#   source(file.path("R", "prepare_real_gfcf_data.R"))
#
# This file deliberately keeps source extraction separate from panel merging and
# SCM estimation. The functions below do not write files or estimate a model.

# Workbook locations and column positions are explicit source contracts. If a
# publisher changes a sheet layout, the extraction and subsequent year/value
# checks fail rather than silently selecting a different series.
REAL_GFCF_EXTRACTION_SPECS <- list(
  destatis_historical = list(
    sheet = "3.10",
    range = "A15:B36",
    year_column = 1L,
    value_column = 2L,
    expected_years = 1970:1991,
    reference_year = 1991L,
    reference_value = 100
  ),
  vgrdl_west10 = list(
    sheet = "5.",
    range = "A24:T41",
    year_column = 1L,
    value_column = 20L,
    expected_years = 1991:2008,
    reference_year = 2000L
  ),
  oecd_donors = list(
    transaction = "P51",
    measure = "V"
  )
)

# Original 16-country donor pool used in the Abadie et al. Germany application.
default_scm_donor_codes <- function() {
  c(
    "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
    "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA"
  )
}

# Explicit country-name crosswalk between the replication file and OECD codes (ISO).
# West Germany receives a project-specific code because it is not modern DEU (i.e. West Germany doesn't have an ISO-Code).
# Later used to match Abadie replication data
scm_unit_crosswalk <- function() {
  data.frame(
    abadie_country = c(
      "USA", "UK", "Austria", "Belgium", "Denmark", "France",
      "West Germany", "Italy", "Netherlands", "Norway", "Switzerland",
      "Japan", "Greece", "Portugal", "Spain", "Australia", "New Zealand"
    ),
    # translate into standardized identifiers for each country
    unit_code = c(
      "USA", "GBR", "AUT", "BEL", "DNK", "FRA", "DEU_WEST", "ITA",
      "NLD", "NOR", "CHE", "JPN", "GRC", "PRT", "ESP", "AUS", "NZL"
    ),
    country_name = c(
      "United States", "United Kingdom", "Austria", "Belgium", "Denmark",
      "France", "West Germany", "Italy", "Netherlands", "Norway",
      "Switzerland", "Japan", "Greece", "Portugal", "Spain", "Australia",
      "New Zealand"
    ),
    stringsAsFactors = FALSE
  )
}

#handles stray text such as foot notes etc in otherwise numeric columns
.numeric_source_column <- function(x, label) {
  converted <- suppressWarnings(as.numeric(x))
  invalid <- !is.na(x) & is.na(converted)

  if (any(invalid)) {
    stop("Non-numeric values found in ", label, ".", call. = FALSE)
  }

  converted
}

#' Prepare pre-1992 real GFCF for the former federal territory
#'
#' Destatis Fachserie 18 Reihe 1.5, table 3.10, reports total real GFCF as
#' a chain index with 1991 = 100 for 1970-1991. Its geography is the former
#' federal territory INCLUDING West Berlin. Only this historical block is used;
#' the workbook's post-1991 Germany block is not part of the treated series.
#'
#' @param project_root Project root passed to the raw-data loader.
#' @return One row per year from 1970 through 1991.
prepare_destatis_real_gfcf <- function(project_root = find_project_root()) {
  .require_project_function(
    "load_destatis_fachserie_18_1_5",
    file.path("R", "load_raw_data.R")
  )
  extraction <- REAL_GFCF_EXTRACTION_SPECS$destatis_historical

  source_block <- as.data.frame(
    load_destatis_fachserie_18_1_5(
      project_root = project_root,
      sheets = extraction$sheet,
      range = extraction$range,
      col_names = FALSE
    )
  )

  out <- data.frame(
    unit_code = "DEU_WEST",
    year = as.integer(.numeric_source_column(
      source_block[[extraction$year_column]],
      "Destatis table 3.10 year column"
    )),
    published_source_value = .numeric_source_column(
      source_block[[extraction$value_column]],
      "Destatis table 3.10 total-GFCF column"
    ),
    stringsAsFactors = FALSE
  )

  .validate_year_sequence(
    out$year,
    extraction$expected_years,
    "Destatis real-GFCF block"
  )
  if (anyNA(out$published_source_value) || any(out$published_source_value <= 0)) {
    stop("Destatis real GFCF contains missing or non-positive values.", call. = FALSE)
  }
  if (!isTRUE(all.equal(
    out$published_source_value[out$year == extraction$reference_year],
    extraction$reference_value,
    tolerance = 1e-10
  ))) {
    stop("Destatis real GFCF is not indexed to 1991 = 100 as expected.", call. = FALSE)
  }

  # The linked value is initially identical to the published index. VGRdL will
  # later be rescaled to this 1991 reference; no OECD normalization occurs here.
  out$real_gfcf_series_value <- out$published_source_value
  out$source_dataset <- "Destatis Fachserie 18 Reihe 1.5"
  out$source_table <- extraction$sheet
  out$source_measure <- "Bruttoanlageinvestitionen, preisbereinigt, verkettet"
  out$source_geography <- "Former federal territory including West Berlin"
  out$published_unit <- "Chain index"
  out$published_reference_year <- extraction$reference_year
  out$source_revision <- "VGR Revision 2005 historical block"
  out$link_factor_to_1991 <- 1
  out$territory_segment <- "1970-1991: includes West Berlin"
  out$territory_break <- TRUE
  out$territory_assumption <- paste(
    "From 1992 onward, West10 real-GFCF growth proxies the growth that the",
    "former federal territory including West Berlin would have experienced."
  )
  out$observation_status <- NA_character_

  .assert_complete_unique_keys(out, c("unit_code", "year"), "Destatis GFCF")
  out
}

#' Prepare post-1991 West10 real GFCF
#'
#' VGRdL Reihe 1 Band 3, sheet `5.`, column T, reports the chain-volume index
#' for the ten old Laender excluding Berlin. The published reference is
#' 2000 = 100. The function retains the published index; rebasing to the common
#' German 1991 link occurs in [construct_german_real_gfcf()].
#'
#' @param project_root Project root passed to the raw-data loader.
#' @return One row per year from 1991 through 2008.
prepare_vgrdl_west10_real_gfcf <- function(project_root = find_project_root()) {
  .require_project_function(
    "load_vgrdl_r1b3_bs2010_0",
    file.path("R", "load_raw_data.R")
  )
  extraction <- REAL_GFCF_EXTRACTION_SPECS$vgrdl_west10

  source_block <- as.data.frame(
    load_vgrdl_r1b3_bs2010_0(
      project_root = project_root,
      sheets = extraction$sheet,
      range = extraction$range,
      col_names = FALSE
    )
  )

  out <- data.frame(
    unit_code = "DEU_WEST",
    year = as.integer(.numeric_source_column(
      source_block[[extraction$year_column]],
      "VGRdL sheet 5. year column"
    )),
    published_source_value = .numeric_source_column(
      source_block[[extraction$value_column]],
      "VGRdL sheet 5. West10 column"
    ),
    stringsAsFactors = FALSE
  )

  .validate_year_sequence(
    out$year,
    extraction$expected_years,
    "VGRdL West10 real-GFCF block"
  )
  if (anyNA(out$published_source_value) || any(out$published_source_value <= 0)) {
    stop("VGRdL West10 real GFCF contains missing or non-positive values.", call. = FALSE)
  }

  # Filled with the rescaled value by construct_german_real_gfcf(). Keeping an
  # explicit placeholder here makes the source-specific and link steps visible.
  out$real_gfcf_series_value <- NA_real_
  out$source_dataset <- "VGRdL Reihe 1 Band 3, Berechnungsstand 2010"
  out$source_table <- "5., old Laender excluding Berlin"
  out$source_measure <- "Bruttoanlageinvestitionen, preisbereinigt, verkettet"
  out$source_geography <- "Ten old Laender excluding Berlin (West10)"
  out$published_unit <- "Chain index"
  out$published_reference_year <- extraction$reference_year
  out$source_revision <- "VGRdL workbook calculation status 2010"
  out$link_factor_to_1991 <- NA_real_
  out$territory_segment <- "1992-2008: excludes Berlin"
  out$territory_break <- TRUE
  out$territory_assumption <- paste(
    "From 1992 onward, West10 real-GFCF growth proxies the growth that the",
    "former federal territory including West Berlin would have experienced."
  )
  out$observation_status <- NA_character_

  .assert_complete_unique_keys(out, c("unit_code", "year"), "VGRdL West10 GFCF")
  out
}

#' Construct the linked German real-GFCF series
#'
#' The 1991 VGRdL value is rescaled to the Destatis value of 100. Destatis is
#' retained through 1991, so its observed 1990-1991 movement is preserved.
#' VGRdL contributes growth from 1991 to 1992 and later. Linking does NOT set
#' Germany equal to the OECD donors; it only reconciles arbitrary reference
#' years in the two German chain indices.
#'
#' The unavoidable identifying limitation is geographic: the historical block
#' includes West Berlin, whereas the later block excludes all Berlin. The link
#' therefore assumes that West10 growth is an adequate proxy for the unavailable
#' post-1991 growth of the former federal territory including West Berlin.
#'
#' @param destatis_data Output from [prepare_destatis_real_gfcf()].
#' @param vgrdl_data Output from [prepare_vgrdl_west10_real_gfcf()].
#' @return Linked German real-GFCF series for 1970-2008, with source metadata.
construct_german_real_gfcf <- function(destatis_data, vgrdl_data) {
  required <- c(
    "unit_code", "year", "published_source_value", "real_gfcf_series_value",
    "source_dataset", "source_table", "source_measure", "source_geography",
    "published_unit", "published_reference_year", "source_revision",
    "link_factor_to_1991", "territory_segment", "territory_break",
    "territory_assumption", "observation_status"
  )
  .require_columns(destatis_data, required, "Destatis GFCF")
  .require_columns(vgrdl_data, required, "VGRdL West10 GFCF")
  .assert_complete_unique_keys(destatis_data, c("unit_code", "year"), "Destatis GFCF")
  .assert_complete_unique_keys(vgrdl_data, c("unit_code", "year"), "VGRdL West10 GFCF")

  destatis_link <- destatis_data$real_gfcf_series_value[
    destatis_data$year == 1991L
  ]
  vgrdl_link <- vgrdl_data$published_source_value[vgrdl_data$year == 1991L]
  if (length(destatis_link) != 1L || length(vgrdl_link) != 1L) {
    stop("Each German source must contain exactly one 1991 link value.", call. = FALSE)
  }

  link_factor <- destatis_link / vgrdl_link
  vgrdl_data$real_gfcf_series_value <-
    vgrdl_data$published_source_value * link_factor
  vgrdl_data$link_factor_to_1991 <- link_factor

  out <- rbind(
    destatis_data[destatis_data$year <= 1991L, required],
    vgrdl_data[vgrdl_data$year >= 1992L, required]
  )
  out <- out[order(out$year), , drop = FALSE]
  rownames(out) <- NULL

  .validate_year_sequence(out$year, 1970:2008, "Linked German real GFCF")
  if (anyNA(out$real_gfcf_series_value) || any(out$real_gfcf_series_value <= 0)) {
    stop("Linked German real GFCF contains missing or non-positive values.", call. = FALSE)
  }
  .assert_complete_unique_keys(out, c("unit_code", "year"), "Linked German GFCF")

  out
}

#' Prepare OECD SNA93 constant-price GFCF
#'
#' Selects transaction P51 (gross fixed capital formation) and measure V
#' (constant prices, national base year). Values remain in national currencies
#' and country-specific reference years at this stage. Cross-country comparison
#' becomes meaningful only after within-unit pre-treatment normalization.
#'
#' @param project_root Project root passed to the raw-data loader.
#' @param donor_codes ISO-style OECD location codes to retain.
#' @param years Years required for the intended outcome panel.
#' @return Prepared, unnormalized OECD GFCF observations.
prepare_oecd_real_gfcf <- function(
    project_root = find_project_root(),
    donor_codes = default_scm_donor_codes(),
    years = 1970:2008) {
  .require_project_function(
    "load_oecd_sna93",
    file.path("R", "load_raw_data.R")
  )
  extraction <- REAL_GFCF_EXTRACTION_SPECS$oecd_donors

  raw <- load_oecd_sna93(project_root = project_root)
  required <- c(
    "LOCATION", "Country", "TRANSACT", "MEASURE", "TIME_PERIOD", "OBS_VALUE",
    "OBS_STATUS", "UNIT_MEASURE", "Unit of Measures", "UNIT_MULT", "Multiplier",
    "BASE_PER"
  )
  .require_columns(raw, required, "OECD SNA93")

  selected <- raw[
    raw$TRANSACT == extraction$transaction &
      raw$MEASURE == extraction$measure &
      raw$LOCATION %in% donor_codes &
      as.integer(raw$TIME_PERIOD) %in% as.integer(years),
    required,
    drop = FALSE
  ]

  out <- data.frame(
    unit_code = as.character(selected$LOCATION),
    year = as.integer(selected$TIME_PERIOD),
    published_source_value = as.numeric(selected$OBS_VALUE),
    real_gfcf_series_value = as.numeric(selected$OBS_VALUE),
    source_dataset = "OECD DF_SNA_TABLE1_SNA93",
    source_table = paste(extraction$transaction, extraction$measure, sep = " / "),
    source_measure = "Gross fixed capital formation, constant prices, national base year",
    source_geography = "National territory",
    published_unit = paste(selected$Multiplier, selected$`Unit of Measures`),
    published_reference_year = as.integer(selected$BASE_PER),
    source_revision = "Archived OECD SNA93 extract",
    link_factor_to_1991 = NA_real_,
    territory_segment = "National territory throughout source coverage",
    territory_break = FALSE,
    territory_assumption = NA_character_,
    observation_status = as.character(selected$OBS_STATUS),
    stringsAsFactors = FALSE
  )

  .assert_complete_unique_keys(out, c("unit_code", "year"), "OECD real GFCF")
  if (anyNA(out$published_source_value) || any(out$published_source_value <= 0)) {
    stop("Selected OECD real GFCF contains missing or non-positive values.", call. = FALSE)
  }

  expected_keys <- expand.grid(
    unit_code = donor_codes,
    year = as.integer(years),
    KEEP.OUT.ATTRS = FALSE,
    stringsAsFactors = FALSE
  )
  observed_keys <- paste(out$unit_code, out$year, sep = "\r")
  expected_key_text <- paste(expected_keys$unit_code, expected_keys$year, sep = "\r")
  missing_keys <- expected_keys[!expected_key_text %in% observed_keys, , drop = FALSE]
  if (nrow(missing_keys) > 0L) {
    missing_summary <- paste(
      paste0(missing_keys$unit_code, "-", missing_keys$year),
      collapse = ", "
    )
    stop("OECD real GFCF is missing required observations: ", missing_summary, call. = FALSE)
  }

  out <- out[
    order(match(out$unit_code, donor_codes), out$year),
    ,
    drop = FALSE
  ]
  rownames(out) <- NULL
  out
}

#' Normalize real GFCF using only pre-treatment observations
#'
#' Each unit is divided by its own arithmetic mean over `reference_years` and
#' multiplied by 100. This removes national-currency and source-index scales.
#' It does not convert the series to constant PPP levels and intentionally
#' changes the estimand to relative real-investment-volume paths.
#'
#' The default window 1970-1988 avoids forcing equality in 1989, the final year
#' immediately before reunification and a possible anticipation year. It also
#' avoids using treatment or post-treatment outcomes to scale the series.
#'
#' @param data Prepared German and OECD observations.
#' @param reference_years Pre-treatment years used for the unit-specific mean.
#' @return Input data with `real_gfcf_index` and normalization metadata added.
normalize_real_gfcf <- function(data, reference_years = 1970:1988) {
  required <- c("unit_code", "year", "real_gfcf_series_value")
  .require_columns(data, required, "Real-GFCF data")
  .assert_complete_unique_keys(data, c("unit_code", "year"), "Real-GFCF data")

  reference_years <- as.integer(reference_years)
  if (length(reference_years) == 0L || anyNA(reference_years) ||
      anyDuplicated(reference_years)) {
    stop("`reference_years` must contain unique, non-missing years.", call. = FALSE)
  }

  units <- unique(data$unit_code)
  denominators <- setNames(rep(NA_real_, length(units)), units)

  for (unit in units) {
    unit_reference <- data[
      data$unit_code == unit & data$year %in% reference_years,
      c("year", "real_gfcf_series_value"),
      drop = FALSE
    ]
    missing_years <- setdiff(reference_years, unit_reference$year)
    if (length(missing_years) > 0L) {
      stop(
        "Normalization years missing for ", unit, ": ",
        paste(missing_years, collapse = ", "),
        call. = FALSE
      )
    }
    if (anyNA(unit_reference$real_gfcf_series_value)) {
      stop("Normalization values are missing for ", unit, ".", call. = FALSE)
    }

    denominator <- mean(unit_reference$real_gfcf_series_value)
    if (!is.finite(denominator) || denominator <= 0) {
      stop("Invalid normalization denominator for ", unit, ".", call. = FALSE)
    }
    denominators[[unit]] <- denominator
  }

  data$normalization_denominator <- unname(denominators[data$unit_code])
  data$real_gfcf_index <-
    100 * data$real_gfcf_series_value / data$normalization_denominator
  data$normalization_window <- paste0(
    min(reference_years), "-", max(reference_years), " arithmetic mean = 100"
  )

  if (anyNA(data$real_gfcf_index) || any(!is.finite(data$real_gfcf_index))) {
    stop("Normalization produced missing or non-finite index values.", call. = FALSE)
  }

  data
}

#' Prepare the Abadie et al. replication covariates and unit identifiers
#'
#' The original covariate names are retained for compatibility with the
#' replication workflow. Country names are mapped explicitly to the same unit
#' codes used by the investment outcomes. The numeric source identifier is kept
#' as `unit_id`; it need not be consecutive for Synth.
#'
#' @param project_root Project root passed to the external-data loader.
#' @param unit_codes Unit codes to retain.
#' @param years Years to retain where the external source has observations.
#' @return Country-year covariates with standardized unit identifiers.
prepare_abadie_scm_data <- function(
    project_root = find_project_root(),
    unit_codes = c("DEU_WEST", default_scm_donor_codes()),
    years = 1970:2008) {
  .require_project_function(
    "load_external_data",
    file.path("R", "load_external_data.R")
  )

  raw <- load_external_data(project_root = project_root)
  required <- c(
    "index", "country", "year", "gdp", "infrate", "trade", "schooling",
    "invest60", "invest70", "invest80", "industry", "pop", "deflator_fred"
  )
  .require_columns(raw, required, "Abadie replication data")

  crosswalk <- scm_unit_crosswalk()
  crosswalk_row <- match(raw$country, crosswalk$abadie_country)
  if (anyNA(crosswalk_row)) {
    stop(
      "Unmapped Abadie country name(s): ",
      paste(unique(raw$country[is.na(crosswalk_row)]), collapse = ", "),
      call. = FALSE
    )
  }

  out <- data.frame(
    unit_code = crosswalk$unit_code[crosswalk_row],
    unit_id = as.integer(raw$index),
    country_name = crosswalk$country_name[crosswalk_row],
    year = as.integer(raw$year),
    raw[setdiff(required, c("index", "country", "year"))],
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  out <- out[out$unit_code %in% unit_codes & out$year %in% as.integer(years), , drop = FALSE]
  out <- out[order(match(out$unit_code, unit_codes), out$year), , drop = FALSE]
  rownames(out) <- NULL

  .assert_complete_unique_keys(out, c("unit_code", "year"), "Prepared Abadie data")

  unit_id_counts <- aggregate(
    out$unit_id,
    list(unit_code = out$unit_code),
    function(x) length(unique(x))
  )
  if (any(unit_id_counts$x != 1L)) {
    stop("Abadie unit identifiers vary within country.", call. = FALSE)
  }

  out
}
