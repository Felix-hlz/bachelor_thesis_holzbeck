##########################################################################
# Thesis figures and tables (DOCUMENTATION.md §5), rebuilt from saved
# outputs and, for the covariates of the concatenated weights in
# `tab_balance_a2`, the prepared panel; nothing is estimated here.
#
# - The ADH (2010, 2015) set for the selected design of each arm, the arm-2
#   concatenated multiple-outcome design (`_a2_mo`) and the arm-1 3-block
#   complement (`_a1_blocks3`): paths with the donor mean or the headline's
#   synthetic control as reference, in-space placebo gaps (also divided by
#   each unit's pre-period RMSPE, after Born et al. 2019), post/pre RMSPE
#   ratios, backdating with the in-time placebo (48_; arm 1 only, arm 2 in
#   `fig_backdate_mo` and `fig_backdate_main`), leave-one-out, donor
#   weights and predictor balance.
# - Extensions: estimator selection, the arm-2 estimator comparison, the
#   arm-2 donor checks, the conformal table (41_), the 3-block V search, the
#   arm-1 rate, the spillover check (`fig_spill_*`), the multiple-outcome
#   weights, low-rank diagnostic and leave-one-outcome-out fit (45_), and
#   the StaLa-only seam and concept-drift figures (14_).
# - Revision-2005 run only: `tab_windows` (results over 1989-2006, 1989-2002
#   and 2003-2006; the shorter window reuses the saved placebo paths, since
#   the weights depend on the fit years only), the overview figures and the
#   robustness table (`fig_overview_a1` and `tab_robustness` also read the
#   StaLa run's arm-1 fits).
# Style: ggplot2, 14.5 cm wide (the thesis text width), Times-like serif,
# black and grey with one muted accent for synthetic controls; PDF via
# cairo_pdf and PNG at 300 dpi. Tables are bodies of the thesis template's
# tabularray `booktabs` environment; captions and notes belong in main.tex.
# Every run folder read is checked against the current specification (01_
# `check_saved_specification()`).
#
# Outputs (Output/[vintage_rev2005/]thesis/): figures/<id>.pdf and .png,
# tables/<id>.tex and .csv, and the run record.
# Run from the repository root after the other steps: Rscript SCM_Main/R/40_outputs.R
##########################################################################

if (sys.nframe() == 0L) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_modules("01_specifications.R")
}
# permutation_ratios() and permutation_test() of 30_ (also for the shorter window).
if (!exists("permutation_ratios")) source_modules("30_inference.R")
# synth_dataprep() of 20_ (donor covariates of the concatenated weights).
if (!exists("synth_dataprep")) source_modules("20_est_synth.R")

# ---------------------------------------------------------------------------
# Settings and labels
# ---------------------------------------------------------------------------

thesis_rel <- output_rel("thesis")
thesis_dir <- file.path(scm_root, thesis_rel)

# Post-period and shorter window (Revision 2005 only) as written in tables.
post_dash <- post_period_label("–")
gap_col <- mean_gap_column()
has_sub_window <- length(sub_period_years()) > 0L
sub_suffix <- if (has_sub_window) paste0("_", sub_period_label("_")) else ""
# StaLa-only items (seam and concept-drift figures; 14_).
stala_items <- treated_vintage == "stala"
# Arm-1 wording: West10's arm 1 is GFCF (StaLa) or total new fixed assets
# (Revision 2005; 01_ `arm1_treated_concept`).
a1_text <- function(default, rev2005) if (treated_vintage == "rev2005") rev2005 else default

figure_width_cm <- 14.5
font_family <- "serif"
base_size <- 9
ink <- "black"
accent <- "#9B3D2E"        # synthetic controls only
accent_light <- "#E0A196"  # the full-pre-period synthetic control in the backdating figures
grey_dark <- "grey35"
grey_mid <- "grey55"
grey_light <- "grey80"
line_main <- 0.55
line_thin <- 0.3

en <- "–"             # en dash

index_axis <- paste0("Log points relative to 1976", en, "1978")
gap_axis <- "Gap (log points)"

series_label <- c(gfcf_total = a1_text("Total GFCF", "Total new fixed assets"), new_assets_total = "Total",
                  agriculture = "Agriculture", producing_industry = "Producing industry",
                  services = "Services", total_gfcf = "Total GFCF")

country_name <- c(AUS = "Australia", AUT = "Austria", BEL = "Belgium", DNK = "Denmark",
                  FRA = "France", GRC = "Greece", ITA = "Italy", JPN = "Japan",
                  NLD = "Netherlands", NZL = "New Zealand", NOR = "Norway", PRT = "Portugal",
                  ESP = "Spain", CHE = "Switzerland", GBR = "United Kingdom",
                  USA = "United States", DEW_WEST10 = "West10")
unit_name <- function(u) unname(country_name[u])

variant_label <- c(
  full_path = "Full outcome path",
  blocks1 = "1 outcome average + covariates",
  blocks2 = "2 outcome averages + covariates",
  blocks3 = "3 outcome averages + covariates"
)
#' Variant label
label_of <- function(v) unname(variant_label[v])

# ---------------------------------------------------------------------------
# Inputs
# ---------------------------------------------------------------------------

read_out <- function(...) utils::read.csv(file.path(scm_root, output_rel(...)))
read_run <- function(spec, ...) utils::read.csv(file.path(scm_root, "Output", spec$output_dir, ...))
check <- function(ok, ...) if (!isTRUE(ok)) stop(..., call. = FALSE)

#' Weights with the solver's tiny negative values set to zero (values of
#' order -1e-9 from augsynth are rounding errors). A negative weight below
#' -1e-6 is an error.
clean_weights <- function(w, label, col = "weight") {
  check(all(w[[col]] > -1e-6), label, ": negative weights below -1e-6.")
  w[[col]][w[[col]] < 0] <- 0
  w
}

#' One run (`variant` of an arm) with its saved outputs, after checking that
#' they belong to its specification (`spec`: another vintage's specification,
#' `stala_specification()`, for the overview figure)
load_run <- function(arm, variant, spec = variant_specification(arm, variant)) {
  check_saved_specification(spec)
  paths <- read_run(spec, "paths.csv")
  paths$excluded[is.na(paths$excluded)] <- ""
  list(
    arm = arm, variant = variant, spec = spec, paths = paths,
    weights = clean_weights(read_run(spec, "weights.csv"), spec$output_dir),
    # Predictor balance (ADH Table 2): Synth designs only.
    balance = if (identical(spec$estimator, "synth")) read_run(spec, "balance.csv"),
    fit = read_run(spec, "fit.csv"),
    ratios = read_run(spec, "inference", "permutation_ratios.csv"),
    test = read_run(spec, "inference", "permutation_test.csv")
  )
}

#' One headline (`full_path` of an arm), checked, with its conformal summary
load_headline <- function(arm) {
  check(identical(unname(selected_variants()[[arm]]), "full_path"),
        arm, ": the selected estimator is not full_path; update 40_outputs.R.")
  h <- load_run(arm, "full_path")
  h$cwz <- read_run(h$spec, "inference", "cwz_summary.csv")
  h
}

#' The run restricted to its arm's fitted series for the figures: the
#' multiple-outcome runs also report total GFCF (not fitted), which stays in
#' the tables
plot_view <- function(h) {
  keep <- intersect(h$spec$outcomes, arms[[h$arm]]$outcomes)
  h$spec$outcomes <- keep
  for (k in c("paths", "ratios", "test", "fit", "weights")) h[[k]] <- h[[k]][h[[k]]$outcome %in% keep, ]
  h
}

# ---------------------------------------------------------------------------
# Shorter reporting window (`has_sub_window`)
# ---------------------------------------------------------------------------
#' Permutation test of a loaded run over the post years `years`: the donor
#' weights of every fit and placebo depend on the fit years only, so the saved
#' paths are reused with the post years after `years` relabelled "other", and
#' 30_ recomputes the ratios, ranks, mean gaps and p-values (rank / units)
window_test <- function(h, years) {
  p <- h$paths[h$paths$run %in% c("main", "in_space"), ]
  p$period[p$period == "post" & !p$year %in% years] <- "other"
  permutation_test(permutation_ratios(p, h$spec), h$spec)
}

# ---------------------------------------------------------------------------
# Figure style
# ---------------------------------------------------------------------------

theme_thesis <- function() {
  ggplot2::theme_classic(base_size = base_size, base_family = font_family) +
    ggplot2::theme(
      text = ggplot2::element_text(colour = ink),
      axis.line = ggplot2::element_line(colour = ink, linewidth = 0.3),
      axis.ticks = ggplot2::element_line(colour = ink, linewidth = 0.3),
      axis.ticks.length = grid::unit(1.5, "pt"),
      axis.text = ggplot2::element_text(colour = ink, size = base_size - 1),
      axis.title = ggplot2::element_text(size = base_size),
      axis.title.x = ggplot2::element_blank(),
      legend.position = "bottom",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(size = base_size - 1),
      legend.key.width = grid::unit(0.9, "cm"),
      legend.key.height = grid::unit(0.3, "cm"),
      legend.margin = ggplot2::margin(0, 0, 0, 0),
      legend.box.spacing = grid::unit(2, "pt"),
      strip.background = ggplot2::element_blank(),
      strip.text = ggplot2::element_text(size = base_size, hjust = 0,
                                         margin = ggplot2::margin(0, 0, 3, 0)),
      panel.spacing.x = grid::unit(0.5, "cm"),
      panel.spacing.y = grid::unit(0.35, "cm"),
      plot.margin = ggplot2::margin(3, 6, 2, 2)
    )
}

#' Axis labels with a true minus sign, as in the LaTeX tables
minus_labels <- function(x) {
  out <- format(x, trim = TRUE, scientific = FALSE)
  out[is.na(x)] <- NA
  sub("^-", "−", out)
}
#' Year axis (labels every `by` years) and a value axis with minus signs
year_scale <- function(years, by = 5) {
  list(ggplot2::scale_x_continuous(breaks = seq(1970, max(years), by = by), limits = range(years),
                                   expand = ggplot2::expansion(add = 0.6)),
       ggplot2::scale_y_continuous(labels = minus_labels))
}
treatment_line <- function(year) {
  ggplot2::geom_vline(xintercept = year - 0.5, linetype = "dotted", colour = grey_dark,
                      linewidth = 0.35)
}
zero_line <- function() {
  ggplot2::geom_hline(yintercept = 0, colour = grey_light, linewidth = line_thin)
}
#' Colour and line type of named series, one legend
series_scales <- function(styles) {
  list(
    ggplot2::scale_colour_manual(values = vapply(styles, `[[`, "", "colour"),
                                 breaks = names(styles)),
    ggplot2::scale_linetype_manual(values = vapply(styles, `[[`, "", "linetype"),
                                   breaks = names(styles)),
    ggplot2::scale_linewidth_manual(values = vapply(styles, `[[`, 0, "linewidth"),
                                    breaks = names(styles))
  )
}
style <- function(colour, linetype = "solid", linewidth = line_main) {
  list(colour = colour, linetype = linetype, linewidth = linewidth)
}
# Line rule: synthetic-control paths are dashed, every
# other line is solid (West10 black; data comparisons and the donor mean
# grey). The gap-comparison figures of several estimators (fig_estimator_gaps)
# use line types to tell the estimators apart.
styles_path <- list("West10" = style(ink), "Synthetic West10" = style(accent, "22"))

# Shaded band of +-1 SD of the pre-treatment gap around the synthetic control
# in the path figures, a measure of pre-treatment fit as in Born et al. (2019,
# Figs. 2 and 7; SD over the fit years with divisor n, as `std(x, 1)` in their
# SCM_Main.m). On by default; SCM_SD_BAND=FALSE (run_all.R `sd_band`) turns it
# off. `m`: main rows with the facet column.
sd_band <- !identical(toupper(Sys.getenv("SCM_SD_BAND", "TRUE")), "FALSE")
band_layer <- function(m, fit_years) {
  if (!sd_band) return(NULL)
  pre <- m[m$year %in% fit_years, ]
  s <- tapply(pre$gap, pre$outcome, function(g) sqrt(mean((g - mean(g))^2)))[m$outcome]
  ggplot2::geom_ribbon(data = transform(m, lo = synthetic - s, hi = synthetic + s),
                       ggplot2::aes(x = year, ymin = lo, ymax = hi), inherit.aes = FALSE,
                       fill = grey_light, colour = NA)
}

#' Facets by series for arm 2; nothing for a single series. Panels of several
#' series share one value axis in every figure, so that they can be compared,
#' and every panel draws its own axes.
series_facets <- function(outcomes) {
  if (length(outcomes) > 1L) ggplot2::facet_wrap(~series, ncol = 2, axes = "all") else NULL
}
series_factor <- function(outcome, outcomes) {
  factor(unname(series_label[outcome]), levels = unname(series_label[outcomes]))
}

#' Write a figure as PDF (cairo, fonts embedded) and PNG
save_figure <- function(plot, id, height_cm) {
  files <- file.path(thesis_dir, "figures", paste0(id, c(".pdf", ".png")))
  for (f in files) assert_writable_target(f)
  dir.create(dirname(files[1]), recursive = TRUE, showWarnings = FALSE)
  w <- figure_width_cm / 2.54
  h <- height_cm / 2.54
  grDevices::cairo_pdf(files[1], width = w, height = h, family = font_family)
  tryCatch(print(plot), finally = grDevices::dev.off())
  grDevices::png(files[2], width = w, height = h, units = "in", res = 300, type = "cairo",
                 family = font_family)
  tryCatch(print(plot), finally = grDevices::dev.off())
  invisible(files)
}
panel_height <- function(outcomes, single = 6, grid = 10) if (length(outcomes) > 1L) grid else single

# ---------------------------------------------------------------------------
# ADH figures (both headlines)
# ---------------------------------------------------------------------------

#' West10 and its synthetic control (ADH 2015 Fig. 2). `donor_mean`: also the
#' unweighted mean of the donors' own series (ADH 2015 Fig. 1, in the same
#' figure). `reference`: a checked headline run
#' whose synthetic control is drawn in grey, for the alternative designs.
fig_path <- function(h, donor_mean = FALSE, reference = NULL) {
  spec <- h$spec
  m <- h$paths[h$paths$run == "main", ]
  m$series <- series_factor(m$outcome, spec$outcomes)
  d <- rbind(data.frame(outcome = m$outcome, year = m$year, value = m$treated, line = "West10"),
             data.frame(outcome = m$outcome, year = m$year, value = m$synthetic,
                        line = "Synthetic West10"))
  styles <- styles_path
  if (donor_mean) {
    # The donors' own series: the "treated" values of their in-space placebos.
    dm <- stats::aggregate(treated ~ outcome + year, h$paths[h$paths$run == "in_space", ], mean)
    d <- rbind(d, data.frame(outcome = dm$outcome, year = dm$year, value = dm$treated,
                             line = "Mean of the donors"))
    styles <- c(styles, list("Mean of the donors" = style(grey_mid)))
  }
  if (!is.null(reference)) {
    r <- reference$paths[reference$paths$run == "main" & reference$paths$outcome %in% spec$outcomes, ]
    d <- rbind(d, data.frame(outcome = r$outcome, year = r$year, value = r$synthetic,
                             line = "Full outcome path synthetic"))
    styles <- c(styles, list("Full outcome path synthetic" = style(grey_mid, "22", line_thin)))
  }
  d$series <- series_factor(d$outcome, spec$outcomes)
  # Grey lines first, West10 on top.
  d$line <- factor(d$line, levels = rev(names(styles)))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    band_layer(m, spec$fit_years) + treatment_line(spec$treatment_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(spec$plot_years) +
    ggplot2::labs(y = index_axis) + series_facets(spec$outcomes) + theme_thesis()
}

#' In-space placebo gaps (ADH 2010 Figs. 4 and 6), all units in both panels.
#' Left: the gaps in log points. Right (in place of ADH's panel of the units
#' whose pre-period MSPE is at most 5 times West10's): every gap divided by
#' its unit's own pre-period RMSPE, without centring.
#' Born et al. (2019, Fig. 3) divide by the pre-period standard deviation and
#' centre the gaps on the last pre-treatment year; the RMSPE without centring
#' makes the root mean square of each scaled line over the post-period equal
#' the unit's post/pre RMSPE ratio, the permutation test's statistic. Panel
#' titles carry the units, as the two columns have their own y scales; the
#' series of a column share its scale.
fig_placebo_gaps <- function(h) {
  spec <- h$spec
  multi <- length(spec$outcomes) > 1L
  x <- h$paths[h$paths$run %in% c("main", "in_space"), ]
  key <- paste(x$outcome, x$treated_unit)
  pre <- x$period == "pre"
  scaled <- x
  scaled$gap <- x$gap / tapply(x$gap[pre], key[pre], rmspe)[key]
  cols <- c(raw = "gap (log points)", scaled = "gap / pre-period RMSPE")
  panel_title <- function(o, col) {
    if (multi) paste0(series_label[o], ": ", col) else paste0(toupper(substring(col, 1, 1)), substring(col, 2))
  }
  d <- rbind(cbind(x, col = cols[["raw"]]), cbind(scaled, col = cols[["scaled"]]))
  d$facet <- panel_title(d$outcome, d$col)
  d$facet <- factor(d$facet, levels = unique(c(t(outer(spec$outcomes, unname(cols), panel_title)))))
  d$line <- ifelse(d$treated_unit == treated_unit, "West10", "Placebos (donors)")
  d$grp <- paste(d$outcome, d$treated_unit, d$col)
  counts <- do.call(rbind, lapply(spec$outcomes, function(o) {
    data.frame(facet = factor(panel_title(o, cols[["raw"]]), levels = levels(d$facet)),
               label = sprintf("%d units", sum(h$ratios$outcome == o)))
  }))
  styles <- list("West10" = style(ink), "Placebos (donors)" = style(grey_light, "solid", line_thin))
  # Each panel spans the range of its column.
  col_range <- tapply(d$gap, d$col, range)
  panels <- unique(d[c("facet", "col")])
  limits <- data.frame(facet = rep(panels$facet, 2),
                       gap = c(sapply(col_range[panels$col], min), sapply(col_range[panels$col], max)))
  ggplot2::ggplot(d, ggplot2::aes(year, gap, group = grp, colour = line, linetype = line,
                                  linewidth = line)) +
    ggplot2::geom_blank(data = limits, ggplot2::aes(y = gap), inherit.aes = FALSE) +
    zero_line() + treatment_line(spec$treatment_year) +
    ggplot2::geom_line(data = d[d$line != "West10", ]) +
    ggplot2::geom_line(data = d[d$line == "West10", ]) +
    ggplot2::geom_text(data = counts, ggplot2::aes(x = -Inf, y = Inf, label = label),
                       inherit.aes = FALSE, hjust = -0.08, vjust = 1.3, size = (base_size - 1) / 2.845,
                       family = font_family, colour = grey_dark) +
    series_scales(styles) + year_scale(spec$plot_years) +
    ggplot2::facet_wrap(~facet, ncol = 2, scales = "free_y", axes = "all") +
    ggplot2::labs(y = NULL) + theme_thesis()
}

fig_ratios <- function(h) {
  spec <- h$spec
  r <- h$ratios
  r$name <- unit_name(r$unit)
  # Order within each facet: a unique level per series and unit.
  r$key <- paste(r$name, r$outcome, sep = "___")
  r <- r[order(r$outcome, r$post_pre_ratio), ]
  r$key <- factor(r$key, levels = unique(r$key))
  t <- h$test
  strip <- vapply(spec$outcomes, function(o) {
    tt <- t[t$outcome == o, ]
    prefix <- if (length(spec$outcomes) > 1L) paste0(series_label[[o]], "\n") else ""
    sprintf("%sWest10 rank %d of %d, p = %.3f", prefix, tt$ratio_rank, tt$units, tt$p_value)
  }, "")
  r$series <- factor(strip[r$outcome], levels = strip)
  r$who <- ifelse(r$is_treated, "West10", "Donor")
  ggplot2::ggplot(r, ggplot2::aes(post_pre_ratio, key)) +
    ggplot2::geom_segment(ggplot2::aes(x = 0, xend = post_pre_ratio, yend = key),
                          colour = grey_light, linewidth = line_thin) +
    ggplot2::geom_point(ggplot2::aes(shape = who, fill = who), size = 1.6, colour = ink,
                        stroke = 0.35, show.legend = FALSE) +
    ggplot2::scale_shape_manual(values = c(West10 = 21, Donor = 21)) +
    ggplot2::scale_fill_manual(values = c(West10 = ink, Donor = "white")) +
    ggplot2::scale_y_discrete(labels = function(x) sub("___.*$", "", x)) +
    ggplot2::scale_x_continuous(limits = c(0, NA), expand = ggplot2::expansion(mult = c(0, 0.05))) +
    ggplot2::facet_wrap(~series, ncol = if (length(spec$outcomes) > 1L) 2 else 1,
                        scales = "free_y", axes = "all") +
    ggplot2::labs(x = "Ratio of post- to pre-treatment RMSPE", y = NULL) +
    theme_thesis() +
    ggplot2::theme(axis.title.x = ggplot2::element_text(size = base_size),
                   axis.ticks.y = ggplot2::element_blank())
}

# ---------------------------------------------------------------------------
# Backdating (48_backdate.R): one figure that combines the in-time placebo
# and the holdout. West10, the design's synthetic control fitted before the backdate
# year and carried through the post-period, and, in light red, the design's synthetic
# control fitted on the full pre-period. Grey lines: the backdate year
# (dashed) and the first treated year 1989 (dotted).
# ---------------------------------------------------------------------------

backdate_label <- sprintf("Synthetic West10, fitted to %d", backdate_year - 1L)
full_label <- "Synthetic West10, full pre-period"

#' The backdated fits of 48_
load_backdate <- function() {
  w <- read_out("diagnostics", "backdate", "backdate_weights.csv")
  for (col in c("weight_backdate", "weight_full")) w <- clean_weights(w, "backdate_weights.csv", col)
  list(fits = read_out("diagnostics", "backdate", "backdate_fits.csv"), weights = w,
       paths = read_out("diagnostics", "backdate", "backdate_paths.csv"))
}

#' Backdating figure of the rows `p` of backdate_paths.csv (with `series` and
#' `design` columns): West10, the backdated and the full synthetic control,
#' faceted by `facet`, a year label every `by` years
plot_backdate <- function(p, facet, by) {
  d <- rbind(data.frame(design = p$design, series = p$series, year = p$year, value = p$treated,
                        line = "West10"),
             data.frame(design = p$design, series = p$series, year = p$year, value = p$synthetic,
                        line = backdate_label),
             data.frame(design = p$design, series = p$series, year = p$year,
                        value = p$synthetic_full, line = full_label))
  styles <- stats::setNames(list(style(ink), style(accent, "22"), style(accent_light, "22")),
                            c("West10", backdate_label, full_label))
  d$line <- factor(d$line, levels = rev(names(styles)))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    ggplot2::geom_vline(xintercept = backdate_year - 0.5, linetype = "dashed", colour = grey_mid,
                        linewidth = 0.35) +
    treatment_line(first_treated_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(range(d$year), by = by) +
    ggplot2::labs(y = index_axis) + facet + theme_thesis()
}

#' Backdating figure: one design by series, or several arm-2 designs (series
#' x design)
fig_backdate <- function(bd, arm, designs, outcomes) {
  p <- bd$paths[bd$paths$arm == arm & bd$paths$design %in% designs & bd$paths$outcome %in% outcomes, ]
  p$series <- series_factor(p$outcome, outcomes)
  facet <- series_facets(outcomes)
  if (length(designs) > 1L) {
    # Column labels; the long name of the separate fits does not fit a column.
    column <- replace(estimator_line, "full_path", "Separate fits")
    p$design <- factor(unname(column[p$design]), levels = unname(column[designs]))
    facet <- ggplot2::facet_grid(series ~ design, axes = "all")
  }
  # Three narrow columns of designs: a label every 10 years.
  plot_backdate(p, facet, by = if (length(designs) > 1L) 10 else 5)
}

#' Backdating figure of the main text: arm 1's aggregate series and the three
#' arm-2 sectors under the concatenated multiple-outcome design, on one year
#' axis from arm 1's first year (the sector series start later)
fig_backdate_main <- function(bd) {
  sectors <- c("agriculture", "producing_industry", "services")
  p <- bd$paths
  p <- p[(p$arm == "gfcf_total" & p$design == "full_path" & p$outcome == "gfcf_total") |
           (p$arm == "new_assets_branch" & p$design == "mo_concat" & p$outcome %in% sectors), ]
  p$series <- series_factor(p$outcome, c("gfcf_total", sectors))
  plot_backdate(p, series_facets(c("gfcf_total", sectors)), by = 10)
}

#' Leave-one-out synthetic controls; `hs`: one run, or several (named by
#' design) of the same arm, drawn as columns
fig_loo <- function(hs) {
  if (is.null(names(hs))) names(hs) <- "main"
  spec <- hs[[1]]$spec
  d <- do.call(rbind, lapply(seq_along(hs), function(i) {
    x <- hs[[i]]$paths[hs[[i]]$paths$run %in% c("main", "leave_one_out"), ]
    rbind(
      data.frame(design = names(hs)[i], outcome = x$outcome, year = x$year, value = x$synthetic,
                 grp = paste(x$run, x$excluded),
                 line = ifelse(x$run == "main", "Synthetic West10", "Leave-one-out")),
      with(x[x$run == "main", ], data.frame(design = names(hs)[i], outcome = outcome, year = year,
                                            value = treated, grp = "treated", line = "West10"))
    )
  }))
  d$series <- series_factor(d$outcome, spec$outcomes)
  facet <- series_facets(spec$outcomes)
  if (length(hs) > 1L) {
    column <- replace(estimator_line, "full_path", "Separate fits")
    d$design <- factor(unname(column[d$design]), levels = unname(column[names(hs)]))
    facet <- ggplot2::facet_grid(series ~ design, axes = "all")
  }
  d$line <- factor(d$line, levels = c("Leave-one-out", "Synthetic West10", "West10"))
  d <- d[order(d$line), ]
  styles <- list("West10" = style(ink), "Synthetic West10" = style(accent, "22"),
                 "Leave-one-out" = style("grey65", "22", line_thin))
  ggplot2::ggplot(d, ggplot2::aes(year, value, group = paste(design, outcome, grp), colour = line,
                                  linetype = line, linewidth = line)) +
    treatment_line(spec$treatment_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(spec$plot_years) +
    ggplot2::labs(y = index_axis) + facet + theme_thesis()
}

# ---------------------------------------------------------------------------
# Extension figures
# ---------------------------------------------------------------------------

#' Rate run of an arm, with its base: the variant `rate` is built on the
#' arm's selected design (01_ `robustness_base()`)
load_rate <- function(arm) {
  r <- load_run(arm, "rate")
  r$base <- unname(selected_variants()[[arm]])
  r$label <- sprintf("Investment rate (pp of GDP), %s", sub(" \\+ covariates$", "", label_of(r$base)))
  r
}

fig_rate <- function(rate) {
  spec <- rate$spec
  m <- rate$paths[rate$paths$run == "main" & rate$paths$outcome == "gfcf_total", ]
  panels <- c("Investment rate (% of nominal GDP)", "Gap (percentage points)")
  d <- rbind(data.frame(panel = panels[1], year = m$year, value = m$treated, line = "West10"),
             data.frame(panel = panels[1], year = m$year, value = m$synthetic,
                        line = "Synthetic West10"),
             data.frame(panel = panels[2], year = m$year, value = m$gap, line = "West10"))
  d$panel <- factor(d$panel, levels = panels)
  zero <- data.frame(panel = factor(panels[2], levels = panels), y = 0)
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    ggplot2::geom_hline(data = zero, ggplot2::aes(yintercept = y), colour = grey_light,
                        linewidth = line_thin) +
    band_layer(transform(m, panel = factor(panels[1], levels = panels)), spec$fit_years) +
    treatment_line(spec$treatment_year) +
    ggplot2::geom_line() +
    series_scales(styles_path) + year_scale(spec$plot_years) +
    ggplot2::facet_wrap(~panel, ncol = 2, scales = "free_y") +
    ggplot2::labs(y = NULL) + theme_thesis()
}

#' GFCF and new fixed assets of West10, log index and rate, from the treated
#' series the estimations used
fig_concept_drift <- function(h1, h2, rate1, rate2) {
  years <- intersect(h2$spec$plot_years, h1$spec$plot_years)
  panels <- c(index = paste0("Log index (log points relative to 1976", en, "1978)"),
              rate = "Rate (% of nominal GDP)")
  both <- function(a1, a2) rbind(overview_rows(a1, "gfcf_total", "treated", "GFCF (variant 1)"),
                                 overview_rows(a2, "new_assets_total", "treated", "New fixed assets (variant 2)"))
  d <- rbind(cbind(panel = panels[["index"]], both(h1, h2)), cbind(panel = panels[["rate"]], both(rate1, rate2)))
  d <- d[d$year %in% years, ]
  d$panel <- factor(d$panel, levels = panels)
  styles <- list("GFCF (variant 1)" = style(ink), "New fixed assets (variant 2)" = style(grey_mid))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    treatment_line(first_treated_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(years) +
    ggplot2::facet_wrap(~panel, ncol = 2, scales = "free_y") +
    ggplot2::labs(y = NULL) + theme_thesis()
}

seam_label <- series_label[arms$new_assets_branch$outcomes]

fig_seam_overlay <- function(s) {
  d <- rbind(data.frame(outcome = s$outcome, year = s$year, value = s$stala_index,
                        line = "StaLa delivery (used)"),
             data.frame(outcome = s$outcome, year = s$year, value = s$vgrdl_index,
                        line = "VGRdL Revision 2005"))
  d$series <- factor(seam_label[d$outcome], levels = unname(seam_label))
  styles <- list("StaLa delivery (used)" = style(ink),
                 "VGRdL Revision 2005" = style(grey_mid))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    ggplot2::annotate("rect", xmin = 1990, xmax = 1991, ymin = -Inf, ymax = Inf, fill = "grey92") +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(range(s$year)) +
    ggplot2::facet_wrap(~series, ncol = 2, axes = "all") +
    ggplot2::labs(y = paste0("Nominal index (1970", en, "1989 mean = 100)")) + theme_thesis()
}

fig_seam_shifts <- function(s) {
  sm <- read_out("diagnostics", "seam", "seam_summary.csv")
  sm <- sm[sm$is_seam, ]
  lev <- rev(unname(seam_label))
  ord <- s[s$interval %in% "ordinary" & !is.na(s$level_shift_pct), ]
  ord$series <- factor(seam_label[ord$outcome], levels = lev)
  sm$series <- factor(seam_label[sm$outcome], levels = lev)
  sm$lo <- sm$ordinary_mean_shift_pct - 2 * sm$ordinary_sd_shift_pct
  sm$hi <- sm$ordinary_mean_shift_pct + 2 * sm$ordinary_sd_shift_pct
  ggplot2::ggplot() +
    ggplot2::geom_vline(xintercept = 0, colour = grey_light, linewidth = line_thin) +
    ggplot2::geom_segment(data = sm, ggplot2::aes(x = lo, xend = hi, y = series, yend = series),
                          colour = "grey88", linewidth = 3) +
    ggplot2::geom_point(data = ord, ggplot2::aes(level_shift_pct, series), shape = 124,
                        size = 2.2, colour = grey_dark) +
    ggplot2::geom_point(data = sm, ggplot2::aes(level_shift_pct, series), shape = 21, size = 2,
                        fill = ink, colour = "white", stroke = 0.4) +
    ggplot2::scale_x_continuous(labels = minus_labels) +
    ggplot2::labs(x = "Level shift StaLa against VGRdL Revision 2005 (%, nominal)", y = NULL) +
    theme_thesis() +
    ggplot2::theme(axis.title.x = ggplot2::element_text(size = base_size),
                   axis.ticks.y = ggplot2::element_blank())
}

# ---------------------------------------------------------------------------
# Multiple-outcome figures
# ---------------------------------------------------------------------------

# The arm-2 estimators compared (DOCUMENTATION.md §4; Sun et al. 2025): separate fits
# (full outcome path) and the multiple-outcome designs, by weighting of the objective.
estimator_line <- c(full_path = "Full outcome path (separate fits)",
                    mo_concat = "Concatenated", mo_avg = "Averaged", mo_combined = "Combined",
                    mo_concat_plus_gdp = "Concatenated", mo_avg_plus_gdp = "Averaged",
                    mo_combined_plus_gdp = "Combined")
estimator_styles <- list("Full outcome path (separate fits)" = style(ink),
                         "Concatenated" = style(accent, "22"),
                         "Averaged" = style(grey_mid))
mo_groups <- list("Branches" = c("mo_concat", "mo_avg", "mo_combined"),
                  "Branches + real GDP" = c("mo_concat_plus_gdp", "mo_avg_plus_gdp",
                                            "mo_combined_plus_gdp"))
# The combined weights are reported in tab_arm2_fit and tab_arm2_estimators_all
# only; the other arm-2 figures and tables show the concatenated and averaged ones.
combined_runs <- c("mo_combined", "mo_combined_plus_gdp")
without_combined <- function(groups) lapply(groups, setdiff, combined_runs)
mo_shown <- without_combined(mo_groups)

#' Label of a multiple-outcome design: its group and objective
mo_design_label <- function(v) {
  g <- vapply(v, function(x) names(mo_groups)[vapply(mo_groups, function(s) x %in% s, NA)], "")
  paste0(unname(g), ", ", tolower(unname(estimator_line[v])))
}

#' Gaps of the arm-2 estimators by series: one column per group of
#' multiple-outcome designs, each with the separate fits for reference
fig_estimator_gaps <- function(runs, groups) {
  outcomes <- arms$new_assets_branch$outcomes
  d <- do.call(rbind, lapply(names(runs), function(v) {
    m <- runs[[v]]$paths
    m <- m[m$run == "main" & m$outcome %in% outcomes, ]
    data.frame(variant = v, outcome = m$outcome, year = m$year, gap = m$gap)
  }))
  d <- do.call(rbind, lapply(names(groups), function(g) {
    cbind(d[d$variant %in% c("full_path", groups[[g]]), ], group = g)
  }))
  d$group <- factor(d$group, levels = names(groups))
  d$series <- series_factor(d$outcome, outcomes)
  d$line <- factor(unname(estimator_line[d$variant]), levels = names(estimator_styles))
  styles <- estimator_styles[levels(droplevels(d$line))]
  ggplot2::ggplot(d, ggplot2::aes(year, gap, group = variant, colour = line, linetype = line,
                                  linewidth = line)) +
    zero_line() + treatment_line(first_treated_year) +
    ggplot2::geom_line(data = d[d$variant != "full_path", ]) +
    ggplot2::geom_line(data = d[d$variant == "full_path", ]) +
    # Narrow columns: a label every 10 years.
    series_scales(styles) + year_scale(range(d$year), by = 10) +
    ggplot2::labs(y = gap_axis) + ggplot2::facet_grid(series ~ group, axes = "all") +
    theme_thesis()
}

#' Post/pre RMSPE ratios of the arm-2 estimators (ADH 2015 Fig. 5 across
#' designs): one row per design, every unit's ratio
#' (donors hollow, West10 filled) and West10's rank. The ratios are those of
#' the runs' permutation tests; nothing is
#' recomputed.
fig_ratios_estimators <- function(runs) {
  outcomes <- arms$new_assets_branch$outcomes
  d <- do.call(rbind, lapply(names(runs), function(v) {
    h <- plot_view(runs[[v]])
    r <- h$ratios[h$ratios$outcome %in% outcomes, ]
    data.frame(variant = v, outcome = r$outcome, unit = r$unit, is_treated = r$is_treated,
               ratio = r$post_pre_ratio, rank = r$ratio_rank)
  }))
  ranks <- do.call(rbind, lapply(names(runs), function(v) {
    do.call(rbind, lapply(outcomes, function(o) {
      t <- runs[[v]]$test[runs[[v]]$test$outcome == o, ]
      data.frame(variant = v, outcome = o, label = sprintf("rank %d/%d", t$ratio_rank, t$units))
    }))
  }))
  # Rank labels right of the points, at the same x in every panel.
  ranks$x <- 1.35 * max(d$ratio)
  designs <- unname(estimator_line[names(runs)])
  with_labels <- function(z) {
    z$series <- series_factor(z$outcome, outcomes)
    # The headline on top.
    z$design <- factor(unname(estimator_line[z$variant]), levels = rev(designs))
    z
  }
  d <- with_labels(d)
  ranks <- with_labels(ranks)
  ggplot2::ggplot(d, ggplot2::aes(ratio, design)) +
    ggplot2::geom_point(data = d[!d$is_treated, ], shape = 21, size = 1.5, colour = grey_dark,
                        fill = "white", stroke = 0.35) +
    ggplot2::geom_point(data = d[d$is_treated, ], shape = 21, size = 1.7, colour = ink, fill = ink,
                        stroke = 0.35) +
    ggplot2::geom_text(data = ranks, ggplot2::aes(x = x, y = design, label = label), hjust = 1,
                       size = (base_size - 1) / 2.845, family = font_family, colour = grey_dark) +
    ggplot2::scale_x_continuous(limits = c(0, NA), expand = ggplot2::expansion(mult = c(0, 0.02))) +
    # Axes at the outer panels only: repeating the long design names would halve the panels.
    ggplot2::facet_wrap(~series, ncol = 2) +
    ggplot2::labs(x = "Ratio of post- to pre-treatment RMSPE", y = NULL) +
    theme_thesis() +
    ggplot2::theme(axis.title.x = ggplot2::element_text(size = base_size),
                   axis.ticks.y = ggplot2::element_blank())
}

#' Sun et al.'s (2025, §4.5) low-rank diagnostic from 45_
fig_mo_singular_values <- function() {
  sv <- read_out("diagnostics", "mo", "mo_singular_values.csv")
  designs <- c(mo_concat = "Branches, 1976\u20131988",
               mo_concat_plus_gdp = "Branches + real GDP, 1976\u20131988")
  sv <- sv[sv$arm == "new_assets_branch" & sv$variant %in% names(designs), ]
  panels <- c("Share of each component (%)", "Cumulative share (%)")
  d <- rbind(data.frame(panel = panels[1], design = designs[sv$variant], component = sv$component,
                        value = 100 * sv$share),
             data.frame(panel = panels[2], design = designs[sv$variant], component = sv$component,
                        value = 100 * sv$cumulative_share))
  d$panel <- factor(d$panel, levels = panels)
  d$design <- factor(d$design, levels = designs)
  # Solid lines (dashes mark synthetic controls, see the line rule); the
  # designs differ by grey and point shape.
  styles <- stats::setNames(list(style(ink), style(grey_dark)), designs)
  ggplot2::ggplot(d, ggplot2::aes(component, value, colour = design, linetype = design,
                                  linewidth = design, shape = design)) +
    ggplot2::geom_line() +
    ggplot2::geom_point(size = 1.1) +
    ggplot2::scale_shape_manual(values = stats::setNames(c(16, 17), unname(designs)),
                                breaks = unname(designs)) +
    series_scales(styles) +
    ggplot2::scale_x_continuous(breaks = seq_len(max(d$component))) +
    ggplot2::scale_y_continuous(limits = c(0, 100), labels = minus_labels) +
    ggplot2::facet_wrap(~panel, ncol = 2, axes = "all") +
    ggplot2::labs(x = "Singular component", y = NULL) + theme_thesis() +
    ggplot2::theme(axis.title.x = ggplot2::element_text(size = base_size)) +
    ggplot2::guides(colour = ggplot2::guide_legend(nrow = 1))
}

# ---------------------------------------------------------------------------
# Overview of the main designs (Revision-2005 run)
# ---------------------------------------------------------------------------
# The main path figure for all major specifications in two figures: West10 in
# black, the synthetic controls in shades of red, a dotted line at 1989 and a
# legend.
#   fig_overview_a1  arm 1: the full outcome path and the 3-block design on
#                    both vintages, Revision 2005 (this run) and the earlier
#                    StaLa vintage (the default run, Output/gfcf_total/)
#   fig_overview_a2  arm 2, one panel per branch (producing industry and
#                    services overlap, so one panel would be unreadable): the
#                    separate fits (full outcome path) and the concatenated and
#                    averaged branch-only multiple-outcome designs
# Colour separates West10 from the synthetic controls here, so in arm 1 the
# line type marks the vintage (solid Revision 2005, dashed earlier vintage)
# instead of the synthetic controls (the line rule above). Not drawn in the
# default run, which has no Revision-2005 outputs to compare with.
overview_items <- treated_vintage == "rev2005"
overview_reds <- c("#5A1309", "#A3311E", "#E06A4F", "#F2AE9F")  # dark to light, evenly spaced

#' 01_ sourced into a separate environment with SCM_TREATED_VINTAGE unset: the
#' default-run (StaLa) specifications and output paths, so that load_run()
#' checks the saved runs of that vintage against their own specification
stala_env <- function() {
  old <- Sys.getenv("SCM_TREATED_VINTAGE", unset = NA)
  Sys.unsetenv("SCM_TREATED_VINTAGE")
  on.exit(if (!is.na(old)) Sys.setenv(SCM_TREATED_VINTAGE = old), add = TRUE)
  env <- new.env(parent = globalenv())
  sys.source(file.path(scm_root, "R", "01_specifications.R"), envir = env)
  env
}
stala_specification <- function(arm, variant) stala_env()$variant_specification(arm, variant)

#' Treated and synthetic main paths of a run, one row per year, labelled
overview_rows <- function(h, outcome, value, line) {
  m <- h$paths[h$paths$run == "main" & h$paths$outcome == outcome, ]
  m <- m[order(m$year), ]
  data.frame(outcome = outcome, year = m$year, value = m[[value]], line = line)
}

#' Arm 1: West10 and the synthetic controls of `full_path` and `blocks3` on
#' both vintages (`runs`: list(rev = list(fp, b3), old = list(fp, b3)))
fig_overview_a1 <- function(runs) {
  o <- "gfcf_total"
  lines <- list(
    "West10 new fixed assets, Revision 2005" = style(ink),
    "West10 GFCF, earlier vintage" = style(ink, "22"),
    "Full outcome path, Revision 2005" = style(overview_reds[1]),
    "Full outcome path, earlier vintage" = style(overview_reds[2], "22"),
    "3 outcome averages, Revision 2005" = style(overview_reds[3]),
    "3 outcome averages, earlier vintage" = style(overview_reds[4], "22"))
  d <- rbind(overview_rows(runs$rev$fp, o, "treated", names(lines)[1]),
             overview_rows(runs$old$fp, o, "treated", names(lines)[2]),
             overview_rows(runs$rev$fp, o, "synthetic", names(lines)[3]),
             overview_rows(runs$old$fp, o, "synthetic", names(lines)[4]),
             overview_rows(runs$rev$b3, o, "synthetic", names(lines)[5]),
             overview_rows(runs$old$b3, o, "synthetic", names(lines)[6]))
  # Synthetic controls first, West10 on top; legend in two columns, one per vintage.
  d$line <- factor(d$line, levels = rev(names(lines)))
  g <- ggplot2::guide_legend(ncol = 2, byrow = TRUE)
  # Year labels every 5 years from the first year to the last one.
  years <- range(d$year)
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    treatment_line(first_treated_year) +
    ggplot2::geom_line() +
    series_scales(lines) +
    ggplot2::scale_x_continuous(breaks = seq(years[1], years[2], by = 5), limits = years,
                                expand = ggplot2::expansion(add = 0.6)) +
    ggplot2::scale_y_continuous(labels = minus_labels) +
    ggplot2::labs(y = index_axis) + theme_thesis() +
    ggplot2::guides(colour = g, linetype = g, linewidth = g)
}

#' Arm 2, one panel per branch: West10 and the synthetic controls of the
#' separate fits (`h2`) and of the branch-only multiple-outcome designs (`mo`)
fig_overview_a2 <- function(h2, mo) {
  outcomes <- setdiff(arms$new_assets_branch$outcomes, "new_assets_total")
  designs <- c(full_path = "Single-outcome SCM (full outcome path)",
               mo_concat = "Multiple-outcome SCM, concatenated",
               mo_avg = "Multiple-outcome SCM, averaged")
  runs <- c(list(full_path = h2), mo[mo_shown[[1]]])
  lines <- c(list("West10" = style(ink)),
             stats::setNames(lapply(overview_reds[seq_along(designs)], style), unname(designs)))
  d <- do.call(rbind, lapply(outcomes, function(o) {
    w <- overview_rows(h2, o, "treated", "West10")
    rbind(w, do.call(rbind, lapply(names(runs), function(v) {
      overview_rows(runs[[v]], o, "synthetic", unname(designs[v]))
    })))
  }))
  d$series <- series_factor(d$outcome, outcomes)
  d$line <- factor(d$line, levels = rev(names(lines)))
  g <- ggplot2::guide_legend(ncol = 2, byrow = TRUE)
  # Three narrow panels: a label every 10 years.
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    treatment_line(first_treated_year) +
    ggplot2::geom_line() +
    series_scales(lines) + year_scale(range(d$year), by = 10) +
    ggplot2::facet_wrap(~series, ncol = 3, axes = "all") +
    ggplot2::labs(y = index_axis) + theme_thesis() +
    ggplot2::guides(colour = g, linetype = g, linewidth = g)
}

# ---------------------------------------------------------------------------
# LaTeX tables (tabularray, the thesis template's `booktabs` environment)
# ---------------------------------------------------------------------------

tex_escape <- function(x) gsub("([%&_#])", "\\\\\\1", x)
#' A number with a LaTeX minus sign; "--" for NA; no "-0.00"
num <- function(x, digits) {
  s <- formatC(round(x, digits), format = "f", digits = digits)
  s <- sub("^-(0(\\.0+)?)$", "\\1", s)
  s <- sub("^-", "$-$", s)
  ifelse(is.na(x), "--", s)
}
#' Header cell, optionally on two lines
hcell <- function(x) ifelse(grepl("\n", x, fixed = TRUE),
                            paste0("{", gsub("\n", "\\\\\\\\", tex_escape(x)), "}"),
                            tex_escape(x))

#' Body of a `booktabs` table: `cells` a character matrix (already LaTeX),
#' `stub` the row labels, `groups` an optional vector of group names per row
#' (a spanning italic row starts each group), `top` optional LaTeX rows above
#' the column headings
tblr_body <- function(header, stub, cells, colspec, groups = NULL, extra_inner = NULL, top = NULL) {
  n <- ncol(cells) + 1L
  rows <- character()
  span_rows <- integer()
  rule_rows <- integer()
  row_no <- 1L + length(top)  # the header rows
  prev <- NULL
  for (i in seq_len(nrow(cells))) {
    if (!is.null(groups) && !identical(groups[i], prev)) {
      row_no <- row_no + 1L
      if (!is.null(prev)) rule_rows <- c(rule_rows, row_no)
      rows <- c(rows, paste0("\\SetCell[c=", n, "]{l} \\textit{", tex_escape(groups[i]), "}",
                             strrep(" &", n - 1L), " \\\\"))
      span_rows <- c(span_rows, row_no)
      prev <- groups[i]
    }
    row_no <- row_no + 1L
    lab <- if (!is.null(groups)) paste0("\\quad ", tex_escape(stub[i])) else tex_escape(stub[i])
    rows <- c(rows, paste0(lab, " & ", paste(cells[i, ], collapse = " & "), " \\\\"))
  }
  inner <- c(sprintf("  colspec = {%s},", colspec),
             if (length(rule_rows)) sprintf("  hline{%s} = {\\lightrulewidth},",
                                            paste(rule_rows, collapse = ",")),
             extra_inner)
  c("\\begin{booktabs}{", inner, "}", top,
    paste0(paste(c("", hcell(header)), collapse = " & "), " \\\\"),
    rows, "\\end{booktabs}")
}

write_table <- function(id, tex, csv) {
  dir <- file.path(thesis_dir, "tables")
  f <- file.path(dir, paste0(id, ".tex"))
  assert_writable_target(f)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  writeLines(enc2utf8(tex), f, useBytes = TRUE)
  write_csv_file(csv, file.path(dir, paste0(id, ".csv")))
  invisible(f)
}

# ---------------------------------------------------------------------------
# Tables
# ---------------------------------------------------------------------------

#' A weight with three decimals; "0" below 0.0005; "--" for a non-donor
fmt_weight <- function(x) {
  ifelse(is.na(x), "--", ifelse(x < 0.0005, "0", formatC(x, format = "f", digits = 3)))
}

#' Leave-one-outcome-out fit of the multiple-outcome designs (45_), laid out
#' as Sun et al.'s (2025) Online Appendix Fig. E.1: pre-treatment MSPE of the
#' column's series in percent of its MSPE under uniform donor weights. Design
#' rows: the design's weights fitted on the other series. Separate rows:
#' weights fitted on the row's series alone (the diagonal is a series' own fit).
tab_mo_leave_one_out <- function() {
  loo <- read_out("diagnostics", "mo", "mo_leave_one_out.csv")
  runs <- unlist(mo_shown, use.names = FALSE)
  series <- c("agriculture", "producing_industry", "services", "real_gdp_index")
  cell <- function(v, f, s) {
    x <- loo$mspe_vs_uniform[loo$variant == v & loo$fitted_on == f & loo$series == s]
    if (length(x)) num(100 * x, 0) else "--"
  }
  # Separate weights from the design with all four series.
  cells <- rbind(t(sapply(runs, function(v) vapply(series, function(s) cell(v, "other_series", s), ""))),
                 t(sapply(series, function(f) vapply(series, function(s) cell("mo_concat_plus_gdp", f, s), ""))))
  groups <- c(rep(paste0(names(arm2_shown[-1]), ", fitted on the other series"), lengths(arm2_shown[-1])),
              rep("Separate weights, fitted on the row's series", length(series)))
  stub <- c(arm2_short[runs], series_label[series[1:3]], "Real GDP")
  tex <- tblr_body(c("\nAgriculture", "Producing\nindustry", "\nServices", "\nReal GDP"),
                   stub, cells, "l *{4}{X[r]}", groups = groups)
  write_table("tab_mo_leave_one_out", tex, loo[loo$variant %in% runs, ])
}

#' Weights of the backdated fits next to the full fits, to show which donors
#' the backdated synthetic control relies on
bd_weights <- function(bd, arm, design, outcome, donors, which) {
  w <- bd$weights[bd$weights$arm == arm & bd$weights$design == design & bd$weights$outcome == outcome, ]
  w[[which]][match(donors, w$unit)]
}
bd_fit <- function(bd, arm, design, outcome) {
  bd$fits[bd$fits$arm == arm & bd$fits$design == design & bd$fits$outcome == outcome, ]
}

#' Donor weights of arm 1: donors x (full path, 3 blocks) x (full fit,
#' backdated fit)
tab_weights_a1 <- function(bd) {
  donors <- donor_pool_adh16
  cols <- list(c("full_path", "weight_full"), c("full_path", "weight_backdate"),
               c("blocks3", "weight_full"), c("blocks3", "weight_backdate"))
  value <- sapply(cols, function(x) bd_weights(bd, "gfcf_total", x[1], "gfcf_total", donors, x[2]))
  rmspe_row <- sapply(cols, function(x) {
    f <- bd_fit(bd, "gfcf_total", x[1], "gfcf_total")
    if (x[2] == "weight_full") f$rmspe_pre_full else f$rmspe_pre
  })
  year <- backdate_year
  cells <- rbind(matrix(fmt_weight(value), ncol = 4), num(rmspe_row, 2))
  header <- c("Full path:\nfull fit", sprintf("Full path:\nfit to %d", year - 1L), "3 averages:\nfull fit",
              sprintf("3 averages:\nfit to %d", year - 1L))
  tex <- tblr_body(header, c(unit_name(donors), "Pre-treatment RMSPE"), cells, "l *{4}{X[r]}",
                   extra_inner = sprintf("  hline{%d} = {\\lightrulewidth},", nrow(cells) + 1L))
  csv <- data.frame(unit = c(donors, "rmspe_pre"), rbind(value, rmspe_row))
  names(csv)[-1] <- c("full_path_full", "full_path_backdate", "blocks3_full", "blocks3_backdate")
  write_table("tab_weights_a1", tex, csv)
}

#' Donor weights of arm 2: rows (full fit, backdated fit) per group, donors as
#' columns; `groups`: named list of c(design, outcome), one per separate fit
#' and per multiple-outcome design (whose weights are shared by every series)
tab_weights_a2 <- function(bd, groups) {
  donors <- donor_pool_stan8
  year <- backdate_year
  rows <- do.call(rbind, lapply(names(groups), function(g) {
    x <- groups[[g]]
    data.frame(group = g, design = x[1], outcome = x[2],
               which = c("weight_full", "weight_backdate"),
               label = c("Full pre-period", sprintf("Fitted to %d", year - 1L)))
  }))
  value <- t(sapply(seq_len(nrow(rows)), function(i) {
    bd_weights(bd, "new_assets_branch", rows$design[i], rows$outcome[i], donors, rows$which[i])
  }))
  cells <- matrix(fmt_weight(value), nrow = nrow(rows))
  tex <- tblr_body(donors, rows$label, cells, sprintf("l *{%d}{X[r]}", length(donors)), groups = rows$group)
  write_table("tab_weights_a2", tex,
              data.frame(rows[c("group", "design", "outcome", "which")], value, check.names = FALSE))
}

#' Summary of the backdated fits: training fit, mean gap over the holdout years
#' and the mean gap after 1989 of the backdated and of the full fit; `rows`:
#' data frame of arm, design, outcome, group, label
tab_backdate_summary <- function(bd, rows) {
  value <- t(sapply(seq_len(nrow(rows)), function(i) {
    f <- bd_fit(bd, rows$arm[i], rows$design[i], rows$outcome[i])
    c(f$rmspe_pre, f$mean_gap_placebo, f$mean_gap_post, f$mean_gap_post_full)
  }))
  cells <- cbind(num(value[, 1], 2), matrix(num(value[, 2:4], 1), ncol = 3))
  year <- unique(bd$fits$treatment_year)
  header <- c(sprintf("RMSPE\nto %d", year - 1L), sprintf("Gap\n%d\u201388", year),
              paste0("Gap ", post_dash, ",\nfit to ", year - 1L),
              paste0("Gap ", post_dash, ",\nfull fit"))
  tex <- tblr_body(header, rows$label, cells, "X[l] *{4}{r}", groups = rows$group)
  csv <- cbind(rows, as.data.frame(value))
  names(csv)[(ncol(rows) + 1):ncol(csv)] <- c("rmspe_pre_backdate", "mean_gap_placebo",
                                              "mean_gap_post_backdate", "mean_gap_post_full")
  write_table("tab_backdate", tex, csv)
}

#' Balance rows: the covariates of the main stage, in a fixed order
balance_rows <- function(spec) {
  yrs <- format_year_set(spec$stages$main$predictor_years)
  school <- spec$stages$main$special[vapply(spec$stages$main$special,
                                            function(s) s[[1]] == "schooling", logical(1L))][[1]][[2]]
  data.frame(
    predictor = c("gdp", "trade", "infrate", "gfcf_share",
                  sprintf("special.industry.%s", gsub("-", ".", yrs)),
                  sprintf("special.schooling.%s", paste(school, collapse = ".")),
                  sprintf("special.real_long_rate.%s", gsub("-", ".", yrs)),
                  sprintf("special.real_gdp_growth.%s", gsub("-", ".", yrs))),
    # Windows (the main stage's predictor window, schooling at two points)
    # and full units belong in the table note.
    label = c("GDP per capita (PPP USD)", "Trade openness (% of GDP)",
              "Inflation rate (%)", a1_text("GFCF share of GDP (%, nominal)",
                                            "Investment share of GDP (%, nominal)"),
              "Industry share of value added (%)", "Secondary schooling (%, age 25+)",
              "Real long-term interest rate (%)", "Real GDP growth (%)"),
    digits = c(0, 1, 1, 1, 1, 1, 1, 1)
  )
}

#' Pre-period blocks of about five years for the outcome rows of the balance
#' table: 1970-1974, 1975-1979, 1980-1984, 1985-1988 in arm 1
outcome_blocks <- function(years) {
  split(years, (years - min(years)) %/% 5L)
}
year_label <- function(years) gsub("-", "–", format_year_set(years))

#' Predictor balance of arm 1 (ADH 2015 Table 2): the covariates and the log
#' investment index for West10, the synthetic controls of the full outcome
#' path SCM and the 3-block design, and the simple donor average, with the
#' 3-block design's predictor weights (v.csv). Outcome rows: means over
#' pre-period blocks of about five years and the pre-period RMSPE against
#' West10, then the 3-block design's own outcome predictors (its block means).
#' Every outcome value comes from the yearly paths: West10, the full path and
#' the donor average from the yearly outcome rows of the headline's
#' balance.csv (same donors and data), the 3-block design from its main path.
tab_balance_a1 <- function(h1, b3) {
  o <- "gfcf_total"
  rows <- balance_rows(h1$spec)
  get <- function(h, col, preds) {
    bo <- h$balance[h$balance$outcome == o, ]
    bo[[col]][match(preds, bo$predictor)]
  }
  covariates <- cbind(get(h1, "treated", rows$predictor), get(h1, "synthetic", rows$predictor),
                      get(b3, "synthetic", rows$predictor), get(h1, "donor_mean", rows$predictor))
  # Yearly outcome: West10, full path, 3-block design, donor average.
  years <- h1$spec$fit_years
  yp <- sprintf("special.investment_index.%d", years)
  m3 <- b3$paths[b3$paths$run == "main" & b3$paths$outcome == o, ]
  yearly <- cbind(get(h1, "treated", yp), get(h1, "synthetic", yp),
                  m3$synthetic[match(years, m3$year)], get(h1, "donor_mean", yp))
  block_mean <- function(y) colMeans(yearly[years %in% y, , drop = FALSE])
  # The 3-block design's outcome predictors, in time order.
  bp <- b3$balance$predictor[b3$balance$outcome == o &
                               grepl("^special\\.investment_index\\.[0-9]{4}\\.[0-9]{4}$", b3$balance$predictor)]
  bp <- bp[order(as.integer(sub("^special\\.investment_index\\.([0-9]{4}).*$", "\\1", bp)))]
  b3_blocks <- lapply(bp, function(p) {
    y <- as.integer(strsplit(sub("^special\\.investment_index\\.", "", p), ".", fixed = TRUE)[[1]])
    y[1]:y[2]
  })
  five <- outcome_blocks(years)
  outcome_name <- a1_text("Log GFCF index", "Log index")
  mean_label <- function(y) sprintf("%s, mean %s", outcome_name, year_label(y))
  rmspe_row <- c(NA, h1$fit$rmspe_pre[h1$fit$outcome == o], b3$fit$rmspe_pre[b3$fit$outcome == o],
                 rmspe(yearly[, 4] - yearly[, 1]))
  value <- rbind(covariates, t(sapply(five, block_mean)), rmspe_row, t(sapply(b3_blocks, block_mean)))
  stub <- c(rows$label, vapply(five, mean_label, ""),
            sprintf("%s, RMSPE %s", outcome_name, year_label(years)), vapply(b3_blocks, mean_label, ""))
  preds <- c(rows$predictor, vapply(five, function(y) paste(sprintf("special.investment_index.%d", y),
                                                            collapse = "+"), ""),
             "rmspe_pre", bp)
  digits <- c(rows$digits, rep(1, length(five)), 2, rep(1, length(bp)))
  group <- c(rep("Covariates", nrow(rows)), rep("Outcome (log points)", length(five) + 1L),
             rep("Outcome predictors of the 3-average design (log points)", length(bp)))
  v <- read_run(b3$spec, "v.csv")
  v <- v[v$outcome == o, ]
  vw <- v$v_weight[match(preds, v$predictor)]
  cells <- cbind(t(sapply(seq_len(nrow(value)), function(i) num(value[i, ], digits[i]))),
                 ifelse(is.na(vw), "--", formatC(vw, format = "f", digits = 3)))
  header <- c("West10", "Synthetic,\nfull path", "Synthetic,\n3 averages", "Donor\naverage",
              "V weight,\n3 averages")
  # Number columns as wide as their headings, which are aligned on their last line.
  tex <- tblr_body(header, stub, cells, sprintf("X[l] *{%d}{r}", ncol(cells)), groups = group,
                   extra_inner = c("  colsep = 4pt,", "  row{1} = {b},"))
  csv <- data.frame(predictor = preds, label = stub, treated = value[, 1],
                    synthetic_full_path = value[, 2], synthetic_blocks3 = value[, 3],
                    donor_mean = value[, 4], v_weight = vw, row.names = NULL)
  write_table("tab_balance_a1", tex, csv)
}

#' Covariates of the synthetic control of a multiple-outcome run `mo` (one
#' set of donor weights for all series): the donors' predictor values under
#' the specification of the separate fits `h` (Synth::dataprep() of 20_ on
#' the prepared panel; the covariates are the same for every series),
#' weighted with `mo`'s weights
mo_covariates <- function(h, mo, predictors) {
  spec <- h$spec
  o <- spec$outcomes[1]
  d <- load_panel(spec)
  d <- d[d$outcome == o & d$unit %in% c(spec$treated_unit, spec$donors), , drop = FALSE]
  d <- as.data.frame(d[order(d$unit_id, d$year), , drop = FALSE])
  ids <- unique(d[c("unit", "unit_id")])
  control_ids <- sort(ids$unit_id[ids$unit != spec$treated_unit])
  dp <- quietly(synth_dataprep(d, spec$stages$main, spec, spec$outcome_definition$variable,
                               ids$unit_id[ids$unit == spec$treated_unit], control_ids))
  w <- mo$weights[mo$weights$outcome == o, ]
  w <- w$weight[match(ids$unit[match(control_ids, ids$unit_id)], w$unit)]
  as.numeric(dp$X0[predictors, , drop = FALSE] %*% w)
}

#' Predictor balance of arm 2 (ADH 2015 Table 2): the covariates for West10,
#' each series' synthetic control under separate fits, the synthetic control
#' of the concatenated multiple-outcome weights `mo` and the simple donor
#' average, and the pre-period RMSPE of each series against West10 (separate
#' fits and donor average from the yearly outcome rows of balance.csv, the
#' concatenated weights from their fit.csv)
tab_balance_a2 <- function(h, mo) {
  spec <- h$spec
  outs <- intersect(spec$outcomes, arms[[h$arm]]$outcomes)
  rows <- balance_rows(spec)
  b <- h$balance
  get <- function(o, col, preds = rows$predictor) {
    bo <- b[b$outcome == o, ]
    bo[[col]][match(preds, bo$predictor)]
  }
  k <- length(outs)
  value <- cbind(get(outs[1], "treated"), sapply(outs, function(o) get(o, "synthetic")),
                 mo_covariates(h, mo, rows$predictor), get(outs[1], "donor_mean"))
  yp <- sprintf("special.investment_index.%d", spec$fit_years)
  rmspe_rows <- t(sapply(seq_len(k), function(i) {
    v <- rep(NA_real_, k + 3L)
    v[1L + i] <- h$fit$rmspe_pre[h$fit$outcome == outs[i]]
    v[k + 2L] <- mo$fit$rmspe_pre[mo$fit$outcome == outs[i]]
    v[k + 3L] <- rmspe(get(outs[i], "donor_mean", yp) - get(outs[i], "treated", yp))
    v
  }))
  value <- rbind(value, rmspe_rows)
  digits <- c(rows$digits, rep(2, k))
  stub <- c(rows$label, unname(series_label[outs]))
  preds <- c(rows$predictor, paste0("rmspe_pre_", outs))
  group <- c(rep("Covariates", nrow(rows)),
             rep(sprintf("Outcome: pre-treatment RMSPE %s (log points)", year_label(spec$fit_years)), k))
  cells <- t(sapply(seq_len(nrow(value)), function(i) num(value[i, ], digits[i])))
  header <- c("\nWest10", "Synth.\ntotal", "Synth.\nagric.", "Synth.\nprod. ind.",
              "Synth.\nservices", "Synth.\nconcat.", "Donor\naverage")
  csv <- data.frame(predictor = preds, label = stub, treated = value[, 1],
                    value[, 2:(1 + k), drop = FALSE], synthetic_mo_concat = value[, k + 2L],
                    donor_mean = value[, k + 3L], check.names = FALSE)
  names(csv)[4:(3 + k)] <- paste0("synthetic_", outs)
  tex <- tblr_body(header, stub, cells, sprintf("l *{%d}{X[r]}", ncol(cells)), groups = group)
  write_table("tab_balance_a2", tex, csv)
}

tab_selection <- function(s) {
  s <- s[order(match(s$arm, names(arms)), match(s$candidate, c("full_path", "blocks1", "blocks2",
                                                               "blocks3"))), ]
  group <- vapply(s$arm, function(a) sprintf("Variant %d (%s)", arms[[a]]$number,
                                              if (a == "gfcf_total") a1_text("GFCF", "new fixed assets, SNA93 donors")
                                              else a1_text("total new fixed assets", "new fixed assets, STAN donors")), "")
  weights <- ifelse(s$v_selection == "direct", "direct", "V search")
  cells <- cbind(weights, num(s$rmspe_training, 2), num(s$rmspe_validation, 2),
                 num(s$mean_gap_validation, 2),
                 ifelse(s$selected, "yes", ifelse(s$tied_with_best, "tie", "")))
  tex <- tblr_body(c("\nWeights", "Training\nRMSPE", "Validation\nRMSPE", "Mean validation\ngap",
                     "\nSelected"),
                   label_of(s$candidate), cells, "l l *{3}{X[r]} c", groups = group)
  write_table("tab_selection", tex, s)
}

arm2_runs <- list(
  "Full outcome path (separate fits)" = "full_path",
  "Multiple outcomes: branches" = c("mo_concat", "mo_avg", "mo_combined"),
  "Multiple outcomes: branches + real GDP" = c("mo_concat_plus_gdp", "mo_avg_plus_gdp",
                                               "mo_combined_plus_gdp")
)
arm2_shown <- without_combined(arm2_runs)
arm2_short <- replace(estimator_line, "full_path", "One fit per series")

#' Mean post-period gap, rank, units and pre-RMSPE of every arm-2 run and
#' series, from the loaded runs' own files
arm2_results <- function(runs) {
  stack_rows(lapply(unlist(arm2_runs, use.names = FALSE), function(r) {
    t <- runs[[r]]$test
    f <- runs[[r]]$fit
    data.frame(run = r, outcome = t$outcome, mean_gap = t$mean_post_gap, rank = t$ratio_rank,
               units = t$units, p_value = t$p_value, rmspe_pre = f$rmspe_pre[match(t$outcome, f$outcome)])
  }))
}

arm2_series <- c("new_assets_total", "agriculture", "producing_industry", "services",
                 if (treated_vintage != "rev2005") "total_gfcf")

tab_arm2_estimators <- function(res, runs, id) {
  group <- rep(names(runs), lengths(runs))
  rr <- unlist(runs, use.names = FALSE)
  cells <- t(sapply(rr, function(r) vapply(arm2_series, function(o) {
    x <- res[res$run == r & res$outcome == o, ]
    if (!nrow(x)) "--" else sprintf("%s [%d/%d]", num(x$mean_gap, 1), x$rank, x$units)
  }, "")))
  tex <- tblr_body(c("\nTotal", "\nAgriculture", "Producing\nindustry", "\nServices",
                     if (treated_vintage != "rev2005") "Total GFCF\n(reported)"),
                   arm2_short[rr], cells, sprintf("l *{%d}{X[r]}", length(arm2_series)), groups = group)
  write_table(id, tex, res[res$run %in% rr, ])
}

#' Holdout RMSPE (1984-1988) of an arm-2 design and series (48_)
holdout_rmspe <- function(bd, design, outcome) {
  f <- bd$fits
  f$rmspe_placebo[f$arm == "new_assets_branch" & f$design == design & f$outcome == outcome]
}

#' RMSPE of each arm-2 design by series: the fit over the whole pre-period and
#' the holdout (weights fitted to 1983, prediction error over 1984-1988)
tab_arm2_fit <- function(res, bd) {
  rr <- unlist(arm2_runs, use.names = FALSE)
  series <- c("new_assets_total", "agriculture", "producing_industry", "services")
  value <- t(sapply(rr, function(r) c(
    vapply(series, function(o) res$rmspe_pre[res$run == r & res$outcome == o], 0),
    vapply(series, function(o) holdout_rmspe(bd, r, o), 0))))
  cells <- matrix(apply(value, 2, num, digits = 2), nrow = length(rr))
  # Column groups: a spanning label over each set of four series, with a rule
  # under each label instead of the full rule under the first row.
  f <- bd$fits[bd$fits$arm == "new_assets_branch", ]
  top <- sprintf(paste0(" & \\SetCell[c=4]{c} Fit %s--%d & & & & ",
                        "\\SetCell[c=4]{c} Holdout %d--%d & & & \\\\"),
                 sub("-.*", "", f$fit_years[1]), first_treated_year - 1L,
                 unique(f$treatment_year), first_treated_year - 1L)
  rules <- c("  hline{2} = {1}{0pt},",
             "  hline{2} = {2-5,6-9}{wd = \\cmidrulewidth, endpos, lr},",
             "  hborder{3} = {abovespace = \\aboverulesep, belowspace = \\belowrulesep},",
             "  hline{3} = {\\lightrulewidth, solid},",
             "  colsep = 3pt, column{1} = {leftsep = 0pt}, column{Z} = {rightsep = 0pt},")
  tex <- tblr_body(rep(c("\nTotal", "\nAgric.", "Prod.\nind.", "\nServices"), 2),
                   arm2_short[rr], cells, "l *{8}{X[r]}",
                   groups = rep(names(arm2_runs), lengths(arm2_runs)),
                   extra_inner = rules, top = top)
  csv <- data.frame(run = rr, value, check.names = FALSE)
  names(csv)[-1] <- c(paste0("rmspe_pre_", series), paste0("rmspe_holdout_", series))
  write_table("tab_arm2_fit", tex, csv)
}

tab_arm2_loo <- function(runs) {
  rr <- unlist(arm2_shown, use.names = FALSE)
  rows <- stack_rows(lapply(rr, function(r) stack_rows(lapply(runs[[r]]$spec$outcomes, function(o) {
    lr <- loo_range(runs[[r]], o)
    t <- runs[[r]]$test
    data.frame(run = r, outcome = o, gap_main = t$mean_post_gap[t$outcome == o], runs = lr$n,
               gap_min = lr$min, donor_min = lr$donor_min, gap_max = lr$max, donor_max = lr$donor_max)
  }))))
  cells <- t(sapply(rr, function(r) vapply(arm2_series[1:4], function(o) {
    x <- rows[rows$run == r & rows$outcome == o, ]
    # Two lines per cell: the main fit, then the range ("{}" keeps "[" from
    # being read as the optional argument of "\\").
    sprintf("{%s\\\\{}[%s, %s]}", num(x$gap_main, 1), num(x$gap_min, 1), num(x$gap_max, 1))
  }, "")))
  tex <- tblr_body(c("\nTotal", "\nAgriculture", "Producing\nindustry", "\nServices"),
                   arm2_short[rr], cells, "l *{4}{X[r]}",
                   groups = rep(names(arm2_shown), lengths(arm2_shown)))
  write_table("tab_arm2_loo", tex, rows)
}

tab_arm2_spill <- function(robust, bd) {
  runs <- c("spill_trade", "mo_concat_spill", "mo_avg_spill",
            "mo_concat_plus_gdp_spill", "mo_avg_plus_gdp_spill")
  rb <- robust[robust$arm == "new_assets_branch", ]
  value <- t(sapply(runs, function(r) {
    c(donors = unique(rb$donors[rb$variant == r]),
      vapply(arm2_series[1:4], function(o) rb[[gap_col]][rb$variant == r & rb$outcome == o], 0),
      holdout_total = holdout_rmspe(bd, r, "new_assets_total"))
  }))
  cells <- cbind(as.character(value[, "donors"]), apply(value[, 2:5, drop = FALSE], 2, num, digits = 1),
                 num(value[, "holdout_total"], 2))
  cells <- matrix(cells, nrow = length(runs))
  short <- arm2_short[sub("_spill$", "", sub("^spill_trade$", "full_path", runs))]
  group <- c("Separate fits", rep("Multiple outcomes: branches", 2),
             rep("Multiple outcomes: branches + real GDP", 2))
  tex <- tblr_body(c("\nDonors", "\nTotal", "\nAgriculture", "Producing\nindustry", "\nServices",
                     "Holdout\ntotal"),
                   short, cells, "X[l] *{6}{r}", groups = group)
  write_table("tab_arm2_spill", tex, data.frame(run = runs, value, check.names = FALSE))
}

#' Leave-one-out range of a headline series (mean post-period gap)
loo_range <- function(h, o) {
  x <- h$paths[h$paths$outcome == o & h$paths$run == "leave_one_out" & h$paths$period == "post", ]
  g <- tapply(x$gap, x$excluded, mean)
  list(min = min(g), max = max(g), donor_min = names(g)[which.min(g)],
       donor_max = names(g)[which.max(g)], n = length(g))
}

#' Robustness of every series in one table: a block of rows per check and a
#' column per series (`cols`, each list(robust, headline, outcome, spec_of):
#' the robustness summary and headline of the column's vintage and arm, and
#' `spec_of(variant)`, the variant's specification there). First row of a
#' block: the mean post-period gap (a star: outside the range of the
#' headline's placebo gaps of that series); then the permutation p-value in
#' brackets (checks with a permutation test).
tab_robustness <- function(cols, header) {
  # Short row labels, so that none wraps; the table note defines the checks.
  checks <- c(full_path = "Full outcome path", blocks3 = "3 averages + covariates",
              spill_trade = "No trade-exposed donors", timing_1990 = "First treated year 1990",
              backdate = sprintf("Backdated to %d", backdate_year), donors_stan76 = "STAN-8 donors from 1976",
              loo_min = "Leave-one-out, lowest", loo_max = "Leave-one-out, highest",
              rate = "Investment rate", mo_concat_rate = "Investment rate, concatenated",
              mo_concat = "Concatenated weights")
  labels <- unname(checks)
  checks <- names(checks)
  stat <- function(col, v) {
    out <- c(gap = NA_real_, p = NA_real_, within = NA_real_)
    if (v %in% c("loo_min", "loo_max")) {
      out[["gap"]] <- loo_range(col$headline, col$outcome)[[sub("loo_", "", v)]]
      return(out)
    }
    r <- col$robust[col$robust$arm == col$headline$arm & col$robust$variant == v &
                      col$robust$outcome == col$outcome, ]
    if (!nrow(r)) return(out)
    spec <- col$spec_of(v)
    if (identical(spec$checks, "full")) {
      t <- read_run(spec, "inference", "permutation_test.csv")
      out[["p"]] <- t$p_value[t$outcome == col$outcome]
    }
    # The gap column is named after the vintage's post-period.
    out[["gap"]] <- r[[grep("^mean_gap_[0-9]{4}_[0-9]{4}$", names(r), value = TRUE)]]
    out[["within"]] <- r$within_headline_placebo_range
    out
  }
  s <- lapply(cols, function(col) t(vapply(checks, function(v) stat(col, v), numeric(3))))
  pick <- function(k) sapply(s, function(x) x[, k])
  gap <- pick("gap")
  p <- pick("p")
  within <- pick("within")
  cells <- stub <- NULL
  for (i in seq_along(checks)) {
    g <- num(gap[i, ], 2)
    g[which(within[i, ] == 0)] <- paste0(g[which(within[i, ] == 0)], "$^{*}$")
    cells <- rbind(cells, g)
    stub <- c(stub, labels[i])
    if (any(!is.na(p[i, ]))) {
      cells <- rbind(cells, ifelse(is.na(p[i, ]), "", sprintf("[%s]", num(p[i, ], 3))))
      stub <- c(stub, "")
    }
  }
  # Headings of one to three lines, aligned on their last line.
  tex <- tblr_body(header, stub, unname(cells), sprintf("X[l] *{%d}{r}", length(cols)),
                   extra_inner = c("  colsep = 4pt,", "  row{1} = {b},"))
  csv <- data.frame(check = rep(checks, length(cols)), column = rep(names(cols), each = length(checks)),
                    mean_gap = c(gap), p_value = c(p),
                    within_headline_placebo_range = as.logical(c(within)))
  write_table("tab_robustness", tex, csv)
}

#' The results of the listed runs over the post-period, the shorter window
#' and the years after it (the Revision-2005 run only)
#'
#' `runs`: list of list(group, label, full, outcome): a loaded run
#' (`load_run()`) and one of its series.
tab_windows <- function(runs) {
  late <- seq.int(report_sub_end_year + 1L, post_end_year)

  vals <- do.call(rbind, lapply(runs, function(r) {
    tf <- r$full$test[r$full$test$outcome == r$outcome, ]
    ts <- window_test(r$full, sub_period_years())
    ts <- ts[ts$outcome == r$outcome, ]
    m <- r$full$paths[r$full$paths$run == "main" & r$full$paths$outcome == r$outcome, ]
    data.frame(group = r$group, row = r$label, outcome = r$outcome, units = tf$units,
               mean_gap_full = tf$mean_post_gap, p_full = tf$p_value,
               mean_gap_sub = ts$mean_post_gap, p_sub = ts$p_value,
               mean_gap_late = mean(m$gap[m$year %in% late]))
  }))
  cells <- cbind(num(vals$mean_gap_full, 2), num(vals$p_full, 3), num(vals$mean_gap_sub, 2),
                 num(vals$p_sub, 3), num(vals$mean_gap_late, 2))
  late_label <- paste0(min(late), "–", max(late))
  tex <- tblr_body(c(paste0("Mean gap\n", post_dash), "\np-value", paste0("Mean gap\n", sub_period_label("–")), "\np-value",
                     paste0("Mean gap\n", late_label)),
                   vals$row, cells, "X[l] *{5}{r}", groups = vals$group)
  names(vals)[names(vals) == "mean_gap_full"] <- paste0("mean_gap_", post_period_label("_"))
  names(vals)[names(vals) == "p_full"] <- paste0("p_", post_period_label("_"))
  names(vals)[names(vals) == "mean_gap_sub"] <- paste0("mean_gap", sub_suffix)
  names(vals)[names(vals) == "p_sub"] <- paste0("p", sub_suffix)
  names(vals)[names(vals) == "mean_gap_late"] <- paste0("mean_gap_", min(late), "_", max(late))
  write_table("tab_windows", tex, vals)
  vals
}

tab_conformal <- function(h1, h2) {
  rows <- rbind(data.frame(h = 1, outcome = "gfcf_total"),
                data.frame(h = 2, outcome = h2$spec$outcomes))
  hs <- list(h1, h2)
  value <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
    h <- hs[[rows$h[i]]]
    o <- rows$outcome[i]
    cm <- h$cwz[h$cwz$outcome == o, ]
    t <- h$test[h$test$outcome == o, ]
    data.frame(arm = h$arm, outcome = o, mean_gap = t$mean_post_gap, p_perm = t$p_value,
               p_perm_min = 1 / t$units, p_cwz = cm$p_joint_mb, p_cwz_min = cm$p_joint_mb_min,
               cwz_rejected = cm$years_rejected, post_years = cm$T1)
  }))
  # The smallest attainable p-values belong in the table note.
  cells <- cbind(num(value$mean_gap, 1), num(value$p_perm, 3), num(value$p_cwz, 3),
                 sprintf("%d of %d", value$cwz_rejected, value$post_years))
  stub <- ifelse(value$arm == "gfcf_total", a1_text("Var. 1: GFCF", "Var. 1: new fixed assets"),
                 paste("Var. 2:", series_label[value$outcome]))
  tex <- tblr_body(c("Mean\ngap", "Permutation\np-value", "CWZ joint\np-value",
                     "CWZ years\nrejected"),
                   stub, cells, "X[l] *{4}{r}")
  write_table("tab_conformal", tex, value)
}

#' The 3-block design's V search (multiple starts and, separately, genoud;
#' 20_ `multistart_synth()`), from the search trace of every fit
#' (v_multistart.csv)
tab_blocks3 <- function(b3) {
  tr <- read_run(b3$spec, "v_multistart.csv")
  tr$excluded[is.na(tr$excluded)] <- ""
  main <- tr[tr$run == "main", ]
  refits <- tr[tr$run != "main", ]
  n_refits <- length(unique(paste(refits$run, refits$treated_unit, refits$excluded)))
  won <- refits$search[refits$best]
  of <- function(s) {
    x <- main$rmspe_pre[main$search == s]
    if (all(is.na(x))) "failed" else num(min(x, na.rm = TRUE), 4)
  }
  search_name <- c(synth = "Synth's own starts", restart = "a restart", genoud = "genoud")
  rows <- c(
    "V search of the main fit (pre-RMSPE)" =
      sprintf("Synth's own starts %s; best of %d restarts %s; genoud %s; kept: %s", of("synth"),
              sum(main$search == "restart"), of("restart"), of("genoud"),
              search_name[[main$search[main$best]]]),
    "V search of the refits (in-time, in-space, leave-one-out)" =
      sprintf("%d refits; best fit from genoud in %d, a restart in %d, Synth's own starts in %d; genoud failed in %d",
              n_refits, sum(won == "genoud"), sum(won == "restart"), sum(won == "synth"),
              sum(refits$search == "genoud" & is.na(refits$rmspe_pre)))
  )
  stub <- names(rows)
  body <- c("\\begin{booktabs}{", "  colspec = {X[1,l] X[1.25,l]},", "}",
            "Check & Result \\\\",
            paste0(stub, " & ", gsub("%", "\\\\%", unname(rows)), " \\\\"),
            "\\end{booktabs}")
  write_table("tab_blocks3", body, data.frame(check = stub, result = unname(rows)))
}

# ---------------------------------------------------------------------------
# Script mode
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  h1 <- load_headline("gfcf_total")
  h2 <- load_headline("new_assets_branch")
  rate1 <- load_rate("gfcf_total")
  rate2 <- load_rate("new_assets_branch")
  robust <- read_out("summary", "robustness_table.csv")
  # Its gap column is named after the run's post-period.
  require_columns(robust, gap_col, "robustness_table.csv")

  # The arm-2 multiple-outcome runs with full checks.
  mo <- lapply(stats::setNames(nm = unlist(mo_groups, use.names = FALSE)),
               function(v) load_run("new_assets_branch", v))

  # The arm-1 3-block design with full checks (appendix). It is run as the
  # complement, the selection's runner-up (01_ `complement_variant()`); this
  # script's texts are written for the 3-block design.
  check(identical(complement_variant("gfcf_total"), "blocks3"),
        "the arm-1 complement (the selection's runner-up) is not blocks3; update 40_outputs.R.")
  b3 <- load_run("gfcf_total", "blocks3")
  # Backdated fits of every design (48_backdate.R).
  bd <- load_backdate()

  # ADH set for both headlines and, in the appendix, for the concatenated
  # multiple-outcome estimator (best arm-2 holdout; Sun et al.'s and Tian et
  # al.'s main form) and the 3-block design. The headlines' path figures also
  # show the donor mean (ADH Figs. 1 and 2 in one figure);
  # the alternative designs show the headline's synthetic control instead
  # (3-block design: no path figure, its line is in fig_overview_a1).
  sets <- list(a1 = h1, a2 = h2, a2_mo = mo$mo_concat, a1_blocks3 = b3)
  refs <- list(a1 = NULL, a2 = NULL, a2_mo = plot_view(h2))
  for (sfx in names(sets)) {
    h <- plot_view(sets[[sfx]])
    oc <- h$spec$outcomes
    if (sfx != "a1_blocks3") {
      save_figure(fig_path(h, donor_mean = sfx %in% c("a1", "a2"), reference = refs[[sfx]]),
                  paste0("fig_path_", sfx), panel_height(oc))
    }
    save_figure(fig_placebo_gaps(h), paste0("fig_placebo_gaps_", sfx),
                panel_height(oc, grid = 19))
    # Permutation ratios and leave-one-out (arm 2: rows of
    # fig_ratios_a2_estimators and columns of fig_loo_a2 instead).
    if (h$arm == "gfcf_total") {
      save_figure(fig_ratios(h), paste0("fig_ratios_", sfx), panel_height(oc, single = 8))
      save_figure(fig_loo(list(h)), paste0("fig_loo_", sfx), panel_height(oc))
    }
    # Backdating, combined with the in-time placebo, for the arm-1 designs
    # (arm 2: columns of fig_backdate_mo and panels of fig_backdate_main).
    if (h$arm == "gfcf_total") {
      save_figure(fig_backdate(bd, h$arm, h$variant, oc), paste0("fig_backdate_", sfx), panel_height(oc))
    }
  }
  # Leave-one-out of the separate fits and the concatenated design side by side.
  save_figure(fig_loo(list(full_path = plot_view(h2), mo_concat = plot_view(mo$mo_concat))),
              "fig_loo_a2", 19)
  tab_balance_a1(h1, b3)
  tab_balance_a2(h2, mo$mo_concat)

  # Extensions.
  sel <- read_out("selection", "selection_table.csv")
  tab_selection(sel)
  a2 <- c(list(full_path = h2), mo)
  res2 <- arm2_results(a2)
  tab_arm2_estimators(res2, arm2_shown[1:2], "tab_arm2_estimators")
  tab_arm2_estimators(res2, arm2_runs, "tab_arm2_estimators_all")
  tab_arm2_fit(res2, bd)
  tab_arm2_loo(a2)
  tab_arm2_spill(robust, bd)
  tab_conformal(h1, h2)
  tab_blocks3(b3)
  # The shorter reporting window (the Revision-2005 run only).
  if (has_sub_window) {
    a1_group <- a1_text("Variant 1: GFCF", "Variant 1: new fixed assets")
    a2_rows <- function(group, h) {
      lapply(h2$spec$outcomes, function(o) list(group = group, label = unname(series_label[o]), full = h, outcome = o))
    }
    tab_windows(c(
      list(list(group = a1_group, label = "Full outcome path", full = h1, outcome = "gfcf_total"),
           list(group = a1_group, label = "3 outcome averages + covariates", full = b3, outcome = "gfcf_total"),
           list(group = a1_group, label = rate1$label, full = rate1, outcome = "gfcf_total")),
      a2_rows("Variant 2: full outcome path (separate fits)", h2),
      a2_rows("Variant 2: multiple outcomes, concatenated", mo$mo_concat)))
  }
  save_figure(fig_rate(rate1), "fig_rate_a1", 6)
  # StaLa-only items (14_ outputs), not drawn in the Revision-2005 run.
  if (stala_items) {
    save_figure(fig_concept_drift(h1, h2, rate1, rate2), "fig_concept_drift", 6)
    seam <- read_out("diagnostics", "seam", "seam_series.csv")
    save_figure(fig_seam_overlay(seam), "fig_seam_overlay", 11)
    save_figure(fig_seam_shifts(seam), "fig_seam_shifts", 5)
  }
  # The spillover check: `spill_trade` against its
  # headline, loaded with the same checks.
  sp <- list(a1 = load_run("gfcf_total", "spill_trade"),
             a2 = load_run("new_assets_branch", "spill_trade"))
  for (sfx in names(sp)) {
    h <- plot_view(sp[[sfx]])
    save_figure(fig_path(h, reference = plot_view(list(a1 = h1, a2 = h2)[[sfx]])),
                paste0("fig_spill_", sfx), panel_height(h$spec$outcomes))
  }

  # Multiple-outcome comparison, weights, low-rank diagnostic and
  # leave-one-outcome-out fit.
  save_figure(fig_estimator_gaps(c(list(full_path = h2), mo), groups = mo_shown),
              "fig_arm2_estimators_gaps_all", 19)
  # Permutation ratios of the separate fits and the branch-only designs.
  save_figure(fig_ratios_estimators(c(list(full_path = h2), mo[mo_shown[[1]]])),
              "fig_ratios_a2_estimators", 9)
  # Overview of the main designs (Revision-2005 run only): this run's designs
  # and, in arm 1, the earlier vintage's (default
  # run), each loaded with the full checks of load_run().
  if (overview_items) {
    ov <- list(rev = list(fp = h1, b3 = b3),
               old = lapply(c(fp = "full_path", b3 = "blocks3"), function(v) {
                 load_run("gfcf_total", v, spec = stala_specification("gfcf_total", v))
               }))
    # 6 cm plus the extra legend rows (two and one), so that the plot area
    # matches that of the 6 cm figures with a one-row legend.
    save_figure(fig_overview_a1(ov), "fig_overview_a1", 6.9)
    save_figure(fig_overview_a2(h2, mo), "fig_overview_a2", 6.45)
    # Robustness of every series, with the earlier vintage's arm 1 as a column.
    old <- stala_env()
    a2_col <- function(o) {
      list(robust = robust, headline = h2, outcome = o,
           spec_of = function(v) variant_specification("new_assets_branch", v))
    }
    tab_robustness(c(
      list(a1 = list(robust = robust, headline = h1, outcome = "gfcf_total",
                     spec_of = function(v) variant_specification("gfcf_total", v)),
           a1_earlier_vintage = list(
             robust = utils::read.csv(file.path(scm_root, old$output_rel("summary", "robustness_table.csv"))),
             headline = ov$old$fp, outcome = "gfcf_total",
             spec_of = function(v) old$variant_specification("gfcf_total", v))),
      lapply(stats::setNames(nm = h2$spec$outcomes), a2_col)),
      header = c("Variant 1", "Variant 1,\nearlier\nvintage", "Variant 2\ntotal", "Agriculture",
                 "Producing\nindustry", "Services"))
  }
  save_figure(fig_mo_singular_values(), "fig_mo_singular_values", 6)
  tab_mo_leave_one_out()
  # Backdating of the arm-2 designs: the separate fits and the branch-only
  # designs in one figure (the designs with real GDP are in `tab_backdate`
  # only); then the backdating tables.
  oc2 <- arms$new_assets_branch$outcomes
  save_figure(fig_backdate(bd, "new_assets_branch", c("full_path", mo_shown[[1]]), oc2),
              "fig_backdate_mo", 17)
  # Main text: arm 1 and the concatenated design's sectors in one figure.
  save_figure(fig_backdate_main(bd), "fig_backdate_main", 10)
  # Donor weights of the full and the backdated fits: one table per arm.
  tab_weights_a1(bd)
  mo_all <- unlist(mo_shown, use.names = FALSE)
  tab_weights_a2(bd, c(
    stats::setNames(lapply(h2$spec$outcomes, function(o) c("full_path", o)),
                    paste("Separate fits:", tolower(series_label[h2$spec$outcomes]))),
    stats::setNames(lapply(mo_all, function(v) c(v, "new_assets_total")),
                    paste("Multiple outcomes:", sub("^B", "b", mo_design_label(mo_all))))))
  # One table: aggregate investment, then the separate fits and the shown
  # multiple-outcome designs, without and with real GDP, for each arm-2 series.
  tab_backdate_summary(bd, rbind(
    data.frame(arm = "gfcf_total", design = "full_path", outcome = "gfcf_total",
               group = a1_text("Variant 1: GFCF", "Variant 1: new fixed assets"),
               label = "Full outcome path"),
    do.call(rbind, lapply(c("full_path", mo_all), function(v) {
      data.frame(arm = "new_assets_branch", design = v, outcome = h2$spec$outcomes,
                 group = if (v == "full_path") "Variant 2: full outcome path (separate fits)"
                         else paste0("Variant 2: ", tolower(estimator_line[[v]]), " multiple outcomes",
                                     if (v %in% mo_groups[[2]]) " + real GDP" else ""),
                 label = unname(series_label[h2$spec$outcomes]))
    }))))

  write_run_record(thesis_dir)
}
