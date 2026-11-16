# Seam diagnosis of the StaLa series, StaLa run only (README §6, "Seam
# diagnosis"; §9, pitfall 10).
#
# The StaLa West10 series joins a 1970-1990 backcast and the 1991-2002 BS2004
# block without an overlap year. VGRdL Revision 2005 has one vintage across
# the seam (10_ `build_rev2005_series()`: r3b1 to 1991, r1b3 from 1992, equal
# in 1991). For nominal new fixed assets (total and the three branches;
# million EUR at current prices, so West10 is a plain sum of the Laender) the
# script compares the StaLa growth with the Revision-2005 growth year by year:
# the level shift 100 * ((1 + g_StaLa) / (1 + g_VGRdL) - 1) at the seam
# 1990/91 against its mean and SD in the ordinary intervals, and the shift
# from 1990 to 1992 (a persistent break or a one-year blip). StaLa uses WZ 93,
# Revision 2005 WZ 2003; the conversion moves only small activities between
# the broad branches. Two StaLa-internal checks link this to the real GFCF
# series: implicit deflators and the GFCF / new-assets ratio across the seam
# (`seam_price_check()`), and the concept drift between new fixed assets and
# GFCF, the shift of their mean difference after 1989 and its share of the
# arm-2 total effect (`seam_concept_drift()`).
#
# Outputs (Output/diagnostics/seam/): seam_series.csv, seam_summary.csv,
# seam_price_check.csv and seam_concept_drift.csv; 40_ draws the figures.
# Run from the repository root: Rscript SCM_Main/R/14_seam_diagnosis.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R")) source_module(f)
}
if (sys.nframe() == 0L && !identical(treated_vintage, "stala")) {
  stop("R/14_seam_diagnosis.R diagnoses the StaLa series; run it without SCM_TREATED_VINTAGE.",
       call. = FALSE)
}

seam_window <- 1970:2002
seam_index_window <- 1970:1989
seam_outcomes <- c("new_assets_total", "agriculture", "producing_industry", "services")

growth_pct <- function(x) c(NA_real_, 100 * (x[-1L] / x[-length(x)] - 1))

#' StaLa against Revision-2005 West10 nominal new fixed assets, one row per
#' series and year: levels, indices (1970-1989 mean = 100), growth rates and
#' the level shift; `interval` marks the seam 1990/91 and the ordinary intervals
seam_comparison <- function() {
  stala <- build_stala_series("nominal")
  rev <- build_rev2005_series("nominal")
  do.call(rbind, lapply(seam_outcomes, function(o) {
    s <- stala[stala$outcome == o & stala$year %in% seam_window, ]
    r <- rev[rev$outcome == o & rev$year %in% seam_window, ]
    s <- s[order(s$year), ]
    r <- r[order(r$year), ]
    if (!identical(as.integer(s$year), seam_window) || !identical(as.integer(r$year), seam_window)) {
      stop("Seam comparison: ", o, " does not cover ", format_year_set(seam_window), ".", call. = FALSE)
    }
    out <- data.frame(outcome = o, year = seam_window,
                      stala_nominal_million_eur = s[[stala_value_column[["nominal"]]]],
                      stala_block = s$source_block, vgrdl_nominal_million_eur = r$value)
    out$level_ratio_stala_vgrdl <- out$stala_nominal_million_eur / out$vgrdl_nominal_million_eur
    out$stala_index <- normalize_index(out$stala_nominal_million_eur, out$year, seam_index_window)
    out$vgrdl_index <- normalize_index(out$vgrdl_nominal_million_eur, out$year, seam_index_window)
    out$stala_growth_pct <- growth_pct(out$stala_nominal_million_eur)
    out$vgrdl_growth_pct <- growth_pct(out$vgrdl_nominal_million_eur)
    out$growth_factor_ratio <- (1 + out$stala_growth_pct / 100) / (1 + out$vgrdl_growth_pct / 100)
    out$level_shift_pct <- 100 * (out$growth_factor_ratio - 1)
    out$interval <- ifelse(out$year == 1991L, "seam", ifelse(out$year == min(out$year), NA, "ordinary"))
    out
  }))
}

#' Seam statistics per series for the intervals 1989/90, 1990/91 and 1991/92,
#' against the ordinary intervals (1970/71-1989/90, 1991/92-2001/02)
seam_summary <- function(comparison) {
  do.call(rbind, lapply(seam_outcomes, function(o) {
    d <- comparison[comparison$outcome == o, ]
    ordinary <- d$level_shift_pct[d$interval %in% "ordinary"]
    centre <- mean(ordinary)
    rows <- d[d$year %in% 1990:1992, ]
    data.frame(
      outcome = o,
      interval = paste0(rows$year - 1L, "/", rows$year),
      is_seam = rows$interval == "seam",
      level_shift_pct = rows$level_shift_pct,
      growth_factor_ratio = rows$growth_factor_ratio,
      z_vs_ordinary = (rows$level_shift_pct - centre) / stats::sd(ordinary),
      # Ordinary intervals at least as far from the ordinary mean.
      n_ordinary_as_large = vapply(rows$level_shift_pct, function(v) {
        sum(abs(ordinary - centre) >= abs(v - centre))
      }, integer(1L)),
      n_ordinary = length(ordinary),
      shift_1990_1992_pct = 100 * (prod(d$growth_factor_ratio[d$year %in% 1991:1992]) - 1),
      stala_growth_pct = rows$stala_growth_pct,
      vgrdl_growth_pct = rows$vgrdl_growth_pct,
      ordinary_mean_shift_pct = centre,
      ordinary_sd_shift_pct = stats::sd(ordinary)
    )
  }))
}

#' Price-basis check of the headline across the seam
#'
#' The Revision-2005 comparison above is nominal and covers new assets; the
#' arm-1 headline is StaLa real GFCF (1995 prices). Two links are therefore
#' checked within StaLa, 1970-2002: (i) the implicit deflators (nominal / real
#' x 100) of GFCF and new assets, whose growth should show no break at 1990/91
#' (the real series is the nominal series deflated with StaLa's price index);
#' (ii) the ratio GFCF / new assets, real and nominal, whose change at 1990/91
#' shows whether GFCF moves with new assets across the seam. Both are StaLa
#' series, so this does not test StaLa against Revision 2005; it tests the
#' steps from the nominal new-assets check to the real GFCF headline.
seam_price_check <- function() {
  real <- build_stala_series("real")
  nominal <- build_stala_series("nominal")
  pick <- function(d, o, basis) {
    x <- d[d$outcome == o, ]
    x[order(x$year), c("year", stala_value_column[[basis]])]
  }
  g_r <- pick(real, "gfcf_total", "real")
  g_n <- pick(nominal, "gfcf_total", "nominal")
  a_r <- pick(real, "new_assets_total", "real")
  a_n <- pick(nominal, "new_assets_total", "nominal")
  gdp_n <- pick(nominal, "gdp_total", "nominal")
  if (!identical(g_r$year, g_n$year) || !identical(g_r$year, a_r$year) ||
      !identical(g_r$year, a_n$year) || !identical(g_r$year, gdp_n$year)) {
    stop("Seam price check: StaLa series cover different years.", call. = FALSE)
  }
  out <- data.frame(
    year = g_r$year,
    gfcf_real_million_eur_1995 = g_r[[2L]],
    gfcf_nominal_million_eur = g_n[[2L]],
    new_assets_real_million_eur_1995 = a_r[[2L]],
    new_assets_nominal_million_eur = a_n[[2L]]
  )
  out$gfcf_deflator_1995_100 <- 100 * out$gfcf_nominal_million_eur / out$gfcf_real_million_eur_1995
  out$new_assets_deflator_1995_100 <- 100 * out$new_assets_nominal_million_eur /
    out$new_assets_real_million_eur_1995
  out$gfcf_deflator_growth_pct <- growth_pct(out$gfcf_deflator_1995_100)
  out$new_assets_deflator_growth_pct <- growth_pct(out$new_assets_deflator_1995_100)
  out$ratio_gfcf_new_assets_real <- out$gfcf_real_million_eur_1995 / out$new_assets_real_million_eur_1995
  out$ratio_gfcf_new_assets_nominal <- out$gfcf_nominal_million_eur / out$new_assets_nominal_million_eur
  out$ratio_real_change <- c(NA_real_, diff(out$ratio_gfcf_new_assets_real))
  # The two concepts in the two outcome scales: real
  # indices with the panels' base 1976-1978 = 100, and nominal rates in % of
  # nominal GDP (same-vintage StaLa GDP, as in the `rate` panels).
  base <- out$year %in% 1976:1978
  index_of <- function(x) 100 * x / mean(x[base])
  out$gdp_nominal_million_eur <- gdp_n[[2L]]
  out$new_assets_minus_gfcf_index_points <- index_of(out$new_assets_real_million_eur_1995) -
    index_of(out$gfcf_real_million_eur_1995)
  # The same on the log-index scale (log points, 100 * ln(index / 100); 00_
  # `log_index()`).
  out$new_assets_minus_gfcf_log_points <- log_index(index_of(out$new_assets_real_million_eur_1995)) -
    log_index(index_of(out$gfcf_real_million_eur_1995))
  out$new_assets_minus_gfcf_rate_pp <- 100 * (out$new_assets_nominal_million_eur -
                                                out$gfcf_nominal_million_eur) / out$gdp_nominal_million_eur
  # Interval t-1/t is stored on year t; 1991 is the seam, the other intervals
  # are the ordinary ones (as in seam_summary()).
  out$is_seam <- out$year == 1991L
  assert_unique_keys(out, "year", "Seam price check")
  out
}


#' Concept drift between new fixed assets and GFCF, West10 (README §2.0)
#'
#' The arm-2 treated series is new fixed assets, the donors report GFCF. Per
#' outcome scale, from `seam_price_check()`: the mean difference over the
#' arm-2 fit years 1976-1988 and over 1989-2002, and the shift of the mean
#' after 1989, set against the mean post-1989 gap of the arm-2 total in the
#' saved StaLa runs of the selected design (log index) and of `rate`.
#' A negative share means that the drift pulls the estimate toward zero.
seam_concept_drift <- function(price) {
  pre <- price$year %in% 1976:1988
  post <- price$year %in% 1989:2002
  # Mean post-1989 gap of the arm-2 total; NA if the run is missing or was
  # saved under another specification.
  effect <- function(run) {
    f <- file.path(scm_root, "Output", "new_assets_branch", run, "fit.csv")
    current <- file.exists(f) && isTRUE(tryCatch(
      check_saved_specification(variant_specification("new_assets_branch", run)),
      error = function(e) FALSE))
    if (!current) return(NA_real_)
    x <- utils::read.csv(f)
    x$mean_post_gap[x$outcome == "new_assets_total"]
  }
  row <- function(scale, unit, d, level, run) {
    shift <- mean(d[post]) - mean(d[pre])
    gap <- effect(run)
    data.frame(
      scale = scale, unit = unit,
      mean_1976_1988 = mean(d[pre]), mean_1989_2002 = mean(d[post]), shift_of_mean = shift,
      # NA for log points, whose shift is already about a percentage.
      shift_pct_of_post_level = if (is.null(level)) NA_real_ else 100 * shift / mean(level[post]),
      value_1983 = d[price$year == 1983L], value_1988 = d[price$year == 1988L],
      value_1989 = d[price$year == 1989L], value_2002 = d[price$year == 2002L],
      effect_run = paste0("new_assets_branch/", run),
      effect_mean_post_gap = gap, shift_share_of_effect = shift / gap
    )
  }
  rate <- 100 * price$new_assets_nominal_million_eur / price$gdp_nominal_million_eur
  rbind(
    row("log_index", "log points (100 x ln(index / 100), index 1976-1978 = 100)",
        price$new_assets_minus_gfcf_log_points, NULL, selected_variants()[["new_assets_branch"]]),
    row("rate", "pp of nominal GDP", price$new_assets_minus_gfcf_rate_pp, rate, "rate")
  )
}

#' Run the seam diagnosis and write the outputs to Output/diagnostics/seam
run_seam_diagnosis <- function() {
  comparison <- seam_comparison()
  summary <- seam_summary(comparison)
  price <- seam_price_check()
  drift <- seam_concept_drift(price)
  dir <- dirname(out_path("diagnostics", "seam", "seam_series.csv"))
  write_csv_file(comparison, file.path(dir, "seam_series.csv"))
  write_csv_file(summary, file.path(dir, "seam_summary.csv"))
  write_csv_file(price, file.path(dir, "seam_price_check.csv"))
  write_csv_file(drift, file.path(dir, "seam_concept_drift.csv"))
  s <- summary[summary$is_seam, ]
  message(paste(sprintf("%-18s level shift 1990/91 %+.2f%% (z %+.2f); 1990 to 1992 %+.2f%%", s$outcome,
                        s$level_shift_pct, s$z_vs_ordinary, s$shift_1990_1992_pct), collapse = "\n"))
  message(paste(sprintf("Concept drift (%s): shift of the mean %+.2f, share of the arm-2 total effect %+.2f",
                        drift$scale, drift$shift_of_mean, drift$shift_share_of_effect), collapse = "\n"))
  invisible(list(comparison = comparison, summary = summary, price = price, drift = drift))
}

if (sys.nframe() == 0L) seam <- run_seam_diagnosis()
