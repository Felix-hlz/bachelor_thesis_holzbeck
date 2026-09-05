##########################################################################
# Exploratory SCM: reunification and total real West German investment
#
# Outcome: real gross fixed capital formation, indexed to 1989 = 100.
# Treated unit: the ten old West German Laender, excluding Berlin.
# Pre-period: 1970-1989; 1990 is a transition year; post: 1991-2008.
##########################################################################

rm(list = ls())

library(Synth)
library(readxl)

data_dir <- "C:/Users/felix/OneDrive/Studium/VWL/Semester 6/Bachelorarbeit - Geopolitical Risks/Investment Data"                 # change if necessary
results_dir <- "results_scm_real_investment"
dir.create(results_dir, showWarnings = FALSE)

one_file <- function(pattern) {
  x <- list.files(data_dir, pattern = pattern, full.names = TRUE)
  if (length(x) != 1L) stop("Expected exactly one file matching: ", pattern)
  x
}

oecd_file <- one_file("OECD SNA93.csv")
pre_file <- one_file("^vgrdl_r3b1_bs2006.*[.]xlsx$")
invest_file <- one_file("^vgrdl_r1b3_bs2010.*[.]xlsx$")

#donor_codes <- c(
#  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
#  "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA"
#)
#leave italy out:
donor_codes <- c(
  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "JPN",
  "NLD", "NZL", "NOR", "PRT", "ESP", "CHE", "GBR", "USA"
)
#leave switzerland out
donor_codes <- c(
  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "ITA", "JPN",
  "NLD", "NZL", "NOR", "PRT", "ESP", "GBR", "USA"
)
#leave  both switzerland and italy out
donor_codes <- c(
  "AUS", "AUT", "BEL", "DNK", "FRA", "GRC", "JPN",
  "NLD", "NZL", "NOR", "PRT", "ESP", "GBR", "USA"
)

pre_years <- 1970:1989
#post_years <- 1991:2008
#plot_years <- 1970:2008
post_years <- 1991:2003
plot_years <- min(pre_years):max(post_years)

##########################################################################
# 1. OECD donors: constant-price GFCF, normalized within country
##########################################################################

# Raw constant-price observations are in different national currencies.
# Normalizing every country to 1989 = 100 makes the real volume paths
# comparable while retaining total investment rather than I/GDP.
oecd <- read.csv(oecd_file, check.names = FALSE)
oecd <- oecd[oecd$MEASURE == "V" & oecd$TRANSACT == "P51", ]
oecd$year <- as.integer(oecd$TIME_PERIOD)
oecd$value <- as.numeric(oecd$OBS_VALUE)

if (anyDuplicated(oecd[c("LOCATION", "year")])) {
  stop("Duplicate OECD country-year observations found.")
}

donors <- oecd[
  oecd$LOCATION %in% donor_codes & oecd$year %in% plot_years,
  c("LOCATION", "Country", "year", "value")
]
base_values <- donors[donors$year == 1989, c("LOCATION", "value")]
names(base_values)[2] <- "value_1989"
donors <- merge(donors, base_values, by = "LOCATION", all.x = TRUE)
donors$real_investment_index <- 100 * donors$value / donors$value_1989

##########################################################################
# 2. Fixed-territory real West German investment, excluding Berlin
##########################################################################

# VGRdL publishes chain-volume indices rather than additive real levels.
# We anchor each of the ten West German Laender at its 1991 current-price
# GFCF and use its volume index to reconstruct an approximate real aggregate.
# This keeps the territory fixed and makes the pre/post splice equal in 1991.
read_numeric_block <- function(path, sheet, range) {
  z <- as.data.frame(read_excel(
    path, sheet = sheet, range = range, col_names = FALSE
  ))
  z[] <- lapply(z, function(v) suppressWarnings(as.numeric(v)))
  z[!is.na(z[[1]]), ]
}

# Pre index: 1991 = 100; post index: 2000 = 100; nominal 1991 anchors.
pre_index <- read_numeric_block(pre_file, "16.1", "A27:M49")
post_index <- read_numeric_block(invest_file, "5.", "A23:W41")
post_levels <- read_numeric_block(invest_file, "1.", "A3:W23")

# Check the historical source block
if (!identical(as.integer(pre_index[[1]]), 1970:1991)) {
  stop("Unexpected years in the pre-1991 VGRdL investment-index block.")
}

# Check whether the Excel data contain every requested post-treatment year
missing_post_years <- setdiff(
  post_years,
  as.integer(post_index[[1]])
)

if (length(missing_post_years) > 0L) {
  stop(
    "The following requested post-treatment years are unavailable: ",
    paste(missing_post_years, collapse = ", ")
  )
}

# Restrict the imported data to the selected post-treatment window
post_index <- post_index[
  match(post_years, as.integer(post_index[[1]])),
  ,
  drop = FALSE
]

if (!identical(as.integer(post_index[[1]]), as.integer(post_years))) {
  stop("The post-treatment VGRdL block was not subset correctly.")
}

# Matching state columns, excluding Berlin:
# BW, BY, HB, HH, HE, NI, NW, RP, SL, SH.
pre_state_cols <- c(2, 3, 5:12)
post_state_cols <- c(2, 3, 6:8, 10:13, 16)

anchor_1991 <- unlist(
  post_levels[post_levels[[1]] == 1991, post_state_cols],
  use.names = FALSE
)
post_index_1991 <- unlist(
  post_index[post_index[[1]] == 1991, post_state_cols],
  use.names = FALSE
)
if (length(anchor_1991) != 10L || anyNA(anchor_1991) ||
    length(post_index_1991) != 10L || anyNA(post_index_1991)) {
  stop("The 1991 West German state anchors could not be read.")
}

pre_matrix <- as.matrix(pre_index[, pre_state_cols])
post_matrix <- as.matrix(post_index[, post_state_cols])

west_pre <- data.frame(
  year = pre_index[[1]],
  real_investment_1991_eur = as.numeric((pre_matrix / 100) %*% anchor_1991)
)
west_post <- data.frame(
  year = post_index[[1]],
  real_investment_1991_eur = as.numeric(
    sweep(post_matrix, 2, post_index_1991, "/") %*% anchor_1991
  )
)

west <- rbind(
  west_pre[west_pre$year <= 1990, ],
  west_post[west_post$year >= 1991, ]
)
west$real_investment_index <-
  100 * west$real_investment_1991_eur /
  west$real_investment_1991_eur[west$year == 1989]
west$LOCATION <- "WEST"
west$Country <- "West Germany excl. Berlin"

if (nrow(west) != length(plot_years) || anyNA(west)) {
  stop("West German real-investment series was not constructed correctly.")
}

write.csv(
  west,
  file.path(results_dir, "west_real_investment_series.csv"),
  row.names = FALSE
)

##########################################################################
# 3. Main SCM
##########################################################################

donors <- donors[c("LOCATION", "Country", "year", "real_investment_index")]
panel <- rbind(donors, west[names(donors)])

unit_order <- c("WEST", donor_codes)
panel$unit_id <- match(panel$LOCATION, unit_order)
panel$name <- as.character(panel$Country)
panel$year <- as.numeric(panel$year)
panel$real_investment_index <- as.numeric(panel$real_investment_index)
panel <- panel[order(panel$unit_id, panel$year), ]

expected_n <- length(unit_order) * length(plot_years)
if (nrow(panel) != expected_n || anyNA(panel$real_investment_index)) {
  stop("The final SCM panel is not balanced over 1970-2003.")
}

lag_predictors <- lapply(
  pre_years,
  function(y) list("real_investment_index", y, "mean")
)

run_scm <- function(treated_id) {
  control_ids <- setdiff(seq_along(unit_order), treated_id)

  dp <- dataprep(
    foo = panel,
    predictors = NULL,
    special.predictors = lag_predictors,
    dependent = "real_investment_index",
    unit.variable = "unit_id",
    time.variable = "year",
    treatment.identifier = treated_id,
    controls.identifier = control_ids,
    time.predictors.prior = pre_years,
    time.optimize.ssr = pre_years,
    unit.names.variable = "name",
    time.plot = plot_years
  )

  # Correct for Synth's row standardization so each raw pre-year receives
  # equal importance in the pre-treatment MSPE.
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

main <- run_scm(1)

weights <- data.frame(
  unit_id = as.integer(colnames(main$dataprep$X0)),
  weight = as.numeric(main$synth$solution.w)
)
unit_lookup <- unique(panel[c("unit_id", "LOCATION", "name")])
weights <- merge(weights, unit_lookup, by = "unit_id", sort = FALSE)
weights <- weights[order(-weights$weight), c("LOCATION", "name", "weight")]

fit_summary <- data.frame(
  pre_rmspe = main$pre_rmspe,
  pre_rmspe_percent_of_pre_mean =
    100 * main$pre_rmspe /
    mean(main$fit$actual[main$fit$year %in% pre_years]),
  post_rmspe = main$post_rmspe,
  rmspe_ratio = main$rmspe_ratio,
  mean_post_gap_index_points =
    mean(main$fit$gap[main$fit$year %in% post_years]),
  #gap_2008_index_points = main$fit$gap[main$fit$year == 2008]
  gap_end_index_points = main$fit$gap[main$fit$year == max(post_years)])

write.csv(weights, file.path(results_dir, "donor_weights.csv"), row.names = FALSE)
write.csv(main$fit, file.path(results_dir, "yearly_paths_and_gap.csv"), row.names = FALSE)
write.csv(fit_summary, file.path(results_dir, "fit_summary.csv"), row.names = FALSE)

pdf(file.path(results_dir, "paths_and_gap.pdf"), width = 7, height = 7)
par(mfrow = c(2, 1), mar = c(3.5, 4.2, 2, 1))
plot(main$fit$year, main$fit$actual, type = "l", lwd = 2,
     xlab = "", ylab = "Real investment index (1989 = 100)")
lines(main$fit$year, main$fit$synthetic, lwd = 2, lty = 2)
abline(v = 1990.5, lty = 3)
legend("topleft", c("West Germany", "Synthetic West Germany"),
       lty = c(1, 2), lwd = 2, bty = "n")
plot(main$fit$year, main$fit$gap, type = "l", lwd = 2,
     xlab = "Year", ylab = "Gap (index points)")
abline(h = 0, lty = 3)
abline(v = 1990.5, lty = 3)
dev.off()

##########################################################################
# 4. Exploratory in-space placebos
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

placebos$adequate_pre_fit <- placebos$pre_rmspe <= 5 * main$pre_rmspe
kept <- placebos[placebos$adequate_pre_fit & !is.na(placebos$rmspe_ratio), ]
placebo_p <- mean(kept$rmspe_ratio >= main$rmspe_ratio)
placebos <- placebos[order(-placebos$rmspe_ratio), ]
write.csv(placebos, file.path(results_dir, "placebo_rmspe.csv"), row.names = FALSE)

cat("\nExploratory real-investment SCM results\n")
print(fit_summary, row.names = FALSE)
cat("\nPositive donor weights\n")
print(weights[weights$weight > 0.001, ], row.names = FALSE)
cat("\nPlacebo rank p-value (exploratory): ",
    round(placebo_p, 3), "\n", sep = "")
cat("\nFiles written to: ", normalizePath(results_dir), "\n", sep = "")


plot_scm_fit <- function(fit,
                         intervention_x = 1990.5,
                         treated_label = "West Germany",
                         synthetic_label = "Synthetic West Germany",
                         ylab = "Outcome") {
  
  required <- c("year", "actual", "synthetic")
  if (!all(required %in% names(fit))) {
    stop("fit must contain: year, actual, synthetic")
  }
  
  ylim <- range(c(fit$actual, fit$synthetic), na.rm = TRUE)
  
  plot(
    fit$year, fit$actual,
    type = "l", lwd = 2, lty = 1, col = "black",
    xlab = "Year", ylab = ylab, ylim = ylim
  )
  
  lines(
    fit$year, fit$synthetic,
    lwd = 2, lty = 2, col = "black"
  )
  
  abline(v = intervention_x, lty = 3, col = "grey40")
  
  legend(
    "topleft",
    legend = c(treated_label, synthetic_label),
    lty = c(1, 2), lwd = 2, col = "black",
    bty = "n"
  )
}



plot_scm_two_panel <- function(
    scm_result,
    intervention_x = 1990.5,
    treated_label = "West Germany",
    average_label = "OECD average",
    synthetic_label = "Synthetic West Germany",
    ylab = "Outcome"
) {
  
  fit <- scm_result$fit
  donor_outcomes <- scm_result$dataprep$Y0plot
  
  if (!all(c("year", "actual", "synthetic") %in% names(fit))) {
    stop("scm_result$fit must contain year, actual and synthetic.")
  }
  
  if (nrow(donor_outcomes) != nrow(fit)) {
    stop("The donor and fitted series have different lengths.")
  }
  
  # Equal weight 1/J for every donor country
  donor_average <- rowMeans(donor_outcomes, na.rm = TRUE)
  
  # Same axes in both panels
  ylim <- range(
    fit$actual,
    donor_average,
    fit$synthetic,
    na.rm = TRUE
  )
  
  old_par <- par(no.readonly = TRUE)
  on.exit(par(old_par))
  
  par(mfrow = c(1, 2), mar = c(4, 4.2, 2.5, 1))
  
  # Panel A: unweighted donor-pool average
  plot(
    fit$year, fit$actual,
    type = "l", lwd = 2, lty = 1, col = "black",
    xlab = "Year", ylab = ylab, ylim = ylim,
    main = "(a) Simple donor average"
  )
  lines(fit$year, donor_average, lwd = 2, lty = 2)
  abline(v = intervention_x, lty = 3, col = "grey40")
  legend(
    "topleft",
    legend = c(treated_label, average_label),
    lty = c(1, 2), lwd = 2, col = "black",
    bty = "n"
  )
  
  # Panel B: synthetic control
  plot(
    fit$year, fit$actual,
    type = "l", lwd = 2, lty = 1, col = "black",
    xlab = "Year", ylab = ylab, ylim = ylim,
    main = "(b) Synthetic control"
  )
  lines(fit$year, fit$synthetic, lwd = 2, lty = 2)
  abline(v = intervention_x, lty = 3, col = "grey40")
  legend(
    "topleft",
    legend = c(treated_label, synthetic_label),
    lty = c(1, 2), lwd = 2, col = "black",
    bty = "n"
  )
  
  invisible(
    transform(fit, simple_donor_average = donor_average)
  )
}


dev.new(width = 11, height = 5)

plot_scm_two_panel(
  main,
  ylab = "Real investment index (1989 = 100)"
)

dev.new(width = 11, height = 5)

plot_scm_two_panel(
  main,
  ylab = "Investment rate (%)"
)