##########################################################################
# Thesis figures and tables (README §7, "Outputs"), rebuilt from saved
# outputs only; nothing is estimated here.
#
# - The ADH (2010, 2015) set for the selected design of each arm, the arm-2
#   concatenated multiple-outcome design (`_a2_mo`) and the arm-1 3-block
#   complement (`_a1_blocks3`): paths with the donor mean or the headline's
#   synthetic control as reference, in-space placebo gaps (also divided by
#   each unit's pre-period RMSPE, after Born et al. 2019), post/pre RMSPE
#   ratios, backdating with the in-time placebo (48_), leave-one-out, donor
#   weights and predictor balance.
# - Extensions: estimator selection, the arm-2 estimator comparison, the
#   robustness tables, the conformal table (41_), the 3-block V search, the
#   arm-1 rate, the spillover check (`fig_spill_*`), the multiple-outcome
#   weights and low-rank diagnostic (45_), and the StaLa-only seam and
#   concept-drift figures (14_).
# - Revision-2005 run only: `tab_windows` (results over 1989-2006, 1989-2002
#   and 2003-2006; the shorter window reuses the saved placebo paths, since
#   the weights depend on the fit years only) and the overview figures
#   (`fig_overview_a1` also reads the StaLa run's arm-1 fits).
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

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}
# read_run_paths() and permutation_ratios() of the permutation test.
if (!exists("permutation_ratios")) source_module("30_inference.R")

# ---------------------------------------------------------------------------
# Settings and labels
# ---------------------------------------------------------------------------

thesis_rel <- output_rel("thesis")
thesis_dir <- file.path(scm_root, thesis_rel)

# Table texts are written for the StaLa post-period 1989-2002; `period_text()`
# puts the run's last year into them (Revision 2005: 2006). In the
# Revision-2005 run the shorter window 1989-2002 is written as a token and
# filled in last (`sub_text()`). Both are no-ops in the StaLa run.
period_text <- function(x) {
  if (post_end_year == 2002L) return(x)
  x <- gsub("1989\textendash 2002", paste0("1989\textendash ", post_end_year), x, fixed = TRUE)
  x <- gsub("1989–2002", paste0("1989–", post_end_year), x, fixed = TRUE)
  gsub("through 2002", paste("through", post_end_year), x, fixed = TRUE)
}
gap_col <- mean_gap_column()
has_sub_window <- length(sub_period_years()) > 0L
sub_suffix <- if (has_sub_window) paste0("_", sub_period_label("_")) else ""
sub_utf_token <- "@SUBPERIODUTF@"
sub_text <- function(x) {
  if (!has_sub_window) return(x)
  gsub(sub_utf_token, paste0(first_treated_year, "–", report_sub_end_year), x, fixed = TRUE)
}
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
series_short <- c(gfcf_total = a1_text("GFCF", "New fixed assets"), new_assets_total = "Total",
                  agriculture = "Agriculture",
                  producing_industry = "Producing ind.", services = "Services",
                  total_gfcf = "Total GFCF")

country_name <- c(AUS = "Australia", AUT = "Austria", BEL = "Belgium", DNK = "Denmark",
                  FRA = "France", GRC = "Greece", ITA = "Italy", JPN = "Japan",
                  NLD = "Netherlands", NZL = "New Zealand", NOR = "Norway", PRT = "Portugal",
                  ESP = "Spain", CHE = "Switzerland", GBR = "United Kingdom",
                  USA = "United States", DEW_WEST10 = "West10")
unit_name <- function(u) unname(country_name[u])

#' Country name in running text ("the Netherlands")
country_ref <- function(u) {
  n <- unit_name(u)
  ifelse(u %in% c("NLD", "GBR", "USA"), paste("the", n), n)
}

variant_label <- c(
  full_path = "Full outcome path",
  blocks1 = "1 outcome block + covariates",
  blocks2 = "2 outcome blocks + covariates",
  blocks3 = "3 outcome blocks + covariates",
  donors_stan76 = "STAN-8 donors from 1976",
  timing_1990 = "First treated year 1990",
  backdate = sprintf("Backdated to %d", backdate_year),
  spill_trade = "Trade-exposed donors excluded",
  rate = "Investment rate (pp of GDP)",
  mo_concat = "MO, concatenated",
  mo_avg = "MO, averaged",
  mo_combined = "MO, combined",
  mo_concat_plus_gdp = "MO + real GDP, concatenated",
  mo_avg_plus_gdp = "MO + real GDP, averaged",
  mo_combined_plus_gdp = "MO + real GDP, combined",
  mo_concat_spill = "MO, concatenated, trade-exposed excluded",
  mo_avg_spill = "MO, averaged, trade-exposed excluded",
  mo_combined_spill = "MO, combined, trade-exposed excluded",
  mo_concat_plus_gdp_spill = "MO + real GDP, concatenated, trade-exposed excl.",
  mo_avg_plus_gdp_spill = "MO + real GDP, averaged, trade-exposed excl.",
  mo_combined_plus_gdp_spill = "MO + real GDP, combined, trade-exposed excl.",
  mo_concat_rate = "MO, concatenated, investment rate (pp of GDP)"
)
#' Variant label
label_of <- function(v) unname(variant_label[v])

# ---------------------------------------------------------------------------
# Inputs
# ---------------------------------------------------------------------------

read_out <- function(..., required = character()) {
  file <- file.path(scm_root, output_rel(...))
  if (!file.exists(file)) stop("Missing ", file, "; run the script that writes it first.", call. = FALSE)
  x <- utils::read.csv(file)
  require_columns(x, required, file)
  x
}
read_run <- function(spec, ..., required = character()) {
  file <- file.path(scm_root, "Output", spec$output_dir, ...)
  if (!file.exists(file)) {
    stop("Missing ", file, "; run run_headline.R / 30_inference.R for ", spec$variant_id, ".",
         call. = FALSE)
  }
  check_saved_specification(spec)
  x <- utils::read.csv(file)
  require_columns(x, required, file)
  x
}
close_to <- function(a, b, tol = 1e-8) {
  length(a) == length(b) && all(abs(a - b) <= tol * pmax(1, abs(b)))
}
check <- function(ok, ...) if (!isTRUE(ok)) stop(..., call. = FALSE)

path_cols <- c("outcome", "run", "treated_unit", "excluded", "year", "treated", "synthetic",
               "gap", "period")

#' Weights with the solver's tiny negative values set to zero (values of
#' order -1e-9 from augsynth are rounding errors). A negative weight below
#' -1e-6 is an error.
clean_weights <- function(w, label) {
  check(all(w$weight > -1e-6), label, ": negative weights below -1e-6.")
  w$weight[w$weight < 0] <- 0
  w
}

#' One run (`variant` of an arm) with its saved outputs; `conformal` also
#' reads the conformal summaries (headlines only). `spec`: another vintage's
#' specification (`stala_specification()`, for the overview figure)
load_run <- function(arm, variant, conformal = FALSE, spec = variant_specification(arm, variant)) {
  paths <- read_run(spec, "paths.csv", required = path_cols)
  paths$excluded[is.na(paths$excluded)] <- ""
  saved <- read_run(spec, "weights.csv", required = c("outcome", "unit", "weight"))
  h <- list(
    arm = arm, variant = variant, spec = spec, paths = paths,
    weights = clean_weights(saved, spec$output_dir),
    # The multiple-outcome runs save their balance in another layout (45_);
    # only the headlines' balance enters the tables.
    balance = read_run(spec, "balance.csv",
                       required = if (identical(spec$estimator, "multiout")) "outcome" else
                         c("outcome", "predictor", "treated", "synthetic",
                           "donor_mean_pop_weighted", "role")),
    fit = read_run(spec, "fit.csv", required = c("outcome", "rmspe_pre", "mean_post_gap",
                                                  "mean_post_gap_pct_of_synthetic")),
    ratios = read_run(spec, "inference", "permutation_ratios.csv",
                      required = c("outcome", "unit", "is_treated", "post_pre_ratio",
                                   "ratio_rank", "in_plot_filter", "rmspe_pre")),
    test = read_run(spec, "inference", "permutation_test.csv",
                    required = c("outcome", "units", "ratio_rank", "p_value", "mean_post_gap"))
  )
  if (conformal) {
    h$cwz <- read_run(spec, "inference", "cwz_summary.csv",
                      required = c("outcome", "run", "T0", "T1", "p_joint_mb", "p_joint_mb_min",
                                   "years_rejected", "p_year_min", "alpha"))
  }
  h
}

#' One headline (`full_path` of an arm), checked
load_headline <- function(arm) {
  check(identical(unname(selected_variants()[[arm]]), "full_path"),
        arm, ": the selected estimator is not full_path; update 40_outputs.R.")
  load_run(arm, "full_path", conformal = TRUE)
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
# The donor weights of every fit, placebo and leave-one-out run depend on the
# fit years only, so the results over a shorter window inside the post-period
# follow from the saved paths: the post years after the window are relabelled
# "other", and 30_'s permutation_ratios() recomputes the post/pre RMSPE
# ratios, ranks and mean gaps. The p-value is rank / units, as
# Synth::synth_mspe_test()'s.

#' A path table with the post years outside `years` relabelled "other" (main,
#' in-space and leave-one-out runs; the in-time placebo keeps its periods)
window_paths <- function(paths, years) {
  out <- paths$run %in% c("main", "in_space", "leave_one_out") & paths$period == "post" &
    !paths$year %in% years
  paths$period[out] <- "other"
  paths
}

#' Permutation ratios and test of a saved run over the post years `years`
window_permutation <- function(spec, years) {
  ratios <- permutation_ratios(window_paths(read_run_paths(spec), years), spec)
  test <- do.call(rbind, lapply(spec$outcomes, function(o) {
    r <- ratios[ratios$outcome == o, ]
    t <- r[r$is_treated, ]
    data.frame(outcome = o, units = nrow(r), ratio_rank = t$ratio_rank,
               p_value = t$ratio_rank / nrow(r), mean_post_gap = t$mean_post_gap,
               mean_post_gap_pct_of_synthetic = t$mean_post_gap_pct_of_synthetic,
               rmspe_pre = t$rmspe_pre, rmspe_post = t$rmspe_post,
               post_pre_ratio = t$post_pre_ratio)
  }))
  list(ratios = ratios, test = test)
}

#' A loaded run (`load_run()`) over the post years `years`: paths relabelled,
#' ratios, test and the fit's post-period numbers recomputed
window_view <- function(h, years) {
  p <- window_permutation(h$spec, years)
  w <- h
  w$paths <- window_paths(h$paths, years)
  w$ratios <- p$ratios[p$ratios$outcome %in% h$ratios$outcome, ]
  w$test <- p$test[p$test$outcome %in% h$test$outcome, ]
  t <- p$test[match(h$fit$outcome, p$test$outcome), ]
  for (k in c("mean_post_gap", "mean_post_gap_pct_of_synthetic", "rmspe_post", "post_pre_ratio")) {
    if (k %in% names(w$fit)) w$fit[[k]] <- t[[k]]
  }
  w$window <- years
  w
}

#' The investment-rate run (`load_rate()`) over the post years `years`
window_rate <- function(rate, years) {
  p <- window_permutation(rate$spec, years)
  w <- rate
  w$paths <- window_paths(rate$paths, years)
  w$test <- p$test
  t <- p$test[match(rate$fit$outcome, p$test$outcome), ]
  w$fit$mean_post_gap <- t$mean_post_gap
  w$fit$mean_post_gap_pct_of_synthetic <- t$mean_post_gap_pct_of_synthetic
  w
}

#' Donors' own series (the "treated" values of their in-space placebo runs),
#' years x donors in the order of `spec$donors`
donor_matrix <- function(x, spec) {
  sp <- x[x$run == "in_space", ]
  y0 <- sapply(spec$donors, function(d) {
    z <- sp[sp$treated_unit == d, ]
    z <- z[order(z$year), ]
    z$treated
  })
  rownames(y0) <- spec$plot_years
  y0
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
#' Year axis (every 5 years; every 4 for short windows such as the arm-2
#' in-time placebo) and a value axis with minus signs
year_scale <- function(years, by = 5) {
  breaks <- if (diff(range(years)) < 15) {
    seq(min(years), max(years), by = 4)
  } else {
    seq(1970, 2000, by = by)
  }
  list(ggplot2::scale_x_continuous(breaks = breaks, limits = range(years),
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

#' Facets by series for arm 2; nothing for a single series
series_facets <- function(outcomes, scales = "free_y") {
  if (length(outcomes) > 1L) ggplot2::facet_wrap(~series, ncol = 2, scales = scales) else NULL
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
panel_height <- function(outcomes, single = 7, grid = 11.5) if (length(outcomes) > 1L) grid else single

# ---------------------------------------------------------------------------
# ADH figures (both headlines)
# ---------------------------------------------------------------------------

main_rows <- function(h) {
  m <- h$paths[h$paths$run == "main", ]
  m$series <- series_factor(m$outcome, h$spec$outcomes)
  m
}

#' West10 and its synthetic control (ADH 2015 Fig. 2). `donor_mean`: also the
#' unweighted mean of the donors' own series (ADH 2015 Fig. 1, in the same
#' figure). `reference`: a checked headline run
#' whose synthetic control is drawn in grey, for the alternative designs.
fig_path <- function(h, donor_mean = FALSE, reference = NULL) {
  spec <- h$spec
  m <- h$paths[h$paths$run == "main", ]
  d <- rbind(data.frame(outcome = m$outcome, year = m$year, value = m$treated, line = "West10"),
             data.frame(outcome = m$outcome, year = m$year, value = m$synthetic,
                        line = "Synthetic West10"))
  styles <- styles_path
  if (donor_mean) {
    d <- rbind(d, do.call(rbind, lapply(spec$outcomes, function(o) {
      y0 <- donor_matrix(h$paths[h$paths$outcome == o, ], spec)
      data.frame(outcome = o, year = spec$plot_years, value = rowMeans(y0),
                 line = "Mean of the donors")
    })))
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
    band_layer(main_rows(h), spec$fit_years) + treatment_line(spec$treatment_year) +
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
#' titles carry the units, as the two columns have their own y scales.
fig_placebo_gaps <- function(h) {
  spec <- h$spec
  multi <- length(spec$outcomes) > 1L
  x <- h$paths[h$paths$run %in% c("main", "in_space"), ]
  units <- c(treated_unit, spec$donors)
  scaled <- do.call(rbind, lapply(spec$outcomes, function(o) {
    do.call(rbind, lapply(units, function(u) {
      z <- x[x$outcome == o & x$treated_unit == u, ]
      z <- z[order(z$year), ]
      s <- rmspe(z$gap[z$period == "pre"])
      z$gap <- z$gap / s
      z
    }))
  }))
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
  ggplot2::ggplot(d, ggplot2::aes(year, gap, group = grp, colour = line, linetype = line,
                                  linewidth = line)) +
    zero_line() + treatment_line(spec$treatment_year) +
    ggplot2::geom_line(data = d[d$line != "West10", ]) +
    ggplot2::geom_line(data = d[d$line == "West10", ]) +
    ggplot2::geom_text(data = counts, ggplot2::aes(x = -Inf, y = Inf, label = label),
                       inherit.aes = FALSE, hjust = -0.08, vjust = 1.3, size = (base_size - 1) / 2.845,
                       family = font_family, colour = grey_dark) +
    series_scales(styles) + year_scale(spec$plot_years) +
    ggplot2::facet_wrap(~facet, ncol = 2, scales = "free_y") +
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
                        scales = "free") +
    ggplot2::labs(x = "Ratio of post- to pre-treatment RMSPE", y = NULL) +
    theme_thesis() +
    ggplot2::theme(axis.title.x = ggplot2::element_text(size = base_size),
                   axis.ticks.y = ggplot2::element_blank())
}

# ---------------------------------------------------------------------------
# Backdating (48_backdate.R): one figure that combines the in-time placebo
# and the holdout. West10, the design's synthetic control fitted before the backdate
# year and carried through 2002, and, in light red, the design's synthetic
# control fitted on the full pre-period. Grey lines: the backdate year
# (dashed) and the first treated year 1989 (dotted).
# ---------------------------------------------------------------------------

backdate_label <- function(year) sprintf("Synthetic West10, fitted to %d", year - 1L)
full_label <- "Synthetic West10, full pre-period"

#' The backdated fits of 48_, checked against the full runs loaded here
load_backdate <- function(runs) {
  bd <- list(
    fits = read_out("diagnostics", "backdate", "backdate_fits.csv",
                    required = c("arm", "design", "outcome", "treatment_year", "fit_years",
                                 "rmspe_pre", "rmspe_pre_full", "mean_gap_placebo",
                                 "mean_gap_post", "mean_gap_post_full", "rmse_vs_full_post")),
    weights = read_out("diagnostics", "backdate", "backdate_weights.csv",
                       required = c("arm", "design", "outcome", "unit", "weight_backdate",
                                    "weight_full")),
    paths = read_out("diagnostics", "backdate", "backdate_paths.csv",
                     required = c("arm", "design", "outcome", "year", "treated", "synthetic", "gap",
                                  "period", "synthetic_full"))
  )
  bd$weights <- clean_weights(transform(bd$weights, weight = weight_backdate), "backdate_weights.csv")
  bd$weights$weight_backdate <- bd$weights$weight
  bd$weights$weight_full[bd$weights$weight_full < 0 & bd$weights$weight_full > -1e-6] <- 0
  # The 48_ full paths and weights are those of the runs loaded here, and the
  # backdate year is 01_'s.
  for (h in runs) {
    for (o in h$spec$outcomes) {
      p <- bd$paths[bd$paths$arm == h$arm & bd$paths$design == h$variant & bd$paths$outcome == o, ]
      m <- h$paths[h$paths$run == "main" & h$paths$outcome == o, ]
      m <- m[match(p$year, m$year), ]
      f <- bd$fits[bd$fits$arm == h$arm & bd$fits$design == h$variant & bd$fits$outcome == o, ]
      check(nrow(p) == length(h$spec$plot_years) && nrow(f) == 1L &&
              f$treatment_year == backdate_year &&
              close_to(p$synthetic_full, m$synthetic) && close_to(p$treated, m$treated),
            h$spec$output_dir, " [", o, "]: 48_backdate.R's outputs do not match this run; rerun 48_.")
    }
  }
  bd
}

#' Backdating figure of one design, by series
fig_backdate <- function(h, bd) {
  spec <- h$spec
  p <- bd$paths[bd$paths$arm == h$arm & bd$paths$design == h$variant &
                  bd$paths$outcome %in% spec$outcomes, ]
  year <- backdate_year
  d <- rbind(data.frame(outcome = p$outcome, year = p$year, value = p$treated, line = "West10"),
             data.frame(outcome = p$outcome, year = p$year, value = p$synthetic,
                        line = backdate_label(year)),
             data.frame(outcome = p$outcome, year = p$year, value = p$synthetic_full,
                        line = full_label))
  d$series <- series_factor(d$outcome, spec$outcomes)
  backdate_plot(d, year, series_facets(spec$outcomes))
}

#' Backdating figure of several designs: series x design
fig_backdate_designs <- function(bd, designs) {
  outcomes <- arms$new_assets_branch$outcomes
  p <- bd$paths[bd$paths$arm == "new_assets_branch" & bd$paths$design %in% designs &
                  bd$paths$outcome %in% outcomes, ]
  year <- unique(bd$fits$treatment_year[bd$fits$design %in% designs])
  d <- rbind(data.frame(design = p$design, outcome = p$outcome, year = p$year, value = p$treated,
                        line = "West10"),
             data.frame(design = p$design, outcome = p$outcome, year = p$year, value = p$synthetic,
                        line = backdate_label(year)),
             data.frame(design = p$design, outcome = p$outcome, year = p$year,
                        value = p$synthetic_full, line = full_label))
  d$series <- series_factor(d$outcome, outcomes)
  d$design <- factor(unname(estimator_line[d$design]), levels = unname(estimator_line[designs]))
  backdate_plot(d, year, ggplot2::facet_grid(series ~ design, scales = "free_y"), by = 10)
}

backdate_plot <- function(d, year, facet, by = 5) {
  styles <- stats::setNames(list(style(ink), style(accent, "22"), style(accent_light, "22")),
                            c("West10", backdate_label(year), full_label))
  d$line <- factor(d$line, levels = rev(names(styles)))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    ggplot2::geom_vline(xintercept = year - 0.5, linetype = "dashed", colour = grey_mid,
                        linewidth = 0.35) +
    treatment_line(first_treated_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(range(d$year), by = by) +
    ggplot2::labs(y = index_axis) + facet + theme_thesis()
}

fig_loo <- function(h) {
  spec <- h$spec
  x <- h$paths[h$paths$run %in% c("main", "leave_one_out"), ]
  d <- rbind(
    data.frame(outcome = x$outcome, year = x$year, value = x$synthetic,
               grp = paste(x$run, x$excluded),
               line = ifelse(x$run == "main", "Synthetic West10", "Leave-one-out")),
    with(x[x$run == "main", ], data.frame(outcome = outcome, year = year, value = treated,
                                          grp = "treated", line = "West10"))
  )
  d$series <- series_factor(d$outcome, spec$outcomes)
  d$line <- factor(d$line, levels = c("Leave-one-out", "Synthetic West10", "West10"))
  d <- d[order(d$line), ]
  styles <- list("West10" = style(ink), "Synthetic West10" = style(accent, "22"),
                 "Leave-one-out" = style("grey65", "22", line_thin))
  ggplot2::ggplot(d, ggplot2::aes(year, value, group = paste(outcome, grp), colour = line,
                                  linetype = line, linewidth = line)) +
    treatment_line(spec$treatment_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(spec$plot_years) +
    ggplot2::labs(y = index_axis) + series_facets(spec$outcomes) + theme_thesis()
}

# ---------------------------------------------------------------------------
# Extension figures
# ---------------------------------------------------------------------------

#' Rate run of an arm. The variant `rate` is built on the arm's
#' selected design (01_ `robustness_base()`); the rate has no selection of
#' its own.
load_rate <- function(arm) {
  base <- unname(selected_variants()[[arm]])
  spec <- variant_specification(arm, "rate")
  paths <- read_run(spec, "paths.csv", required = path_cols)
  fit <- read_run(spec, "fit.csv", required = c("outcome", "rmspe_pre", "mean_post_gap",
                                                 "mean_post_gap_pct_of_synthetic"))
  test <- read_run(spec, "inference", "permutation_test.csv",
                   required = c("outcome", "ratio_rank", "units", "p_value"))
  list(spec = spec, base = base, paths = paths, fit = fit, test = test)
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
#' series the estimations used; reproduces 14_'s seam_concept_drift.csv
fig_concept_drift <- function(h1, h2, rate1, rate2) {
  pick <- function(paths, outcome) {
    m <- paths[paths$run == "main" & paths$outcome == outcome, c("year", "treated")]
    m[order(m$year), ]
  }
  years <- intersect(h2$spec$plot_years, h1$spec$plot_years)
  series <- list(
    index = list(gfcf = pick(h1$paths, "gfcf_total"), new = pick(h2$paths, "new_assets_total")),
    rate = list(gfcf = pick(rate1$paths, "gfcf_total"), new = pick(rate2$paths, "new_assets_total"))
  )
  drift <- read_out("diagnostics", "seam", "seam_concept_drift.csv",
                    required = c("scale", "mean_1976_1988", "mean_1989_2002"))
  for (s in names(series)) {
    g <- series[[s]]$gfcf[series[[s]]$gfcf$year %in% years, ]
    n <- series[[s]]$new[series[[s]]$new$year %in% years, ]
    check(identical(g$year, n$year), "concept drift: years differ.")
    diff <- n$treated - g$treated
    # The rate has two identical rows (own winner and index estimator), as it
    # follows the index selection.
    ref <- unique(drift[drift$scale == c(index = "log_index", rate = "rate")[[s]],
                        c("mean_1976_1988", "mean_1989_2002")])
    check(close_to(mean(diff[n$year <= 1988]), ref$mean_1976_1988, 1e-6) &&
            close_to(mean(diff[n$year >= 1989]), ref$mean_1989_2002, 1e-6),
          "concept drift (", s, "): the treated series do not reproduce seam_concept_drift.csv.")
  }
  panels <- c(index = paste0("Log index (log points relative to 1976", en, "1978)"),
              rate = "Rate (% of nominal GDP)")
  d <- do.call(rbind, lapply(names(series), function(s) {
    rbind(data.frame(panel = panels[[s]], year = series[[s]]$gfcf$year,
                     value = series[[s]]$gfcf$treated, line = "GFCF (arm 1)"),
          data.frame(panel = panels[[s]], year = series[[s]]$new$year,
                     value = series[[s]]$new$treated, line = "New fixed assets (arm 2)"))
  }))
  d <- d[d$year %in% years, ]
  d$panel <- factor(d$panel, levels = panels)
  styles <- list("GFCF (arm 1)" = style(ink), "New fixed assets (arm 2)" = style(grey_mid))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    treatment_line(first_treated_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(years) +
    ggplot2::facet_wrap(~panel, ncol = 2, scales = "free_y") +
    ggplot2::labs(y = NULL) + theme_thesis()
}

seam_label <- c(new_assets_total = "Total", agriculture = "Agriculture",
                producing_industry = "Producing industry", services = "Services")

fig_seam_overlay <- function() {
  s <- read_out("diagnostics", "seam", "seam_series.csv",
                required = c("outcome", "year", "stala_index", "vgrdl_index"))
  check(setequal(unique(s$outcome), names(seam_label)), "seam_series.csv: unexpected series.")
  d <- rbind(data.frame(outcome = s$outcome, year = s$year, value = s$stala_index,
                        line = "StaLa delivery (used)"),
             data.frame(outcome = s$outcome, year = s$year, value = s$vgrdl_index,
                        line = "VGRdL Revision 2005"))
  d$series <- factor(seam_label[d$outcome], levels = seam_label)
  styles <- list("StaLa delivery (used)" = style(ink),
                 "VGRdL Revision 2005" = style(grey_mid))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    ggplot2::annotate("rect", xmin = 1990, xmax = 1991, ymin = -Inf, ymax = Inf, fill = "grey92") +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(range(s$year)) +
    ggplot2::facet_wrap(~series, ncol = 2, scales = "free_y") +
    ggplot2::labs(y = paste0("Nominal index (1970", en, "1989 mean = 100)")) + theme_thesis()
}

fig_seam_shifts <- function() {
  s <- read_out("diagnostics", "seam", "seam_series.csv",
                required = c("outcome", "level_shift_pct", "interval"))
  sm <- read_out("diagnostics", "seam", "seam_summary.csv",
                 required = c("outcome", "is_seam", "level_shift_pct", "ordinary_mean_shift_pct",
                              "ordinary_sd_shift_pct"))
  sm <- sm[sm$is_seam, ]
  check(setequal(sm$outcome, names(seam_label)) && nrow(sm) == length(seam_label),
        "seam_summary.csv: one seam row per series expected.")
  lev <- rev(seam_label)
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

# The arm-2 estimators compared (README §3; Sun et al. 2025): separate fits
# (full outcome path) and the multiple-outcome designs, by weighting of the objective.
estimator_line <- c(full_path = "Full outcome path (separate fits)",
                    mo_concat = "Concatenated", mo_avg = "Averaged", mo_combined = "Combined",
                    mo_concat_plus_gdp = "Concatenated", mo_avg_plus_gdp = "Averaged",
                    mo_combined_plus_gdp = "Combined")
estimator_styles <- list("Full outcome path (separate fits)" = style(ink),
                         "Concatenated" = style(accent, "22"),
                         "Averaged" = style(grey_mid),
                         "Combined" = style(grey_mid, "11"))
mo_groups <- list("Branches" = c("mo_concat", "mo_avg", "mo_combined"),
                  "Branches + real GDP" = c("mo_concat_plus_gdp", "mo_avg_plus_gdp",
                                            "mo_combined_plus_gdp"))

#' Label of a multiple-outcome design: its group and objective
mo_design_label <- function(v) {
  g <- vapply(v, function(x) names(mo_groups)[vapply(mo_groups, function(s) x %in% s, NA)], "")
  paste0(unname(g), ", ", tolower(unname(estimator_line[v])))
}

#' Gaps of the arm-2 estimators by series; with `groups`, one column per
#' group of multiple-outcome designs, each with the headline for reference
fig_estimator_gaps <- function(runs, groups = NULL) {
  outcomes <- arms$new_assets_branch$outcomes
  d <- do.call(rbind, lapply(names(runs), function(v) {
    m <- runs[[v]]$paths
    m <- m[m$run == "main" & m$outcome %in% outcomes, ]
    data.frame(variant = v, outcome = m$outcome, year = m$year, gap = m$gap)
  }))
  if (is.null(groups)) {
    facet <- ggplot2::facet_wrap(~series, ncol = 2, scales = "free_y")
  } else {
    d <- do.call(rbind, lapply(names(groups), function(g) {
      cbind(d[d$variant %in% c("full_path", groups[[g]]), ], group = g)
    }))
    d$group <- factor(d$group, levels = names(groups))
    facet <- ggplot2::facet_grid(series ~ group, scales = "free_y")
  }
  d$series <- series_factor(d$outcome, outcomes)
  d$line <- factor(unname(estimator_line[d$variant]), levels = names(estimator_styles))
  styles <- estimator_styles[levels(droplevels(d$line))]
  ggplot2::ggplot(d, ggplot2::aes(year, gap, group = variant, colour = line, linetype = line,
                                  linewidth = line)) +
    zero_line() + treatment_line(first_treated_year) +
    ggplot2::geom_line(data = d[d$variant != "full_path", ]) +
    ggplot2::geom_line(data = d[d$variant == "full_path", ]) +
    # Three narrow columns: a label every 10 years.
    series_scales(styles) + year_scale(range(d$year), by = if (is.null(groups)) 5 else 10) +
    ggplot2::labs(y = gap_axis) + facet + theme_thesis()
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
  # Rank labels right of the points, at the same x in every row of a panel.
  xmax <- tapply(d$ratio, d$outcome, max)
  ranks$x <- 1.35 * xmax[ranks$outcome]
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
    ggplot2::facet_wrap(~series, ncol = 2, scales = "free_x") +
    ggplot2::labs(x = "Ratio of post- to pre-treatment RMSPE", y = NULL) +
    theme_thesis() +
    ggplot2::theme(axis.title.x = ggplot2::element_text(size = base_size),
                   axis.ticks.y = ggplot2::element_blank())
}

#' Sun et al.'s (2025, §4.5) low-rank diagnostic from 45_
fig_mo_singular_values <- function() {
  sv <- read_out("diagnostics", "mo", "mo_singular_values.csv",
                 required = c("arm", "variant", "component", "share", "cumulative_share"))
  designs <- c(mo_concat = "Branches, 1976\u20131988",
               mo_concat_plus_gdp = "Branches + real GDP, 1976\u20131988")
  sv <- sv[sv$arm == "new_assets_branch" & sv$variant %in% names(designs), ]
  check(setequal(unique(sv$variant), names(designs)), "mo_singular_values.csv: designs missing.")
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
    ggplot2::facet_wrap(~panel, ncol = 2) +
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
#                    separate fits (full outcome path) and the three branch-only
#                    multiple-outcome designs
# Colour separates West10 from the synthetic controls here, so in arm 1 the
# line type marks the vintage (solid Revision 2005, dashed earlier vintage)
# instead of the synthetic controls (the line rule above). Not drawn in the
# default run, which has no Revision-2005 outputs to compare with.
overview_items <- treated_vintage == "rev2005"
overview_reds <- c("#5A1309", "#A3311E", "#E06A4F", "#F2AE9F")  # dark to light, evenly spaced

#' Specification of a default-run (StaLa) design: 01_ sourced into a separate
#' environment with SCM_TREATED_VINTAGE unset, so that load_run() checks the
#' saved runs of that vintage against their own specification
stala_specification <- function(arm, variant) {
  old <- Sys.getenv("SCM_TREATED_VINTAGE", unset = NA)
  Sys.unsetenv("SCM_TREATED_VINTAGE")
  on.exit(if (!is.na(old)) Sys.setenv(SCM_TREATED_VINTAGE = old), add = TRUE)
  env <- new.env(parent = globalenv())
  sys.source(file.path(scm_root, "R", "01_specifications.R"), envir = env)
  env$variant_specification(arm, variant)
}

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
    "West10, Revision 2005" = style(ink),
    "West10, earlier vintage" = style(ink, "22"),
    "Full outcome path, Revision 2005" = style(overview_reds[1]),
    "Full outcome path, earlier vintage" = style(overview_reds[2], "22"),
    "3 outcome blocks, Revision 2005" = style(overview_reds[3]),
    "3 outcome blocks, earlier vintage" = style(overview_reds[4], "22"))
  d <- rbind(overview_rows(runs$rev$fp, o, "treated", names(lines)[1]),
             overview_rows(runs$old$fp, o, "treated", names(lines)[2]),
             overview_rows(runs$rev$fp, o, "synthetic", names(lines)[3]),
             overview_rows(runs$old$fp, o, "synthetic", names(lines)[4]),
             overview_rows(runs$rev$b3, o, "synthetic", names(lines)[5]),
             overview_rows(runs$old$b3, o, "synthetic", names(lines)[6]))
  # Synthetic controls first, West10 on top; legend in two columns, one per vintage.
  d$line <- factor(d$line, levels = rev(names(lines)))
  g <- ggplot2::guide_legend(ncol = 2, byrow = TRUE)
  # Year labels every 5 years up to the last one (year_scale() stops at 2000).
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
               mo_avg = "Multiple-outcome SCM, averaged",
               mo_combined = "Multiple-outcome SCM, combined")
  check(identical(names(designs)[-1], mo_groups[[1]]), "fig_overview_a2: the branch-only designs changed.")
  runs <- c(list(full_path = h2), mo[mo_groups[[1]]])
  lines <- c(list("West10" = style(ink)),
             stats::setNames(lapply(overview_reds, style), unname(designs)))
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
    ggplot2::facet_wrap(~series, ncol = 3, scales = "free_y") +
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
#' (a spanning italic row starts each group)
tblr_body <- function(header, stub, cells, colspec, groups = NULL, env = "booktabs",
                      outer = NULL, extra_inner = NULL) {
  n <- ncol(cells) + 1L
  rows <- character()
  span_rows <- integer()
  rule_rows <- integer()
  row_no <- 1L  # the header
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
  c(sprintf("\\begin{%s}%s{", env, if (is.null(outer)) "" else paste0("[", outer, "]")),
    inner, "}",
    paste0(paste(c("", hcell(header)), collapse = " & "), " \\\\"),
    rows, sprintf("\\end{%s}", env))
}

write_table <- function(id, tex, csv) {
  dir <- file.path(thesis_dir, "tables")
  f <- file.path(dir, paste0(id, ".tex"))
  assert_writable_target(f)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  # The run's post-period in the table texts, then the shorter window's
  # tokens (both no-ops in the default run).
  tex <- sub_text(period_text(tex))
  names(csv) <- sub_text(period_text(names(csv)))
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

#' Donor weights of the arm-2 multiple-outcome estimators: one set per run,
#' shared by every series
tab_weights_mo <- function(mo) {
  runs <- unlist(mo_groups, use.names = FALSE)
  donors <- donor_pool_stan8
  value <- sapply(runs, function(r) {
    w <- mo[[r]]$weights
    w <- w[w$outcome == "new_assets_total", ]
    w$weight[match(donors, w$unit)]
  })
  # Estimators as rows, grouped as in the other arm-2 tables; donors as
  # columns (ISO codes, as in the arm-2 notes).
  value <- t(matrix(value, nrow = length(donors), dimnames = list(donors, runs)))
  groups <- arm2_runs[-1]
  check(identical(unlist(groups, use.names = FALSE), runs), "tab_weights_mo: run order.")
  cells <- matrix(fmt_weight(value), nrow = length(runs))
  tex <- tblr_body(donors, arm2_short[runs], cells, sprintf("l *{%d}{X[r]}", length(donors)),
                   groups = rep(names(groups), lengths(groups)))
  write_table("tab_weights_mo", tex, data.frame(run = runs, value, check.names = FALSE))
}

#' Donor weights of the arm-1 headline and the 3-block design side by side
#' (appendix)
tab_weights_blocks3 <- function(h1, b3) {
  donors <- donor_pool_adh16
  get_w <- function(h) {
    w <- h$weights[h$weights$outcome == "gfcf_total", ]
    w$weight[match(donors, w$unit)]
  }
  value <- cbind(get_w(h1), get_w(b3))
  rmspe_row <- c(h1$fit$rmspe_pre, b3$fit$rmspe_pre)
  cells <- rbind(matrix(fmt_weight(value), ncol = 2), num(rmspe_row, 2))
  tex <- tblr_body(c("Full outcome\npath", "3 outcome blocks\n+ covariates"),
                   c(unit_name(donors), "Pre-treatment RMSPE"), cells, "l *{2}{X[r]}",
                   extra_inner = sprintf("  hline{%d} = {\\lightrulewidth},", nrow(cells) + 1L))
  write_table("tab_weights_a1_blocks3", tex,
              data.frame(unit = c(donors, "rmspe_pre"), full_path = c(value[, 1], rmspe_row[1]),
                         blocks3 = c(value[, 2], rmspe_row[2])))
}

#' Weights of the backdated fits next to the full fits, to show which donors
#' the backdated synthetic control relies on
bd_weights <- function(bd, arm, design, outcome, donors, which) {
  w <- bd$weights[bd$weights$arm == arm & bd$weights$design == design & bd$weights$outcome == outcome, ]
  check(nrow(w) > 0L, "backdate weights missing for ", arm, " / ", design, " / ", outcome, ".")
  w[[which]][match(donors, w$unit)]
}
bd_fit <- function(bd, arm, design, outcome) {
  f <- bd$fits[bd$fits$arm == arm & bd$fits$design == design & bd$fits$outcome == outcome, ]
  check(nrow(f) == 1L, "backdate fit missing for ", arm, " / ", design, " / ", outcome, ".")
  f
}

#' Arm 1: donors x (full path, 3 blocks) x (full fit, backdated fit)
tab_weights_backdate_a1 <- function(bd) {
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
  header <- c("Full path:\nfull fit", sprintf("Full path:\nfit to %d", year - 1L), "3 blocks:\nfull fit",
              sprintf("3 blocks:\nfit to %d", year - 1L))
  tex <- tblr_body(header, c(unit_name(donors), "Pre-treatment RMSPE"), cells, "l *{4}{X[r]}",
                   extra_inner = sprintf("  hline{%d} = {\\lightrulewidth},", nrow(cells) + 1L))
  csv <- data.frame(unit = c(donors, "rmspe_pre"), rbind(value, rmspe_row))
  names(csv)[-1] <- c("full_path_full", "full_path_backdate", "blocks3_full", "blocks3_backdate")
  write_table("tab_weights_backdate_a1", tex, csv)
}

#' Arm 2 (separate fits, one per series) or the multiple-outcome designs:
#' rows (full fit, backdated fit) per series or design, donors as columns
tab_weights_backdate_rows <- function(bd, id, groups) {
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
  write_table(id, tex, data.frame(rows[c("group", "design", "outcome", "which")], value, check.names = FALSE))
}

#' Summary of the backdated fits: fit, placebo window and the comparison with
#' the full fit after 1989; `rows`: data frame of arm, design, outcome, group, label
tab_backdate_summary <- function(bd, id, rows) {
  value <- t(sapply(seq_len(nrow(rows)), function(i) {
    f <- bd_fit(bd, rows$arm[i], rows$design[i], rows$outcome[i])
    c(f$rmspe_pre, f$rmspe_pre_full, f$mean_gap_placebo, f$mean_gap_post, f$mean_gap_post_full,
      f$rmse_vs_full_post)
  }))
  cells <- cbind(matrix(num(value[, 1:2], 2), ncol = 2), matrix(num(value[, 3:6], 1), ncol = 4))
  year <- unique(bd$fits$treatment_year)
  # Short headers and a wrapping label column: six number columns.
  header <- c(sprintf("RMSPE\nto %d", year - 1L), "RMSPE\nfull fit",
              sprintf("Gap\n%d\u201388", year), "Gap\n1989\u20132002",
              "Full fit\n1989\u20132002", "Distance\nto full")
  tex <- tblr_body(header, rows$label, cells, "X[l] *{6}{r}", groups = rows$group)
  csv <- cbind(rows, as.data.frame(value))
  names(csv)[(ncol(rows) + 1):ncol(csv)] <- c("rmspe_pre_backdate", "rmspe_pre_full", "mean_gap_placebo",
                                              "mean_gap_post_backdate", "mean_gap_post_full",
                                              "rmse_vs_full_post")
  write_table(id, tex, csv)
}

tab_weights <- function(h1, h2) {
  donors <- donor_pool_adh16
  w1 <- h1$weights
  cols <- c(list(gfcf_total = w1[w1$outcome == "gfcf_total", ]),
            lapply(stats::setNames(h2$spec$outcomes, h2$spec$outcomes),
                   function(o) h2$weights[h2$weights$outcome == o, ]))
  value <- sapply(cols, function(w) w$weight[match(donors, w$unit)])
  rmspe_row <- c(h1$fit$rmspe_pre, h2$fit$rmspe_pre[match(h2$spec$outcomes, h2$fit$outcome)])
  cells <- rbind(apply(value, 2, fmt_weight), num(rmspe_row, 2))
  stub <- c(unit_name(donors), "Pre-treatment RMSPE")
  tex <- tblr_body(c(a1_text("Arm 1\nGFCF", "Arm 1\nnew assets"), "Arm 2\ntotal", "\nAgriculture", "Producing\nindustry",
                     "\nServices"),
                   stub, cells, "l *{5}{X[r]}",
                   extra_inner = sprintf("  hline{%d} = {\\lightrulewidth},", nrow(cells) + 1L))
  csv <- data.frame(unit = c(donors, "rmspe_pre"), rbind(value, rmspe_row), check.names = FALSE)
  write_table("tab_weights", tex, csv)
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

#' Predictor balance (ADH 2015 Table 2): the covariates and the fitted
#' outcome, the log investment index, whose path the weights match:
#'   - single series, full path: means over pre-period blocks and the
#'     pre-period RMSPE against West10, for the synthetic control and the
#'     population-weighted donor average, from the yearly outcome rows of
#'     balance.csv;
#'   - single series, block design (`blocks3`): its own outcome predictors
#'     (block means) and the same RMSPE; the donor average's yearly path comes
#'     from `ref` (the headline, same donors and data);
#'   - several series (arm 2): the RMSPE of each series, in that series'
#'     synthetic column and the donor-average column.
#' A V-search design gets a column with its predictor weights (v.csv).
tab_balance <- function(h, id, ref = NULL) {
  spec <- h$spec
  outs <- intersect(spec$outcomes, arms[[h$arm]]$outcomes)
  rows <- balance_rows(spec)
  b <- h$balance
  get <- function(o, col, preds = rows$predictor, src = b) {
    bo <- src[src$outcome == o, ]
    bo[[col]][match(preds, bo$predictor)]
  }
  first <- outs[1]
  treated <- get(first, "treated")
  donor_mean <- get(first, "donor_mean_pop_weighted")
  synth <- matrix(sapply(outs, function(o) get(o, "synthetic")), nrow = nrow(rows))
  k <- length(outs)
  value <- cbind(treated, synth, donor_mean)
  digits <- rows$digits
  stub <- rows$label
  preds <- rows$predictor
  group <- rep("Covariates", nrow(rows))

  # Yearly outcome rows (full-path balance) of series `o` over `years`.
  yearly_preds <- function(years) sprintf("special.investment_index.%d", years)
  pre_rmspe <- function(src, o) {
    yp <- yearly_preds(spec$fit_years)
    tr <- get(o, "treated", yp, src)
    c(synthetic = h$fit$rmspe_pre[h$fit$outcome == o],
      donor = rmspe(get(o, "donor_mean_pop_weighted", yp, src) - tr))
  }
  outcome_name <- if (h$arm == "gfcf_total") a1_text("Log GFCF index", "Log index") else "Log index"
  add <- list()
  if (k == 1L) {
    o <- outs
    if (identical(spec$outcome_predictor, "path")) {
      src <- b
      for (bk in outcome_blocks(spec$fit_years)) {
        yp <- yearly_preds(bk)
        add[[length(add) + 1L]] <- list(
          label = sprintf("%s, mean %s", outcome_name, year_label(bk)), predictor = paste(yp, collapse = "+"),
          value = c(mean(get(o, "treated", yp)), mean(get(o, "synthetic", yp)),
                    mean(get(o, "donor_mean_pop_weighted", yp))), digits = 1)
      }
    } else {
      src <- ref$balance
      bp <- b$predictor[b$outcome == o & grepl("^special\\.investment_index\\.[0-9]{4}\\.[0-9]{4}$",
                                                b$predictor)]
      bp <- bp[order(as.integer(sub("^special\\.investment_index\\.([0-9]{4}).*$", "\\1", bp)))]
      for (p in bp) {
        yrs <- as.integer(strsplit(sub("^special\\.investment_index\\.", "", p), ".", fixed = TRUE)[[1]])
        add[[length(add) + 1L]] <- list(
          label = sprintf("%s, mean %s", outcome_name, year_label(yrs[1]:yrs[2])), predictor = p,
          value = c(get(o, "treated", p), get(o, "synthetic", p), get(o, "donor_mean_pop_weighted", p)),
          digits = 1)
      }
    }
    r <- pre_rmspe(src, o)
    add[[length(add) + 1L]] <- list(
      label = sprintf("%s, RMSPE %s", outcome_name, year_label(spec$fit_years)), predictor = "rmspe_pre",
      value = c(NA, r[["synthetic"]], r[["donor"]]), digits = 2)
  } else {
    for (i in seq_len(k)) {
      r <- pre_rmspe(b, outs[i])
      v <- rep(NA_real_, k + 2L)
      v[1L + i] <- r[["synthetic"]]
      v[k + 2L] <- r[["donor"]]
      add[[length(add) + 1L]] <- list(
        label = series_label[[outs[i]]],
        predictor = paste0("rmspe_pre_", outs[i]), value = v, digits = 2)
    }
  }
  value <- rbind(value, do.call(rbind, lapply(add, `[[`, "value")))
  digits <- c(digits, vapply(add, `[[`, 0, "digits"))
  stub <- c(stub, vapply(add, `[[`, "", "label"))
  preds <- c(preds, vapply(add, `[[`, "", "predictor"))
  outcome_group <- if (k > 1L) {
    sprintf("Outcome: pre-treatment RMSPE %s (log points)", year_label(spec$fit_years))
  } else {
    "Outcome (log points)"
  }
  group <- c(group, rep(outcome_group, length(add)))
  cells <- t(sapply(seq_len(nrow(value)), function(i) num(value[i, ], digits[i])))

  header <- if (k > 1L) {
    c("\nWest10", "Synth.\ntotal", "Synth.\nagric.", "Synth.\nprod. ind.",
      "Synth.\nservices", "Donor\naverage")
  } else if (identical(spec$outcome_predictor, "path")) {
    c("West10", "Synthetic West10", "Donor average")
  } else {
    c("\nWest10", "Synthetic\n(3 blocks)", "Donor\naverage")
  }
  csv <- data.frame(predictor = preds, label = stub, treated = value[, 1],
                    value[, 2:(1 + k), drop = FALSE], donor_mean_pop_weighted = value[, k + 2L],
                    check.names = FALSE)
  names(csv)[4:(3 + k)] <- paste0("synthetic_", outs)
  if (!identical(spec$v_selection, "direct")) {
    v <- read_run(spec, "v.csv", required = c("outcome", "predictor", "v_weight"))
    v <- v[v$outcome == outs[1], ]
    vw <- v$v_weight[match(preds, v$predictor)]
    check(abs(sum(v$v_weight) - 1) < 1e-6 && all(!is.na(vw[preds != "rmspe_pre"])),
          id, ": V weights missing or not summing to one.")
    cells <- cbind(cells, ifelse(is.na(vw), "--", formatC(vw, format = "f", digits = 3)))
    header <- c(header, "\nV weight")
    csv$v_weight <- vw
  }
  tex <- tblr_body(header, stub, cells, sprintf("l *{%d}{X[r]}", ncol(cells)), groups = group)
  write_table(id, tex, csv)
}

tab_selection <- function() {
  s <- read_out("selection", "selection_table.csv",
                required = c("arm", "candidate", "v_selection", "fit_years_training",
                             "rmspe_training", "rmspe_validation", "mean_gap_validation",
                             "selected", "tied_with_best"))
  s <- s[order(match(s$arm, names(arms)), match(s$candidate, c("full_path", "blocks1", "blocks2",
                                                               "blocks3"))), ]
  group <- vapply(s$arm, function(a) sprintf("Arm %d (%s)", arms[[a]]$number,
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
arm2_short <- c(full_path = "One fit per series", mo_concat = "Concatenated", mo_avg = "Averaged",
                mo_combined = "Combined", mo_concat_plus_gdp = "Concatenated",
                mo_avg_plus_gdp = "Averaged", mo_combined_plus_gdp = "Combined")

#' Mean gap 1989-2002, rank and units of every arm-2 run and series, checked
#' against robustness_table.csv
arm2_results <- function(robust) {
  runs <- unlist(arm2_runs, use.names = FALSE)
  out <- do.call(rbind, lapply(runs, function(r) {
    spec <- variant_specification("new_assets_branch", r)
    test <- read_run(spec, "inference", "permutation_test.csv",
                     required = c("outcome", "mean_post_gap", "ratio_rank", "units", "p_value"))
    series <- unique(c(spec$outcomes, intersect("total_gfcf", test$outcome)))
    do.call(rbind, lapply(series, function(o) {
      t <- test[test$outcome == o, ]
      rb <- robust[robust$arm == "new_assets_branch" & robust$variant == r & robust$outcome == o, ]
      check(close_to(rb[[gap_col]], t$mean_post_gap),
            r, " [", o, "]: permutation_test.csv and robustness_table.csv disagree.")
      data.frame(run = r, outcome = o, mean_gap = t$mean_post_gap, rank = t$ratio_rank,
                 units = t$units, p_value = t$p_value, rmspe_pre = rb$rmspe_pre)
    }))
  }))
  out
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

tab_arm2_fit <- function(res) {
  hold <- read_out("diagnostics", "holdout_mo", "holdout_mo_fits.csv",
                   required = c("arm", "run", "outcome", "rmspe_validation"))
  hold <- hold[hold$arm == "new_assets_branch", ]
  rr <- unlist(arm2_runs, use.names = FALSE)
  branches <- c("agriculture", "producing_industry", "services")
  value <- t(sapply(rr, function(r) {
    pre <- vapply(c("new_assets_total", branches), function(o) {
      res$rmspe_pre[res$run == r & res$outcome == o]
    }, 0)
    val <- vapply(c("new_assets_total", branches), function(o) {
      hold$rmspe_validation[hold$run == r & hold$outcome == o]
    }, 0)
    c(pre, holdout_total = val[[1]], holdout_branches = sqrt(mean(val[-1]^2)))
  }))
  cells <- apply(value, 2, num, digits = 2)
  cells <- matrix(cells, nrow = length(rr))
  tex <- tblr_body(c("Pre-RMSPE\ntotal", "Pre-RMSPE\nagric.", "Pre-RMSPE\nprod. ind.",
                     "Pre-RMSPE\nservices", "Holdout\ntotal", "Holdout\nbranches"),
                   arm2_short[rr], cells, "l *{6}{X[r]}",
                   groups = rep(names(arm2_runs), lengths(arm2_runs)))
  write_table("tab_arm2_fit", tex, data.frame(run = rr, value, check.names = FALSE))
}

tab_arm2_loo <- function() {
  rr <- unlist(arm2_runs, use.names = FALSE)
  rows <- do.call(rbind, lapply(rr, function(r) {
    spec <- variant_specification("new_assets_branch", r)
    p <- read_run(spec, "paths.csv", required = path_cols)
    p$excluded[is.na(p$excluded)] <- ""
    do.call(rbind, lapply(spec$outcomes, function(o) {
      x <- p[p$outcome == o & p$period == "post", ]
      main <- mean(x$gap[x$run == "main"])
      loo <- x[x$run == "leave_one_out", ]
      g <- tapply(loo$gap, loo$excluded, mean)
      data.frame(run = r, outcome = o, gap_main = main, runs = length(g),
                 gap_min = min(g), donor_min = names(g)[which.min(g)],
                 gap_max = max(g), donor_max = names(g)[which.max(g)],
                 gap_without_aut = if ("AUT" %in% names(g)) g[["AUT"]] else NA_real_)
    }))
  }))
  cells <- t(sapply(rr, function(r) vapply(arm2_series[1:4], function(o) {
    x <- rows[rows$run == r & rows$outcome == o, ]
    # Two lines per cell: the main fit, then the range ("{}" keeps "[" from
    # being read as the optional argument of "\\").
    sprintf("{%s\\\\{}[%s, %s]}", num(x$gap_main, 1), num(x$gap_min, 1), num(x$gap_max, 1))
  }, "")))
  tex <- tblr_body(c("\nTotal", "\nAgriculture", "Producing\nindustry", "\nServices"),
                   arm2_short[rr], cells, "l *{4}{X[r]}",
                   groups = rep(names(arm2_runs), lengths(arm2_runs)))
  write_table("tab_arm2_loo", tex, rows)
}

tab_arm2_spill <- function(robust) {
  runs <- c("spill_trade", "mo_concat_spill", "mo_avg_spill", "mo_combined_spill",
            "mo_concat_plus_gdp_spill", "mo_avg_plus_gdp_spill", "mo_combined_plus_gdp_spill")
  hold <- read_out("diagnostics", "holdout_mo", "holdout_mo_fits.csv",
                   required = c("arm", "run", "outcome", "rmspe_validation"))
  rb <- robust[robust$arm == "new_assets_branch", ]
  value <- t(sapply(runs, function(r) {
    c(donors = unique(rb$donors[rb$variant == r]),
      vapply(arm2_series[1:4], function(o) rb[[gap_col]][rb$variant == r & rb$outcome == o], 0),
      holdout_total = unique(hold$rmspe_validation[hold$arm == "new_assets_branch" &
                                                     hold$run == r &
                                                     hold$outcome == "new_assets_total"]))
  }))
  cells <- cbind(as.character(value[, "donors"]), apply(value[, 2:5, drop = FALSE], 2, num, digits = 1),
                 num(value[, "holdout_total"], 2))
  cells <- matrix(cells, nrow = length(runs))
  short <- c(spill_trade = "One fit per series", mo_concat_spill = "Concatenated",
             mo_avg_spill = "Averaged", mo_combined_spill = "Combined",
             mo_concat_plus_gdp_spill = "Concatenated", mo_avg_plus_gdp_spill = "Averaged",
             mo_combined_plus_gdp_spill = "Combined")
  group <- c("Separate fits", rep("Multiple outcomes: branches", 3),
             rep("Multiple outcomes: branches + real GDP", 3))
  tex <- tblr_body(c("\nDonors", "\nTotal", "\nAgriculture", "Producing\nindustry", "\nServices",
                     "Holdout\ntotal"),
                   short[runs], cells, "X[l] *{6}{r}", groups = group)
  write_table("tab_arm2_spill", tex, data.frame(run = runs, value, check.names = FALSE))
}

#' Leave-one-out range of a headline series (mean gap 1989-2002)
loo_range <- function(h, o) {
  x <- h$paths[h$paths$outcome == o & h$paths$run == "leave_one_out" & h$paths$period == "post", ]
  g <- tapply(x$gap, x$excluded, mean)
  list(min = min(g), max = max(g), donor_min = names(g)[which.min(g)],
       donor_max = names(g)[which.max(g)])
}

#' Arm-1 robustness table
tab_robustness_a1 <- function(robust, h1, rate1) {
  rb <- robust[robust$arm == "gfcf_total" & robust$outcome == "gfcf_total", ]
  variants <- c("full_path", "blocks3", "spill_trade", "timing_1990", "backdate", "donors_stan76")
  get <- function(v, col) rb[[col]][rb$variant == v]
  p_of <- function(v) {
    if (v == "full_path") return(h1$test$p_value)
    spec <- variant_specification("gfcf_total", v)
    if (!identical(spec$checks, "full")) return(NA_real_)
    read_run(spec, "inference", "permutation_test.csv", required = "p_value")$p_value
  }
  vals <- data.frame(
    row = c(label_of(variants), "Leave-one-out (range)",
            sprintf("Investment rate (pp of GDP), %s", sub(" \\+ covariates$", "",
                                                           label_of(rate1$base)))),
    rmspe_pre = c(vapply(variants, get, 0, col = "rmspe_pre"), NA, rate1$fit$rmspe_pre),
    gap = c(vapply(variants, get, 0, col = gap_col), NA, rate1$fit$mean_post_gap),
    within = c(vapply(variants, function(v) get(v, "within_headline_placebo_range"), NA), NA, NA),
    p_value = c(vapply(variants, p_of, 0), NA, rate1$test$p_value)
  )
  lr <- loo_range(h1, "gfcf_total")
  cells <- cbind(num(vals$rmspe_pre, 2), num(vals$gap, 2),
                 ifelse(is.na(vals$within), "--", ifelse(vals$within, "yes", "no")),
                 num(vals$p_value, 3))
  loo_row <- nrow(vals) - 1L
  cells[loo_row, 2] <- sprintf("%s to %s", num(lr$min, 2), num(lr$max, 2))
  vals$gap_loo_min <- ifelse(seq_len(nrow(vals)) == loo_row, lr$min, NA_real_)
  vals$gap_loo_max <- ifelse(seq_len(nrow(vals)) == loo_row, lr$max, NA_real_)
  tex <- tblr_body(c("Pre-\nRMSPE", "Mean gap\n1989–2002", "Within placebo\nrange",
                     "Permutation\np-value"),
                   vals$row, cells, "X[l] *{4}{r}")
  write_table("tab_robustness_a1", tex, vals)
}

tab_robustness_a2 <- function(robust, h2) {
  rb <- robust[robust$arm == "new_assets_branch", ]
  variants <- c("full_path", "spill_trade", "timing_1990", "backdate", "mo_concat")
  outcomes <- h2$spec$outcomes
  cells <- t(sapply(variants, function(v) vapply(outcomes, function(o) {
    x <- rb[rb$variant == v & rb$outcome == o, ]
    s <- num(x[[gap_col]], 1)
    if (isFALSE(x$within_headline_placebo_range)) paste0(s, "$^{*}$") else s
  }, "")))
  loo <- vapply(outcomes, function(o) {
    lr <- loo_range(h2, o)
    sprintf("%s to %s", num(lr$min, 1), num(lr$max, 1))
  }, "")
  cells <- rbind(cells[1:4, , drop = FALSE], loo, cells[5, , drop = FALSE])
  stub <- c(label_of(variants[1:4]), "Leave-one-out (range)", "Multiple outcomes, concatenated")
  tex <- tblr_body(c("\nTotal", "\nAgriculture", "Producing\nindustry", "\nServices"),
                   stub, cells, "l *{4}{X[r]}")
  csv <- rb[rb$variant %in% variants, c("variant", "outcome", "rmspe_pre", gap_col,
                                        "within_headline_placebo_range")]
  write_table("tab_robustness_a2", tex, csv)
}

#' The complete robustness longtable
tab_robustness_all <- function(robust) {
  rb <- robust
  rb$arm_label <- ifelse(rb$arm == "gfcf_total",
                         a1_text("Arm 1: GFCF, 16 OECD donors", "Arm 1: new fixed assets, 16 OECD donors (GFCF)"),
                         "Arm 2: new fixed assets by branch, 8 STAN donors")
  rb <- rb[order(match(rb$arm, names(arms))), ]
  rate <- rb$variant == "rate"
  cells <- cbind(tex_escape(series_short[rb$outcome]),
                 ifelse(rb$checks == "full", "full", "fit"),
                 num(rb$rmspe_pre, 2), num(rb[[gap_col]], 2),
                 ifelse(is.na(rb$within_headline_placebo_range), "--",
                        ifelse(rb$within_headline_placebo_range, "yes", "no")))
  stub <- label_of(rb$variant)
  # Repeat the variant label only on its first row.
  first <- !duplicated(paste(rb$arm, rb$variant))
  stub[!first] <- ""
  outer <- paste0(
    "caption = {Robustness table: all registered fits}, label = {tab:robustness-all},\n",
    "  remark{Note} = {Mean gap 1989\\textendash 2002",
    " in log points (investment-rate rows: ",
    "percentage points of nominal GDP). Checks: full = placebos, permutation test, in-time ",
    "placebo and leave-one-out; fit = one fit. Within placebo range: the mean gap lies inside ",
    "the range of the full outcome path's placebo mean gaps for the same series (index scale only). ",
    "MO: multiple-outcome SCM; AUT: Austria; trade-exposed: donors whose merchandise trade ",
    "with West Germany is at least 10\\% of their GDP (mean 1984\\textendash 1988).}")
  tex <- tblr_body(c("\nSeries", "\nChecks", "Pre-\nRMSPE", "Mean\ngap", "In placebo\nrange"),
                   stub, cells, "X[l] l l *{3}{r}", groups = rb$arm_label, env = "longtabs",
                   outer = outer,
                   extra_inner = c("  rowhead = 1,", "  cells = {font = \\small},",
                                   "  hline{1,Z} = {\\heavyrulewidth},",
                                   "  hline{2} = {\\lightrulewidth},",
                                   "  column{1} = {leftsep = 0pt}, column{Z} = {rightsep = 0pt},",
                                   "  width = \\textwidth,"))
  csv <- rb[c("arm", "variant", "outcome", "checks", "rmspe_pre", gap_col,
              "within_headline_placebo_range")]
  write_table("tab_robustness_all", tex, csv)
}

#' The results of the listed runs over the post-period, the shorter window
#' and the years after it (the Revision-2005 run only)
#'
#' `runs`: list of list(group, label, full, sub), each a run object
#' (`load_run()`, `load_rate()`) over the post-period and its windowed copy
#' (`window_view()`, `window_rate()`), plus `outcome`.
tab_windows <- function(runs) {
  late <- seq.int(report_sub_end_year + 1L, post_end_year)
  vals <- do.call(rbind, lapply(runs, function(r) {
    tf <- r$full$test[r$full$test$outcome == r$outcome, ]
    ts <- r$sub$test[r$sub$test$outcome == r$outcome, ]
    m <- r$full$paths[r$full$paths$run == "main" & r$full$paths$outcome == r$outcome, ]
    data.frame(group = r$group, row = r$label, outcome = r$outcome, units = tf$units,
               mean_gap_full = tf$mean_post_gap, p_full = tf$p_value,
               mean_gap_sub = ts$mean_post_gap, p_sub = ts$p_value,
               mean_gap_late = mean(m$gap[m$year %in% late]))
  }))
  cells <- cbind(num(vals$mean_gap_full, 2), num(vals$p_full, 3), num(vals$mean_gap_sub, 2),
                 num(vals$p_sub, 3), num(vals$mean_gap_late, 2))
  late_label <- paste0(min(late), "–", max(late))
  tex <- tblr_body(c("Mean gap\n1989–2002", "\np-value", paste0("Mean gap\n", sub_utf_token), "\np-value",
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
    cm <- h$cwz[h$cwz$outcome == o & h$cwz$run == "main", ]
    t <- h$test[h$test$outcome == o, ]
    data.frame(arm = h$arm, outcome = o, mean_gap = t$mean_post_gap, p_perm = t$p_value,
               p_perm_min = 1 / t$units, p_cwz = cm$p_joint_mb, p_cwz_min = cm$p_joint_mb_min,
               cwz_rejected = cm$years_rejected, post_years = cm$T1)
  }))
  # The smallest attainable p-values belong in the table note.
  cells <- cbind(num(value$mean_gap, 1), num(value$p_perm, 3), num(value$p_cwz, 3),
                 sprintf("%d of %d", value$cwz_rejected, value$post_years))
  stub <- ifelse(value$arm == "gfcf_total", a1_text("Arm 1: GFCF", "Arm 1: new fixed assets"),
                 paste("Arm 2:", series_label[value$outcome]))
  tex <- tblr_body(c("Mean\ngap", "Permutation\np-value", "CWZ joint\np-value",
                     "CWZ years\nrejected"),
                   stub, cells, "X[l] *{4}{r}")
  write_table("tab_conformal", tex, value)
}

#' The 3-block design: estimator selection and its V search (multiple starts
#' and, separately, genoud; 20_ `multistart_synth()`), from fit.csv, the
#' permutation test and the search trace of every fit (v_multistart.csv)
tab_blocks3 <- function() {
  spec <- variant_specification("gfcf_total", "blocks3")
  fit <- read_run(spec, "fit.csv", required = c("rmspe_pre", "rmspe_pre_synth_starts", "mean_post_gap"))
  test <- read_run(spec, "inference", "permutation_test.csv", required = c("ratio_rank", "units", "p_value"))
  tr <- read_run(spec, "v_multistart.csv",
                 required = c("run", "treated_unit", "excluded", "search", "rmspe_pre", "best"))
  tr$excluded[is.na(tr$excluded)] <- ""
  sel <- read_out("selection", "selection_table.csv",
                  required = c("arm", "candidate", "rmspe_training", "rmspe_validation", "tied_with_best"))
  s3 <- sel[sel$arm == "gfcf_total" & sel$candidate == "blocks3", ]
  sf <- sel[sel$arm == "gfcf_total" & sel$candidate == "full_path", ]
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
    "Estimator selection (training / validation RMSPE)" =
      sprintf("%s / %s (full path: %s / %s)%s", num(s3$rmspe_training, 3), num(s3$rmspe_validation, 3),
              num(sf$rmspe_training, 3), num(sf$rmspe_validation, 3),
              if (isTRUE(s3$tied_with_best)) "; tie within 1%" else ""),
    "Main fit: pre-RMSPE, mean gap 1989–2002" =
      sprintf("%s; %s log points", num(fit$rmspe_pre, 3), num(fit$mean_post_gap, 2)),
    "V search of the main fit (pre-RMSPE)" =
      sprintf("Synth's own starts %s; best of %d restarts %s; genoud %s; kept: %s", of("synth"),
              sum(main$search == "restart"), of("restart"), of("genoud"),
              search_name[[main$search[main$best]]]),
    "V search of the refits (in-time, in-space, leave-one-out)" =
      sprintf("%d refits; best fit from genoud in %d, a restart in %d, Synth's own starts in %d; genoud failed in %d",
              n_refits, sum(won == "genoud"), sum(won == "restart"), sum(won == "synth"),
              sum(refits$search == "genoud" & is.na(refits$rmspe_pre))),
    "Permutation test" =
      sprintf("rank %d of %d (p = %s)", test$ratio_rank, test$units, num(test$p_value, 3))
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
  robust <- read_out("summary", "robustness_table.csv",
                     required = c("arm", "variant", "outcome", "checks", "rmspe_pre",
                                  gap_col, "within_headline_placebo_range", "donors",
                                  "first_treated_year"))
  # The headlines' mean gaps in the robustness table equal their runs.
  for (h in list(h1, h2)) {
    for (o in h$spec$outcomes) {
      x <- robust[[gap_col]][robust$arm == h$arm & robust$variant == "full_path" &
                               robust$outcome == o]
      check(close_to(x, h$fit$mean_post_gap[h$fit$outcome == o]),
            h$arm, " [", o, "]: robustness_table.csv differs from fit.csv.")
    }
  }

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
  bd <- load_backdate(c(list(h1, h2, b3), mo))
  # The robustness table's `backdate` rows must use the current backdate year.
  for (a in names(arms)) {
    y <- unique(robust$first_treated_year[robust$arm == a & robust$variant == "backdate"])
    check(identical(as.integer(y), backdate_year),
          a, ": the backdate rows of robustness_table.csv use ", paste(y, collapse = ","),
          ", not ", backdate_year, "; rerun run_robustness.R.")
  }

  # ADH set for both headlines and, in the appendix, for the concatenated
  # multiple-outcome estimator (best arm-2 holdout; Sun et al.'s and Tian et
  # al.'s main form) and the 3-block design. The headlines' path figures also
  # show the donor mean (ADH Figs. 1 and 2 in one figure);
  # the alternative designs show the headline's synthetic control instead.
  sets <- list(a1 = h1, a2 = h2, a2_mo = mo$mo_concat, a1_blocks3 = b3)
  refs <- list(a1 = NULL, a2 = NULL, a2_mo = plot_view(h2), a1_blocks3 = plot_view(h1))
  for (sfx in names(sets)) {
    h <- plot_view(sets[[sfx]])
    oc <- h$spec$outcomes
    save_figure(fig_path(h, donor_mean = sfx %in% c("a1", "a2"), reference = refs[[sfx]]),
                paste0("fig_path_", sfx), panel_height(oc))
    save_figure(fig_placebo_gaps(h), paste0("fig_placebo_gaps_", sfx),
                if (length(oc) > 1L) 19 else 7)
    save_figure(fig_ratios(h), paste0("fig_ratios_", sfx), panel_height(oc, single = 8, grid = 13))
    # Backdating, combined with the in-time placebo.
    save_figure(fig_backdate(h, bd), paste0("fig_backdate_", sfx), panel_height(oc))
    save_figure(fig_loo(h), paste0("fig_loo_", sfx), panel_height(oc))
  }
  tab_weights(h1, h2)
  tab_balance(h1, "tab_balance_a1")
  tab_balance(h2, "tab_balance_a2")
  tab_weights_blocks3(h1, b3)
  tab_balance(b3, "tab_balance_a1_blocks3", ref = h1)

  # Extensions.
  tab_selection()
  res2 <- arm2_results(robust)
  tab_arm2_estimators(res2, arm2_runs[1:2], "tab_arm2_estimators")
  tab_arm2_estimators(res2, arm2_runs, "tab_arm2_estimators_all")
  tab_arm2_fit(res2)
  tab_arm2_loo()
  tab_arm2_spill(robust)
  tab_robustness_a1(robust, h1, rate1)
  tab_robustness_a2(robust, h2)
  tab_robustness_all(robust)
  tab_conformal(h1, h2)
  tab_blocks3()
  # The shorter reporting window (the Revision-2005 run only): `tab_windows`,
  # which compares the windows.
  if (has_sub_window) {
    win <- sub_period_years()
    h1w <- window_view(h1, win)
    h2w <- window_view(h2, win)
    b3w <- window_view(b3, win)
    mcw <- window_view(mo$mo_concat, win)
    rate1w <- window_rate(rate1, win)
    a1_group <- a1_text("Arm 1: GFCF", "Arm 1: new fixed assets")
    rate_label <- sprintf("Investment rate (pp of GDP), %s", sub(" \\+ covariates$", "", label_of(rate1$base)))
    tab_windows(c(
      list(list(group = a1_group, label = "Full outcome path", full = h1, sub = h1w,
                outcome = "gfcf_total"),
           list(group = a1_group, label = "3 outcome blocks + covariates", full = b3, sub = b3w,
                outcome = "gfcf_total"),
           list(group = a1_group, label = rate_label, full = rate1, sub = rate1w,
                outcome = rate1$spec$outcomes)),
      lapply(h2$spec$outcomes, function(o) {
        list(group = "Arm 2: full outcome path (separate fits)", label = unname(series_label[o]), full = h2,
             sub = h2w, outcome = o)
      }),
      lapply(h2$spec$outcomes, function(o) {
        list(group = "Arm 2: multiple outcomes, concatenated", label = unname(series_label[o]),
             full = mo$mo_concat, sub = mcw, outcome = o)
      })))
  }
  save_figure(fig_rate(rate1), "fig_rate_a1", 6.5)
  # StaLa-only items (14_ outputs), not drawn in the Revision-2005 run.
  if (stala_items) {
    save_figure(fig_concept_drift(h1, h2, rate1, rate2), "fig_concept_drift", 6.5)
    save_figure(fig_seam_overlay(), "fig_seam_overlay", 11)
    save_figure(fig_seam_shifts(), "fig_seam_shifts", 5)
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

  # Multiple-outcome comparison, weights and low-rank diagnostic.
  save_figure(fig_estimator_gaps(c(list(full_path = h2), mo[mo_groups[[1]]])),
              "fig_arm2_estimators_gaps", 11.5)
  save_figure(fig_estimator_gaps(c(list(full_path = h2), mo), groups = mo_groups),
              "fig_arm2_estimators_gaps_all", 19)
  # Permutation ratios of the same four designs.
  save_figure(fig_ratios_estimators(c(list(full_path = h2), mo[mo_groups[[1]]])),
              "fig_ratios_a2_estimators", 9)
  # Overview of the main designs (Revision-2005 run only): this run's designs
  # and, in arm 1, the earlier vintage's (default
  # run), each loaded with the full checks of load_run().
  if (overview_items) {
    ov <- list(rev = list(fp = h1, b3 = b3),
               old = lapply(c(fp = "full_path", b3 = "blocks3"), function(v) {
                 load_run("gfcf_total", v, spec = stala_specification("gfcf_total", v))
               }))
    save_figure(fig_overview_a1(ov), "fig_overview_a1", 9)
    save_figure(fig_overview_a2(h2, mo), "fig_overview_a2", 8)
  }
  tab_weights_mo(mo)
  save_figure(fig_mo_singular_values(), "fig_mo_singular_values", 6.5)
  # Backdating of the multiple-outcome designs with a pre-period from 1976,
  # one figure per design group, and the backdating tables.
  mo_bd_groups <- mo_groups[1:2]
  for (g in seq_along(mo_bd_groups)) {
    save_figure(fig_backdate_designs(bd, mo_bd_groups[[g]]), c("fig_backdate_mo", "fig_backdate_mo_gdp")[g], 17)
  }
  tab_weights_backdate_a1(bd)
  tab_weights_backdate_rows(bd, "tab_weights_backdate_a2",
                            stats::setNames(lapply(h2$spec$outcomes, function(o) c("full_path", o)),
                                            series_label[h2$spec$outcomes]))
  mo_all <- unlist(mo_bd_groups, use.names = FALSE)
  tab_weights_backdate_rows(bd, "tab_weights_backdate_mo",
                            stats::setNames(lapply(mo_all, function(v) c(v, "new_assets_total")),
                                            mo_design_label(mo_all)))
  tab_backdate_summary(bd, "tab_backdate", rbind(
    data.frame(arm = "gfcf_total", design = c("full_path", "blocks3"), outcome = "gfcf_total",
               group = a1_text("Arm 1: GFCF", "Arm 1: new fixed assets"),
               label = c("Full outcome path", "3 outcome blocks + covariates")),
    data.frame(arm = "new_assets_branch", design = "full_path", outcome = h2$spec$outcomes,
               group = "Arm 2: full outcome path (separate fits)", label = unname(series_label[h2$spec$outcomes]))))
  tab_backdate_summary(bd, "tab_backdate_mo", do.call(rbind, lapply(mo_all, function(v) {
    data.frame(arm = "new_assets_branch", design = v, outcome = h2$spec$outcomes,
               group = mo_design_label(v), label = unname(series_label[h2$spec$outcomes]))
  })))

  write_run_record(thesis_dir)
  message(sprintf("Written to %s: %d figures, %d tables.", thesis_rel,
                  length(list.files(file.path(thesis_dir, "figures"), "[.]pdf$")),
                  length(list.files(file.path(thesis_dir, "tables"), "[.]tex$"))))
}
