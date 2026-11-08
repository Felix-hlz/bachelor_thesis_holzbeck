##########################################################################
# Thesis figures and tables (README §7, "Outputs"; user request 2026-10-26).
#
# Rebuilds, from saved outputs only, every figure and table the thesis may
# use; nothing is estimated here. Which item goes into the main text and
# which into the appendix is decided while writing (user, 2026-10-26); the
# catalogue records the current proposal.
#
# 1. The standard set of Abadie, Diamond and Hainmueller for both headlines
#    (arm 1 `full_path`: West10 GFCF; arm 2 `full_path`: total new fixed
#    assets and the three branches):
#      fig_path_*          West10, its synthetic control and the unweighted
#                          mean of the donors (ADH 2015 Figs. 1 and 2, merged
#                          into one figure, user request 2026-10-27; until
#                          then fig_trends_* held the donor mean)
#      fig_gap_*           gap West10 - synthetic (Fig. 3)
#      fig_placebo_gaps_*  in-space placebo gaps of all units (ADH 2010
#                          Figs. 4 and 6), in log points and divided by each
#                          unit's pre-period RMSPE (user decision 2026-10-31,
#                          after Born et al. 2019; until then the right panel
#                          held the units with a pre-period MSPE of at most
#                          5 times West10's)
#      fig_ratios_*        post/pre RMSPE ratios (ADH 2015 Fig. 5; 2010 Fig. 8)
#      fig_backdate_*      in-time placebo (ADH 2015 Fig. 4) combined with the
#                          backdating of Abadie (2021) and a holdout of the full
#                          fit (user decision 2026-10-28; fits from 48_; it
#                          replaced fig_in_time_*, the in-time placebo to 1988)
#      fig_loo_*           leave-one-out (ADH 2015 Fig. 6)
#      tab_weights         donor weights (ADH 2015 Table 1, synthetic weights
#                          only; ADH 2010 Table 2)
#      tab_balance_*       predictor balance (ADH 2015 Table 2; 2010 Table 1);
#                          since 2026-10-27 with the fitted outcome (block
#                          means, pre-treatment RMSPE) next to the covariates
#    Not reproduced (user, 2026-10-26): ADH's regression weights (undefined
#    for the full path, dropped 2026-09-30) and their sparse synthetic
#    controls (Tables 3-4, Fig. 7; the headlines already use 4 and 3 donors).
# 2. Extensions: estimator selection, arm-2 estimator comparison, robustness
#    summaries and the full robustness table, the simple conformal table
#    (user decision 2026-10-26: appendix only, main setups only), the
#    numerical checks of `blocks3`, the arm-1 rate, the concept drift, the
#    1990/91 seam and the common weights (Born et al. 2019). The spillover
#    check (user request 2026-11-01): `fig_spill_a1`, `fig_spill_a2`, the
#    path figure of `spill_trade` (trade-exposed donors excluded) with the
#    headline's synthetic control as a grey reference.
# 3. Multiple-outcome estimators of arm 2 (user request 2026-10-26):
#      fig_arm2_estimators_gaps      gaps of the headline and the three
#                                    branch-only designs, by series
#      fig_arm2_estimators_gaps_all  the same for all eight designs, one
#                                    column per design group
#      fig_*_a2_mo                   the ADH set (without trends) for the
#                                    concatenated design, `mo_concat`
#      tab_weights_mo                donor weights of the eight designs
#      fig_mo_singular_values        Sun et al.'s (2025, §4.5) low-rank
#                                    diagnostic from 45_, recomputed from the
#                                    saved paths for the branch-only designs
#      fig_backdate_mo, _mo_gdp, _mo_1970  backdating of the designs, one
#                                    figure per design group (2026-10-28)
# 4. The arm-1 3-block design (user request 2026-10-27; appendix): the ADH
#    set (`fig_*_a1_blocks3`, the path with the headline's synthetic control
#    as a grey reference), `tab_weights_a1_blocks3` (next to the headline's
#    weights) and `tab_balance_a1_blocks3` (with the V weights).
#    Multiple-outcome synthetic paths are Y0 w shifted by the pre-period mean
#    gap (de-meaned weights); the check uses that form. Solver weights of
#    order -1e-9 are rounding errors and set to zero (user decision
#    2026-10-26); a weight below -1e-6 stops the script.
# 5. The shorter reporting window (user decision 2026-11-07: "Use the full
#    period until 2006 but implement such that I can also report the results
#    until 2002"; Revision-2005 run only, 01_ `report_sub_end_year`):
#      tab_windows                    headline results over 1989-2006,
#                                     1989-2002 and 2003-2006, with the
#                                     permutation p-value of each window
#      tab_arm2_estimators_1989_2002, tab_arm2_estimators_all_1989_2002,
#      tab_robustness_a1_1989_2002, tab_robustness_a2_1989_2002,
#      tab_robustness_all_1989_2002   the tables of 2. and 3. over 1989-2002
#    The window results come from the saved paths (donor weights depend on
#    the fit years only): post years after 2002 are relabelled and 30_'s
#    permutation_ratios() recomputes ratios, ranks and mean gaps; over the
#    full post-period the route must reproduce every saved test it uses
#    (`check_window_route()`), and the robustness paths must reproduce the
#    robustness table's column (`window_robust()`). Nothing changes in the
#    default run, whose post-period ends in 2002.
# 6. Overview of the main designs (user request 2026-11-08; Revision-2005 run
#    only): West10 in black, the synthetic controls in shades of red.
#      fig_overview_a1  arm 1, full outcome path and 3-block design on both
#                       vintages (the earlier one from the default run's
#                       Output/gfcf_total/, checked against its own
#                       specification, `stala_specification()`)
#      fig_overview_a2  arm 2, one panel per branch: separate fits and the
#                       three branch-only multiple-outcome designs
#
# Style (user request 2026-10-26): ggplot2 only, minimal, black and grey with
# one muted accent colour for synthetic controls. Every figure is 14.5 cm
# wide, the text width of the thesis template (A4, margins 2.5 + 4.0 cm), so
# LaTeX includes it at its natural size; text in a Times-like serif at 8-9 pt
# next to the template's 10 pt captions (Bonn thesis guidelines of
# 2026-07-23: captions 10 pt, notes 9 pt; they set no rules for graphs).
# PDF through cairo_pdf (fonts embedded), PNG at 300 dpi for previews.
# Tables: bodies of the template's tabularray `booktabs` environment (rules
# and width come from thesis_preamble.tex); caption and notes go into
# main.tex (suggestions in the catalogue). The long robustness table is a
# complete `longtabs` with caption and note.
#
# Inputs (all written by earlier scripts; the script stops if one is missing
# or inconsistent): Output/<arm>/full_path/ (paths.csv, weights.csv,
# balance.csv, fit.csv, inference/), Output/gfcf_total/blocks3/,
# Output/<arm>/spill_trade/,
# the rate runs, Output/selection/, Output/summary/robustness_table.csv,
# Output/diagnostics/{holdout_mo,holdout_spill_trade,seam}/,
# Output/new_assets_branch/common_weights/,
# Output/new_assets_branch/<multiple-outcome runs>/.
#
# Checks: every run folder's saved specification matches the current one
# (01_ `check_saved_specification()`, in `read_run()`, since 2026-11-01);
# weights sum to one and reproduce the synthetic path from the donors'
# own series; gaps equal treated - synthetic; the permutation ratios, ranks
# and p-values are recomputed (30_ functions) and must equal the saved ones;
# leave-one-out runs drop exactly the donors with weight above 1%; mean gaps
# equal fit.csv and robustness_table.csv; the concept-drift series reproduce
# 14_'s seam_concept_drift.csv; the common-weights total reproduces the
# headline.
#
# Outputs (Output/thesis/; with SCM_COVARIATES=adh under
# Output/covariates_adh/thesis/):
#   figures/<id>.pdf, figures/<id>.png
#   tables/<id>.tex, tables/<id>.csv
#   catalogue.csv   one row per item: file, ADH counterpart, proposed place,
#                   suggested caption and note
#   catalogue.tex   preview document with every item, using the thesis
#                   preamble; compile from Output/thesis/ with
#                   latexmk -pdf catalogue.tex
#   input_manifest.csv, session_info.txt
#
# Run from the repository root after the scripts above (about 30 seconds):
#   Rscript SCM_Main/R/40_outputs.R
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}
if (!exists("variant_specification")) {
  stop("Source R/00_setup.R and 01_specifications.R before R/40_outputs.R.", call. = FALSE)
}
check_packages("ggplot2")
# read_run_paths() and permutation_ratios() of the permutation test; sourcing
# runs none of its script code.
if (!exists("permutation_ratios")) source_module("30_inference.R")

# ---------------------------------------------------------------------------
# Settings and labels
# ---------------------------------------------------------------------------

thesis_rel <- output_rel("thesis")
thesis_dir <- file.path(scm_root, thesis_rel)

# Post-period and treated vintage of the run (01_; since 2026-11-04). The
# captions, notes and table texts below are written for the default run's
# post-period 1989-2002; `period_text()` puts the run's last year into them
# when it differs (the Revision-2005 run: 2006) and returns every text
# unchanged in the default run. `gap_col` is the robustness table's column of
# each fit's mean gap over the run's post-period (01_ `mean_gap_column()`).
period_text <- function(x) {
  if (post_end_year == 2002L) return(x)
  x <- gsub("1989\\textendash 2002", paste0("1989\\textendash ", post_end_year), x, fixed = TRUE)
  x <- gsub("1989–2002", paste0("1989–", post_end_year), x, fixed = TRUE)
  gsub("through 2002", paste("through", post_end_year), x, fixed = TRUE)
}
gap_col <- mean_gap_column()
# Shorter reporting window (01_ `report_sub_end_year`; user decision
# 2026-11-07): in the Revision-2005 run the main result tables are written
# twice, over 1989-2006 and over 1989-2002 (ids with the suffix
# `sub_suffix`), plus `tab_windows`, which compares the windows. Their texts
# are written with the default run's "1989-2002", which `period_text()` turns
# into the run's post-period; the shorter window's own labels are therefore
# written as the tokens below (`to_sub()`) and filled in last (`sub_text()`).
# Both are no-ops in the default run, which has no shorter window.
has_sub_window <- length(sub_period_years()) > 0L
sub_suffix <- if (has_sub_window) paste0("_", sub_period_label("_")) else ""
sub_tex_token <- "@SUBPERIODTEX@"
sub_utf_token <- "@SUBPERIODUTF@"
sub_end_token <- "@SUBEND@"
sub_text <- function(x) {
  if (!has_sub_window) return(x)
  x <- gsub(sub_tex_token, paste0(first_treated_year, "\\textendash ", report_sub_end_year), x,
            fixed = TRUE)
  x <- gsub(sub_utf_token, paste0(first_treated_year, "–", report_sub_end_year), x, fixed = TRUE)
  gsub(sub_end_token, report_sub_end_year, x, fixed = TRUE)
}
#' A text written for the post-period, relabelled for the shorter window
to_sub <- function(x) {
  x <- gsub("1989\\textendash 2002", sub_tex_token, x, fixed = TRUE)
  x <- gsub("1989–2002", sub_utf_token, x, fixed = TRUE)
  gsub("through 2002", paste("through", sub_end_token), x, fixed = TRUE)
}
# The source named in the arm notes: the StaLa delivery (default) or VGRdL
# Revision 2005. The StaLa-only items (seam figures, concept drift; 14_) are
# left out of the Revision-2005 run.
treated_note_source <- if (treated_vintage == "rev2005") {
  "VGRdL Revision 2005, chain-linked"
} else {
  "StaLa delivery, 1995 prices"
}
stala_items <- treated_vintage == "stala"
# Arm-1 wording (01_ `arm1_treated_concept`): the Revision-2005 run measures
# West10's arm 1 by total new fixed assets, the donors by GFCF (user decision
# 2026-11-05); its arm-2 multiple-outcome runs report no total GFCF.
# `a1_text(default, rev2005)` returns the default run's text unchanged.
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
unit_name <- function(u) {
  out <- unname(country_name[u])
  if (anyNA(out)) stop("No name for unit(s): ", paste(u[is.na(out)], collapse = ", "), call. = FALSE)
  out
}

#' Country name in running text ("the Netherlands")
country_ref <- function(u) {
  n <- unit_name(u)
  ifelse(u %in% c("NLD", "GBR", "USA"), paste("the", n), n)
}

variant_label <- c(
  full_path = "Full outcome path (headline)",
  blocks1 = "1 outcome block + covariates",
  blocks2 = "2 outcome blocks + covariates",
  blocks3 = "3 outcome blocks + covariates",
  donors_stan76 = "STAN-8 donors from 1976",
  timing_1990 = "First treated year 1990",
  backdate = sprintf("Backdated to %d", backdate_year(1970L)),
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
  mo_concat_1970 = paste0("MO, concatenated, 1970", en, "1988, no AUT"),
  mo_avg_1970 = paste0("MO, averaged, 1970", en, "1988, no AUT"),
  mo_concat_noaut = "MO, concatenated, no AUT",
  mo_tian = "Tian et al. outcomes, concatenated",
  mo_tian_1970 = paste0("Tian et al. outcomes, 1970", en, "1988"),
  mo_concat_gdp = a1_text("MO: GFCF + real GDP + trade", "MO: new fixed assets + real GDP + trade")
)
#' Variant label. A robustness row `<candidate>_genoud` is that candidate
#' refitted with Synth's genoud option, written by run_robustness.R when the
#' estimator selection excluded the candidate as unreliably computed (35_
#' reliability step); it gets the candidate's label plus ", genoud V search"
#' (2026-11-06: arm-1 `blocks3` in the Revision-2005 run).
label_of <- function(v) {
  base <- sub("_genoud$", "", v)
  out <- unname(variant_label[base])
  if (anyNA(out)) stop("No label for variant(s): ", paste(v[is.na(out)], collapse = ", "), call. = FALSE)
  ifelse(base == v, out, paste0(out, ", genoud V search"))
}
#' Ordinal number in running text ("9th", "11th")
ordinal <- function(n) {
  suffix <- ifelse(n %% 100 %in% 11:13, "th", c("th", "st", "nd", "rd", rep("th", 6))[n %% 10 + 1])
  paste0(n, suffix)
}
#' Candidates the estimator selection excluded as unreliably computed (35_
#' reliability step; Output/selection/selection_table.csv): arm, candidate
selection_excluded <- function() {
  s <- read_out("selection", "selection_table.csv", required = c("arm", "candidate", "excluded_unreliable"))
  s[s$excluded_unreliable %in% TRUE, c("arm", "candidate")]
}
#' Sentence for the notes of tables that show `_genoud` rows ("" without them)
genoud_rows_note <- function(variants) {
  if (!any(grepl("_genoud$", variants))) return("")
  paste0(" Genoud V search: the same design refitted with Synth's genoud option, reported because the ",
         "estimator selection found the project's V search unreliable for it (the genoud refit fits ",
         "the pre-period more than ", sprintf("%g", 100 * fit_equivalence_tolerance), "\\% better).",
         # Since 2026-11-07 (01_ `design_donor_orders`): the 3-block row is
         # then the best optimum of all searches, not the standard search.
         if ("blocks3_genoud" %in% variants && b3_fixed_order)
           paste0(" The 3-block row is the best pre-period fit of all searches run, Synth's search with ",
                  "the donor columns in a fixed order (Table \\ref{tab:blocks3}); the genoud fit lies ",
                  "in the same optimum."))
}
# Arm-1 `blocks3` searches V in a fixed donor order in this run (01_
# `design_donor_orders`; the Revision-2005 run since 2026-11-07).
b3_fixed_order <- !is.null(design_donor_order("gfcf_total", "blocks3"))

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
one <- function(x, what) {
  if (length(x) != 1L || is.na(x)) stop("No unique value for ", what, ".", call. = FALSE)
  x
}
close_to <- function(a, b, tol = 1e-8) {
  length(a) == length(b) && all(abs(a - b) <= tol * pmax(1, abs(b)))
}
check <- function(ok, ...) if (!isTRUE(ok)) stop(..., call. = FALSE)

path_cols <- c("outcome", "run", "treated_unit", "excluded", "year", "treated", "synthetic",
               "gap", "period")

#' Weights with the solver's tiny negative values set to zero (user decision
#' 2026-10-26: values of order -1e-9 from augsynth are rounding errors). A
#' negative weight below -1e-6 is an error.
clean_weights <- function(w, label) {
  check(all(w$weight > -1e-6), label, ": negative weights below -1e-6.")
  w$weight[w$weight < 0] <- 0
  w
}

#' One run (`variant` of an arm) with its saved outputs, checked; `conformal`
#' also reads the conformal summaries (headlines only). `spec`: another
#' vintage's specification (`stala_specification()`, for the overview figure)
load_run <- function(arm, variant, conformal = FALSE, spec = variant_specification(arm, variant)) {
  paths <- read_run(spec, "paths.csv", required = path_cols)
  paths$excluded[is.na(paths$excluded)] <- ""
  # The weights as saved (since 2026-11-05): check_run() reproduces the paths
  # with them; tables and figures use the cleaned weights.
  saved <- read_run(spec, "weights.csv", required = c("outcome", "unit", "weight"))
  h <- list(
    arm = arm, variant = variant, spec = spec, paths = paths,
    weights = clean_weights(saved, spec$output_dir), weights_saved = saved,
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
                                   "years_rejected"))
    h$band <- read_run(spec, "inference", "conformal_summary.csv",
                       required = c("outcome", "run", "n_post", "post_outside", "q"))
  }
  check_run(h)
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
# Shorter reporting window (since 2026-11-07; `has_sub_window`)
# ---------------------------------------------------------------------------
# The donor weights of every fit, placebo and leave-one-out run depend on the
# fit years only, so the results over a shorter window inside the post-period
# follow from the saved paths: the post years after the window are relabelled
# "other", and 30_'s permutation_ratios() recomputes the post/pre RMSPE
# ratios, ranks and mean gaps. The p-value is rank / units, as
# Synth::synth_mspe_test()'s (checked in 30_). Over the full post-period the
# route reproduces the saved permutation tests (`check_window_route()`).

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

#' The window route over the full post-period reproduces a run's saved test
check_window_route <- function(h) {
  w <- window_view(h, h$spec$post_years)
  for (o in h$test$outcome) {
    a <- h$test[h$test$outcome == o, ]
    b <- w$test[w$test$outcome == o, ]
    check(nrow(b) == 1L && a$ratio_rank == b$ratio_rank && close_to(a$p_value, b$p_value, 1e-12) &&
            close_to(a$mean_post_gap, b$mean_post_gap),
          h$spec$output_dir, " [", o, "]: the window route does not reproduce permutation_test.csv.")
  }
  invisible(TRUE)
}

#' The robustness table over the post years `years`
#'
#' Every row's mean gap over `years` from Output/summary/robustness_paths.csv
#' (the same calendar years for every variant, whatever its treatment date,
#' as the post-period column) and its position in the range of the base
#' run's placebo mean gaps over `years` (`bases`: the windowed base runs by
#' arm, from `window_view()`). Over the full post-period the paths reproduce
#' the table's own column (checked).
window_robust <- function(robust, years, bases) {
  rp <- read_out("summary", "robustness_paths.csv",
                 required = c("arm", "variant", "outcome", "year", "gap"))
  key <- function(x) paste(x$arm, x$variant, x$outcome)
  mean_over <- function(yrs) {
    x <- rp[rp$year %in% yrs, ]
    g <- tapply(x$gap, key(x), mean)
    n <- tapply(x$gap, key(x), length)
    k <- key(robust)
    check(!anyNA(g[k]) && all(n[k] == length(yrs)),
          "robustness_paths.csv: rows or years missing for ", paste(k[is.na(g[k])], collapse = ", "), ".")
    unname(g[k])
  }
  full <- mean_over(seq.int(first_treated_year, post_end_year))
  check(close_to(full, robust[[gap_col]]), "robustness_paths.csv does not reproduce ", gap_col, ".")
  w <- robust
  w[[gap_col]] <- mean_over(years)
  for (a in names(bases)) {
    r <- bases[[a]]$ratios
    for (o in unique(r$outcome)) {
      pl <- r$mean_post_gap[r$outcome == o & !r$is_treated]
      rows <- w$arm == a & w$outcome == o & !is.na(robust$within_headline_placebo_range)
      w$within_headline_placebo_range[rows] <- w[[gap_col]][rows] >= min(pl) &
        w[[gap_col]][rows] <= max(pl)
    }
  }
  w
}

#' Consistency of a run's saved outputs (see the header)
check_run <- function(h) {
  spec <- h$spec
  lab <- spec$output_dir
  multiout <- identical(spec$estimator, "multiout")
  for (o in spec$outcomes) {
    x <- h$paths[h$paths$outcome == o, ]
    m <- x[x$run == "main", ]
    m <- m[order(m$year), ]
    check(identical(as.integer(m$year), as.integer(spec$plot_years)), lab, " [", o, "]: main years.")
    check(!anyNA(m[c("treated", "synthetic", "gap")]), lab, " [", o, "]: missing main values.")
    check(close_to(m$gap, m$treated - m$synthetic), lab, " [", o, "]: gap != treated - synthetic.")
    f <- h$fit[h$fit$outcome == o, ]
    check(close_to(mean(m$gap[m$period == "post"]), one(f$mean_post_gap, "fit mean gap")) &&
            close_to(rmspe(m$gap[m$period == "pre"]), f$rmspe_pre),
          lab, " [", o, "]: paths.csv does not reproduce fit.csv.")
    # Weights: every donor once, a convex combination, reproducing the path.
    w <- h$weights[h$weights$outcome == o, ]
    check(setequal(w$unit, spec$donors) && !anyDuplicated(w$unit), lab, " [", o, "]: weight units.")
    check(abs(sum(w$weight) - 1) < 1e-6, lab, " [", o, "]: weights do not sum to one.")
    y0 <- donor_matrix(x, spec)
    # The path is reproduced with the weights as saved (since 2026-11-05):
    # setting a solver weight of -1e-8 to zero moves a log-index path by about
    # 1e-6 (Revision-2005 run, mo_avg), the check's tolerance.
    ws <- h$weights_saved[h$weights_saved$outcome == o, ]
    wo <- ws$weight[match(colnames(y0), ws$unit)]
    if (multiout && isTRUE(spec$multiout$fixedeff)) {
      # De-meaned weights (Sun et al. 2025; augsynth fixedeff): the synthetic
      # path is Y0 w shifted by the pre-period mean gap of Y0 w.
      lin <- as.numeric(y0 %*% wo)
      pre <- m$period == "pre"
      shift <- mean(m$treated[pre]) - mean(lin[pre])
      check(max(abs(m$synthetic - lin - shift)) < 1e-6, lab, " [", o, "]: de-meaned synthetic path ",
            "differs from Y0 w + pre-period mean gap.")
    } else {
      assert_synth_path(y0, wo, m$synthetic, paste(lab, o, "synthetic path"), tol = 1e-6)
    }
    # Leave-one-out: exactly the relevant donors, each over the plot years.
    loo <- x[x$run == "leave_one_out", ]
    relevant <- w$unit[w$weight > spec$inference$relevant_weight]
    check(setequal(unique(loo$excluded), relevant), lab, " [", o, "]: leave-one-out donors ",
          paste(sort(unique(loo$excluded)), collapse = ","), " vs relevant ",
          paste(sort(relevant), collapse = ","), ".")
    for (d in relevant) {
      check(identical(sort(as.integer(loo$year[loo$excluded == d])), as.integer(spec$plot_years)),
            lab, " [", o, "]: leave-one-out years without ", d, ".")
    }
    # In-time placebo over its own plot years and periods.
    it <- x[x$run == "in_time", ]
    it <- it[order(it$year), ]
    check(identical(as.integer(it$year), as.integer(spec$in_time$plot_years)),
          lab, " [", o, "]: in-time years.")
    expected <- ifelse(it$year %in% spec$in_time$fit_years, "pre", "post")
    check(identical(it$period, expected), lab, " [", o, "]: in-time periods.")
  }
  # A multiple-outcome run has one set of weights for every series.
  if (multiout) {
    wm <- tapply(h$weights$weight, list(h$weights$unit, h$weights$outcome), function(v) v)
    check(all(apply(wm, 1, function(v) diff(range(v)) < 1e-12)), lab, ": weights differ across series.")
  }
  # Permutation ratios, ranks and p-values recomputed with 30_'s functions.
  recomputed <- permutation_ratios(read_run_paths(spec), spec)
  key <- paste(h$ratios$outcome, h$ratios$unit)
  r <- recomputed[match(key, paste(recomputed$outcome, recomputed$unit)), ]
  check(nrow(h$ratios) == nrow(recomputed) && !anyNA(r$unit) &&
          close_to(r$post_pre_ratio, h$ratios$post_pre_ratio) &&
          identical(as.integer(r$ratio_rank), as.integer(h$ratios$ratio_rank)) &&
          identical(as.logical(r$in_plot_filter), as.logical(h$ratios$in_plot_filter)),
        lab, ": saved permutation ratios differ from the recomputed ones.")
  for (o in spec$outcomes) {
    t <- h$test[h$test$outcome == o, ]
    rt <- h$ratios[h$ratios$outcome == o & h$ratios$is_treated, ]
    check(one(t$ratio_rank, "rank") == rt$ratio_rank &&
            close_to(t$p_value, rt$ratio_rank / t$units) &&
            t$units == length(spec$donors) + 1L,
          lab, " [", o, "]: permutation test differs from the ratios.")
  }
  invisible(TRUE)
}

#' Donors' own series (the "treated" values of their in-space placebo runs),
#' years x donors in the order of `spec$donors`
donor_matrix <- function(x, spec) {
  sp <- x[x$run == "in_space", ]
  y0 <- sapply(spec$donors, function(d) {
    z <- sp[sp$treated_unit == d, ]
    z <- z[order(z$year), ]
    check(identical(as.integer(z$year), as.integer(spec$plot_years)) && !anyNA(z$treated),
          spec$output_dir, ": in-space series of ", d, ".")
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
# Line rule (user, 2026-10-28): synthetic-control paths are dashed, every
# other line is solid (West10 black; data comparisons and the donor mean
# grey). The gap-comparison figures of several estimators (fig_estimator_gaps)
# use line types to tell the estimators apart.
styles_path <- list("West10" = style(ink), "Synthetic West10" = style(accent, "22"))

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
#' unweighted mean of the donors' own series (ADH 2015 Fig. 1; merged into
#' one figure, user request 2026-10-27). `reference`: a checked headline run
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
    key <- paste(r$outcome, r$year)
    check(close_to(r$treated, m$treated[match(key, paste(m$outcome, m$year))]),
          spec$output_dir, ": West10's series differs from the reference run's.")
    d <- rbind(d, data.frame(outcome = r$outcome, year = r$year, value = r$synthetic,
                             line = "Headline synthetic (full path)"))
    styles <- c(styles, list("Headline synthetic (full path)" = style(grey_mid, "22", line_thin)))
  }
  d$series <- series_factor(d$outcome, spec$outcomes)
  # Grey lines first, West10 on top.
  d$line <- factor(d$line, levels = rev(names(styles)))
  ggplot2::ggplot(d, ggplot2::aes(year, value, colour = line, linetype = line, linewidth = line)) +
    treatment_line(spec$treatment_year) +
    ggplot2::geom_line() +
    series_scales(styles) + year_scale(spec$plot_years) +
    ggplot2::labs(y = index_axis) + series_facets(spec$outcomes) + theme_thesis()
}

fig_gap <- function(h) {
  spec <- h$spec
  m <- main_rows(h)
  ggplot2::ggplot(m, ggplot2::aes(year, gap)) +
    zero_line() + treatment_line(spec$treatment_year) +
    ggplot2::geom_line(colour = ink, linewidth = line_main) +
    year_scale(spec$plot_years) +
    ggplot2::labs(y = gap_axis) + series_facets(spec$outcomes) + theme_thesis()
}

#' In-space placebo gaps (ADH 2010 Figs. 4 and 6), all units in both panels.
#' Left: the gaps in log points. Right (user decision 2026-10-31, replacing
#' ADH's panel of the units whose pre-period MSPE is at most 5 times West10's):
#' every gap divided by its unit's own pre-period RMSPE, without centring.
#' Born et al. (2019, Fig. 3) divide by the pre-period standard deviation and
#' centre the gaps on the last pre-treatment year; the RMSPE without centring
#' makes the root mean square of each scaled line over the post-period equal
#' the unit's post/pre RMSPE ratio, the permutation test's statistic (checked
#' here against the saved ratios). Panel titles carry the units, as the two
#' columns have their own y scales.
fig_placebo_gaps <- function(h) {
  spec <- h$spec
  multi <- length(spec$outcomes) > 1L
  x <- h$paths[h$paths$run %in% c("main", "in_space"), ]
  units <- c(treated_unit, spec$donors)
  scaled <- do.call(rbind, lapply(spec$outcomes, function(o) {
    do.call(rbind, lapply(units, function(u) {
      z <- x[x$outcome == o & x$treated_unit == u, ]
      z <- z[order(z$year), ]
      r <- h$ratios[h$ratios$outcome == o & h$ratios$unit == u, ]
      pre <- z$period == "pre"
      s <- rmspe(z$gap[pre])
      check(identical(as.integer(z$year), as.integer(spec$plot_years)) &&
              identical(as.integer(z$year[pre]), as.integer(spec$fit_years)) && nrow(r) == 1L &&
              s > 0 && close_to(s, r$rmspe_pre) &&
              close_to(rmspe(z$gap[z$period == "post"]) / s, r$post_pre_ratio),
            spec$output_dir, " [", o, " ", u, "]: the RMSPE-scaled placebo gap does not reproduce ",
            "the saved pre-period RMSPE and post/pre ratio.")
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
# Backdating (user decision 2026-10-28; 48_backdate.R): one figure that
# combines the in-time placebo and the holdout, replacing the in-time placebo
# figures. West10, the design's synthetic control fitted before the backdate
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
              f$treatment_year == backdate_year(h$spec$start_year) &&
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
  year <- backdate_year(spec$start_year)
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
  check(length(year) == 1L, "backdating figure: designs with different backdate years.")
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

#' Rate run on an arm's own rate selection (`selected_rate`), checked
load_rate <- function(arm) {
  base <- unname(selected_variants("nominal_rate")[[arm]])
  spec <- variant_specification(arm, "rate", base = if (base == "full_path") NULL else base)
  paths <- read_run(spec, "paths.csv", required = path_cols)
  fit <- read_run(spec, "fit.csv", required = c("outcome", "rmspe_pre", "mean_post_gap",
                                                 "mean_post_gap_pct_of_synthetic"))
  test <- read_run(spec, "inference", "permutation_test.csv",
                   required = c("outcome", "ratio_rank", "units", "p_value"))
  for (o in spec$outcomes) {
    m <- paths[paths$run == "main" & paths$outcome == o, ]
    check(close_to(m$gap, m$treated - m$synthetic) &&
            close_to(mean(m$gap[m$period == "post"]), fit$mean_post_gap[fit$outcome == o]),
          spec$output_dir, " [", o, "]: paths.csv does not reproduce fit.csv.")
  }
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
    # The rate has two identical rows (own winner and index estimator, both
    # full_path since 2026-10-14).
    ref <- unique(drift[drift$scale == c(index = "log_index", rate = "rate")[[s]],
                        c("mean_1976_1988", "mean_1989_2002")])
    check(close_to(mean(diff[n$year <= 1988]), one(ref$mean_1976_1988, "drift mean"), 1e-6) &&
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

fig_common_weights <- function(h2) {
  cw <- read_out("new_assets_branch", "common_weights", "common_weights_paths.csv",
                 required = c("series", "year", "treated", "synthetic", "synthetic_shifted",
                              "band_sd"))
  branches <- c("agriculture", "producing_industry", "services")
  check(setequal(unique(cw$series), c(branches, "components_total", "direct_total (headline)")),
        "common_weights_paths.csv: unexpected series.")
  # The direct total is the arm-2 headline.
  dt <- cw[cw$series == "direct_total (headline)", ]
  hm <- h2$paths[h2$paths$run == "main" & h2$paths$outcome == "new_assets_total", ]
  hm <- hm[match(dt$year, hm$year), ]
  check(close_to(dt$treated, hm$treated) && close_to(dt$synthetic, hm$synthetic),
        "common weights: the direct total differs from the arm-2 headline.")
  ct <- cw[cw$series == "components_total", ]
  panel_of <- c(agriculture = "Agriculture", producing_industry = "Producing industry",
                services = "Services", total = "Total")
  lines <- rbind(
    do.call(rbind, lapply(branches, function(b) {
      z <- cw[cw$series == b, ]
      rbind(data.frame(panel = panel_of[[b]], year = z$year, value = z$treated, line = "West10"),
            data.frame(panel = panel_of[[b]], year = z$year, value = z$synthetic_shifted,
                       line = "Synthetic with the total's weights"))
    })),
    data.frame(panel = "Total", year = dt$year, value = dt$treated, line = "West10"),
    data.frame(panel = "Total", year = ct$year, value = ct$synthetic_shifted,
               line = "Synthetic with the total's weights"),
    data.frame(panel = "Total", year = dt$year, value = dt$synthetic,
               line = "Synthetic total (headline)")
  )
  bands <- rbind(
    do.call(rbind, lapply(branches, function(b) {
      z <- cw[cw$series == b, ]
      data.frame(panel = panel_of[[b]], year = z$year, lo = z$synthetic_shifted - z$band_sd,
                 hi = z$synthetic_shifted + z$band_sd)
    })),
    data.frame(panel = "Total", year = ct$year, lo = ct$synthetic_shifted - ct$band_sd,
               hi = ct$synthetic_shifted + ct$band_sd)
  )
  lines$panel <- factor(lines$panel, levels = panel_of)
  bands$panel <- factor(bands$panel, levels = panel_of)
  styles <- list("West10" = style(ink), "Synthetic with the total's weights" = style(accent, "22"),
                 "Synthetic total (headline)" = style(grey_mid, "22", line_thin))
  ggplot2::ggplot() +
    ggplot2::geom_ribbon(data = bands, ggplot2::aes(year, ymin = lo, ymax = hi), fill = "grey90") +
    treatment_line(first_treated_year) +
    ggplot2::geom_line(data = lines, ggplot2::aes(year, value, colour = line, linetype = line,
                                                  linewidth = line)) +
    series_scales(styles) + year_scale(range(cw$year)) +
    ggplot2::facet_wrap(~panel, ncol = 2, scales = "free_y") +
    ggplot2::labs(y = index_axis) + theme_thesis() +
    ggplot2::guides(colour = ggplot2::guide_legend(nrow = 1))
}

# ---------------------------------------------------------------------------
# Multiple-outcome figures (user request 2026-10-26)
# ---------------------------------------------------------------------------

# The arm-2 estimators compared (README §3; Sun et al. 2025): separate fits
# (headline) and the multiple-outcome designs, by weighting of the objective.
estimator_line <- c(full_path = "Separate fits (headline)",
                    mo_concat = "Concatenated", mo_avg = "Averaged", mo_combined = "Combined",
                    mo_concat_plus_gdp = "Concatenated", mo_avg_plus_gdp = "Averaged",
                    mo_combined_plus_gdp = "Combined",
                    mo_concat_1970 = "Concatenated", mo_avg_1970 = "Averaged")
estimator_styles <- list("Separate fits (headline)" = style(ink),
                         "Concatenated" = style(accent, "22"),
                         "Averaged" = style(grey_mid),
                         "Combined" = style(grey_mid, "11"))
mo_groups <- list("Branches" = c("mo_concat", "mo_avg", "mo_combined"),
                  "Branches + real GDP" = c("mo_concat_plus_gdp", "mo_avg_plus_gdp",
                                            "mo_combined_plus_gdp"),
                  "1970\u20131988, no AUT" = c("mo_concat_1970", "mo_avg_1970"))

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

#' Sun et al.'s (2025, §4.5) low-rank diagnostic from 45_; the branch-only
#' designs are recomputed from the saved paths as a check
fig_mo_singular_values <- function(mo) {
  sv <- read_out("diagnostics", "mo", "mo_singular_values.csv",
                 required = c("arm", "variant", "component", "share", "cumulative_share"))
  designs <- c(mo_concat = "Branches, 1976\u20131988",
               mo_concat_plus_gdp = "Branches + real GDP, 1976\u20131988",
               mo_concat_1970 = "Branches, 1970\u20131988 (no AUT)")
  sv <- sv[sv$arm == "new_assets_branch" & sv$variant %in% names(designs), ]
  check(setequal(unique(sv$variant), names(designs)), "mo_singular_values.csv: designs missing.")
  for (v in names(designs)) {
    x <- sv[sv$variant == v, ]
    x <- x[order(x$component), ]
    check(abs(sum(x$share) - 1) < 1e-9 && close_to(cumsum(x$share), x$cumulative_share),
          "mo_singular_values.csv [", v, "]: shares do not add up.")
  }
  # Recompute for the branch-only designs (21_ multiout_diagnostics()): the
  # stacked, row-de-meaned pre-period matrices, each scaled by its SD over the
  # donors and the square root of its years. Real GDP is not in paths.csv.
  for (v in c("mo_concat", "mo_concat_1970")) {
    h <- mo[[v]]
    spec <- h$spec
    Z <- do.call(cbind, lapply(spec$multiout$fitted_outcomes, function(o) {
      x <- h$paths[h$paths$outcome == o & h$paths$year %in% spec$fit_years, ]
      main <- x[x$run == "main", ]
      rows <- c(list(main$treated[order(main$year)]),
                lapply(spec$donors, function(dn) {
                  z <- x[x$run == "in_space" & x$treated_unit == dn, ]
                  z$treated[order(z$year)]
                }))
      Y <- do.call(rbind, rows)
      Y <- Y - rowMeans(Y)
      Y / (stats::sd(Y[-1L, ]) * sqrt(ncol(Y)))
    }))
    dd <- svd(Z)$d
    x <- sv[sv$variant == v, ]
    check(close_to(dd^2 / sum(dd^2), x$share[order(x$component)], 1e-6),
          "mo_singular_values.csv [", v, "]: does not match the saved paths; rerun 45_.")
  }
  panels <- c("Share of each component (%)", "Cumulative share (%)")
  d <- rbind(data.frame(panel = panels[1], design = designs[sv$variant], component = sv$component,
                        value = 100 * sv$share),
             data.frame(panel = panels[2], design = designs[sv$variant], component = sv$component,
                        value = 100 * sv$cumulative_share))
  d$panel <- factor(d$panel, levels = panels)
  d$design <- factor(d$design, levels = designs)
  # Solid lines (dashes mark synthetic controls, user rule 2026-10-28); the
  # designs differ by grey and point shape.
  styles <- stats::setNames(list(style(ink), style(grey_dark), style(grey_light)), designs)
  ggplot2::ggplot(d, ggplot2::aes(component, value, colour = design, linetype = design,
                                  linewidth = design, shape = design)) +
    ggplot2::geom_line() +
    ggplot2::geom_point(size = 1.1) +
    ggplot2::scale_shape_manual(values = stats::setNames(c(16, 17, 15), unname(designs)),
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
# Overview of the main designs (user request 2026-11-08; Revision-2005 run)
# ---------------------------------------------------------------------------
# User request: "a two-window plot that shows the trajectory (i.e. the main
# SCM plot) for all of the major specifications", West10 in black, the
# synthetic controls in shades of red, a dotted line at 1989 and a legend.
#   fig_overview_a1  arm 1: the full outcome path and the 3-block design on
#                    both vintages, Revision 2005 (this run) and the earlier
#                    StaLa vintage (the default run, Output/gfcf_total/)
#   fig_overview_a2  arm 2, one panel per branch (producing industry and
#                    services overlap, so one panel would be unreadable): the
#                    separate fits (headline) and the three branch-only
#                    multiple-outcome designs
# Colour separates West10 from the synthetic controls here, so in arm 1 the
# line type marks the vintage (solid Revision 2005, dashed earlier vintage)
# instead of the synthetic controls (rule of 2026-10-28). Not drawn in the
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
  check(identical(env$treated_vintage, "stala") && is.null(env$design_donor_order(arm, variant)),
        "stala_specification(): 01_ did not load the default vintage.")
  spec <- env$variant_specification(arm, variant)
  check(!grepl("vintage_", spec$output_dir, fixed = TRUE), "stala_specification(): ", spec$output_dir,
        " is not a default-run folder.")
  spec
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
  for (v in names(runs)) {
    a <- overview_rows(runs[[v]]$fp, o, "treated", "")
    b <- overview_rows(runs[[v]]$b3, o, "treated", "")
    check(identical(a$year, b$year) && close_to(a$value, b$value),
          "fig_overview_a1: West10 differs between full_path and blocks3 (", v, ").")
  }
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
  designs <- c(full_path = "Single-outcome SCM (headline)",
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
      x <- overview_rows(runs[[v]], o, "treated", "")
      check(identical(x$year, w$year) && close_to(x$value, w$value),
            "fig_overview_a2: West10's ", o, " differs between full_path and ", v, ".")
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

#' Catalogue entries of the two overview figures
overview_entries <- function(runs, h2, mo) {
  rm2 <- function(h, o = "gfcf_total") num(h$fit$rmspe_pre[h$fit$outcome == o], 2)
  gap2 <- function(h, o = "gfcf_total") num(h$fit$mean_post_gap[h$fit$outcome == o], 2)
  # The earlier vintage's post-period is the shorter window (`sub_tex_token`,
  # filled in after period_text()).
  check(identical(as.integer(runs$old$fp$spec$post_years), sub_period_years()) &&
          identical(as.integer(runs$old$b3$spec$post_years), sub_period_years()),
        "overview_entries(): the earlier vintage's post-period is not the shorter window.")
  outcomes <- setdiff(arms$new_assets_branch$outcomes, "new_assets_total")
  rm_list <- function(h) paste(vapply(outcomes, function(o) rm2(h, o), ""), collapse = ", ")
  data.frame(
    id = c("fig_overview_a1", "fig_overview_a2"), kind = "figure",
    file = file.path("figures", c("fig_overview_a1.pdf", "fig_overview_a2.pdf")),
    adh_counterpart = "ADH 2015 Fig. 2 (all main designs)", proposed_place = "main",
    caption = c("Aggregate investment: West10 and the synthetic controls of both designs on both vintages",
                "Investment by branch: West10 and the synthetic controls of the single- and multiple-outcome SCM"),
    note = c(
      paste0(
        "Arm 1. Log index, $100\\ln(\\text{index}/100)$, index 1976\\textendash 1978 = 100. Solid: ",
        "Revision 2005 (VGRdL, chain-linked), West10's total new fixed assets against the donors' gross ",
        "fixed capital formation, 1970\\textendash ", post_end_year, ". Dashed: the earlier vintage ",
        "(StaLa delivery, 1995 prices), West10's gross fixed capital formation, 1970\\textendash ",
        max(runs$old$fp$spec$plot_years), ". Full outcome path: the headline (direct weights). ",
        "3 outcome blocks: the complement with a V search",
        if (b3_fixed_order) ", in Revision 2005 at the best pre-period fit of all searches (Table \\ref{tab:blocks3})",
        ". Both fitted on 1970\\textendash 1988 against 16 OECD donors. Pre-treatment RMSPE in log ",
        "points, Revision 2005 and earlier vintage: full outcome path ", rm2(runs$rev$fp), " and ",
        rm2(runs$old$fp), ", 3 outcome blocks ", rm2(runs$rev$b3), " and ", rm2(runs$old$b3),
        ". Mean gap over 1989\\textendash ", post_end_year, " (Revision 2005): ", gap2(runs$rev$fp),
        " and ", gap2(runs$rev$b3), "; over ", sub_tex_token, " (earlier vintage): ", gap2(runs$old$fp),
        " and ", gap2(runs$old$b3), ". ", line_note),
      paste0(
        "Arm 2, Revision 2005. West10 real new fixed assets (Neue Anlagen, ", treated_note_source,
        ") by branch against the STAN gross fixed capital formation of 8 donors (AUS, AUT, BEL, ITA, ",
        "NLD, NOR, ESP, USA). Log index, $100\\ln(\\text{index}/100)$, index 1976\\textendash 1978 = ",
        "100; fitted on 1976\\textendash 1988. Single-outcome SCM: one full outcome path SCM per branch ",
        "(headline). Multiple-outcome SCM (Sun et al. 2025; augsynth): one set of de-meaned donor ",
        "weights fitted jointly on the three branches, with the concatenated, averaged or combined ",
        "objective; each synthetic path is shifted by its pre-period mean gap. Pre-treatment RMSPE in ",
        "log points (agriculture, producing industry, services): single-outcome ", rm_list(h2),
        "; concatenated ", rm_list(mo$mo_concat), "; averaged ", rm_list(mo$mo_avg), "; combined ",
        rm_list(mo$mo_combined), ". ", line_note)))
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
#' shared by every series (checked in check_run())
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
#' (user request 2026-10-27: the 3-block design reported in the appendix)
tab_weights_blocks3 <- function(h1, b3) {
  donors <- donor_pool_adh16
  get_w <- function(h) {
    w <- h$weights[h$weights$outcome == "gfcf_total", ]
    w$weight[match(donors, w$unit)]
  }
  value <- cbind(get_w(h1), get_w(b3))
  rmspe_row <- c(h1$fit$rmspe_pre, b3$fit$rmspe_pre)
  cells <- rbind(matrix(fmt_weight(value), ncol = 2), num(rmspe_row, 2))
  tex <- tblr_body(c("Full outcome path\n(headline)", "3 outcome blocks\n+ covariates"),
                   c(unit_name(donors), "Pre-treatment RMSPE"), cells, "l *{2}{X[r]}",
                   extra_inner = sprintf("  hline{%d} = {\\lightrulewidth},", nrow(cells) + 1L))
  write_table("tab_weights_a1_blocks3", tex,
              data.frame(unit = c(donors, "rmspe_pre"), full_path = c(value[, 1], rmspe_row[1]),
                         blocks3 = c(value[, 2], rmspe_row[2])))
}

#' Weights of the backdated fits next to the full fits (user request
#' 2026-10-28: to see which donors the backdated synthetic control relies on)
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
  year <- backdate_year(1970L)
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
  year <- backdate_year(1976L)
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
  check(length(year) == 1L, id, ": several backdate years.")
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
    # Windows in the table note (catalogue): the main stage's predictor
    # window, schooling at two points.
    # Units in full in the table notes (GDP per capita: PPP, current USD).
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

#' Predictor balance (ADH 2015 Table 2). Covariates as before; since
#' 2026-10-27 (user request) also the fitted outcome, the log investment
#' index, whose path the weights match:
#'   - single series, full path: means over pre-period blocks and the
#'     pre-period RMSPE against West10, for the synthetic control and the
#'     population-weighted donor average, from the yearly outcome rows of
#'     balance.csv;
#'   - single series, block design (`blocks3`): its own outcome predictors
#'     (block means) and the same RMSPE; the donor average's yearly path comes
#'     from `ref` (the headline, same donors and data; checked);
#'   - several series (arm 2): the RMSPE of each series, in that series'
#'     synthetic column and the donor-average column.
#' A V-search design gets a column with its predictor weights (v.csv).
tab_balance <- function(h, id, ref = NULL) {
  spec <- h$spec
  outs <- intersect(spec$outcomes, arms[[h$arm]]$outcomes)
  rows <- balance_rows(spec)
  b <- h$balance
  check(all(rows$predictor %in% b$predictor), id, ": balance rows missing: ",
        paste(setdiff(rows$predictor, b$predictor), collapse = ", "))
  get <- function(o, col, preds = rows$predictor, src = b) {
    bo <- src[src$outcome == o, ]
    out <- bo[[col]][match(preds, bo$predictor)]
    check(!anyNA(out), id, " [", o, "]: balance values missing for ", paste(preds, collapse = ", "))
    out
  }
  first <- outs[1]
  treated <- get(first, "treated")
  donor_mean <- get(first, "donor_mean_pop_weighted")
  for (o in outs) {
    check(close_to(get(o, "treated"), treated) && close_to(get(o, "donor_mean_pop_weighted"), donor_mean),
          id, ": treated or donor values differ across series.")
  }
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
    main <- h$paths[h$paths$run == "main" & h$paths$outcome == o, ]
    check(close_to(tr, main$treated[match(spec$fit_years, main$year)]),
          id, " [", o, "]: yearly outcome rows differ from West10's path.")
    c(synthetic = one(h$fit$rmspe_pre[h$fit$outcome == o], paste(o, "rmspe")),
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
      check(!is.null(ref), id, ": a block design needs the headline as `ref`.")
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
                             "selected", "tied_with_best", "reliability_note", "excluded_unreliable"))
  s <- s[order(match(s$arm, names(arms)), match(s$candidate, c("full_path", "blocks1", "blocks2",
                                                               "blocks3"))), ]
  group <- vapply(s$arm, function(a) sprintf("Arm %d (%s)", arms[[a]]$number,
                                              if (a == "gfcf_total") a1_text("GFCF", "new fixed assets, SNA93 donors")
                                              else a1_text("total new fixed assets", "new fixed assets, STAN donors")), "")
  weights <- ifelse(s$v_selection == "direct", "direct", "V search")
  cells <- cbind(weights, num(s$rmspe_training, 2), num(s$rmspe_validation, 2),
                 num(s$mean_gap_validation, 2),
                 ifelse(s$selected, "yes", ifelse(s$excluded_unreliable %in% TRUE, "excluded",
                                                  ifelse(s$tied_with_best, "tie", ""))))
  tex <- tblr_body(c("\nWeights", "Training\nRMSPE", "Validation\nRMSPE", "Mean validation\ngap",
                     "\nSelected"),
                   label_of(s$candidate), cells, "l l *{3}{X[r]} c", groups = group)
  write_table("tab_selection", tex, s)
}

arm2_runs <- list(
  "Separate fits (headline)" = "full_path",
  "Multiple outcomes: branches" = c("mo_concat", "mo_avg", "mo_combined"),
  "Multiple outcomes: branches + real GDP" = c("mo_concat_plus_gdp", "mo_avg_plus_gdp",
                                               "mo_combined_plus_gdp"),
  "Multiple outcomes: 1970–1988, 7 donors (no AUT)" = c("mo_concat_1970", "mo_avg_1970")
)
arm2_short <- c(full_path = "One fit per series", mo_concat = "Concatenated", mo_avg = "Averaged",
                mo_combined = "Combined", mo_concat_plus_gdp = "Concatenated",
                mo_avg_plus_gdp = "Averaged", mo_combined_plus_gdp = "Combined",
                mo_concat_1970 = "Concatenated", mo_avg_1970 = "Averaged")

#' Mean gap 1989-2002, rank and units of every arm-2 run and series, checked
#' against robustness_table.csv
#'
#' With `window` (the shorter reporting window, since 2026-11-07) every test
#' is recomputed over those post years (`window_permutation()`) and checked
#' against the windowed robustness table (`window_robust()`).
arm2_results <- function(robust, window = NULL) {
  runs <- unlist(arm2_runs, use.names = FALSE)
  out <- do.call(rbind, lapply(runs, function(r) {
    spec <- variant_specification("new_assets_branch", r)
    test <- if (is.null(window)) {
      read_run(spec, "inference", "permutation_test.csv",
               required = c("outcome", "mean_post_gap", "ratio_rank", "units", "p_value"))
    } else {
      window_permutation(spec, window)$test
    }
    series <- unique(c(spec$outcomes, intersect("total_gfcf", test$outcome)))
    do.call(rbind, lapply(series, function(o) {
      t <- test[test$outcome == o, ]
      rb <- robust[robust$arm == "new_assets_branch" & robust$variant == r & robust$outcome == o, ]
      check(close_to(one(rb[[gap_col]], paste(r, o)), one(t$mean_post_gap, paste(r, o))),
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
  hold <- unique(rbind(
    read_out("diagnostics", "holdout_mo", "holdout_mo_fits.csv",
             required = c("arm", "run", "outcome", "rmspe_validation"))[c("arm", "run", "outcome", "rmspe_validation")]
  ))
  hold <- hold[hold$arm == "new_assets_branch", ]
  rr <- unlist(arm2_runs, use.names = FALSE)
  branches <- c("agriculture", "producing_industry", "services")
  value <- t(sapply(rr, function(r) {
    pre <- vapply(c("new_assets_total", branches), function(o) {
      one(res$rmspe_pre[res$run == r & res$outcome == o], paste(r, o, "pre"))
    }, 0)
    val <- vapply(c("new_assets_total", branches), function(o) {
      one(hold$rmspe_validation[hold$run == r & hold$outcome == o], paste(r, o, "holdout"))
    }, 0)
    c(pre, holdout_total = val[[1]], holdout_branches = sqrt(mean(val[-1]^2)))
  }))
  # The seven runs of 46_ must agree with its holdout table.
  ref <- read_out("tables", "arm2_estimator_comparison", "holdout.csv",
                  required = c("run", "new_assets_total", "branches_pooled"))
  common <- intersect(rr, ref$run)
  check(close_to(value[common, "holdout_total"], ref$new_assets_total[match(common, ref$run)]) &&
          close_to(value[common, "holdout_branches"], ref$branches_pooled[match(common, ref$run)]),
        "arm-2 holdout differs from 46_'s holdout.csv.")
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
  hold <- unique(rbind(
    read_out("diagnostics", "holdout_mo", "holdout_mo_fits.csv",
             required = c("arm", "run", "outcome", "rmspe_validation"))[c("arm", "run", "outcome", "rmspe_validation")],
    read_out("diagnostics", "holdout_spill_trade", "holdout_spill_trade_fits.csv",
             required = c("arm", "run", "outcome", "rmspe_validation"))[c("arm", "run", "outcome", "rmspe_validation")]
  ))
  rb <- robust[robust$arm == "new_assets_branch", ]
  value <- t(sapply(runs, function(r) {
    c(donors = one(unique(rb$donors[rb$variant == r]), paste(r, "donors")),
      vapply(arm2_series[1:4], function(o) one(rb[[gap_col]][rb$variant == r & rb$outcome == o],
                                               paste(r, o)), 0),
      holdout_total = one(unique(hold$rmspe_validation[hold$arm == "new_assets_branch" &
                                                         hold$run == r &
                                                         hold$outcome == "new_assets_total"]),
                          paste(r, "holdout")))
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

#' Arm-1 robustness table; with `window` (since 2026-11-07) the version over
#' the shorter window: `robust`, `h1` and `rate1` are then the windowed
#' objects, and the p-values of the full-check variants are recomputed
tab_robustness_a1 <- function(robust, h1, rate1, id = "tab_robustness_a1", window = NULL) {
  rb <- robust[robust$arm == "gfcf_total" & robust$outcome == "gfcf_total", ]
  variants <- c("full_path", "blocks3", "spill_trade", "timing_1990", "backdate", "donors_stan76")
  # A design excluded as unreliably computed is shown with both fits, its
  # genoud row right below it (run_robustness.R).
  variants <- unlist(lapply(variants, function(v) c(v, intersect(paste0(v, "_genoud"), rb$variant))))
  get <- function(v, col) one(rb[[col]][rb$variant == v], paste(v, col))
  p_of <- function(v) {
    if (v == "full_path") return(h1$test$p_value)
    if (grepl("_genoud$", v)) return(NA_real_)  # one fit, no placebo run
    spec <- variant_specification("gfcf_total", v)
    if (!identical(spec$checks, "full")) return(NA_real_)
    if (!is.null(window)) return(one(window_permutation(spec, window)$test$p_value, paste(v, "p")))
    one(read_run(spec, "inference", "permutation_test.csv", required = "p_value")$p_value, paste(v, "p"))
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
  tex <- tblr_body(c("Pre-\nRMSPE", if (is.null(window)) "Mean gap\n1989–2002" else
                       paste0("Mean gap\n", sub_utf_token), "Within placebo\nrange",
                     "Permutation\np-value"),
                   vals$row, cells, "X[l] *{4}{r}")
  write_table(id, tex, vals)
}

tab_robustness_a2 <- function(robust, h2, id = "tab_robustness_a2") {
  rb <- robust[robust$arm == "new_assets_branch", ]
  variants <- c("full_path", "spill_trade", "timing_1990", "backdate", "mo_concat")
  outcomes <- h2$spec$outcomes
  cells <- t(sapply(variants, function(v) vapply(outcomes, function(o) {
    x <- rb[rb$variant == v & rb$outcome == o, ]
    s <- num(one(x[[gap_col]], paste(v, o)), 1)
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
  if (id != "tab_robustness_a2") names(csv)[names(csv) == gap_col] <- paste0("mean_gap", sub_suffix)
  write_table(id, tex, csv)
}

#' The complete robustness longtable; `window = TRUE` (since 2026-11-07):
#' the version over the shorter window, from the windowed `robust`
tab_robustness_all <- function(robust, window = FALSE) {
  id <- if (window) paste0("tab_robustness_all", sub_suffix) else "tab_robustness_all"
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
    if (window) paste0("caption = {Robustness table: all registered fits, ", sub_tex_token,
                       "}, label = {tab:robustness-all", gsub("_", "-", sub_suffix), "},\n") else
      "caption = {Robustness table: all registered fits}, label = {tab:robustness-all},\n",
    "  remark{Note} = {Mean gap ", if (window) sub_tex_token else "1989\\textendash 2002",
    " in log points (investment-rate rows: ",
    "percentage points of nominal GDP). Checks: full = placebos, permutation test, in-time ",
    "placebo and leave-one-out; fit = one fit. Within placebo range: the mean gap lies inside ",
    "the range of the headline's placebo mean gaps for the same series (index scale only). ",
    "MO: multiple-outcome SCM; AUT: Austria; trade-exposed: donors whose merchandise trade ",
    "with West Germany is at least 10\\% of their GDP (mean 1984\\textendash 1988).",
    genoud_rows_note(rb$variant), "}")
  tex <- tblr_body(c("\nSeries", "\nChecks", "Pre-\nRMSPE", "Mean\ngap", "In placebo\nrange"),
                   stub, cells, "X[l] l l *{3}{r}", groups = rb$arm_label, env = "longtabs",
                   outer = outer,
                   extra_inner = c("  rowhead = 1,", "  cells = {font = \\small},",
                                   "  hline{1,Z} = {\\heavyrulewidth},",
                                   "  hline{2} = {\\lightrulewidth},",
                                   "  column{1} = {leftsep = 0pt}, column{Z} = {rightsep = 0pt},",
                                   "  width = \\textwidth,"))
  # A variant label stub must not be indented twice on continuation rows.
  csv <- rb[c("arm", "variant", "outcome", "checks", "rmspe_pre", gap_col,
              "within_headline_placebo_range")]
  if (window) names(csv)[names(csv) == gap_col] <- paste0("mean_gap", sub_suffix)
  write_table(id, tex, csv)
}

#' The headline results over the post-period, the shorter window and the
#' years after it (since 2026-11-07; the Revision-2005 run only)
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
    check(nrow(tf) == 1L && nrow(ts) == 1L && all(late %in% m$year),
          "tab_windows: ", r$label, " [", r$outcome, "]: missing results.")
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
    ci <- h$cwz[h$cwz$outcome == o & h$cwz$run == "in_time", ]
    bm <- h$band[h$band$outcome == o & h$band$run == "main", ]
    bi <- h$band[h$band$outcome == o & h$band$run == "in_time", ]
    t <- h$test[h$test$outcome == o, ]
    check(nrow(cm) == 1L && nrow(ci) == 1L && nrow(bm) == 1L && nrow(bi) == 1L,
          "conformal summaries: one main and one in-time row expected for ", o, ".")
    check(close_to(cm$mean_post_gap, t$mean_post_gap), o, ": CWZ and permutation gaps differ.")
    data.frame(arm = h$arm, outcome = o, mean_gap = t$mean_post_gap, p_perm = t$p_value,
               p_perm_min = 1 / t$units, p_cwz = cm$p_joint_mb, p_cwz_min = cm$p_joint_mb_min,
               cwz_rejected = cm$years_rejected, post_years = cm$T1,
               band_outside = bm$post_outside,
               in_time_years = bi$n_post, in_time_band_outside = bi$post_outside,
               in_time_band_finite = is.finite(bi$q), in_time_cwz_rejected = ci$years_rejected)
  }))
  in_time <- ifelse(value$in_time_band_finite,
                    sprintf("%d / %d of %d", value$in_time_band_outside, value$in_time_cwz_rejected,
                            value$in_time_years),
                    "infinite")
  # The smallest attainable p-values go into the note (catalogue).
  cells <- cbind(num(value$mean_gap, 1), num(value$p_perm, 3), num(value$p_cwz, 3),
                 sprintf("%d of %d", value$cwz_rejected, value$post_years),
                 sprintf("%d of %d", value$band_outside, value$post_years),
                 in_time)
  stub <- ifelse(value$arm == "gfcf_total", a1_text("Arm 1: GFCF", "Arm 1: new fixed assets"),
                 paste("Arm 2:", series_label[value$outcome]))
  tex <- tblr_body(c("Mean\ngap", "Permutation\np-value", "CWZ joint\np-value",
                     "CWZ years\nrejected", "Band: years\noutside", "In-time:\nband / CWZ"),
                   stub, cells, "X[l] *{6}{r}")
  write_table("tab_conformal", tex, value)
}

tab_blocks3 <- function(robust) {
  spec <- variant_specification("gfcf_total", "blocks3")
  fit <- read_run(spec, "fit.csv", required = c("rmspe_pre", "rmspe_pre_synth_starts", "mean_post_gap"))
  test <- read_run(spec, "inference", "permutation_test.csv", required = c("ratio_rank", "units", "p_value"))
  eng <- read_run(spec, "inference", "placebo_engine_test.csv",
                  required = c("rank_package", "p_value_package", "rank_own", "p_value_own",
                               "max_abs_rmspe_pre_rel_diff", "units"))
  ord <- read_run(spec, "inference", "donor_order_check.csv",
                  required = c("order", "rmspe_pre", "mean_post_gap", "ratio_rank", "units"))
  ms <- read_run(spec, "inference", "mscmt_check.csv",
                 required = c("rmspe_pre_synth", "rmspe_pre_mscmt", "mscmt_v_better"))
  sel <- read_out("selection", "selection_table.csv",
                  required = c("arm", "candidate", "rmspe_training", "rmspe_validation",
                               "reliability_note"))
  s3 <- sel[sel$arm == "gfcf_total" & sel$candidate == "blocks3", ]
  sf <- sel[sel$arm == "gfcf_total" & sel$candidate == "full_path", ]
  check(nrow(s3) == 1L && nrow(sf) == 1L, "selection table: blocks3 / full_path rows.")
  ord0 <- ord[ord$order == 0, ]
  # With a fixed donor order (since 2026-11-07) the reported fit is the drawn
  # order equal to the design's, and order 0 (ascending) is the project's
  # standard search, which the selection and its genoud check used.
  if (b3_fixed_order) {
    require_columns(ord, "donor_order", "donor_order_check.csv")
    ord_fit <- ord[ord$donor_order == paste(spec$donor_order, collapse = " "), ]
    check(nrow(ord_fit) == 1L && close_to(fit$rmspe_pre, ord_fit$rmspe_pre) &&
            ord_fit$ratio_rank == test$ratio_rank && close_to(ord_fit$p_value, test$p_value),
          "blocks3: fit.csv / permutation_test.csv vs the design's donor order in donor_order_check.csv.")
  } else {
    check(close_to(fit$rmspe_pre, ord0$rmspe_pre), "blocks3: fit.csv vs donor order 0.")
  }
  search_rmspe <- if (b3_fixed_order) ord0$rmspe_pre else fit$rmspe_pre
  others <- ord[ord$order != 0, ]
  rows <- c(
    "Estimator selection (training / validation RMSPE)" =
      sprintf("%s / %s (full path: %s / %s); tie within 1%%", num(s3$rmspe_training, 3),
              num(s3$rmspe_validation, 3), num(sf$rmspe_training, 3), num(sf$rmspe_validation, 3)),
    # Since 2026-11-06 the check can also fail because genoud fits better
    # (Revision-2005 run): then blocks3 is excluded from the selection and
    # reported with both fits.
    "genoud check of the V search" =
      if (isTRUE(s3$excluded_unreliable)) {
        sc <- read_out("selection", "search_check.csv",
                       required = c("arm", "candidate", "rmspe_search", "rmspe_genoud",
                                    "genoud_better_pct", "weight_shift"))
        sc <- sc[sc$arm == "gfcf_total" & sc$candidate == "blocks3", ]
        rg <- robust[robust$arm == "gfcf_total" & robust$variant == "blocks3_genoud", ]
        check(nrow(sc) == 1L && nrow(rg) == 1L, "blocks3: search_check.csv / genoud robustness row.")
        check(close_to(sc$rmspe_search, search_rmspe) && close_to(sc$rmspe_genoud, rg$rmspe_pre),
              "blocks3: search_check.csv differs from the standard search or the genoud robustness row.")
        sprintf(paste("failed: genoud pre-RMSPE %s vs %s (%s%% better; weight shift %s);",
                      "excluded from the selection; genoud fit's mean gap 1989–%d %s log points"),
                num(sc$rmspe_genoud, 3), num(sc$rmspe_search, 3), num(sc$genoud_better_pct, 1),
                num(sc$weight_shift, 2), post_end_year, num(rg[[gap_col]], 2))
      } else if (nzchar(s3$reliability_note)) "failed (singular system); not verified" else "passed",
    "Reported fit: fixed donor order" =
      if (b3_fixed_order) {
        sprintf(paste("donor order %d below, the best pre-RMSPE of all searches (%s); the project's",
                      "standard search in the ascending order stops at %s (mean gap 1989–%d %s log",
                      "points, rank %d of %d)"),
                ord_fit$order, num(fit$rmspe_pre, 4), num(ord0$rmspe_pre, 4), post_end_year,
                num(ord0$mean_post_gap, 2), ord0$ratio_rank, ord0$units)
      },
    "Main fit: pre-RMSPE, mean gap 1989–2002" =
      sprintf("%s; %s log points", num(fit$rmspe_pre, 3), num(fit$mean_post_gap, 2)),
    "Multiple starts: best vs Synth's own start" =
      sprintf("pre-RMSPE %s vs %s", num(fit$rmspe_pre, 4), num(fit$rmspe_pre_synth_starts, 4)),
    "MSCMT check of V (Becker and Kl\\\"o\\ss ner 2018)" =
      sprintf("pre-RMSPE %s vs %s; better V found: %s", num(ms$rmspe_pre_mscmt, 4),
              num(ms$rmspe_pre_synth, 4), if (isTRUE(ms$mscmt_v_better)) "yes" else "no"),
    "Donor order (10 random orders)" =
      sprintf("pre-RMSPE %s to %s; gap %s to %s; rank %d to %d of %d",
              num(min(others$rmspe_pre), 4), num(max(others$rmspe_pre), 4),
              num(min(others$mean_post_gap), 2), num(max(others$mean_post_gap), 2),
              min(others$ratio_rank), max(others$ratio_rank), others$units[1]),
    "Permutation test: package vs own placebo loop" =
      sprintf("rank %d vs %d of %d (p = %s vs %s); placebo pre-RMSPE up to %s%% apart",
              eng$rank_package, eng$rank_own, eng$units, num(eng$p_value_package, 3),
              num(eng$p_value_own, 3), num(100 * eng$max_abs_rmspe_pre_rel_diff, 1))
  )
  check(eng$rank_package == test$ratio_rank, "blocks3: placebo engine and permutation test ranks differ.")
  # The labels already hold LaTeX (umlaut), so only the results are escaped.
  stub <- names(rows)
  body <- c("\\begin{booktabs}{", "  colspec = {X[1,l] X[1.25,l]},", "}",
            "Check & Result \\\\",
            paste0(stub, " & ", gsub("%", "\\\\%", unname(rows)), " \\\\"),
            "\\end{booktabs}")
  write_table("tab_blocks3", body, data.frame(check = stub, result = unname(rows)))
}

# ---------------------------------------------------------------------------
# Catalogue
# ---------------------------------------------------------------------------

note_a1_data <- paste0(
  a1_text(paste0("Arm 1: West10 real gross fixed capital formation (", treated_note_source, ") against 16 OECD ",
                 "donors (OECD SNA93). "),
          paste0("Arm 1: West10 real total new fixed assets (Neue Anlagen, ", treated_note_source,
                 "; Revision 2005 has no West10 GFCF before 1991) against the gross fixed capital ",
                 "formation of 16 OECD donors (OECD SNA93). ")),
  "Log index, $100\\ln(\\text{index}/100)$, index 1976\\textendash 1978 = 100. ",
  "Full outcome path SCM fitted on 1970\\textendash 1988.")
note_a2_data <- paste0(
  "Arm 2: West10 real new fixed assets (Neue Anlagen, ", treated_note_source, ") by branch against ",
  "the STAN gross fixed capital formation of 8 donors (AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA). Log ",
  "index, $100\\ln(\\text{index}/100)$, index 1976\\textendash 1978 = 100. One full outcome path SCM per ",
  "series, fitted on 1976\\textendash 1988.")
line_note <- "The dotted line marks the first treated year 1989."
note_a1 <- paste(note_a1_data, line_note)
note_a2 <- paste(note_a2_data, line_note)
note_mo_data <- paste0(
  "Arm 2, multiple-outcome SCM with a concatenated objective (Sun et al. 2025; augsynth): one set of ",
  "de-meaned donor weights fitted jointly on the three branches over 1976\\textendash 1988 and used ",
  "for every series; each synthetic path is shifted by its pre-period mean gap. The total is reported ",
  "with these weights, not fitted. Log index, $100\\ln(\\text{index}/100)$, index ",
  "1976\\textendash 1978 = 100.")
note_mo <- paste(note_mo_data, line_note)
note_b3_data <- paste0(
  "Arm 1, 3-block design: the outcome means over 1974\\textendash 1978, 1979\\textendash 1983 and ",
  "1984\\textendash 1988 plus the covariates as predictors, V chosen by Synth's one-stage search on ",
  "the outcome fit over 1970\\textendash 1988 with multiple starting values",
  if (b3_fixed_order) paste0(
    " and the donor columns in a fixed order, the best pre-period fit of all searches run ",
    "(Table \\ref{tab:blocks3}); every placebo and leave-one-out refit uses the same order"),
  "; the supervisor's requested complement to the headline. Log index, ",
  "$100\\ln(\\text{index}/100)$, index 1976\\textendash 1978 = 100.")
note_b3 <- paste(note_b3_data, line_note)
#' Note on the scaled panel of the placebo figures (user decision 2026-10-31)
placebo_scaled_note <- function(where) {
  paste0(where, ": each gap divided by its unit's own pre-treatment RMSPE, without centring, in place ",
         "of ADH's exclusion of units with a poor pre-treatment fit (Born et al. 2019, Fig. 3, divide by ",
         "the pre-treatment standard deviation and centre the gaps). Over 1989\\textendash 2002 the root ",
         "mean square of each scaled line equals the unit's post/pre RMSPE ratio used in the permutation ",
         "test. All units are shown in both panels.")
}

#' Note of a spillover figure (`fig_spill_*`): the dropped donors are read
#' from the saved runs and checked against the specification's exclusions
spill_note <- function(sp, h, design) {
  dropped <- setdiff(h$spec$donors, sp$spec$donors)
  check(identical(sp$spec$base, h$variant) && all(sp$spec$donors %in% h$spec$donors) &&
          setequal(dropped, sp$spec$excluded_donors),
        sp$spec$output_dir, ": not the headline's design minus the trade-exposed donors.")
  names_and <- function(x) {
    x <- country_ref(x[order(unit_name(x))])
    if (length(x) == 1L) x else paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])
  }
  # One value per series, the headline's in brackets ("total 4.31 (2.91), ...").
  by_series <- function(col) {
    get <- function(r, o) one(r$fit[[col]][r$fit$outcome == o], paste(r$spec$output_dir, o, col))
    paste(vapply(sp$spec$outcomes, function(o) {
      sprintf("%s%s (%s)", if (length(sp$spec$outcomes) > 1L) paste0(tolower(series_label[[o]]), " ") else "",
              num(get(sp, o), 2), num(get(h, o), 2))
    }, ""), collapse = ", ")
  }
  paste0(design, " fitted on ", gsub("-", "\\\\textendash ", format_year_set(sp$spec$fit_years)),
         " without the donors whose merchandise trade with West Germany (exports plus imports) is at ",
         "least 10\\% of their GDP, mean 1984\\textendash 1988 (CEPII TRADHIST): ", names_and(dropped),
         "; ", length(sp$spec$donors), " of ", length(h$spec$donors), " donors remain. Thin grey ",
         "dashed: the headline's synthetic control with all donors, for reference. In log points, ",
         "headline in brackets: pre-treatment RMSPE ", by_series("rmspe_pre"), "; mean gap ",
         "1989\\textendash 2002 ", by_series("mean_post_gap"), ". Log index, ",
         "$100\\ln(\\text{index}/100)$, index 1976\\textendash 1978 = 100. ", line_note)
}

#' The main stage's covariate window of a headline, as LaTeX ("1981--1988")
window_tex <- function(h) {
  sub("-", "\\\\textendash ", format_year_set(h$spec$stages$main$predictor_years))
}

#' Pre-treatment RMSPE of the unweighted donor mean against West10 (the grey
#' dashed line of the headline path figures)
donor_mean_rmspe <- function(h, o) {
  x <- h$paths[h$paths$outcome == o, ]
  y0 <- donor_matrix(x, h$spec)
  m <- x[x$run == "main", ]
  m <- m[order(m$year), ]
  pre <- m$period == "pre"
  rmspe(m$treated[pre] - rowMeans(y0)[pre])
}

#' Note of a backdating figure: what it shows and how to read it (user,
#' 2026-10-28: it combines the in-time placebo and the holdout)
backdate_note <- function(bd, h, design) {
  f <- bd$fits[bd$fits$arm == h$arm & bd$fits$design == h$variant, ]
  year <- unique(f$treatment_year)
  fit <- unique(f$fit_years)
  check(length(year) == 1L && length(fit) == 1L, h$variant, ": backdate years differ by series.")
  paste0(design, ". Dark red dashed: the synthetic control fitted on ", gsub("-", "\\\\textendash ", fit),
         " only and carried through 2002 (backdating; placebo treatment in ", year,
         ", grey dashed line). Light red dashed: the same design fitted on the full pre-period ",
         gsub("-", "\\\\textendash ", format_year_set(h$spec$fit_years)), ". Grey dotted line: first ",
         "treated year 1989. In a robust design, West10 and the backdated synthetic control stay close ",
         "until 1988 (in-time placebo), and from 1989 the backdated synthetic control follows the full ",
         "one, so that the gap develops similarly (holdout). Log index, $100\\ln(\\text{index}/100)$, ",
         "index 1976\\textendash 1978 = 100.")
}

catalogue_entries <- function(h1, h2, rate1, mo, b3, bd, sp, robust) {
  t1 <- h1$test
  # Data-dependent sentences (2026-11-06; they leave the default run's texts
  # unchanged): candidates excluded by the selection's reliability step, the
  # genoud rows of the arm-1 robustness table, and the two placebo engines'
  # ranks of the 3-block design.
  sel_excluded <- selection_excluded()
  sel_excluded_note <- if (nrow(sel_excluded)) {
    paste0(" Excluded: Synth's genoud refit fits the candidate more than ",
           sprintf("%g", 100 * fit_equivalence_tolerance), "\\% better than the project's V search, so ",
           "its fit is not reliably computed; it cannot be selected and is reported with both fits ",
           "among the robustness checks.")
  } else ""
  a1_genoud_note <- genoud_rows_note(robust$variant[robust$arm == "gfcf_total" &
                                                      robust$variant %in% c("blocks3_genoud")])
  eng3 <- read_run(variant_specification("gfcf_total", "blocks3"), "inference", "placebo_engine_test.csv",
                   required = c("units", "rank_package", "rank_own"))
  eng3_text <- if (eng3$rank_own != eng3$rank_package) {
    sprintf("the own placebo loop ranks West10 %s instead of %s of %d (Table \\ref{tab:blocks3}).",
            ordinal(eng3$rank_own), ordinal(eng3$rank_package), eng3$units)
  } else {
    sprintf("the own placebo loop gives the same rank, %s of %d (Table \\ref{tab:blocks3}).",
            ordinal(eng3$rank_package), eng3$units)
  }
  # The schooling points stated in the balance notes.
  for (h in list(h1, h2)) {
    s <- Filter(function(x) x[[1]] == "schooling", h$spec$stages$main$special)[[1]][[2]]
    check(identical(as.integer(s), c(1980L, 1985L)), h$arm, ": schooling points changed; update the notes.")
  }
  mk <- function(id, kind, adh, place, caption, note) {
    data.frame(id = id, kind = kind,
               file = file.path(if (kind == "figure") "figures" else "tables",
                                paste0(id, if (kind == "figure") ".pdf" else ".tex")),
               adh_counterpart = adh, proposed_place = place, caption = caption, note = note)
  }
  rbind(
    mk("fig_path_a1", "figure", "ADH 2015 Figs. 1 and 2; ADH 2010 Figs. 1 and 2", "main",
       a1_text("Real gross fixed capital formation: West10, synthetic West10 and the donor mean",
               "Real new fixed assets: West10, synthetic West10 and the donor mean"),
       paste(note_a1, "Grey: unweighted mean of the 16 donors' log indices (as in ADH's",
             "Figure 1); its pre-treatment RMSPE is", num(donor_mean_rmspe(h1, "gfcf_total"), 2),
             "log points, against", num(h1$fit$rmspe_pre, 2), "for the synthetic control.")),
    mk("fig_gap_a1", "figure", "ADH 2015 Fig. 3; ADH 2010 Fig. 3", "main",
       a1_text("Gap in real gross fixed capital formation between West10 and synthetic West10",
               "Gap in real new fixed assets between West10 and synthetic West10"),
       sprintf("%s Mean gap 1989\\textendash 2002: %s log points.", note_a1, num(t1$mean_post_gap, 2))),
    mk("fig_placebo_gaps_a1", "figure", "ADH 2010 Figs. 4 and 6", "main",
       "Placebo gaps: each donor treated in turn",
       paste(note_a1, "Grey: every donor in turn treated as if reunified, with West10 among its donors.",
             placebo_scaled_note("Right panel"))),
    mk("fig_ratios_a1", "figure", "ADH 2015 Fig. 5; ADH 2010 Fig. 8", "main",
       "Ratio of post- to pre-treatment RMSPE: West10 and the donors",
       sprintf(paste("%s Post-period 1989\\textendash 2002. The p-value is West10's rank divided by the",
                     "number of units (%d); the smallest attainable value is %s."),
               note_a1_data, t1$units, num(1 / t1$units, 3))),
    mk("fig_backdate_a1", "figure", "ADH 2015 Fig. 4 (in-time placebo) with backdating (Abadie 2021)",
       "main", sprintf("Backdating: the headline fitted to %d and carried through 2002", backdate_year(1970L) - 1L),
       backdate_note(bd, h1, "Arm 1, full outcome path SCM")),
    mk("fig_loo_a1", "figure", "ADH 2015 Fig. 6", "main",
       "Leave-one-out: synthetic West10 without one donor at a time",
       paste(note_a1, "Grey dashed: synthetic controls that drop one donor with a weight above 1\\%",
             sprintf("(%s).", paste(unit_name(sort(unique(h1$paths$excluded[h1$paths$run == "leave_one_out"]))),
                                    collapse = ", ")))),
    mk("fig_path_a2", "figure", "ADH 2015 Figs. 1 and 2", "main",
       "New fixed assets by branch: West10, synthetic West10 and the donor mean",
       paste(note_a2, "Grey: unweighted mean of the 8 donors' log indices (as in ADH's",
             "Figure 1).")),
    mk("fig_gap_a2", "figure", "ADH 2015 Fig. 3", "main",
       "Gaps in new fixed assets by branch between West10 and synthetic West10", note_a2),
    mk("fig_placebo_gaps_a2", "figure", "ADH 2010 Figs. 4 and 6", "main",
       "Placebo gaps by branch: each donor treated in turn",
       paste(note_a2, "Grey: every donor in turn treated as if reunified, with West10 among its donors.",
             placebo_scaled_note("Right column"))),
    mk("fig_ratios_a2", "figure", "ADH 2015 Fig. 5", "appendix",
       "Ratio of post- to pre-treatment RMSPE by branch",
       paste(note_a2_data, "Post-period 1989\\textendash 2002. With 9 units the smallest attainable",
             "p-value is 0.111.")),
    mk("fig_backdate_a2", "figure", "ADH 2015 Fig. 4 (in-time placebo) with backdating (Abadie 2021)",
       "main", sprintf("Backdating by branch: the headline fitted to %d and carried through 2002", backdate_year(1976L) - 1L),
       backdate_note(bd, h2, "Arm 2, one full outcome path SCM per series")),
    mk("fig_loo_a2", "figure", "ADH 2015 Fig. 6", "appendix",
       "Leave-one-out by branch",
       paste(note_a2, "Grey dashed: synthetic controls that drop one donor with a weight above 1\\%.")),
    mk("tab_weights", "table", "ADH 2015 Table 1; ADH 2010 Table 2", "main",
       "Donor weights of the synthetic controls",
       paste0("Weights of the headline full outcome path SCM; 0: below 0.0005; --: not a donor of arm 2. ",
              "The covariates do not enter the weights (direct weights on the pre-treatment outcomes). ",
              "Pre-treatment RMSPE in log points.")),
    mk("tab_balance_a1", "table", "ADH 2015 Table 2; ADH 2010 Table 1", "main",
       "Predictor balance before reunification: arm 1",
       paste0("Covariates: means over ", window_tex(h1), "; schooling in 1980 and 1985. Outcome: the ",
              a1_text("log GFCF index", "log index of new fixed assets"),
              " the weights are fitted on (log points relative to 1976\\textendash 1978), ",
              "means over pre-period blocks and the pre-treatment RMSPE against West10. Synthetic: ",
              "weighted by the donor weights. Donor average: population-weighted mean of the 16 donors ",
              "(1988 population; as in ADH 2015, corrected Table 2). The weights are chosen on the ",
              "outcome path alone, so the covariates enter the balance table only and are not ",
              "balanced by construction (Kaul et al. 2022). GDP per capita in PPP current USD (ADH 2026 ",
              "correction).")),
    mk("tab_balance_a2", "table", "ADH 2015 Table 2", "appendix",
       "Predictor balance before reunification: arm 2",
       paste0("As Table \\ref{tab:balance-a1}, for the four arm-2 synthetic controls and the 8 STAN ",
              "donors; covariate means over ", window_tex(h2), ", schooling in 1980 and 1985. Outcome: ",
              "pre-treatment RMSPE (1976\\textendash 1988) of each series' log index against West10, ",
              "for its synthetic control and the donor average.")),
    mk("tab_selection", "table", "extension (Kaul et al. 2022, holdout)", "main",
       "Estimator selection on the pre-treatment period",
       paste0("Each candidate is fitted to 1970/1976\\textendash 1983 (training) and predicts ",
              "1984\\textendash 1988 (validation); RMSPE and mean validation gap in log points. Ties within ",
              "1\\% of the best validation RMSPE go to direct weights. Every candidate over-predicts ",
              "West10 in 1984\\textendash 1988.", sel_excluded_note)),
    mk("tab_arm2_estimators", "table", "extension (Sun et al. 2025; Tian et al. 2026)", "main",
       "Arm 2: estimated effects under separate and multiple-outcome weights",
       paste0("Mean gap 1989\\textendash 2002 in log points, with West10's rank among the 9 units of ",
              "the permutation test in brackets (p = rank/9; smallest attainable p = 0.111). Multiple ",
              "outcomes: one set of de-meaned weights fitted on the three branches (augsynth); the total ",
              a1_text("and total GFCF are reported with these weights, not fitted. Total GFCF: West10's GFCF, the donors' concept.",
                      "is reported with these weights, not fitted."))),
    mk("tab_arm2_estimators_all", "table", "extension", "appendix",
       "Arm 2: estimated effects of all multiple-outcome estimators",
       paste0("As Table \\ref{tab:arm2-estimators}. + real GDP: total real GDP (index) matched as an ",
              "additional series, not reported. 1970\\textendash 1988: pre-period from 1970 with the 7 ",
              "STAN donors other than Austria (8 units; smallest attainable p = 0.125).")),
    mk("tab_arm2_fit", "table", "extension", "appendix",
       "Arm 2: pre-treatment fit and holdout of the estimators",
       paste0("Pre-RMSPE over the pre-period (1976\\textendash 1988; 1970\\textendash 1988 for the last ",
              "group), log points; multiple-outcome RMSPE of the de-meaned fit. Holdout: fitted to 1983, ",
              "RMSPE over 1984\\textendash 1988, total and pooled over the branches. The holdout window ",
              "also served the estimator selection.")),
    mk("tab_arm2_loo", "table", "extension (ADH 2015 Fig. 6)", "appendix",
       "Arm 2: leave-one-out ranges",
       paste0("Mean gap 1989\\textendash 2002 of the main fit and, in brackets, its range over the fits ",
              "that drop one donor with a weight above 1\\% in turn; log points.")),
    mk("tab_arm2_spill", "table", "extension", "appendix",
       "Arm 2: estimators without the trade-exposed donors",
       paste0("Donors whose merchandise trade with West Germany is at least 10\\% of their GDP ",
              "(AUT, BEL, NLD; mean 1984\\textendash 1988) are excluded. Mean gap 1989\\textendash 2002 ",
              "in log points; holdout as in Table \\ref{tab:arm2-fit}. The check has limited decisive ",
              "power: it removes the donors that carry most of the multiple-outcome weight.")),
    mk("tab_robustness_a1", "table", "extension", "main",
       "Arm 1: robustness of the headline estimate",
       paste0("Mean gap 1989\\textendash 2002 in log points (rate: percentage points of nominal GDP). ",
              "Within placebo range: inside the range of the headline's placebo mean gaps. p-values only ",
              "for designs with a full placebo run. Leave-one-out: ",
              with(loo_range(h1, "gfcf_total"),
                   sprintf("%s without %s to %s without %s. ", num(min, 2), country_ref(donor_min),
                           num(max, 2), country_ref(donor_max))),
              "The 3-block design is the supervisor's requested ",
              "complement with a V search (numerical checks in Table \\ref{tab:blocks3}).", a1_genoud_note)),
    mk("tab_robustness_a2", "table", "extension", "main",
       "Arm 2: robustness of the branch estimates",
       paste0("Mean gap 1989\\textendash 2002 in log points. $^{*}$ outside the range of the headline's ",
              "placebo mean gaps for that series.")),
    mk("tab_robustness_all", "table", "extension", "appendix",
       "Robustness table: all registered fits (complete longtable with its own caption and note)", ""),
    mk("tab_conformal", "table", "extension (Chernozhukov et al. 2021; Synth 1.2-0)", "appendix",
       "Conformal inference for the headline fits, compared with the permutation test",
       paste0("Mean gap 1989\\textendash 2002 in log points. Permutation: the ADH test of the headline ",
              sprintf("(smallest attainable p %s in arm 1, %s in arm 2). ", num(1 / h1$test$units[1], 3),
                      num(1 / h2$test$units[1], 3)),
              "CWZ: joint moving-block test of no effect in any post year ",
              sprintf("(smallest attainable p %s and %s) ",
                      num(h1$cwz$p_joint_mb_min[h1$cwz$run == "main"][1], 3),
                      num(h2$cwz$p_joint_mb_min[h2$cwz$run == "main"][1], 3)),
              "and per-year tests at the 10\\% level (scinference). Band: Synth 1.2-0's ",
              "90\\% prediction band. In-time: years outside the band / years rejected by CWZ for the ",
              "placebo treatment (arm 1: 1980, 9 years; arm 2: 1983, 7 fit years, too few for a finite ",
              "band). The procedures assume many ",
              "pre-periods and donors, which this application does not have; with as many post as fit ",
              "years the joint test refits the weights mostly on post-treatment years, so it does not ",
              "order the series by the size of their gaps.")),
    mk("tab_blocks3", "table", "extension (optimizer appendix)", "appendix",
       "Numerical checks of the 3-block design",
       "Arm 1, 3 outcome blocks plus covariates with a one-stage V search; RMSPE and gaps in log points."),
    mk("fig_rate_a1", "figure", "extension", "appendix",
       "Arm 1: investment rate, West10 and synthetic West10",
       sprintf(paste(a1_text("Nominal GFCF over nominal GDP (\\%%).",
                             "West10: nominal new fixed assets over nominal GDP (\\%%); donors: nominal GFCF over nominal GDP."),
                     "Estimator from the rate's own selection",
                     "(%s). Mean gap 1989\\textendash 2002: %s percentage points (rank %d of %d, p = %s)."),
               tolower(label_of(rate1$base)), num(rate1$fit$mean_post_gap, 2), rate1$test$ratio_rank,
               rate1$test$units, num(rate1$test$p_value, 3))),
    # StaLa-only items (since 2026-11-04 not in the Revision-2005 run).
    if (stala_items) mk("fig_concept_drift", "figure", "extension (data)", "appendix",
       "West10 gross fixed capital formation and new fixed assets",
       paste0("The arm-1 treated series (GFCF, what the donors report) and the arm-2 treated series ",
              "(new fixed assets), StaLa delivery, 1976\\textendash 2002. New fixed assets minus GFCF ",
              "equals the net sales of used fixed assets.")),
    if (stala_items) mk("fig_seam_overlay", "figure", "extension (data)", "appendix",
       "The 1990/91 seam: StaLa delivery and VGRdL Revision 2005",
       paste0("West10 new fixed assets, current prices, each series indexed to its own ",
              "1970\\textendash 1989 mean. Shaded: 1990/91, where the StaLa series switch from the ",
              "backcast to the 2004 calculation.")),
    if (stala_items) mk("fig_seam_shifts", "figure", "extension (data)", "appendix",
       "Level shift at the 1990/91 seam against ordinary years",
       paste0("Dot: level shift 1990/91 of the StaLa series against VGRdL Revision 2005; ticks: the ",
              "ordinary intervals 1970/71\\textendash 1989/90 and 1991/92\\textendash 2001/02; bar: their ",
              "mean $\\pm$ 2 standard deviations.")),
    mk("fig_common_weights", "figure", "extension (Born et al. 2019)", "appendix",
       "Arm 2: branches with the total's weights",
       paste0("The weights of the arm-2 total applied to each branch, each synthetic branch shifted by ",
              "its mean 1976\\textendash 1988 gap (Born et al. 2019); total: branch synthetics aggregated ",
              "with fixed 1976\\textendash 1978 shares. Band: $\\pm$ 1 standard deviation of the ",
              "pre-period gap. No inference.")),
    # The spillover check (user request 2026-11-01).
    mk("fig_spill_a1", "figure", "extension (spillovers; ADH 2015 Fig. 2 form)", "appendix",
       a1_text("Trade-exposed donors excluded: real gross fixed capital formation, West10 and synthetic West10",
               "Trade-exposed donors excluded: real new fixed assets, West10 and synthetic West10"),
       spill_note(sp$a1, h1, "Arm 1, full outcome path SCM")),
    mk("fig_spill_a2", "figure", "extension (spillovers; ADH 2015 Fig. 2 form)", "appendix",
       "Trade-exposed donors excluded: new fixed assets by branch, West10 and synthetic West10",
       spill_note(sp$a2, h2, "Arm 2, one full outcome path SCM per series")),
    # Multiple-outcome estimators (user request 2026-10-26).
    mk("fig_arm2_estimators_gaps", "figure", "extension (Sun et al. 2025; Tian et al. 2026)", "main",
       "Arm 2: gaps under separate and multiple-outcome weights",
       paste0("Gap between West10 and its synthetic control, log points. Separate fits: the headline, ",
              "one full outcome path SCM per series. Multiple outcomes: one set of de-meaned donor ",
              "weights fitted jointly on the three branches (augsynth), with a concatenated, averaged ",
              "or combined objective (Sun et al. 2025); the total is reported with these weights, not ",
              "fitted. ", line_note)),
    mk("fig_arm2_estimators_gaps_all", "figure", "extension", "appendix",
       "Arm 2: gaps of all multiple-outcome designs",
       paste0("As Figure \\ref{fig:arm2-estimators-gaps}, by design: the three branches; the branches ",
              "plus total real GDP (index) as an additional matched series; the branches over ",
              "1970\\textendash 1988 with the 7 STAN donors other than Austria (no combined objective). ",
              "The headline (separate fits) is repeated in every column for reference.")),
    mk("fig_path_a2_mo", "figure", "ADH 2015 Fig. 2 (multiple outcomes)", "appendix",
       "Multiple-outcome SCM (concatenated): West10 and synthetic West10 by branch",
       paste(note_mo, "Thin grey dashed: the headline's synthetic control (separate fits), for reference.")),
    mk("fig_gap_a2_mo", "figure", "ADH 2015 Fig. 3 (multiple outcomes)", "appendix",
       "Multiple-outcome SCM (concatenated): gaps by branch", note_mo),
    mk("fig_placebo_gaps_a2_mo", "figure", "ADH 2010 Figs. 4 and 6 (multiple outcomes)", "appendix",
       "Multiple-outcome SCM (concatenated): placebo gaps by branch",
       paste(note_mo, "Grey: every donor in turn treated as if reunified and refitted with the same",
             "estimator, West10 among its donors.", placebo_scaled_note("Right column"))),
    mk("fig_ratios_a2_mo", "figure", "ADH 2015 Fig. 5 (multiple outcomes)", "appendix",
       "Multiple-outcome SCM (concatenated): ratio of post- to pre-treatment RMSPE",
       paste(note_mo_data, "Post-period 1989\\textendash 2002. With 9 units the smallest attainable",
             "p-value is 0.111.")),
    mk("fig_backdate_a2_mo", "figure", "ADH 2015 Fig. 4 with backdating (multiple outcomes)", "appendix",
       "Multiple-outcome SCM (concatenated): backdating",
       backdate_note(bd, mo$mo_concat, "Arm 2, multiple-outcome SCM with a concatenated objective")),
    mk("fig_loo_a2_mo", "figure", "ADH 2015 Fig. 6 (multiple outcomes)", "appendix",
       "Multiple-outcome SCM (concatenated): leave-one-out",
       paste(note_mo, "Grey dashed: refits that drop one donor with a weight above 1\\%",
             sprintf("(%s).", paste(unit_name(sort(unique(
               mo$mo_concat$paths$excluded[mo$mo_concat$paths$run == "leave_one_out"]))),
               collapse = ", ")))),
    mk("tab_weights_mo", "table", "extension (ADH 2015 Table 1 for multiple outcomes)", "appendix",
       "Arm 2: donor weights of the multiple-outcome estimators",
       paste0("One set of weights per estimator, shared by every series; concatenated, averaged and ",
              "combined objective as in Sun et al. (2025). + real GDP: total real GDP (index) added as a ",
              "matched series. 1970\\textendash 1988: without Austria, which has no STAN branch data ",
              "before 1976 (--). 0: below 0.0005, including solver values of order $10^{-9}$ below ",
              "zero, which are rounding errors and set to zero. Weights of the separate fits: Table ",
              "\\ref{tab:weights}.")),
    mk("fig_mo_singular_values", "figure", "extension (Sun et al. 2025, Sect. 4.5)", "appendix",
       "Arm 2: low-rank diagnostic of the multiple-outcome designs",
       paste0("Share of the squared singular values of the stacked pre-treatment matrix of the fitted ",
              "series (Sun et al. 2025, Sect. 4.5): each unit's series de-meaned, each series scaled by ",
              "its standard deviation over the donors and the square root of its number of years, as in ",
              "the concatenated objective. Sun et al. read a few dominant components as support for a ",
              "low-rank structure shared across the series.")),
    # Backdating of the multiple-outcome designs (user decisions 2026-10-27/28).
    mk("fig_backdate_mo", "figure", "ADH 2015 Fig. 4 with backdating (multiple outcomes)", "appendix",
       "Backdating of the multiple-outcome designs: branches",
       backdate_note(bd, mo$mo_concat, paste("Arm 2, the three branch-only multiple-outcome designs",
                                             "(columns), de-meaned weights shared by every series"))),
    mk("fig_backdate_mo_gdp", "figure", "ADH 2015 Fig. 4 with backdating (multiple outcomes)", "appendix",
       "Backdating of the multiple-outcome designs: branches + real GDP",
       backdate_note(bd, mo$mo_concat_plus_gdp, paste("Arm 2, the multiple-outcome designs with total",
                                                      "real GDP as an additional matched series (columns)"))),
    mk("fig_backdate_mo_1970", "figure", "ADH 2015 Fig. 4 with backdating (multiple outcomes)", "appendix",
       "Backdating of the multiple-outcome designs: 1970–1988, without Austria",
       backdate_note(bd, mo$mo_concat_1970, paste("Arm 2, the multiple-outcome designs with the 7 STAN",
                                                  "donors other than Austria and a pre-period from 1970"))),
    mk("tab_weights_backdate_a1", "table", "extension (backdating)", "appendix",
       "Arm 1: donor weights of the backdated and the full fits",
       paste0("Fit to ", backdate_year(1970L) - 1L, ": fitted on 1970\\textendash ",
              backdate_year(1970L) - 1L, " (Figure \\ref{fig:backdate-a1}). 0: below 0.0005. ",
              "Pre-treatment RMSPE over each fit's own pre-period, log points.")),
    mk("tab_weights_backdate_a2", "table", "extension (backdating)", "appendix",
       "Arm 2: donor weights of the backdated and the full fits, by series",
       paste0("Separate fits (headline). Fitted to ", backdate_year(1976L) - 1L, ": on 1976\\textendash ",
              backdate_year(1976L) - 1L, " (Figure \\ref{fig:backdate-a2}). 0: below 0.0005.")),
    mk("tab_weights_backdate_mo", "table", "extension (backdating)", "appendix",
       "Arm 2: donor weights of the backdated and the full multiple-outcome fits",
       paste0("One set of weights per fit, shared by every series. Fitted to ", backdate_year(1976L) - 1L,
              ": on 1976\\textendash ", backdate_year(1976L) - 1L, " (1970\\textendash ",
              backdate_year(1970L) - 1L, " for the 1970 designs). 0: below 0.0005; --: Austria is not ",
              "a donor of the 1970 designs.")),
    mk("tab_backdate", "table", "extension (backdating)", "appendix",
       "Backdating: fit, placebo window and comparison with the full fit",
       paste0("Log points. Pre-RMSPE: over each fit's own pre-period (fitted to ",
              backdate_year(1970L) - 1L, ": from 1970 in arm 1, 1976 in arm 2). Mean gap: West10 minus ",
              "the backdated synthetic control, over the placebo window and after the actual treatment; ",
              "full fit: the same for the synthetic control fitted on the full pre-period. Distance to ",
              "full: RMSE between the backdated and the full synthetic control over ",
              "1989\\textendash 2002.")),
    mk("tab_backdate_mo", "table", "extension (backdating)", "appendix",
       "Backdating of the multiple-outcome designs: fit, placebo window and comparison with the full fit",
       paste0("As Table \\ref{tab:backdate}, for the eight multiple-outcome designs (pre-RMSPE of the ",
              "de-meaned fit).")),
    # The 3-block design (user request 2026-10-27: reported in the appendix).
    mk("fig_path_a1_blocks3", "figure", "ADH 2015 Fig. 2 (3-block design)", "appendix",
       a1_text("3-block design: real gross fixed capital formation, West10 and synthetic West10",
               "3-block design: real new fixed assets, West10 and synthetic West10"),
       paste(note_b3, "Thin grey dashed: the headline's synthetic control (full outcome path), for reference.")),
    mk("fig_gap_a1_blocks3", "figure", "ADH 2015 Fig. 3 (3-block design)", "appendix",
       "3-block design: gap between West10 and synthetic West10",
       sprintf("%s Mean gap 1989\\textendash 2002: %s log points.", note_b3,
               num(b3$fit$mean_post_gap, 2))),
    mk("fig_placebo_gaps_a1_blocks3", "figure", "ADH 2010 Figs. 4 and 6 (3-block design)", "appendix",
       "3-block design: placebo gaps",
       paste(note_b3, "Grey: every donor in turn treated as if reunified and refitted with the same",
             "design (multiple starts), West10 among its donors.", placebo_scaled_note("Right panel"))),
    mk("fig_ratios_a1_blocks3", "figure", "ADH 2015 Fig. 5 (3-block design)", "appendix",
       "3-block design: ratio of post- to pre-treatment RMSPE",
       paste(note_b3_data, "Post-period 1989\\textendash 2002. Package placebo engine (Synth 1.2-0);",
             eng3_text)),
    mk("fig_backdate_a1_blocks3", "figure", "ADH 2015 Fig. 4 with backdating (3-block design)", "appendix",
       "3-block design: backdating",
       backdate_note(bd, b3, "Arm 1, 3-block design (multiple starts)")),
    mk("fig_loo_a1_blocks3", "figure", "ADH 2015 Fig. 6 (3-block design)", "appendix",
       "3-block design: leave-one-out",
       paste(note_b3, "Grey dashed: refits that drop one donor with a weight above 1\\%",
             sprintf("(%s).", paste(unit_name(sort(unique(b3$paths$excluded[b3$paths$run == "leave_one_out"]))),
                                    collapse = ", ")))),
    mk("tab_weights_a1_blocks3", "table", "ADH 2015 Table 1 (3-block design)", "appendix",
       "Arm 1: donor weights of the headline and the 3-block design",
       "0: below 0.0005. Pre-treatment RMSPE over 1970\\textendash 1988 in log points."),
    mk("tab_balance_a1_blocks3", "table", "ADH 2015 Table 2 (3-block design)", "appendix",
       "Predictor balance before reunification: 3-block design",
       paste0("Covariates: means over ", window_tex(b3), "; schooling in 1980 and 1985. Outcome: the three ",
              "outcome blocks the design matches and the pre-treatment RMSPE of the ",
              a1_text("log GFCF index ", "log index of new fixed assets "),
              "(1970\\textendash 1988) against West10. Donor average: population-weighted mean of the 16 ",
              "donors (1988 population). V weight: the predictor weights of the one-stage search (sum ",
              "to one). GDP per capita in PPP current USD (ADH 2026 correction)."))
  )
}

#' Preview document with every item, using the thesis preamble
write_catalogue_tex <- function(cat) {
  # The preamble's path relative to the catalogue's folder and that folder's
  # name in the text follow `thesis_rel` (since 2026-11-04, for
  # Output/vintage_rev2005/thesis/; the default run's text is unchanged).
  to_repo <- paste(rep("..", length(strsplit(thesis_rel, "/", fixed = TRUE)[[1]]) + 1L), collapse = "/")
  shown <- gsub("_", "\\_", thesis_rel, fixed = TRUE)
  head <- c(
    "% Preview of the thesis figures and tables (written by SCM_Main/R/40_outputs.R).",
    "% Compile from this folder: latexmk -pdf catalogue.tex",
    "\\documentclass[11pt, a4paper, oneside]{article}",
    "\\newcommand{\\studentfullname}{Felix Holzbeck}", "\\newcommand{\\studentemail}{}",
    "\\newcommand{\\studentID}{}", "\\newcommand{\\manuscripttitle}{Thesis outputs: preview}",
    "\\newcommand{\\manuscriptdate}{2026-10-26}", "\\newcommand{\\manuscriptlanguage}{EN}",
    "\\newcommand{\\manuscripttype}{BSc-VWL}", "\\newcommand{\\advisorname}{}",
    "\\newcommand{\\advisorgender}{m}",
    sprintf("\\input{%s}", paste0(to_repo, "/Thesis/thesis_preamble")),
    "\\begin{document}", "\\pagenumbering{arabic}", "\\selectlanguage{english}",
    "\\section*{Thesis outputs: preview}",
    paste0("Every figure and table of \\texttt{SCM\\_Main/", shown, "/}, with the suggested caption ",
           "and note. Proposed place (main text or appendix) in brackets; to be decided while writing.")
  )
  body <- character()
  for (i in seq_len(nrow(cat))) {
    e <- cat[i, ]
    tag <- sprintf(" [%s; %s]", e$proposed_place, tex_escape(e$id))
    label <- gsub("_", "-", sub("^(fig|tab)_", "\\1:", e$id))
    if (e$kind == "figure") {
      body <- c(body, "\\begin{figure}[!htbp]",
                sprintf("\\includegraphics{%s}", e$file),
                sprintf("\\caption{%s%s}\\label{%s}", e$caption, tag, label),
                if (nzchar(e$note)) c("\\begin{figurenotes}", e$note, "\\end{figurenotes}"),
                "\\end{figure}", "\\clearpage")
    } else if (e$id %in% c("tab_robustness_all", paste0("tab_robustness_all", sub_suffix))) {
      body <- c(body, sprintf("\\input{%s}", e$file), "\\clearpage")
    } else {
      body <- c(body, "\\begin{table}[!htbp]",
                sprintf("\\caption{%s%s}\\label{%s}", e$caption, tag, label),
                sprintf("\\input{%s}", e$file),
                if (nzchar(e$note)) c("\\begin{tablenotes}", e$note, "\\end{tablenotes}"),
                "\\end{table}", "\\clearpage")
    }
  }
  f <- file.path(thesis_dir, "catalogue.tex")
  assert_writable_target(f)
  writeLines(enc2utf8(c(head, body, "\\end{document}")), f, useBytes = TRUE)
}

# ---------------------------------------------------------------------------
# Script mode
# ---------------------------------------------------------------------------

if (sys.nframe() == 0L) {
  assert_outputs_writable(thesis_rel)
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
      check(close_to(one(x, paste(h$arm, o)), h$fit$mean_post_gap[h$fit$outcome == o]),
            h$arm, " [", o, "]: robustness_table.csv differs from fit.csv.")
    }
  }

  # The arm-2 multiple-outcome runs with full checks (user request 2026-10-26).
  mo <- lapply(stats::setNames(nm = unlist(mo_groups, use.names = FALSE)),
               function(v) load_run("new_assets_branch", v))

  # The arm-1 3-block design with full checks (user request 2026-10-27: to be
  # reported in the appendix).
  b3 <- load_run("gfcf_total", "blocks3")
  # Backdated fits of every design (48_backdate.R; user decision 2026-10-28).
  bd <- load_backdate(c(list(h1, h2, b3), mo))
  # The robustness table's `backdate` rows must use the current backdate year.
  for (a in names(arms)) {
    y <- unique(robust$first_treated_year[robust$arm == a & robust$variant == "backdate"])
    check(identical(as.integer(y), backdate_year(arms[[a]]$start_year)),
          a, ": the backdate rows of robustness_table.csv use ", paste(y, collapse = ","),
          ", not ", backdate_year(arms[[a]]$start_year), "; rerun run_robustness.R only=backdate.")
  }

  # ADH set for both headlines and, in the appendix, for the concatenated
  # multiple-outcome estimator (best arm-2 holdout; Sun et al.'s and Tian et
  # al.'s main form) and the 3-block design. The headlines' path figures also
  # show the donor mean (ADH Figs. 1 and 2 merged, user request 2026-10-27);
  # the alternative designs show the headline's synthetic control instead.
  sets <- list(a1 = h1, a2 = h2, a2_mo = mo$mo_concat, a1_blocks3 = b3)
  refs <- list(a1 = NULL, a2 = NULL, a2_mo = plot_view(h2), a1_blocks3 = plot_view(h1))
  for (sfx in names(sets)) {
    h <- plot_view(sets[[sfx]])
    oc <- h$spec$outcomes
    save_figure(fig_path(h, donor_mean = sfx %in% c("a1", "a2"), reference = refs[[sfx]]),
                paste0("fig_path_", sfx), panel_height(oc))
    save_figure(fig_gap(h), paste0("fig_gap_", sfx), panel_height(oc, single = 6.5, grid = 11))
    save_figure(fig_placebo_gaps(h), paste0("fig_placebo_gaps_", sfx),
                if (length(oc) > 1L) 19 else 7)
    save_figure(fig_ratios(h), paste0("fig_ratios_", sfx), panel_height(oc, single = 8, grid = 13))
    # Backdating in place of the in-time placebo (user decision 2026-10-28).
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
  tab_blocks3(robust)
  # The shorter reporting window (user decision 2026-11-07; the Revision-2005
  # run only): the main result tables again over 1989-2002 (ids with
  # `sub_suffix`), and `tab_windows`, which compares the windows. The window
  # route must first reproduce the saved tests over the full post-period.
  if (has_sub_window) {
    win <- sub_period_years()
    for (h in c(list(h1, h2, b3), mo)) check_window_route(h)
    h1w <- window_view(h1, win)
    h2w <- window_view(h2, win)
    b3w <- window_view(b3, win)
    rate1w <- window_rate(rate1, win)
    robust_w <- window_robust(robust, win, list(gfcf_total = h1w, new_assets_branch = h2w))
    res2w <- arm2_results(robust_w, window = win)
    tab_arm2_estimators(res2w, arm2_runs[1:2], paste0("tab_arm2_estimators", sub_suffix))
    tab_arm2_estimators(res2w, arm2_runs, paste0("tab_arm2_estimators_all", sub_suffix))
    tab_robustness_a1(robust_w, h1w, rate1w, paste0("tab_robustness_a1", sub_suffix), window = win)
    tab_robustness_a2(robust_w, h2w, paste0("tab_robustness_a2", sub_suffix))
    tab_robustness_all(robust_w, window = TRUE)
    a1_group <- a1_text("Arm 1: GFCF", "Arm 1: new fixed assets")
    rate_label <- sprintf("Investment rate (pp of GDP), %s", sub(" \\+ covariates$", "", label_of(rate1$base)))
    tab_windows(c(
      list(list(group = a1_group, label = "Full outcome path (headline)", full = h1, sub = h1w,
                outcome = "gfcf_total"),
           list(group = a1_group, label = "3 outcome blocks + covariates", full = b3, sub = b3w,
                outcome = "gfcf_total"),
           list(group = a1_group, label = rate_label, full = rate1, sub = rate1w,
                outcome = one(rate1$spec$outcomes, "rate outcome"))),
      lapply(h2$spec$outcomes, function(o) {
        list(group = "Arm 2: separate fits (headline)", label = unname(series_label[o]), full = h2,
             sub = h2w, outcome = o)
      })))
  }
  save_figure(fig_rate(rate1), "fig_rate_a1", 6.5)
  # StaLa-only items (14_ outputs), not drawn in the Revision-2005 run.
  if (stala_items) {
    save_figure(fig_concept_drift(h1, h2, rate1, rate2), "fig_concept_drift", 6.5)
    save_figure(fig_seam_overlay(), "fig_seam_overlay", 11)
    save_figure(fig_seam_shifts(), "fig_seam_shifts", 5)
  }
  save_figure(fig_common_weights(h2), "fig_common_weights", 11.5)
  # The spillover check (user request 2026-11-01): `spill_trade` against its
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
  # Overview of the main designs (user request 2026-11-08; Revision-2005 run
  # only): this run's designs and, in arm 1, the earlier vintage's (default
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
  save_figure(fig_mo_singular_values(mo), "fig_mo_singular_values", 6.5)
  # Backdating of the multiple-outcome designs, one figure per design group,
  # and the backdating tables (user decisions 2026-10-27/28).
  for (g in seq_along(mo_groups)) {
    save_figure(fig_backdate_designs(bd, mo_groups[[g]]), c("fig_backdate_mo", "fig_backdate_mo_gdp",
                                                          "fig_backdate_mo_1970")[g], 17)
  }
  tab_weights_backdate_a1(bd)
  tab_weights_backdate_rows(bd, "tab_weights_backdate_a2",
                            stats::setNames(lapply(h2$spec$outcomes, function(o) c("full_path", o)),
                                            series_label[h2$spec$outcomes]))
  mo_all <- unlist(mo_groups, use.names = FALSE)
  tab_weights_backdate_rows(bd, "tab_weights_backdate_mo",
                            stats::setNames(lapply(mo_all, function(v) c(v, "new_assets_total")),
                                            mo_design_label(mo_all)))
  tab_backdate_summary(bd, "tab_backdate", rbind(
    data.frame(arm = "gfcf_total", design = c("full_path", "blocks3"), outcome = "gfcf_total",
               group = a1_text("Arm 1: GFCF", "Arm 1: new fixed assets"),
               label = c("Full outcome path (headline)", "3 outcome blocks + covariates")),
    data.frame(arm = "new_assets_branch", design = "full_path", outcome = h2$spec$outcomes,
               group = "Arm 2: separate fits (headline)", label = unname(series_label[h2$spec$outcomes]))))
  tab_backdate_summary(bd, "tab_backdate_mo", do.call(rbind, lapply(mo_all, function(v) {
    data.frame(arm = "new_assets_branch", design = v, outcome = h2$spec$outcomes,
               group = mo_design_label(v), label = unname(series_label[h2$spec$outcomes]))
  })))

  cat_entries <- catalogue_entries(h1, h2, rate1, mo, b3, bd, sp, robust)
  # The shorter window's tables (since 2026-11-07): the same entries built
  # from the windowed objects, relabelled, after the full-period robustness
  # table; and `tab_windows`.
  if (has_sub_window) {
    twin_ids <- c("tab_arm2_estimators", "tab_arm2_estimators_all", "tab_robustness_a1",
                  "tab_robustness_a2", "tab_robustness_all")
    tw <- catalogue_entries(h1w, h2w, rate1w, mo, b3w, bd, sp, robust_w)
    tw <- tw[match(twin_ids, tw$id), ]
    tw$id <- paste0(tw$id, sub_suffix)
    tw$file <- file.path("tables", paste0(tw$id, ".tex"))
    tw$proposed_place <- "appendix"
    tw$caption <- ifelse(nzchar(tw$caption), paste0(to_sub(tw$caption), ", ", sub_tex_token), "")
    tw$note <- to_sub(tw$note)
    tw$note <- gsub("\\ref{tab:arm2-estimators}",
                    paste0("\\ref{tab:arm2-estimators", gsub("_", "-", sub_suffix), "}"), tw$note,
                    fixed = TRUE)
    late <- seq.int(report_sub_end_year + 1L, post_end_year)
    windows_entry <- data.frame(
      id = "tab_windows", kind = "table", file = file.path("tables", "tab_windows.tex"),
      adh_counterpart = "extension (post-treatment window)", proposed_place = "main",
      caption = "Estimated effects by post-treatment window",
      note = paste0(
        "Mean gaps in log points (investment rate: percentage points of nominal GDP) over the ",
        "post-period 1989\\textendash ", post_end_year, ", over ", sub_tex_token, " and over ",
        min(late), "\\textendash ", max(late), ". p-value: the ADH permutation p-value (rank / ",
        "units) of the post/pre RMSPE ratio over that window; 17 units in arm 1, 9 in arm 2 ",
        sprintf("(smallest attainable p %s and %s). ", num(1 / h1$test$units[1], 3),
                num(1 / h2$test$units[1], 3)),
        "The donor weights of every fit and placebo depend on the fit years only, so the shorter ",
        "window uses the same placebo runs. ", sub_tex_token, " has the 14 post-treatment years of ",
        "ADH (2015, 1990\\textendash 2003) and is the post-period of the analysis on the earlier ",
        "vintage."))
    at <- match("tab_robustness_all", cat_entries$id)
    cat_entries <- rbind(cat_entries[seq_len(at), ], windows_entry, tw,
                         cat_entries[-seq_len(at), ])
  }
  # The overview figures first (since 2026-11-08; Revision-2005 run only).
  if (overview_items) cat_entries <- rbind(overview_entries(ov, h2, mo), cat_entries)
  # The run's post-period in captions and notes, then the shorter window's
  # tokens (both no-ops in the default run).
  cat_entries$caption <- sub_text(period_text(cat_entries$caption))
  cat_entries$note <- sub_text(period_text(cat_entries$note))
  check(all(file.exists(file.path(thesis_dir, cat_entries$file))), "catalogue: missing files: ",
        paste(cat_entries$file[!file.exists(file.path(thesis_dir, cat_entries$file))], collapse = ", "))
  write_csv_file(cat_entries, file.path(thesis_dir, "catalogue.csv"))
  write_catalogue_tex(cat_entries)
  write_run_record(thesis_dir)
  message(sprintf("Written to %s: %d figures, %d tables.", thesis_rel,
                  sum(cat_entries$kind == "figure"), sum(cat_entries$kind == "table")))
}
