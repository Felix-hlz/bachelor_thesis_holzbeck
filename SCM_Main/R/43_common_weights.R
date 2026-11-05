# Arm 2: the branches with the total's weights (Born, Müller, Schularick and
# Sedláček 2019, `SCM_Unmatched_Components.m`, their Figure 7; design fixed
# on 2026-09-30, README §2.3; implemented as a simple script on 2026-10-06,
# user decision). Not a registry variant.
#
#   1. weights: the arm-2 headline's W for total new assets
#      (Output/new_assets_branch/<selected>/weights.csv), not re-estimated;
#   2. each branch's synthetic index = sum_j w_j x donor j's branch index
#      (own base 1976-1978), from the headline's prepared panel;
#   3. shift: each branch's synthetic path moves by its mean 1976-1988 gap, so
#      the mean pre-treatment gap is zero (W does not match the branches; a
#      constant level difference would otherwise appear as a lasting gap;
#      trend differences are not removed);
#   4. aggregation, as in Born et al. (`SCM_Unmatched_Components.m`, l. 170-172;
#      paper fn. 18; since 2026-10-24): components-based total = sum_b s_b x
#      the UNSHIFTED branch synthetic, with fixed shares s_b (here West10's
#      1976-1978 branch shares at 1995 prices; Born et al.: average GDP
#      shares), then shifted as a whole by its mean 1976-1988 gap against
#      West10's total. It is shown next to the headline's direct synthetic
#      total. Contributions to the total gap: s_b x mean post gap of the
#      shifted branch b.
#      - Log scale (01_ `index_scale`, since 2026-10-24): the shares weight
#        log series, as in Born et al. This is a first-order (log-linear)
#        approximation of the adding-up of levels, exact only for small
#        deviations from the base and constant shares. The contributions then
#        do not add up exactly to the components-based gap; the difference
#        (`aggregation_residual`) is West10's total minus its share-weighted
#        log branches, de-meaned over 1976-1988 and averaged over 1989-2002
#        (the synthetic side cancels).
#      - Level scale (until 2026-10-24): West10's total index equals its
#        share-weighted branch indices (StaLa 1995 prices are additive), so
#        the procedure equals summing the shifted branch synthetics and the
#        total gap splits exactly into the contributions (residual 0). The
#        fixed shares then weight indices with the same 1976-1978 base, so
#        s_b x I_b,t = 100 L_b,t / mean(L_total, 1976-1978): adding up levels,
#        with each branch's effective weight in year t its year-t share;
#   5. no inference; a band of +-1 SD of each series' pre-treatment gap, as in
#      Born et al.
# Revision-2005 run (SCM_TREATED_VINTAGE=rev2005, since 2026-11-04): the
# chain-linked branches do not add up, so the shares are West10's 1976-1978
# branch shares at current prices, the level-scale identities above do not
# hold, and the summary reports the largest gap between West10's total index
# and its share-weighted branch indices (`composition_gap_max`).
#
# Outputs (Output/new_assets_branch/common_weights/):
#   common_weights_paths.csv    year, series, treated, synthetic (unshifted
#                               and shifted), gaps, band
#   common_weights_summary.csv  one row per series: gap unit, share, shift,
#                               pre-RMSPE, band, mean post gap 1989-2002,
#                               contribution to the total gap, aggregation
#                               residual (components row), years outside the band
#   common_weights_weights.csv  the weights used
#   Figures/common_weights.{png,pdf}
#   input_manifest.csv, session_info.txt   run record
# Run from the repository root (after run_headline.R; a few seconds):
#   Rscript SCM_Main/R/43_common_weights.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R")) {
    source_module(f)
  }
}
if (!exists("load_panel")) stop("Source R/00_setup.R, 01_ and 13_ before R/43_common_weights.R.", call. = FALSE)

common_weights_branches <- c("agriculture", "producing_industry", "services")

#' Branch synthetics with the total's weights, shifted and aggregated
run_common_weights <- function(arm = "new_assets_branch") {
  spec <- variant_specification(arm, selected_variants()[[arm]])
  total <- "new_assets_total"
  dir <- file.path(scm_root, "Output", spec$output_dir)
  w <- utils::read.csv(file.path(dir, "weights.csv"))
  w <- w[w$outcome == total, c("unit", "weight")]
  if (!setequal(w$unit, spec$donors) || abs(sum(w$weight) - 1) > 1e-6) {
    stop("weights.csv: the total's weights must cover the donors and sum to 1.", call. = FALSE)
  }
  panel <- load_panel(spec)
  y <- spec$outcome_definition$variable
  years <- spec$plot_years
  pre <- spec$fit_years
  post <- spec$post_years
  series_of <- function(o, unit) {
    x <- panel[panel$outcome == o & panel$unit == unit, ]
    x[[y]][match(years, x$year)]
  }
  synthetic_of <- function(o) {
    as.numeric(sapply(w$unit, series_of, o = o) %*% w$weight)
  }
  # Check: the weights reproduce the headline's direct synthetic total.
  p <- utils::read.csv(file.path(dir, "paths.csv"))
  p <- p[p$outcome == total & p$run == "main", ]
  direct <- p$synthetic[match(years, p$year)]
  if (max(abs(synthetic_of(total) - direct)) > 1e-6) {
    stop("The saved weights do not reproduce the headline's synthetic total.", call. = FALSE)
  }

  base <- years %in% spec$normalization_years
  scale <- spec$outcome_definition$scale
  to_index <- function(x) if (scale == "log") index_from_log(x) else x
  treated_total <- series_of(total, spec$treated_unit)
  composition_gap <- NA_real_
  if (treated_vintage == "rev2005") {
    # Revision-2005 run (since 2026-11-04): chain-linked volumes do not add up,
    # so the shares are West10's 1976-1978 branch shares at current prices
    # (10_ `build_treated_series("nominal")`), the base period's own prices.
    # The two additivity checks of the default run do not hold by
    # construction; the gap between West10's total index and its share-weighted
    # branch indices is reported instead (`composition_gap_max`).
    nominal <- build_treated_series("nominal")
    nominal_level <- function(o) {
      x <- nominal[nominal$outcome == o, ]
      x$value[match(years, x$year)]
    }
    shares <- vapply(common_weights_branches, function(b) mean(nominal_level(b)[base]), numeric(1L))
    if (abs(sum(shares) - mean(nominal_level(total)[base])) > 1e-6 * sum(shares)) {
      stop("West10's nominal branches do not add up to the total.", call. = FALSE)
    }
    shares <- shares / sum(shares)
    composed <- Reduce(`+`, Map(function(b, s) s * to_index(series_of(b, spec$treated_unit)),
                                common_weights_branches, shares))
    composition_gap <- max(abs(composed - to_index(treated_total)))
  } else {
    # West10's 1976-1978 branch shares at 1995 prices; the branches add up to
    # the total, and the share-weighted branch indices give the total index.
    level <- function(o) {
      x <- panel[panel$outcome == o & panel$unit == spec$treated_unit, ]
      x$level_real[match(years, x$year)]
    }
    shares <- vapply(common_weights_branches, function(b) mean(level(b)[base]), numeric(1L))
    if (max(abs(Reduce(`+`, lapply(common_weights_branches, level)) - level(total)), na.rm = TRUE) >
        1e-6 * max(level(total), na.rm = TRUE)) {
      stop("West10's branch levels do not add up to the total.", call. = FALSE)
    }
    shares <- shares / sum(shares)
    # Data check on the index itself (exact under both scales): West10's total
    # index is its share-weighted branch index.
    composed <- Reduce(`+`, Map(function(b, s) s * to_index(series_of(b, spec$treated_unit)),
                                common_weights_branches, shares))
    if (max(abs(composed - to_index(treated_total))) > 1e-9) {
      stop("West10's total index is not the share-weighted branch index.", call. = FALSE)
    }
  }

  in_pre <- years %in% pre
  in_post <- years %in% post
  rows <- lapply(common_weights_branches, function(b) {
    treated <- series_of(b, spec$treated_unit)
    synthetic <- synthetic_of(b)
    shift <- mean((treated - synthetic)[in_pre])
    data.frame(series = b, year = years, treated = treated, synthetic = synthetic,
               synthetic_shifted = synthetic + shift, gap = treated - synthetic,
               gap_shifted = treated - synthetic - shift, shift = shift)
  })
  names(rows) <- common_weights_branches
  # Born et al.: fixed-share sum of the unshifted component synthetics, then
  # one shift that matches West10's total over the pre-period (header, step 4).
  comp_synthetic <- Reduce(`+`, Map(function(r, s) s * r$synthetic, rows, shares))
  comp_shift <- mean((treated_total - comp_synthetic)[in_pre])
  rows$components_total <- data.frame(
    series = "components_total", year = years, treated = treated_total,
    synthetic = comp_synthetic, synthetic_shifted = comp_synthetic + comp_shift,
    gap = treated_total - comp_synthetic, gap_shifted = treated_total - comp_synthetic - comp_shift,
    shift = comp_shift)
  rows$direct_total <- data.frame(
    series = "direct_total (headline)", year = years, treated = treated_total,
    synthetic = direct, synthetic_shifted = direct, gap = treated_total - direct,
    gap_shifted = treated_total - direct, shift = 0)
  paths <- do.call(rbind, lapply(rows, function(r) {
    r$band_sd <- stats::sd(r$gap_shifted[in_pre])
    r$period <- ifelse(r$year %in% post, "post", ifelse(r$year %in% pre, "pre", "other"))
    r
  }))
  rownames(paths) <- NULL

  summary <- do.call(rbind, lapply(rows, function(r) {
    b <- r$series[1L]
    share <- if (b %in% common_weights_branches) shares[[b]] else NA_real_
    sd_pre <- stats::sd(r$gap_shifted[in_pre])
    data.frame(
      series = b, gap_unit = gap_unit(spec), share_1976_1978 = share, shift = r$shift[1L],
      rmspe_pre_unshifted = rmspe(r$gap[in_pre]), rmspe_pre = rmspe(r$gap_shifted[in_pre]),
      band_sd = sd_pre,
      mean_post_gap = mean(r$gap_shifted[in_post]),
      mean_post_gap_pct_of_synthetic = mean(relative_gap_percent(
        r$gap_shifted[in_post], r$synthetic_shifted[in_post], scale)),
      contribution_to_total_gap = if (is.na(share)) NA_real_ else share * mean(r$gap_shifted[in_post]),
      aggregation_residual = NA_real_,
      post_years_outside_band = sum(abs(r$gap_shifted[in_post]) > sd_pre)
    )
  }))
  rownames(summary) <- NULL
  if (treated_vintage == "rev2005") {
    # Revision-2005 run only (the default table keeps its columns): the largest
    # gap between West10's total index and its share-weighted branch indices.
    summary$composition_gap_max <- NA_real_
    summary$composition_gap_max[summary$series == "components_total"] <- composition_gap
  }
  # The contributions add up to the components-based total's mean post gap
  # exactly on the level scale and approximately on the log scale (header,
  # step 4); the difference is reported on the components row.
  comp_row <- summary$series == "components_total"
  residual <- summary$mean_post_gap[comp_row] - sum(summary$contribution_to_total_gap, na.rm = TRUE)
  summary$aggregation_residual[comp_row] <- residual
  if (scale == "level" && abs(residual) > 1e-9) {
    stop("Branch contributions do not add up to the components-based total gap.", call. = FALSE)
  }
  # Check of the residual's source: West10's total minus its share-weighted
  # branches on the analysis scale, de-meaned over the pre-period, averaged
  # over the post-period (0 on the level scale).
  d <- treated_total - Reduce(`+`, Map(function(b, s) s * series_of(b, spec$treated_unit),
                                       common_weights_branches, shares))
  if (abs(residual - (mean(d[in_post]) - mean(d[in_pre]))) > 1e-9) {
    stop("The aggregation residual is not West10's de-meaned aggregation error.", call. = FALSE)
  }
  list(paths = paths, summary = summary, weights = w, spec = spec)
}

#' West10 and its synthetic with the +-1 SD band around the synthetic, as in
#' Born et al.'s Figure 7 (their band wraps the doppelganger line); the total
#' panel shows the direct (headline) synthetic with its band and the
#' components-based synthetic as a further line
draw_common_weights <- function(paths, spec) {
  old <- graphics::par(mfrow = c(2L, 2L), mar = c(4, 4, 3, 1), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  panels <- list(agriculture = "agriculture", "producing industry" = "producing_industry",
                 services = "services", total = "direct_total (headline)")
  for (title in names(panels)) {
    x <- paths[paths$series == panels[[title]], ]
    comp <- if (title == "total") paths[paths$series == "components_total", ]
    lo <- x$synthetic_shifted - x$band_sd
    hi <- x$synthetic_shifted + x$band_sd
    graphics::plot(NA, xlim = range(x$year),
                   ylim = range(c(lo, hi, x$treated, comp$synthetic_shifted)),
                   xlab = "", main = title,
                   ylab = if (spec$outcome_definition$scale == "log") {
                     "log points, 100 x ln(index / 100), 1976-1978 = 100"
                   } else {
                     "index (1976-1978 = 100)"
                   })
    graphics::polygon(c(x$year, rev(x$year)), c(hi, rev(lo)), col = "grey85", border = NA)
    graphics::abline(v = spec$treatment_year - 0.5, lty = 3)
    graphics::lines(x$year, x$treated, lwd = 1.8)
    graphics::lines(x$year, x$synthetic_shifted, lty = 2, lwd = 1.8)
    if (!is.null(comp)) graphics::lines(comp$year, comp$synthetic_shifted, lty = 4, lwd = 1.8)
    labels <- c("West10", if (title == "total") "synthetic (headline, direct)" else
      "synthetic (total's weights, shifted)", if (!is.null(comp)) "components-based synthetic")
    # Agriculture peaks at the start, so its legend goes to the bottom left.
    graphics::legend(if (title == "agriculture") "bottomleft" else "topleft", labels,
                     lty = c(1, 2, if (!is.null(comp)) 4), lwd = 1.8, cex = 0.7, bg = "white")
  }
  graphics::mtext(sprintf(paste("Arm 2: branches with the total's weights (%s), shifted by the mean",
                                "1976-1988 gap; band: synthetic +-1 SD of the pre-period gap"),
                          spec$variant_id), outer = TRUE, cex = 0.75)
}

if (sys.nframe() == 0L) {
  res <- run_common_weights()
  rel <- file.path("Output", dirname(res$spec$output_dir), "common_weights")
  assert_outputs_writable(rel)
  dir <- file.path(scm_root, rel)
  write_csv_file(res$paths, file.path(dir, "common_weights_paths.csv"))
  write_csv_file(res$summary, file.path(dir, "common_weights_summary.csv"))
  write_csv_file(res$weights, file.path(dir, "common_weights_weights.csv"))
  files <- file.path(dir, "Figures", paste0("common_weights", c(".png", ".pdf")))
  for (f in files) assert_writable_target(f)
  dir.create(file.path(dir, "Figures"), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(files[1], width = 10, height = 7, units = "in", res = 200)
  tryCatch(draw_common_weights(res$paths, res$spec), finally = grDevices::dev.off())
  grDevices::pdf(files[2], width = 10, height = 7)
  tryCatch(draw_common_weights(res$paths, res$spec), finally = grDevices::dev.off())
  write_run_record(dir)
  print(res$summary, digits = 4, row.names = FALSE)
}
