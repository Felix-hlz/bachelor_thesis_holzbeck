# Trade exposure of the donors to West Germany (spillover trade rule, README §5).
#
# Source: CEPII TRADHIST v4 (Fouquin and Hugot), TRADHIST_v4.dta (read-only
# copy in Data/Raw/CEPII; byte-identical to the Price of War package copy).
# FLOW is nominal merchandise trade in current British pounds, from exporter
# `iso_o` to importer `iso_d`; GDP_o is the exporter's nominal GDP in current
# British pounds (source column SOURCE_GDP_o). West Germany is `WDEU` up to 1990.
#
# Share (user decisions 2026-09-26): for each donor and year of the window
# 1984-1988 (the last five pre-treatment years; first treated year 1989, user
# decision 2026-09-29; 1985-1989 before),
#   trade_share_percent = 100 * (donor exports to WDEU + donor imports from WDEU)
#                               / donor nominal GDP,
# all in current GBP. The rule uses the mean of the five annual shares. Donors
# whose mean share is at or above 10 percent are trade-exposed and form
# `trade_exposed_donors`; the `spill_trade` variant excludes them (both arms).
#
# Belgium: TRADHIST reports Belgium-Luxembourg trade with WDEU jointly under
# `BEL` for 1984-1988 (every LUX-WDEU flow is missing; DOTS reported the BLEU
# jointly until 1997). The denominator for BEL is therefore Belgian plus
# Luxembourg GDP (user decision 2026-09-26), so numerator and denominator cover
# the same territory. The script stops if any LUX-WDEU flow appears in the
# window, since the joint reporting would then no longer hold.
#
# Caveats: merchandise goods only (no services). The shares were computed once
# before the threshold was fixed (project_context.md, 2026-09-26); DNK lies
# just below it (mean about 9.9 percent) and is flagged `borderline`.
#
# Run from the repository root or from SCM_Main:
#   Rscript SCM_Main/R/16_trade_exposure.R
# The script reads only the raw TRADHIST file and writes to Data/Prepared.
# Reading the 1.1 GB file takes about 20 seconds.

options(stringsAsFactors = FALSE)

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
    if (basename(candidate) == "SCM_Main" && dir.exists(candidate)) {
      return(normalizePath(candidate, winslash = "/"))
    }
  }
  stop("Could not locate the SCM_Main folder.", call. = FALSE)
}

# The ADH-16 donor pool and the STAN-8 subset (arm 2), as TRADHIST ISO3 codes.
adh16_donors <- c("AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
                  "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA")
stan8_donors <- c("AUS", "AUT", "BEL", "ITA", "NLD", "NOR", "ESP", "USA")
west_germany <- "WDEU"

#' Read the TRADHIST columns needed here
read_tradhist <- function(path) {
  x <- haven::read_dta(path, col_select = c("iso_o", "iso_d", "year", "FLOW",
                                            "SOURCE_TF", "GDP_o", "SOURCE_GDP_o"))
  x <- as.data.frame(haven::zap_labels(x))
  x$year <- as.integer(x$year)
  stopifnot(!anyNA(x$iso_o), !anyNA(x$iso_d), !anyNA(x$year))
  x
}

#' Nominal GDP (current GBP) of one country per year, from GDP_o
#'
#' GDP_o is a country-year attribute repeated on every row with that exporter;
#' it must be unique and non-missing for each requested year.
country_gdp <- function(x, country, years) {
  g <- x[x$iso_o == country & x$year %in% years & !is.na(x$GDP_o),
         c("year", "GDP_o", "SOURCE_GDP_o")]
  g <- unique(g)
  if (anyDuplicated(g$year) || !setequal(g$year, years)) {
    stop("GDP_o of ", country, " is missing or not unique in ", min(years), "-",
         max(years), ".", call. = FALSE)
  }
  g[order(g$year), ]
}

#' Build the trade-exposure table
#'
#' @param years Pre-treatment window of the share (1984-1988).
#' @param share_threshold Threshold in percent of donor GDP; donors with a mean
#'   share at or above it are trade-exposed.
#' @param borderline_band Donors within this many percentage points of the
#'   threshold are flagged `borderline` (reporting only).
build_trade_exposure <- function(years = 1984:1988, share_threshold = 10,
                                 borderline_band = 1) {
  root <- locate_scm_main()
  source_file <- file.path(root, "Data", "Raw", "CEPII", "TRADHIST_v4.dta")
  if (!file.exists(source_file)) stop("Missing raw input: ", source_file, call. = FALSE)
  x <- read_tradhist(source_file)
  stopifnot(all(years %in% x$year))

  # Donor-WDEU dyads in the window, both directions.
  in_window <- x[x$year %in% years, ]
  dyad_keys <- in_window[in_window$iso_o == west_germany | in_window$iso_d == west_germany,
                         c("iso_o", "iso_d", "year")]
  if (anyDuplicated(dyad_keys)) stop("Duplicate WDEU dyad-years in TRADHIST.", call. = FALSE)

  exports <- in_window[in_window$iso_o %in% adh16_donors & in_window$iso_d == west_germany, ]
  imports <- in_window[in_window$iso_o == west_germany & in_window$iso_d %in% adh16_donors, ]
  expected <- length(adh16_donors) * length(years)
  if (nrow(exports) != expected || nrow(imports) != expected) {
    stop("Expected ", expected, " donor-WDEU dyad-years per direction; found ",
         nrow(exports), " exports and ", nrow(imports), " imports.", call. = FALSE)
  }
  if (anyNA(exports$FLOW) || anyNA(imports$FLOW) ||
      any(exports$FLOW <= 0) || any(imports$FLOW <= 0)) {
    stop("Missing or non-positive donor-WDEU flows in the window.", call. = FALSE)
  }

  # Belgium-Luxembourg: joint reporting under BEL requires empty LUX-WDEU flows.
  lux <- in_window[(in_window$iso_o == "LUX" & in_window$iso_d == west_germany) |
                   (in_window$iso_o == west_germany & in_window$iso_d == "LUX"), ]
  if (any(!is.na(lux$FLOW))) {
    stop("TRADHIST reports LUX-WDEU flows in the window: BEL is no longer ",
         "Belgium-Luxembourg; revise the BEL denominator.", call. = FALSE)
  }

  yearly <- data.frame(
    donor = exports$iso_o, year = exports$year,
    exports_to_wdeu_gbp = exports$FLOW, source_exports = exports$SOURCE_TF
  )
  m <- match(paste(yearly$donor, yearly$year), paste(imports$iso_d, imports$year))
  stopifnot(!anyNA(m))
  yearly$imports_from_wdeu_gbp <- imports$FLOW[m]
  yearly$source_imports <- imports$SOURCE_TF[m]

  # Denominator: donor nominal GDP; BEL plus LUX for the joint BLEU flows.
  gdp <- do.call(rbind, lapply(c(adh16_donors, "LUX"), function(cc) {
    g <- country_gdp(x, cc, years)
    data.frame(country = cc, year = g$year, gdp_gbp = g$GDP_o, source_gdp = g$SOURCE_GDP_o)
  }))
  key <- paste(gdp$country, gdp$year)
  yearly$gdp_gbp <- gdp$gdp_gbp[match(paste(yearly$donor, yearly$year), key)]
  yearly$source_gdp <- gdp$source_gdp[match(paste(yearly$donor, yearly$year), key)]
  is_bel <- yearly$donor == "BEL"
  lux_gdp <- gdp$gdp_gbp[match(paste("LUX", yearly$year[is_bel]), key)]
  stopifnot(!anyNA(lux_gdp))
  yearly$gdp_gbp[is_bel] <- yearly$gdp_gbp[is_bel] + lux_gdp
  yearly$source_gdp[is_bel] <- paste0(yearly$source_gdp[is_bel], " (BEL+LUX)")
  yearly$denominator_territory <- ifelse(is_bel, "Belgium + Luxembourg", "donor")
  stopifnot(!anyNA(yearly$gdp_gbp), all(yearly$gdp_gbp > 0))

  yearly$trade_share_percent <- 100 * (yearly$exports_to_wdeu_gbp +
                                         yearly$imports_from_wdeu_gbp) / yearly$gdp_gbp
  yearly <- yearly[order(yearly$donor, yearly$year), ]
  rownames(yearly) <- NULL

  # One row per donor: mean, min and max of the annual shares.
  exposure <- do.call(rbind, lapply(split(yearly, yearly$donor), function(d) {
    data.frame(
      donor = d$donor[1L],
      mean_trade_share_percent = mean(d$trade_share_percent),
      min_trade_share_percent = min(d$trade_share_percent),
      max_trade_share_percent = max(d$trade_share_percent),
      trade_sources = paste(sort(unique(c(d$source_exports, d$source_imports))), collapse = ";")
    )
  }))
  exposure$threshold_percent <- share_threshold
  exposure$trade_exposed <- exposure$mean_trade_share_percent >= share_threshold
  exposure$borderline <- abs(exposure$mean_trade_share_percent - share_threshold) < borderline_band
  exposure$adh16_donor <- exposure$donor %in% adh16_donors
  exposure$stan8_donor <- exposure$donor %in% stan8_donors
  exposure$window <- paste0(min(years), "-", max(years))
  exposure <- exposure[order(-exposure$mean_trade_share_percent), ]
  rownames(exposure) <- NULL
  stopifnot(nrow(exposure) == length(adh16_donors), setequal(exposure$donor, adh16_donors))

  trade_exposed_donors <- exposure$donor[exposure$trade_exposed]
  stopifnot(length(trade_exposed_donors) > 0L)

  prepared <- file.path(root, "Data", "Prepared")
  dir.create(prepared, recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(yearly, file.path(prepared, "trade_exposure_wdeu_yearly.csv"),
                   row.names = FALSE, na = "")
  utils::write.csv(exposure, file.path(prepared, "trade_exposure_wdeu.csv"),
                   row.names = FALSE, na = "")

  message(sprintf("Trade with WDEU / GDP, mean %d-%d (%%): %s", min(years), max(years),
                  paste(sprintf("%s %.2f", exposure$donor, exposure$mean_trade_share_percent),
                        collapse = ", ")))
  message(sprintf("Trade-exposed (>= %g%%): %s; borderline: %s", share_threshold,
                  paste(trade_exposed_donors, collapse = ", "),
                  paste(exposure$donor[exposure$borderline], collapse = ", ")))

  invisible(list(trade_exposed_donors = trade_exposed_donors, exposure = exposure,
                 yearly = yearly))
}

if (sys.nframe() == 0L) {
  result <- build_trade_exposure()
  trade_exposed_donors <- result$trade_exposed_donors
}
