# Reusable base-R plots for the provisional baseline synthetic-control analysis.
# Every function writes exactly one PDF and leaves estimation objects unchanged.

.open_scm_pdf <- function(file, width = 6.5, height = 5.2) {
  directory <- dirname(file)
  if (!dir.exists(directory)) {
    stop("Figure directory does not exist: ", directory, call. = FALSE)
  }
  grDevices::pdf(
    file = file,
    width = width,
    height = height,
    family = "serif",
    pointsize = 11
  )
}

.scm_plot_period_markers <- function(spec, include_link = FALSE) {
  graphics::abline(v = spec$anticipation_year, lty = "dashed", col = "grey45")
  graphics::abline(v = spec$treatment_year, lty = "dotted", col = "black")
  if (include_link) {
    graphics::abline(v = 1991, lty = "dotdash", col = "grey25")
  }
}

#' Plot all normalized real-GFCF paths
plot_scm_outcome_overview <- function(panel, file, spec) {
  .open_scm_pdf(file)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 4.5, 1.0, 1.0) + 0.1)

  units <- unique(panel$unit_code)
  treated <- spec$treated_unit_code
  donor_units <- setdiff(units, treated)
  outcome_range <- range(panel[[spec$outcome]], finite = TRUE)
  graphics::plot(
    NA,
    xlim = range(spec$plot_years),
    ylim = outcome_range,
    xlab = "Year",
    ylab = "Real GFCF index (1970-1988 mean = 100)",
    xaxs = "i",
    yaxs = "i"
  )
  for (unit in donor_units) {
    rows <- panel$unit_code == unit & panel$year %in% spec$plot_years
    graphics::lines(panel$year[rows], panel[[spec$outcome]][rows], col = "grey75")
  }
  treated_rows <- panel$unit_code == treated & panel$year %in% spec$plot_years
  graphics::lines(
    panel$year[treated_rows],
    panel[[spec$outcome]][treated_rows],
    col = "black",
    lwd = 2
  )
  .scm_plot_period_markers(spec)
  graphics::legend(
    "topleft",
    legend = c("West Germany", "Donor countries", "1989 diagnostic", "1990 intervention"),
    col = c("black", "grey75", "grey45", "black"),
    lty = c("solid", "solid", "dashed", "dotted"),
    lwd = c(2, 1, 1, 1),
    bty = "n",
    cex = 0.85
  )
  invisible(file)
}

#' Plot the treated series around the 1991 source link
plot_german_gfcf_link_diagnostic <- function(panel, file, spec) {
  .open_scm_pdf(file)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 4.5, 1.0, 1.0) + 0.1)

  rows <- panel$unit_code == spec$treated_unit_code & panel$year %in% 1987:1995
  data <- panel[rows, , drop = FALSE]
  graphics::plot(
    data$year,
    data[[spec$outcome]],
    type = "o",
    pch = 19,
    lwd = 2,
    xlab = "Year",
    ylab = "West German real GFCF index",
    xaxs = "i"
  )
  .scm_plot_period_markers(spec, include_link = TRUE)
  graphics::legend(
    "topleft",
    legend = c(
      "Observed linked series",
      "1989 diagnostic",
      "1990 intervention",
      "1991 source link"
    ),
    col = c("black", "grey45", "black", "grey25"),
    lty = c("solid", "dashed", "dotted", "dotdash"),
    lwd = c(2, 1, 1, 1),
    pch = c(19, NA, NA, NA),
    bty = "n",
    cex = 0.85
  )
  invisible(file)
}

#' Plot observed and synthetic West German paths
plot_scm_baseline_path <- function(model, file, spec) {
  .open_scm_pdf(file)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 4.5, 1.0, 1.0) + 0.1)

  path <- model$path
  y_limits <- range(c(path$observed, path$synthetic), finite = TRUE)
  graphics::plot(
    path$year,
    path$observed,
    type = "l",
    lwd = 2,
    col = "black",
    ylim = y_limits,
    xlab = "Year",
    ylab = "Real GFCF index (1970-1988 mean = 100)",
    xaxs = "i",
    yaxs = "i"
  )
  graphics::lines(path$year, path$synthetic, lwd = 2, lty = "dashed")
  .scm_plot_period_markers(spec)
  graphics::legend(
    "topleft",
    legend = c("West Germany", "Synthetic West Germany"),
    lty = c("solid", "dashed"),
    lwd = 2,
    col = "black",
    bty = "n"
  )
  invisible(file)
}

#' Plot the West German synthetic-control gap
plot_scm_baseline_gap <- function(model, file, spec) {
  .open_scm_pdf(file)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 4.5, 1.0, 1.0) + 0.1)

  path <- model$path
  y_limits <- range(c(path$gap, 0), finite = TRUE)
  graphics::plot(
    path$year,
    path$gap,
    type = "l",
    lwd = 2,
    col = "black",
    ylim = y_limits,
    xlab = "Year",
    ylab = "Gap in real GFCF index points",
    xaxs = "i",
    yaxs = "i"
  )
  graphics::abline(h = 0, lty = "dotted", col = "grey45")
  .scm_plot_period_markers(spec)
  invisible(file)
}

#' Plot treated and pre-fit-eligible in-space placebo gaps
plot_scm_placebo_gaps <- function(placebos, file, spec) {
  .open_scm_pdf(file)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 4.5, 1.0, 1.0) + 0.1)

  eligible_units <- placebos$summary$unit_code[placebos$summary$pre_fit_eligible]
  eligible_donors <- setdiff(eligible_units, spec$treated_unit_code)
  values <- unlist(placebos$gaps[c(spec$treated_unit_code, eligible_donors)])
  y_limits <- range(c(values, 0), finite = TRUE)
  graphics::plot(
    NA,
    xlim = range(spec$plot_years),
    ylim = y_limits,
    xlab = "Year",
    ylab = "Gap in real GFCF index points",
    xaxs = "i",
    yaxs = "i"
  )
  for (unit in eligible_donors) {
    graphics::lines(
      placebos$gaps$year,
      placebos$gaps[[unit]],
      col = "grey70"
    )
  }
  graphics::lines(
    placebos$gaps$year,
    placebos$gaps[[spec$treated_unit_code]],
    col = "black",
    lwd = 2
  )
  graphics::abline(h = 0, lty = "dotted", col = "grey45")
  .scm_plot_period_markers(spec)
  graphics::legend(
    "topleft",
    legend = c(
      "West Germany",
      paste0("Placebos with pre-RMSPE <= ", spec$placebo_pre_rmspe_multiplier, " x treated")
    ),
    col = c("black", "grey70"),
    lty = "solid",
    lwd = c(2, 1),
    bty = "n",
    cex = 0.82
  )
  invisible(file)
}

#' Plot post/pre RMSPE ratios for all units
plot_scm_rmspe_ratios <- function(placebos, file, spec) {
  .open_scm_pdf(file, width = 7.3, height = 6.2)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 8.0, 1.0, 1.0) + 0.1)

  data <- placebos$summary[order(placebos$summary$post_pre_rmspe_ratio), , drop = FALSE]
  colors <- ifelse(
    data$unit_code == spec$treated_unit_code,
    "black",
    ifelse(data$pre_fit_eligible, "grey45", "grey85")
  )
  graphics::barplot(
    height = data$post_pre_rmspe_ratio,
    names.arg = data$country_name,
    horiz = TRUE,
    las = 1,
    col = colors,
    border = NA,
    xlab = "Post-period RMSPE / pre-period RMSPE"
  )
  graphics::legend(
    "bottomright",
    legend = c("West Germany", "Eligible placebo", "Excluded by pre-fit rule"),
    fill = c("black", "grey45", "grey85"),
    border = NA,
    bty = "n",
    cex = 0.82
  )
  invisible(file)
}

#' Plot leave-one-positive-weight-donor-out paths
plot_scm_leave_one_out <- function(leave_one_out, file, spec) {
  .open_scm_pdf(file)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mar = c(4.2, 4.5, 1.0, 1.0) + 0.1)

  paths <- leave_one_out$paths
  synthetic_columns <- setdiff(names(paths), c("year", "observed"))
  y_limits <- range(paths[c("observed", synthetic_columns)], finite = TRUE)
  graphics::plot(
    paths$year,
    paths$observed,
    type = "l",
    lwd = 2,
    col = "black",
    ylim = y_limits,
    xlab = "Year",
    ylab = "Real GFCF index (1970-1988 mean = 100)",
    xaxs = "i",
    yaxs = "i"
  )
  leave_out_columns <- setdiff(synthetic_columns, "baseline_synthetic")
  for (column in leave_out_columns) {
    graphics::lines(paths$year, paths[[column]], col = "grey70")
  }
  graphics::lines(
    paths$year,
    paths$baseline_synthetic,
    lwd = 2,
    lty = "dashed",
    col = "black"
  )
  graphics::lines(paths$year, paths$observed, lwd = 2, col = "black")
  .scm_plot_period_markers(spec)
  graphics::legend(
    "topleft",
    legend = c(
      "West Germany",
      "Baseline synthetic control",
      "Leave-one-positive-weight-donor-out"
    ),
    col = c("black", "black", "grey70"),
    lty = c("solid", "dashed", "solid"),
    lwd = c(2, 2, 1),
    bty = "n",
    cex = 0.82
  )
  invisible(file)
}
