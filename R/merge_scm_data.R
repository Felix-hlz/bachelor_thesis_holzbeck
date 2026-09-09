# Generic assembly of the prepared SCM analysis panel.
#
# Required source order in a main script:
#   source(file.path("R", "pipeline_utils.R"))
#   source(file.path("R", "load_raw_data.R"))
#   source(file.path("R", "load_external_data.R"))
#   source(file.path("R", "prepare_real_gfcf_data.R"))
#   source(file.path("R", "merge_scm_data.R"))
#
# This module joins already prepared data. It does not read raw files directly,
# change outcome definitions, write outputs, or estimate a synthetic control.

#' Build the complete country-year spine used for all panel merges
#'
#' Starting from an explicit spine makes missing source coverage visible. It
#' also prevents an inner join from silently deleting country-years.
#'
#' @param unit_lookup Data frame with one `unit_code`, `unit_id`, and
#'   `country_name` combination per unit.
#' @param unit_codes Units to place in the panel, in the desired order.
#' @param years Years to place in the panel, in the desired order.
#' @return A balanced country-year panel containing identifiers only.
build_panel_spine <- function(unit_lookup, unit_codes, years) {
  required <- c("unit_code", "unit_id", "country_name")
  .require_columns(unit_lookup, required, "Unit lookup")

  unit_codes <- as.character(unit_codes)
  years <- as.integer(years)
  if (length(unit_codes) == 0L || anyNA(unit_codes) || anyDuplicated(unit_codes)) {
    stop("`unit_codes` must contain unique, non-missing values.", call. = FALSE)
  }
  if (length(years) == 0L || anyNA(years) || anyDuplicated(years)) {
    stop("`years` must contain unique, non-missing integer years.", call. = FALSE)
  }

  lookup <- unique(unit_lookup[required])
  if (anyDuplicated(lookup$unit_code)) {
    stop("Unit lookup contains conflicting rows for a unit code.", call. = FALSE)
  }
  missing_units <- setdiff(unit_codes, lookup$unit_code)
  if (length(missing_units) > 0L) {
    stop(
      "Unit lookup is missing: ", paste(missing_units, collapse = ", "),
      call. = FALSE
    )
  }

  grid <- expand.grid(
    unit_code = unit_codes,
    year = years,
    KEEP.OUT.ATTRS = FALSE,
    stringsAsFactors = FALSE
  )
  # `expand.grid()` varies the first argument fastest. Reorder explicitly so
  # each country's time series is contiguous and the caller controls unit order.
  grid <- grid[
    order(match(grid$unit_code, unit_codes), match(grid$year, years)),
    ,
    drop = FALSE
  ]
  lookup_row <- match(grid$unit_code, lookup$unit_code)
  grid$unit_id <- lookup$unit_id[lookup_row]
  grid$country_name <- lookup$country_name[lookup_row]
  grid <- grid[c("unit_code", "unit_id", "country_name", "year")]
  rownames(grid) <- NULL

  .assert_complete_unique_keys(grid, c("unit_code", "year"), "Panel spine")
  grid
}

#' Merge independently prepared sources onto a country-year spine
#'
#' Each source must have complete, unique merge keys. Sources may cover only a
#' subset of the spine (for example, the Abadie covariates end in 2003), but may
#' not contain keys outside it. Non-key column-name collisions are rejected so
#' an added source cannot silently overwrite or suffix an existing variable.
#'
#' @param panel_spine Identifier panel from [build_panel_spine()].
#' @param sources Named list of prepared data frames.
#' @param keys Merge keys shared by the spine and every source.
#' @return A list containing the merged `data` and a source-level `report`.
merge_panel_sources <- function(
    panel_spine,
    sources,
    keys = c("unit_code", "year")) {
  .assert_complete_unique_keys(panel_spine, keys, "Panel spine")
  if (!is.list(sources) || is.null(names(sources)) ||
      anyNA(names(sources)) || any(names(sources) == "") ||
      anyDuplicated(names(sources))) {
    stop("`sources` must be a uniquely named list of data frames.", call. = FALSE)
  }

  result <- as.data.frame(panel_spine, stringsAsFactors = FALSE)
  result$.panel_row_order <- seq_len(nrow(result))
  spine_key <- do.call(paste, c(result[keys], sep = "\r"))
  reports <- vector("list", length(sources))

  for (source_index in seq_along(sources)) {
    source_name <- names(sources)[source_index]
    source_data <- as.data.frame(sources[[source_index]], stringsAsFactors = FALSE)
    .assert_complete_unique_keys(source_data, keys, paste0("Source `", source_name, "`"))

    colliding_columns <- intersect(setdiff(names(source_data), keys), names(result))
    if (length(colliding_columns) > 0L) {
      stop(
        "Source `", source_name, "` would overwrite existing column(s): ",
        paste(colliding_columns, collapse = ", "),
        call. = FALSE
      )
    }

    source_key <- do.call(paste, c(source_data[keys], sep = "\r"))
    outside_spine <- !source_key %in% spine_key
    if (any(outside_spine)) {
      examples <- paste(utils::head(source_key[outside_spine], 5L), collapse = ", ")
      stop(
        "Source `", source_name, "` contains keys outside the panel spine. ",
        "First key(s): ", examples,
        call. = FALSE
      )
    }

    rows_before <- nrow(result)
    added_columns <- setdiff(names(source_data), keys)
    matched_rows <- sum(spine_key %in% source_key)
    result <- merge(
      result,
      source_data,
      by = keys,
      all.x = TRUE,
      sort = FALSE
    )
    result <- result[order(result$.panel_row_order), , drop = FALSE]

    # A many-to-many or duplicate-key join would change the panel size. This
    # assertion is deliberately repeated after every merge.
    if (nrow(result) != rows_before) {
      stop("Merge with `", source_name, "` changed the panel row count.", call. = FALSE)
    }
    .assert_complete_unique_keys(
      result,
      keys,
      paste0("Panel after merging `", source_name, "`")
    )

    missing_values <- if (length(added_columns) == 0L) {
      0L
    } else {
      sum(is.na(result[added_columns]))
    }
    reports[[source_index]] <- data.frame(
      source = source_name,
      source_rows = nrow(source_data),
      matched_panel_rows = matched_rows,
      unmatched_panel_rows = nrow(panel_spine) - matched_rows,
      added_columns = paste(added_columns, collapse = ", "),
      missing_cells_in_added_columns = missing_values,
      stringsAsFactors = FALSE
    )
  }

  result$.panel_row_order <- NULL
  rownames(result) <- NULL
  list(data = result, report = do.call(rbind, reports))
}

.real_gfcf_source_metadata <- function(normalization_years) {
  data.frame(
    component = c(
      "German outcome, historical segment",
      "German outcome, later segment",
      "Donor outcomes",
      "SCM identifiers and covariates",
      "Cross-country scaling"
    ),
    source = c(
      "Destatis Fachserie 18 Reihe 1.5, table 3.10",
      "VGRdL Reihe 1 Band 3 (calculation status 2010), sheet 5.",
      "OECD archived SNA93 Table 1, P51 / V",
      "Abadie et al. (2015) repgermany_updated.dta",
      "Constructed within this project"
    ),
    retrieval_date = c(
      rep("Not recorded for the local source file", 4L),
      NA_character_
    ),
    release_or_revision = c(
      "Historical block: VGR Revision 2005",
      "Calculation status 2010",
      "Archived SNA93 extract; extract release not recorded locally",
      "2015 replication package; update date of local .dta not recorded",
      "Project build specification dated 2026-09-08"
    ),
    coverage = c(
      "1970-1991",
      "1991 link observation; growth used from 1992-2008",
      "Requested donor countries and panel years",
      "1960-2003 in source; requested panel years retained",
      paste0(min(normalization_years), "-", max(normalization_years))
    ),
    definition = c(
      "Total GFCF (Bruttoanlageinvestitionen), price-adjusted chain index, 1991=100",
      "Total GFCF, price-adjusted chain index, 2000=100",
      "GFCF at constant prices in national base-year currency",
      "Original replication variables; actual source index retained as unit_id",
      "Unit-specific arithmetic pre-treatment mean set to 100"
    ),
    geography = c(
      "Former federal territory including West Berlin",
      "Ten old Laender excluding Berlin (West10)",
      "National territory of each donor",
      "Country definitions in the replication data",
      "Within-unit transformation"
    ),
    transformation_or_assumption = c(
      paste(
        "Retained through 1991. This territory cannot be observed consistently",
        "after reunification in the selected VGRdL aggregate."
      ),
      paste(
        "Rebased at the overlapping 1991 value and used from 1992. Assumption:",
        "West10 GFCF growth proxies the unavailable post-1991 growth of the",
        "former federal territory including West Berlin."
      ),
      paste(
        "No PPP conversion is applied. National-currency scales are removed only",
        "by within-country normalization, so levels are not comparable PPP amounts."
      ),
      paste(
        "Merged by explicit unit_code-year keys. Covariates are unavailable after",
        "2003 and remain missing rather than being extrapolated."
      ),
      paste(
        "Uses only the configurable pre-treatment window. The default excludes",
        "1989 to avoid forcing equality in a treatment-adjacent/possible",
        "anticipation year; normalization changes the estimand to relative paths."
      )
    ),
    stringsAsFactors = FALSE
  )
}

#' Build the real-GFCF panel for subsequent SCM analysis
#'
#' Primary treated series:
#'   1. Destatis total GFCF for the former federal territory including West
#'      Berlin, 1970-1991.
#'   2. VGRdL total GFCF growth for West10 excluding Berlin, 1992-2008, linked
#'      to Destatis at the overlapping 1991 observation.
#'
#' Donors use OECD transaction P51 and measure V. Every outcome is converted to
#' an index whose own pre-treatment mean equals 100. This supports comparison of
#' real-investment dynamics, but it is NOT a constant-PPP level conversion.
#'
#' The alternative German `Neue Anlagen` outcome is intentionally not built in
#' this function. It is a distinct robustness specification with an additional
#' definition assumption relative to donor GFCF and should remain separately
#' named and documented if implemented later.
#'
#' @param project_root Project root containing `Data/Raw` and `External`.
#' @param donor_codes OECD donor codes. Defaults to the original 16 donors.
#' @param years Outcome panel years. Must fall within 1970-2008.
#' @param normalization_years Pre-treatment years for within-unit normalization.
#' @param additional_sources Optional named list of already prepared data frames
#'   with unique `unit_code`-`year` keys. Their non-key column names must be new.
#' @return A list containing `panel`, `coverage`, `merge_report`,
#'   `source_metadata`, and `config`. No files are written.
build_real_gfcf_scm_panel <- function(
    project_root = find_project_root(),
    donor_codes = default_scm_donor_codes(),
    years = 1970:2008,
    normalization_years = 1970:1988,
    additional_sources = list()) {
  donor_codes <- as.character(donor_codes)
  years <- as.integer(years)
  normalization_years <- as.integer(normalization_years)

  if (anyDuplicated(donor_codes) || anyNA(donor_codes) ||
      "DEU_WEST" %in% donor_codes) {
    stop("Donor codes must be unique, non-missing, and exclude DEU_WEST.", call. = FALSE)
  }
  if (length(years) == 0L || anyNA(years) || anyDuplicated(years) ||
      any(!years %in% 1970:2008)) {
    stop("`years` must be unique years within the German source coverage 1970-2008.", call. = FALSE)
  }
  if (!all(normalization_years %in% years)) {
    stop("All normalization years must be included in `years`.", call. = FALSE)
  }
  if (!is.list(additional_sources)) {
    stop("`additional_sources` must be a named list.", call. = FALSE)
  }

  # Source-specific work remains isolated in preparation functions. This makes
  # the extraction choices testable without performing the later merge.
  destatis <- prepare_destatis_real_gfcf(project_root = project_root)
  vgrdl <- prepare_vgrdl_west10_real_gfcf(project_root = project_root)
  german <- construct_german_real_gfcf(destatis, vgrdl)
  german <- german[german$year %in% years, , drop = FALSE]

  oecd <- prepare_oecd_real_gfcf(
    project_root = project_root,
    donor_codes = donor_codes,
    years = years
  )
  outcome <- rbind(german, oecd)
  outcome <- normalize_real_gfcf(
    outcome,
    reference_years = normalization_years
  )
  .assert_complete_unique_keys(outcome, c("unit_code", "year"), "Normalized outcome")

  intended_units <- c("DEU_WEST", donor_codes)
  expected_outcome_rows <- length(intended_units) * length(years)
  if (nrow(outcome) != expected_outcome_rows) {
    stop("The outcome data are not a balanced unit-year panel.", call. = FALSE)
  }

  # Load the available external range for stable identifiers even if a caller
  # requests only years after 2003. Panel-year filtering happens afterwards.
  abadie_all <- prepare_abadie_scm_data(
    project_root = project_root,
    unit_codes = intended_units,
    years = 1960:2003
  )
  unit_lookup <- unique(abadie_all[c("unit_code", "unit_id", "country_name")])
  spine <- build_panel_spine(unit_lookup, intended_units, years)

  # Identifier columns already live in the spine and are removed from this
  # source before merging. No covariate imputation or extrapolation is applied.
  abadie <- abadie_all[abadie_all$year %in% years, , drop = FALSE]
  abadie_covariates <- abadie[
    setdiff(names(abadie), c("unit_id", "country_name"))
  ]
  sources <- c(
    list(real_gfcf_outcome = outcome, abadie_covariates = abadie_covariates),
    additional_sources
  )
  merged <- merge_panel_sources(spine, sources)
  panel <- merged$data

  # Validate outcome coverage again after all joins. Additional data are allowed
  # to be incomplete, but they cannot alter or multiply outcome observations.
  if (anyNA(panel$real_gfcf_index) || anyNA(panel$real_gfcf_series_value)) {
    stop("The final panel has missing real-GFCF outcomes.", call. = FALSE)
  }
  if (nrow(panel) != expected_outcome_rows) {
    stop("The final panel row count differs from the intended balanced panel.", call. = FALSE)
  }
  .assert_complete_unique_keys(panel, c("unit_code", "year"), "Final SCM panel")

  coverage_rows <- lapply(intended_units, function(unit) {
    unit_rows <- panel[panel$unit_code == unit, , drop = FALSE]
    observed_years <- unit_rows$year[!is.na(unit_rows$real_gfcf_index)]
    missing_years <- setdiff(years, observed_years)
    data.frame(
      unit_code = unit,
      country_name = unique(unit_rows$country_name),
      expected_outcome_years = length(years),
      observed_outcome_years = length(observed_years),
      first_outcome_year = min(observed_years),
      last_outcome_year = max(observed_years),
      missing_outcome_years = paste(missing_years, collapse = ","),
      stringsAsFactors = FALSE
    )
  })
  coverage <- do.call(rbind, coverage_rows)
  rownames(coverage) <- NULL

  config <- data.frame(
    setting = c(
      "treated_unit",
      "donor_codes",
      "panel_years",
      "normalization_years",
      "outcome",
      "cross_country_scale",
      "treatment_timing_status",
      "alternative_not_implemented"
    ),
    value = c(
      "DEU_WEST",
      paste(donor_codes, collapse = ","),
      paste0(min(years), "-", max(years)),
      paste0(min(normalization_years), "-", max(normalization_years)),
      "Real gross fixed capital formation index",
      "Unit-specific pre-treatment mean = 100; not constant PPP",
      "Not set here; data preparation is separate from SCM estimation",
      "German Neue Anlagen with OECD GFCF donors"
    ),
    stringsAsFactors = FALSE
  )

  structure(
    list(
      panel = panel,
      coverage = coverage,
      merge_report = merged$report,
      source_metadata = .real_gfcf_source_metadata(normalization_years),
      config = config
    ),
    class = c("scm_panel_build", "list")
  )
}
