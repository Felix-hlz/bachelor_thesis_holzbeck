##########################################################################
# Exploratory SCM trial: German reunification and West German investment
#
# Simplified from Abadie, Diamond & Hainmueller's replication structure.
# Outcome: gross fixed capital formation / GDP, in percent.
# Treated unit: the ten old West German Laender, excluding Berlin.
# Pre-period: 1970-1989; 1990 is treated as a transition year;
# post-period: 1991-2008.
##########################################################################

rm(list = ls())

library(Synth)
library(readxl)

# Put this script one level above the uploaded files, or change data_dir.
data_dir <- "C:/Users/felix/OneDrive/Studium/VWL/Semester 6/Bachelorarbeit - Geopolitical Risks/Investment Data"                 # change if necessary
results_dir <- "results_scm_trial"
dir.create(results_dir, showWarnings = FALSE)

one_file <- function(pattern) {
  x <- list.files(data_dir, pattern = pattern, full.names = TRUE)
  if (length(x) != 1L) stop("Expected exactly one file matching: ", pattern)
  x
}

oecd_file <- one_file("OECD SNA93.csv")
pre_file   <- one_file("^vgrdl_r3b1_bs2006.*[.]xlsx$")
gdp_file   <- one_file("^vgrdl_r1b1_bs2010.*[.]xlsx$")
invest_file <- one_file("^vgrdl_r1b3_bs2010.*[.]xlsx$")

##########################################################################
# 1. OECD donor outcomes: 100 * current-price GFCF / current-price GDP
##########################################################################

oecd <- read.csv(oecd_file, check.names = FALSE)
oecd <- oecd[oecd$MEASURE == "C" &
             oecd$TRANSACT %in% c("B1_GE", "P51"), ]

oecd$year <- as.integer(oecd$TIME_PERIOD)
oecd$value <- as.numeric(oecd$OBS_VALUE)

if (anyDuplicated(oecd[c("LOCATION", "TRANSACT", "year")])) {
  stop("Duplicate OECD country-transaction-year observations found.")
}

oecd_wide <- reshape(
  oecd[c("LOCATION", "Country", "year", "TRANSACT", "value")],
  idvar = c("LOCATION", "Country", "year"),
  timevar = "TRANSACT",
  direction = "wide"
)

oecd_wide$investment_rate <-
  100 * oecd_wide$value.P51 / oecd_wide$value.B1_GE

# Original Abadie et al. donor pool. Austria can later be removed as a
# spillover robustness check. For a broader trial, add CAN, FIN, IRL and SWE.
donor_codes <- c(
  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
  "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA"
)

##########################################################################
# 2. Fixed-territory West Germany, excluding Berlin
##########################################################################

# Read one level block from the VGRdL workbooks. In the pre-1991 files,
# West Germany excluding Berlin = "Frueheres Bundesgebiet" - Berlin-West.
read_block <- function(path, sheet, range, total_col, subtract_col = NULL) {
  z <- read_excel(path, sheet = sheet, range = range)
  out <- data.frame(
    year = suppressWarnings(as.integer(z[[1]])),
    value = suppressWarnings(as.numeric(z[[total_col]]))
  )
  if (!is.null(subtract_col)) {
    out$value <- out$value - suppressWarnings(as.numeric(z[[subtract_col]]))
  }
  out <- out[!is.na(out$year), ]
  if (anyDuplicated(out$year)) stop("Duplicate VGRdL years in ", sheet)
  out
}

pre_gdp <- read_block(
  pre_file, "1.1", "A3:M27", total_col = 13, subtract_col = 4
)
pre_gfcf <- read_block(
  pre_file, "15.1", "A3:M27", total_col = 13, subtract_col = 4
)
post_gdp <- read_block(
  gdp_file, "1.1", "A3:W25", total_col = 20
)
post_gfcf <- read_block(
  invest_file, "1.", "A3:W23", total_col = 20
)

pre <- merge(pre_gdp, pre_gfcf, by = "year",
             suffixes = c("_gdp", "_gfcf"))
post <- merge(post_gdp, post_gfcf, by = "year",
              suffixes = c("_gdp", "_gfcf"))

pre$investment_rate <- 100 * pre$value_gfcf / pre$value_gdp
post$investment_rate <- 100 * post$value_gfcf / post$value_gdp

# The two VGRdL vintages overlap in 1991. Rescale the old series by their
# 1991 ratio to remove the approximately 0.45 percentage-point definition
# break before joining the 1970-1990 and 1991-2008 segments.
bridge_factor <-
  post$investment_rate[post$year == 1991] /
  pre$investment_rate[pre$year == 1991]

west <- rbind(
  transform(pre[pre$year <= 1990, c("year", "investment_rate")],
            investment_rate = investment_rate * bridge_factor),
  post[post$year >= 1991, c("year", "investment_rate")]
)
west$LOCATION <- "WEST"
west$Country <- "West Germany excl. Berlin"

##########################################################################
# 3. SCM: equal importance for every pre-treatment outcome year
##########################################################################

pre_years <- 1970:1989
post_years <- 1991:2008
plot_years <- 1970:2008

donors <- oecd_wide[
  oecd_wide$LOCATION %in% donor_codes & oecd_wide$year %in% plot_years,
  c("LOCATION", "Country", "year", "investment_rate")
]
panel <- rbind(donors, west[west$year %in% plot_years, names(donors)])

unit_order <- c("WEST", donor_codes)
panel$unit_id <- match(panel$LOCATION, unit_order)
panel$name <- as.character(panel$Country)
panel$year <- as.numeric(panel$year)
panel$investment_rate <- as.numeric(panel$investment_rate)
panel <- panel[order(panel$unit_id, panel$year), ]

expected_n <- length(unit_order) * length(plot_years)
if (nrow(panel) != expected_n || anyNA(panel$investment_rate)) {
  stop("The final SCM panel is not balanced over 1970-2008.")
}

lag_predictors <- lapply(
  pre_years,
  function(y) list("investment_rate", y, "mean")
)

run_scm <- function(treated_id) {
  control_ids <- setdiff(seq_along(unit_order), treated_id)

  dp <- dataprep(
    foo = panel,
    predictors = NULL,
    special.predictors = lag_predictors,
    dependent = "investment_rate",
    unit.variable = "unit_id",
    time.variable = "year",
    treatment.identifier = treated_id,
    controls.identifier = control_ids,
    time.predictors.prior = pre_years,
    time.optimize.ssr = pre_years,
    unit.names.variable = "name",
    time.plot = plot_years
  )

  # Synth standardizes predictor rows. Weighting by their squared SD therefore
  # gives each raw pre-treatment year equal importance and directly minimizes
  # the pre-period outcome MSPE (no full nested predictor search needed).
  predictor_sd <- apply(cbind(dp$X0, dp$X1), 1, sd)
  so <- synth(
    data.prep.obj = dp,
    custom.v = predictor_sd^2,
    Sigf.ipop = 7
  )

  actual <- as.numeric(dp$Y1plot)
  synthetic <- as.numeric(dp$Y0plot %*% so$solution.w)
  fit <- data.frame(
    year = plot_years,
    actual = actual,
    synthetic = synthetic,
    gap = actual - synthetic
  )

  pre_rmspe <- sqrt(mean(fit$gap[fit$year %in% pre_years]^2))
  post_rmspe <- sqrt(mean(fit$gap[fit$year %in% post_years]^2))

  list(
    dataprep = dp,
    synth = so,
    fit = fit,
    pre_rmspe = pre_rmspe,
    post_rmspe = post_rmspe,
    rmspe_ratio = post_rmspe / pre_rmspe
  )
}

main <- run_scm(treated_id = 1)

weights <- data.frame(
  unit_id = as.integer(colnames(main$dataprep$X0)),
  weight = as.numeric(main$synth$solution.w)
)
unit_lookup <- unique(panel[c("unit_id", "LOCATION", "name")])
weights <- merge(weights, unit_lookup, by = "unit_id", sort = FALSE)
weights <- weights[order(-weights$weight), c("LOCATION", "name", "weight")]

fit_summary <- data.frame(
  bridge_factor = bridge_factor,
  pre_rmspe = main$pre_rmspe,
  pre_rmspe_percent_of_pre_mean =
    100 * main$pre_rmspe /
    mean(main$fit$actual[main$fit$year %in% pre_years]),
  post_rmspe = main$post_rmspe,
  rmspe_ratio = main$rmspe_ratio,
  mean_post_gap_percentage_points =
    mean(main$fit$gap[main$fit$year %in% post_years])
)

write.csv(weights, file.path(results_dir, "donor_weights.csv"), row.names = FALSE)
write.csv(main$fit, file.path(results_dir, "yearly_paths_and_gap.csv"), row.names = FALSE)
write.csv(fit_summary, file.path(results_dir, "fit_summary.csv"), row.names = FALSE)

pdf(file.path(results_dir, "paths_and_gap.pdf"), width = 7, height = 7)
par(mfrow = c(2, 1), mar = c(3.5, 4.2, 2, 1))
plot(main$fit$year, main$fit$actual, type = "l", lwd = 2,
     xlab = "", ylab = "Investment rate (%)")
lines(main$fit$year, main$fit$synthetic, lwd = 2, lty = 2)
abline(v = 1990.5, lty = 3)
legend("topright", c("West Germany", "Synthetic West Germany"),
       lty = c(1, 2), lwd = 2, bty = "n")
plot(main$fit$year, main$fit$gap, type = "l", lwd = 2,
     xlab = "Year", ylab = "Gap (percentage points)")
abline(h = 0, lty = 3)
abline(v = 1990.5, lty = 3)
dev.off()

##########################################################################
# 4. Small exploratory placebo check (not full inference)
##########################################################################

placebos <- do.call(rbind, lapply(seq_along(unit_order), function(i) {
  ans <- try(run_scm(i), silent = TRUE)
  if (inherits(ans, "try-error")) {
    return(data.frame(unit = unit_order[i], pre_rmspe = NA,
                      post_rmspe = NA, rmspe_ratio = NA))
  }
  data.frame(
    unit = unit_order[i],
    pre_rmspe = ans$pre_rmspe,
    post_rmspe = ans$post_rmspe,
    rmspe_ratio = ans$rmspe_ratio
  )
}))

# Standard exploratory filter: discard placebos whose pre-fit is more than
# five times worse than West Germany's pre-fit.
placebos$adequate_pre_fit <- placebos$pre_rmspe <= 5 * main$pre_rmspe
kept <- placebos[placebos$adequate_pre_fit & !is.na(placebos$rmspe_ratio), ]
placebo_p <- mean(kept$rmspe_ratio >= main$rmspe_ratio)
placebos <- placebos[order(-placebos$rmspe_ratio), ]
write.csv(placebos, file.path(results_dir, "placebo_rmspe.csv"), row.names = FALSE)

cat("\nExploratory SCM results\n")
print(fit_summary, row.names = FALSE)
cat("\nPositive donor weights\n")
print(weights[weights$weight > 0.001, ], row.names = FALSE)
cat("\nPlacebo rank p-value (RMSPE ratio; exploratory): ",
    round(placebo_p, 3), "\n", sep = "")
cat("\nFiles written to: ", normalizePath(results_dir), "\n", sep = "")
