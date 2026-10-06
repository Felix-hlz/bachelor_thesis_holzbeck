# Prepare annual nominal long-term interest rates for the SCM donor pool.
#
# Read-only inputs (user-provided exports in Data/Raw/Bond Yields):
#   OECD Economic Outlook 119, annual IRL, long-term government bond rate,
#   15 ADH donors, exported 2026-10-04 (unit "Points");
#   European Commission AMECO, annual ILN, nominal long-term interest rate,
#   D_W (West Germany) and GRC, local ameco0_csv extract supplied 2026-10-04
#   (unit percent; Spring 2026 release according to SCM_Main/README.md).
#
# Values are copied at their published numeric scale (e.g. 8.49 means 8.49%,
# or 8.49 percentage points in the OECD export). This is a cross-source proxy
# for financing conditions, not a harmonized corporate borrowing rate. The
# instrument definitions may differ. AMECO D_W is mapped to the project's
# treated-unit code for a predictor; its territorial equivalence to West10
# (excluding West Berlin) has not been established. No interpolation, rebasing,
# averaging, or estimation takes place here. The prepared file contains
# observed years 1970-1988 only. Greece has no ILN values in 1970-1972.
#
# Output: Data/Prepared/long_term_interest_rates_annual_1970_1988.csv.
# One row per observed unit-year. Nothing in the estimation pipeline reads it
# yet. This standalone base-R script does not source or change existing code.
# Run from the repository root or SCM_Main:
#   Rscript SCM_Main/R/18_prepare_bond_yields.R

locate_scm_main <- function() {
  args_file <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  candidates <- character()
  if (length(args_file) == 1L) {
    script_dir <- dirname(normalizePath(sub("^--file=", "", args_file), winslash = "/"))
    candidates <- c(dirname(script_dir), script_dir)
  }
  here <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  candidates <- c(candidates, here, file.path(here, "SCM_Main"))
  for (candidate in candidates) {
    if (basename(candidate) == "SCM_Main" &&
        file.exists(file.path(candidate, "R", "18_prepare_bond_yields.R"))) {
      return(normalizePath(candidate, winslash = "/"))
    }
  }
  stop("Could not locate SCM_Main.", call. = FALSE)
}

rate_donors <- c("AUS", "AUT", "BEL", "DNK", "FRA", "ITA", "JPN", "NLD",
                 "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA")
rate_years <- 1970:1988

check_columns <- function(x, names_needed, label) {
  missing <- setdiff(names_needed, names(x))
  if (length(missing)) stop(label, ": missing columns: ", paste(missing, collapse = ", "),
                            call. = FALSE)
}

check_keys <- function(x, label) {
  if (anyNA(x[c("unit", "year")]) || anyDuplicated(x[c("unit", "year")])) {
    stop(label, ": missing or duplicated unit-year key.", call. = FALSE)
  }
}

check_grid <- function(x, units, years, label) {
  expected <- expand.grid(unit = units, year = years, stringsAsFactors = FALSE)
  key <- function(d) paste(d$unit, d$year, sep = ":")
  if (nrow(x) != nrow(expected) || !setequal(key(x), key(expected))) {
    stop(label, ": unexpected country-year coverage.", call. = FALSE)
  }
}

parse_rate <- function(value, label) {
  raw <- trimws(as.character(value))
  missing <- is.na(raw) | raw %in% c("", "NA")
  parsed <- suppressWarnings(as.numeric(raw))
  if (any(!missing & !is.finite(parsed))) {
    stop(label, ": non-numeric or non-finite published rate.", call. = FALSE)
  }
  parsed
}

read_oecd_rates <- function(file) {
  x <- utils::read.csv(file, check.names = FALSE, stringsAsFactors = FALSE)
  check_columns(x, c("STRUCTURE_ID", "STRUCTURE_NAME", "REF_AREA", "MEASURE",
                     "FREQ", "TIME_PERIOD", "OBS_VALUE", "UNIT_MEASURE",
                     "UNIT_MULT"), "OECD export")
  x <- x[x$REF_AREA %in% rate_donors & x$MEASURE == "IRL" &
           x$FREQ == "A" & x$TIME_PERIOD %in% rate_years, , drop = FALSE]
  if (!nrow(x) || any(x$STRUCTURE_ID != "OECD.ECO.MAD:DSD_EO@DF_EO(1.5)") ||
      any(x$STRUCTURE_NAME != "Economic Outlook 119") ||
      any(x$UNIT_MEASURE != "PO") || any(x$UNIT_MULT != 0)) {
    stop("OECD export: unexpected dataflow, release, unit or multiplier.", call. = FALSE)
  }
  out <- data.frame(
    unit = x$REF_AREA,
    year = as.integer(x$TIME_PERIOD),
    long_term_interest_rate_pct = parse_rate(x$OBS_VALUE, "OECD IRL"),
    source_dataset = "OECD Economic Outlook 119",
    source_series = "IRL",
    source_area = x$REF_AREA,
    source_unit = "Points",
    stringsAsFactors = FALSE
  )
  check_keys(out, "OECD IRL")
  check_grid(out, rate_donors, rate_years, "OECD IRL")
  if (anyNA(out$long_term_interest_rate_pct)) {
    stop("OECD IRL: missing rate in the required 1970-1988 donor panel.", call. = FALSE)
  }
  out
}

read_ameco_rates <- function(file) {
  x <- utils::read.csv(file, check.names = FALSE, stringsAsFactors = FALSE)
  codes <- c(DEW_WEST10 = "D_W.1.1.0.0.ILN", GRC = "GRC.1.1.0.0.ILN")
  check_columns(x, c("CODE", "COUNTRY", "TITLE", "UNIT", as.character(rate_years)),
                "AMECO13.CSV")
  x <- x[x$CODE %in% unname(codes), , drop = FALSE]
  if (nrow(x) != 2L || anyDuplicated(x$CODE) ||
      !setequal(x$CODE, unname(codes)) ||
      !identical(x$COUNTRY[match(unname(codes), x$CODE)], c("West Germany", "Greece")) ||
      any(x$TITLE != "Nominal long-term interest rates") ||
      any(x$UNIT != "(%)")) {
    stop("AMECO13.CSV: expected unique West Germany and Greece ILN series in percent.",
         call. = FALSE)
  }
  out <- do.call(rbind, lapply(names(codes), function(unit) {
    row <- x[x$CODE == codes[[unit]], , drop = FALSE]
    values <- unlist(row[as.character(rate_years)], use.names = FALSE)
    data.frame(
      unit = unit,
      year = rate_years,
      long_term_interest_rate_pct = parse_rate(values, paste("AMECO ILN", unit)),
      source_dataset = "European Commission AMECO, Spring 2026",
      source_series = "ILN",
      source_area = if (unit == "DEW_WEST10") "D_W" else "GRC",
      source_unit = "percent",
      stringsAsFactors = FALSE
    )
  }))
  rownames(out) <- NULL
  check_keys(out, "AMECO ILN")
  check_grid(out, names(codes), rate_years, "AMECO ILN")
  missing <- out[is.na(out$long_term_interest_rate_pct), c("unit", "year")]
  if (nrow(missing) != 3L || !all(missing$unit == "GRC") ||
      !setequal(missing$year, 1970:1972)) {
    stop("AMECO ILN: unexpected missing values in 1970-1988.", call. = FALSE)
  }
  out[!is.na(out$long_term_interest_rate_pct), , drop = FALSE]
}

prepare_bond_yields <- function(root = locate_scm_main()) {
  source_dir <- file.path(root, "Data", "Raw", "Bond Yields")
  oecd_file <- file.path(source_dir,
    "OECD.ECO.MAD,DSD_EO@DF_EO,1.5,filtered,2026-10-04 15-59-02.csv")
  ameco_file <- file.path(source_dir, "ameco0_csv", "AMECO13.CSV")
  if (!file.exists(oecd_file) || !file.exists(ameco_file)) {
    stop("Missing OECD or AMECO source file in Data/Raw/Bond Yields.", call. = FALSE)
  }
  out <- rbind(read_oecd_rates(oecd_file), read_ameco_rates(ameco_file))
  out <- out[order(out$unit, out$year), , drop = FALSE]
  rownames(out) <- NULL
  check_keys(out, "prepared rates")
  if (!setequal(out$unit, c("DEW_WEST10", "GRC", rate_donors)) ||
      nrow(out) != 320L || anyNA(out$long_term_interest_rate_pct)) {
    stop("Prepared rates: expected 320 observed unit-years for West Germany and ADH-16.",
         call. = FALSE)
  }
  for (years in list(1976:1983, 1980:1983, 1981:1988, 1985:1988)) {
    check_grid(out[out$year %in% years, c("unit", "year")],
               c("DEW_WEST10", "GRC", rate_donors), years,
               paste("prepared rates", min(years), max(years)))
  }
  destination <- file.path(root, "Data", "Prepared",
                           "long_term_interest_rates_annual_1970_1988.csv")
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(out, destination, row.names = FALSE, na = "")
  message("Prepared ", nrow(out), " observed unit-years for 17 units; ",
          "GRC 1970-1972 unavailable. Complete for 1976-1983 and 1981-1988.")
  message("Wrote ", destination)
  invisible(out)
}

if (sys.nframe() == 0L) prepare_bond_yields()
