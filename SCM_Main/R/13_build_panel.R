# Prepared panels: the treated series (10_), the donor series (11_) and the
# covariates (12_) joined into one long panel per arm and outcome measure
# (README §7). One row per outcome, unit and year, 1965 to the post-period's
# end; every variant of the arm (donor exclusions, leave-one-out, other
# dates) selects from the same panel.
#
# Columns: outcome, unit, unit_id, year, level_unit, the ADH predictors and
# `pop` (as published; the treated unit's values from 1990 on are affected by
# the treatment and mix territories, so no window uses them; README §9), the
# investment covariate `gfcf_share` (100 * nominal GFCF / nominal GDP,
# 1970-2002; replaces ADH's invest60/70/80), `long_term_rate`,
# `real_long_rate` (= long_term_rate - ADH infrate) and `real_gdp_growth`
# (1970-1988 only), and by outcome measure:
#   - volume_index: level_real and investment_index (log index, 100 * ln(I / 100),
#     I = each unit's mean over the normalization window = 100), the real GDP
#     index on the same scale (`real_gdp_index`, 1970-1988; matched by the
#     `_plus_gdp` designs) and, in the StaLa arm-2 panel, `total_gfcf`
#     (West10 StaLa real GFCF and the donors' STAN total GFCF, reported but
#     not fitted by the multiple-outcome runs);
#   - nominal_rate: investment_nominal, gdp_nominal and investment_rate
#     (100 * nominal investment / nominal total GDP).
#
# Output: Data/Prepared/[vintage_rev2005/]<panel_id>.rds (01_ `panel_id()`).
# Run from the repository root: Rscript SCM_Main/R/13_build_panel.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R")) {
    source_module(f)
  }
}

# The ADH file ends in 2003; covariates enter the panels to 2002 only.
adh_covariate_end_year <- 2002L
# ADH columns carried as published: the predictors (invest60/70/80 unused)
# and `pop`, which weights the donor mean of ADH Table 2 (rep_updated.r).
adh_columns <- c("gdp", "trade", "infrate", "industry", "schooling",
                 "invest60", "invest70", "invest80", "pop")

#' The investment covariate `gfcf_share` of every unit and year: 100 *
#' nominal GFCF / nominal GDP, from the arm-1 nominal levels (West10 of the
#' active vintage, donors OECD SNA93 P51/C over B1_GE/C)
gfcf_share_covariate <- function(levels) {
  out <- data.frame(unit = levels$unit, year = levels$year,
                    gfcf_share = 100 * levels$investment_nominal / levels$gdp_nominal)
  if (anyNA(out$gfcf_share) || any(out$gfcf_share <= 0 | out$gfcf_share >= 100)) {
    stop("gfcf_share: missing or implausible values.", call. = FALSE)
  }
  out
}

#' Outcome levels of one arm, treated unit and donors, one row per outcome,
#' unit and year: real levels (`level_real`) for the volume index; nominal
#' investment and nominal total GDP for the rate
arm_levels <- function(arm, measure) {
  a <- arm_definition(arm)
  years <- a$start_year:post_end_year
  nominal <- measure == "nominal_rate"

  s <- build_treated_series(if (nominal) "nominal" else "real")
  keep <- s$outcome %in% a$outcomes & s$year %in% years
  treated <- data.frame(outcome = s$outcome[keep], unit = treated_unit, year = s$year[keep])
  if (nominal) {
    gdp <- s[s$outcome == "gdp_total", ]
    treated$investment_nominal <- s$value[keep]
    treated$gdp_nominal <- gdp$value[match(s$year[keep], gdp$year)]
  } else {
    treated$level_real <- s$value[keep]
  }
  treated$level_unit <- s$level_unit[keep]

  if (!nominal && arm == "gfcf_total") {
    d <- read_sna93_donors(donors = a$donor_pool, years = years)
    donors <- data.frame(outcome = "gfcf_total", unit = d$unit, year = d$year, level_real = d$value,
                         level_unit = paste0(d$currency, " x 10^", d$unit_mult,
                                             ", constant ", d$base_year, " prices"))
  } else if (!nominal) {
    d <- read_stan_donors(donors = a$donor_pool, years = years)
    donors <- data.frame(outcome = d$outcome, unit = d$unit, year = d$year, level_real = d$value,
                         level_unit = "national currency, volumes, reference year 2000")
  } else {
    # Nominal GDP and GFCF from SNA93, rescaled to national currency units.
    g <- read_sna93_donors("B1_GE", "C", donors = a$donor_pool, years = years)
    p <- read_sna93_donors("P51", "C", donors = a$donor_pool, years = years)
    g$units <- g$value * 10^g$unit_mult
    p$units <- p$value * 10^p$unit_mult
    if (arm == "gfcf_total") {
      d <- data.frame(outcome = "gfcf_total", unit = p$unit, year = p$year, value = p$units)
    } else {
      d <- read_stan_donors("GFCF", donors = a$donor_pool, years = years)
      # Currency guard: STAN nominal total GFCF must be close to SNA93 P51/C.
      t <- d[d$outcome == "new_assets_total", ]
      ratio <- t$value / p$units[match(paste(t$unit, t$year), paste(p$unit, p$year))]
      if (anyNA(ratio) || any(ratio < 0.9 | ratio > 1.1)) {
        stop("STAN nominal GFCF and SNA93 P51/C differ by more than 10%: currency or ",
             "unit mismatch.", call. = FALSE)
      }
    }
    m <- match(paste(d$unit, d$year), paste(g$unit, g$year))
    donors <- data.frame(outcome = d$outcome, unit = d$unit, year = d$year,
                         investment_nominal = d$value, gdp_nominal = g$units[m],
                         level_unit = paste0(g$currency[m], ", units, current prices"))
  }

  out <- rbind(treated, donors)
  for (o in a$outcomes) {
    assert_panel_coverage(out[out$outcome == o, ], c(treated_unit, a$donor_pool), years,
                          paste(arm, o, "levels"))
  }
  assert_no_missing(out, setdiff(names(out), c("outcome", "unit", "year", "level_unit")), years,
                    paste(arm, "levels"))
  out
}

#' Log index of every unit's series over the normalization window (00_
#' `normalize_index()`, `log_index()`)
unit_log_index <- function(value, unit, year, window) {
  out <- rep(NA_real_, length(value))
  for (u in unique(unit)) {
    r <- unit == u & !is.na(value)
    out[r] <- log_index(normalize_index(value[r], year[r], window))
  }
  out
}

#' The prepared panel of one arm and outcome measure (`spec` gives arm,
#' measure, years and normalization window); `inputs` holds the shared series
build_panel <- function(spec, levels, inputs) {
  a <- arm_definition(spec$arm)
  units <- c(treated_unit, a$donor_pool)
  years <- spec$panel_years
  label <- paste("panel", spec$panel_id)
  index <- spec$outcome_measure == "volume_index"

  # Full grid of outcome x unit x year, ordered by outcome, unit and year.
  panel <- expand.grid(year = years, unit = units, outcome = a$outcomes,
                       stringsAsFactors = FALSE)[c("outcome", "unit", "year")]
  panel$unit_id <- match(panel$unit, units)
  m <- match(paste(panel$outcome, panel$unit, panel$year),
             paste(levels$outcome, levels$unit, levels$year))
  for (col in setdiff(names(levels), c("outcome", "unit", "year"))) panel[[col]] <- levels[[col]][m]
  variable <- spec$outcome_definition$variable
  panel[[variable]] <- if (index) {
    unit_log_index(panel$level_real, paste(panel$outcome, panel$unit), panel$year,
                   spec$normalization_years)
  } else {
    100 * panel$investment_nominal / panel$gdp_nominal
  }

  key <- paste(panel$unit, panel$year)
  cov <- read_adh_covariates(units = units, years = years[years <= adh_covariate_end_year])
  panel[adh_columns] <- cov[match(key, paste(cov$unit, cov$year)), adh_columns]
  panel$gfcf_share <- inputs$share$gfcf_share[match(key, paste(inputs$share$unit, inputs$share$year))]
  rates <- inputs$rates
  panel$long_term_rate <- rates$long_term_rate[match(key, paste(rates$unit, rates$year))]
  panel$real_long_rate <- panel$long_term_rate - panel$infrate
  gdp <- inputs$gdp
  m <- match(key, paste(gdp$unit, gdp$year))
  panel$real_gdp_growth <- gdp$real_gdp_growth[m]
  panel$real_gdp_index <- if (index) {
    unit_log_index(gdp$real_gdp, gdp$unit, gdp$year, spec$normalization_years)[m]
  } else {
    NA_real_
  }

  # Arm-2 total GFCF (StaLa only, 01_ `multiout_reported_series`).
  if (spec$arm == "new_assets_branch" && index && "total_gfcf" %in% multiout_reported_series) {
    w <- inputs$gfcf_west10
    d <- levels[levels$outcome == "new_assets_total" & levels$unit != treated_unit, ]
    tg <- rbind(data.frame(unit = treated_unit, year = w$year, level_real = w$level_real),
                data.frame(unit = d$unit, year = d$year, level_real = d$level_real))
    tg <- tg[tg$year >= a$start_year, ]
    tg$index <- unit_log_index(tg$level_real, tg$unit, tg$year, spec$normalization_years)
    panel$total_gfcf <- tg$index[match(key, paste(tg$unit, tg$year))]
    assert_no_missing(panel, "total_gfcf", a$start_year:post_end_year, paste(label, "total_gfcf"))
  }

  rownames(panel) <- NULL
  assert_no_missing(panel, variable, a$start_year:post_end_year, label)
  attr(panel, "panel_id") <- spec$panel_id
  panel
}

#' Stop unless the panel covers every window a specification uses: the
#' outcome over the plot years, each Synth predictor over its window and the
#' multiple-outcome auxiliary series over the fit years
check_panel <- function(panel, spec) {
  label <- paste(spec$variant_id, "on", spec$panel_id)
  x <- panel[panel$outcome %in% spec$outcomes & panel$unit %in% c(spec$treated_unit, spec$donors), ]
  assert_no_missing(x, spec$outcome_definition$variable, spec$plot_years, label)
  y <- x[x$outcome == x$outcome[1L], ]
  extra <- setdiff(spec$outcomes, unique(panel$outcome))  # `total_gfcf`
  if (length(extra)) assert_no_missing(y, extra, spec$plot_years, label)
  aux <- spec$multiout$auxiliary_outcomes
  if (length(aux)) assert_no_missing(y, aux, spec$fit_years, label)
  for (s in spec$stages) {
    if (length(s$regular)) assert_no_missing(x, s$regular, s$predictor_years, label)
    for (sp in s$special) assert_no_missing(x, sp[[1L]], sp[[2L]], label)
  }
  invisible(TRUE)
}

#' Build, check and write the panel of every specification and in-time
#' placebo of both arms
#'
#' The robustness variants are built on `full_path` so that the panels exist
#' before the estimator selection; their panel does not depend on the candidate.
build_panels <- function() {
  specs <- unlist(lapply(names(arms), arm_specifications, base = "full_path"), recursive = FALSE)
  runs <- c(specs, lapply(specs, in_time_specification))
  ids <- vapply(runs, `[[`, "", "panel_id")
  rate_levels <- arm_levels("gfcf_total", "nominal_rate")
  inputs <- list(share = gfcf_share_covariate(rate_levels), rates = read_long_term_rates(),
                 gdp = read_real_gdp(),
                 gfcf_west10 = with(build_treated_series("real"),
                                    data.frame(year = year, level_real = value)[outcome == "gfcf_total", ]))
  for (id in unique(ids)) {
    users <- runs[ids == id]
    first <- users[[1L]]
    levels <- if (first$arm == "gfcf_total" && first$outcome_measure == "nominal_rate") {
      rate_levels
    } else {
      arm_levels(first$arm, first$outcome_measure)
    }
    panel <- build_panel(first, levels, inputs)
    for (s in users) check_panel(panel, s)
    write_rds_file(panel, do.call(prepared_path, as.list(c(prepared_root(), paste0(id, ".rds")))))
    message(sprintf("%s: %d rows", id, nrow(panel)))
  }
}

#' Read the prepared panel of a specification
load_panel <- function(spec) {
  path <- prepared_file(paste0(spec$panel_id, ".rds"))
  if (!file.exists(path)) stop("Missing prepared panel ", path, ". Run R/13_build_panel.R.", call. = FALSE)
  panel <- readRDS(path)
  if (!identical(attr(panel, "panel_id"), spec$panel_id)) {
    stop(spec$variant_id, ": panel is ", attr(panel, "panel_id"), ", expected ", spec$panel_id, ".",
         call. = FALSE)
  }
  panel
}

if (sys.nframe() == 0L) build_panels()
