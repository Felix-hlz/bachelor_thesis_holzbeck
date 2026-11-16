# Trade exposure of the donors to West Germany: the spillover rule of the
# `spill_trade` variant (README §5).
#
# Source: CEPII TRADHIST v4 (Fouquin and Hugot), Data/Raw/CEPII/TRADHIST_v4.dta.
# FLOW is nominal merchandise trade in current GBP from `iso_o` to `iso_d`,
# GDP_o the exporter's nominal GDP in current GBP; West Germany is WDEU.
# Share per donor and year over 1984-1988, the last five pre-treatment years:
#   100 * (exports to WDEU + imports from WDEU) / donor nominal GDP.
# Donors whose mean share is at least 10 percent are trade-exposed and
# excluded by `spill_trade`. TRADHIST reports the trade of Belgium and
# Luxembourg with WDEU jointly under BEL, so BEL's denominator is Belgian plus
# Luxembourg GDP. Merchandise goods only.
#
# Output: Data/Prepared/trade_exposure_wdeu.csv, one row per ADH donor.
# Run from the repository root (about 20 seconds):
#   Rscript SCM_Main/R/16_trade_exposure.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}

#' Mean, smallest and largest trade share of each ADH donor over `years`
build_trade_exposure <- function(years = 1984:1988, threshold = 10) {
  x <- haven::read_dta(input_file("cepii_tradhist"),
                       col_select = c("iso_o", "iso_d", "year", "FLOW", "GDP_o"))
  x <- as.data.frame(haven::zap_labels(x))
  x <- x[x$year %in% years, ]
  donors <- donor_pool_adh16

  # The joint Belgium-Luxembourg reporting holds only while no LUX-WDEU flow
  # is reported.
  lux_flows <- (x$iso_o == "LUX" & x$iso_d == "WDEU") | (x$iso_o == "WDEU" & x$iso_d == "LUX")
  if (any(!is.na(x$FLOW[lux_flows]))) {
    stop("TRADHIST reports LUX-WDEU flows: BEL no longer covers Luxembourg.", call. = FALSE)
  }

  exports <- x[x$iso_o %in% donors & x$iso_d == "WDEU", c("iso_o", "year", "FLOW")]
  imports <- x[x$iso_o == "WDEU" & x$iso_d %in% donors, c("iso_d", "year", "FLOW")]
  gdp <- unique(x[!is.na(x$GDP_o), c("iso_o", "year", "GDP_o")])
  names(exports) <- c("donor", "year", "exports")
  names(imports) <- c("donor", "year", "imports")
  names(gdp) <- c("donor", "year", "gdp")
  lux <- gdp[gdp$donor == "LUX", ]
  bel <- gdp$donor == "BEL"
  gdp$gdp[bel] <- gdp$gdp[bel] + lux$gdp[match(gdp$year[bel], lux$year)]

  d <- merge(merge(exports, imports), gdp)
  assert_panel_coverage(d, donors, years, "TRADHIST donor-WDEU trade", unit_col = "donor")
  if (anyNA(d)) stop("TRADHIST: missing trade flows or GDP in the window.", call. = FALSE)
  share <- split(100 * (d$exports + d$imports) / d$gdp, d$donor)

  out <- data.frame(donor = names(share),
                    mean_trade_share_percent = vapply(share, mean, 0),
                    min_trade_share_percent = vapply(share, min, 0),
                    max_trade_share_percent = vapply(share, max, 0))
  out$trade_exposed <- out$mean_trade_share_percent >= threshold
  out <- out[order(-out$mean_trade_share_percent), ]
  rownames(out) <- NULL
  write_csv_file(out, prepared_path("trade_exposure_wdeu.csv"))
  message(sprintf("Mean trade share with WDEU %d-%d (%%): %s", min(years), max(years),
                  paste(sprintf("%s %.2f", out$donor, out$mean_trade_share_percent), collapse = ", ")))
  message("Trade-exposed: ", paste(out$donor[out$trade_exposed], collapse = ", "))
  invisible(out)
}

if (sys.nframe() == 0L) build_trade_exposure()
