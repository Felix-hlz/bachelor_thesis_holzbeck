# Appendix tables: comparison of the arm-2 estimators (user request
# 2026-10-08; README §4, "Appendix tables of the arm-2 estimator comparison").
#
# Rebuilds from saved outputs, without estimating anything, the tables that
# compare
#   - the separate fits: the headline (the selected design, 01_
#     `selected_variants()`; `full_path` at present), one Synth fit per
#     series, the total fitted on its own;
#   - the multiple-outcome SCM on the three branches (`mo_concat`, `mo_avg`,
#     `mo_combined`; 21_), the total reported with the branch weights;
#   - the same plus total real GDP (index) as a matched series
#     (`mo_concat_plus_gdp`, `mo_avg_plus_gdp`, `mo_combined_plus_gdp`).
#
# Tables (Output/tables/arm2_estimator_comparison/, one .csv and one .tex
# each):
#   1 pre_fit        pre-treatment RMSPE 1976-1988, in the index unit (01_
#                    `index_unit()`: log points since 2026-10-24, index
#                    points until then)
#   2 effects        mean gap 1989-2002 in % of the synthetic control; total
#                    GFCF reported, not fitted (multiple-outcome runs only)
#   3 holdout        validation RMSPE 1984-1988 of the fits to 1983 (42_),
#                    per outcome and pooled over the branches
#   4 inference      West10's rank among 9 units and the permutation p-value
#                    (run_headline.R, 30_inference.R)
#   5 leave_one_out  mean gap of the main fit and its range over the
#                    leave-one-out runs (donors with weight > 0.01; 0.001
#                    until 2026-10-21)
#   6 spill_trade    the same estimators without the trade-exposed donors
#                    (AUT, BEL, NLD; 5 donors left): pre-fit, effects,
#                    holdout. Limited decisive power: the rule removes the
#                    donors that carry most of the multiple-outcome weight and
#                    leaves a very small pool (user, 2026-10-08).
#
# Inputs: Output/summary/robustness_table.csv (run_robustness.R);
# Output/diagnostics/holdout_mo/ (42_) and holdout_spill_trade/ (44_);
# Output/new_assets_branch/<run>/paths.csv and inference/permutation_test.csv.
# The script stops if a number is missing, if the pooled holdout differs from
# 42_'s summary, or if the main gaps in paths.csv differ from the robustness
# table. LaTeX: plain tabular with \hline (the thesis template loads no
# booktabs); include a table with \input{...}.
# Run after those scripts, from the repository root:
#   Rscript SCM_Main/R/46_arm2_comparison_tables.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_module("01_specifications.R")
}
if (!exists("variant_specification")) {
  stop("Source R/00_setup.R and 01_specifications.R before R/46_arm2_comparison_tables.R.",
       call. = FALSE)
}

arm <- "new_assets_branch"
branch_outcomes <- c("agriculture", "producing_industry", "services")
outcomes <- c("new_assets_total", branch_outcomes)
column_labels <- c(new_assets_total = "Total", agriculture = "Agriculture",
                   producing_industry = "Producing ind.", services = "Services",
                   total_gfcf = "Total GFCF", branches_pooled = "Branches pooled")

# Row groups: run id = row label. The separate fits are the arm's selected
# design (01_ `selected_variants()`; `full_path` at present).
headline <- selected_variants()[[arm]]
main_groups <- list(
  "Separate fits (headline)" = stats::setNames("One fit per series", headline),
  "Multiple outcomes: branches" = c(mo_concat = "Concatenated", mo_avg = "Averaged",
                                    mo_combined = "Combined"),
  "Multiple outcomes: branches + real GDP" = c(mo_concat_plus_gdp = "Concatenated",
                                               mo_avg_plus_gdp = "Averaged",
                                               mo_combined_plus_gdp = "Combined")
)
spill_groups <- list(
  "Separate fits" = c(spill_trade = "One fit per series"),
  "Multiple outcomes: branches" = c(mo_concat_spill = "Concatenated", mo_avg_spill = "Averaged",
                                    mo_combined_spill = "Combined"),
  "Multiple outcomes: branches + real GDP" = c(mo_concat_plus_gdp_spill = "Concatenated",
                                               mo_avg_plus_gdp_spill = "Averaged",
                                               mo_combined_plus_gdp_spill = "Combined")
)
rows_of <- function(groups) {
  do.call(rbind, lapply(names(groups), function(g) {
    data.frame(group = g, run = names(groups[[g]]), label = unname(groups[[g]]))
  }))
}

# ---------------------------------------------------------------------------
# Inputs
# ---------------------------------------------------------------------------

read_output <- function(...) {
  file <- file.path(scm_root, output_rel(...))
  if (!file.exists(file)) stop("Missing ", file, "; run the script that writes it first.", call. = FALSE)
  utils::read.csv(file)
}
#' A file of a saved run, after the saved-specification check (01_
#' `check_saved_specification()`, since 2026-11-01)
run_file <- function(run, ...) {
  spec <- variant_specification(arm, run)
  file <- file.path(scm_root, "Output", spec$output_dir, ...)
  if (!file.exists(file)) stop("Missing ", file, "; run run_headline.R / 30_ for ", run, ".", call. = FALSE)
  check_saved_specification(spec)
  utils::read.csv(file)
}
one <- function(x, what) {
  if (length(x) != 1L || is.na(x)) stop("No unique value for ", what, ".", call. = FALSE)
  x
}

robustness <- read_output("summary", "robustness_table.csv")
robustness <- robustness[robustness$arm == arm, ]
rob <- function(run, outcome, column, optional = FALSE) {
  x <- robustness[[column]][robustness$variant == run & robustness$outcome == outcome]
  if (optional && !length(x)) return(NA_real_)
  one(x, paste(run, outcome, column, "(robustness_table.csv)"))
}

holdout <- rbind(
  read_output("diagnostics", "holdout_mo", "holdout_mo_fits.csv")[c("arm", "run", "outcome", "rmspe_validation")],
  read_output("diagnostics", "holdout_spill_trade", "holdout_spill_trade_fits.csv")[
    c("arm", "run", "outcome", "rmspe_validation")]
)
holdout <- unique(holdout[holdout$arm == arm, ])
holdout_summary <- read_output("diagnostics", "holdout_mo", "holdout_mo_summary.csv")
val <- function(run, outcome) {
  one(unique(holdout$rmspe_validation[holdout$run == run & holdout$outcome == outcome]),
      paste(run, outcome, "validation RMSPE"))
}
# Pooled over the branches: every branch has the same five validation years,
# so the pooled RMSPE is the root mean of the squared branch RMSPEs.
val_pooled <- function(run) {
  p <- sqrt(mean(vapply(branch_outcomes, function(o) val(run, o), numeric(1L))^2))
  ref <- holdout_summary$rmspe_validation_branches_pooled[holdout_summary$arm == arm &
                                                            holdout_summary$run == run]
  if (length(ref) == 1L && abs(p - ref) > 1e-9 * ref) {
    stop(run, ": pooled holdout differs from holdout_mo_summary.csv.", call. = FALSE)
  }
  p
}

#' Mean gap in % of the synthetic control over the post-period
pct_gap <- function(path) {
  post <- path$period == "post"
  mean(relative_gap_percent(path$gap[post], path$synthetic[post],
                            outcome_definition(arm, "volume_index")$scale))
}

# ---------------------------------------------------------------------------
# Tables (numeric, for the CSV files)
# ---------------------------------------------------------------------------

build_tables <- function() {
  main <- rows_of(main_groups)
  spill <- rows_of(spill_groups)
  tb <- list()

  tb$pre_fit <- cbind(main, do.call(rbind, lapply(main$run, function(r) {
    as.data.frame(as.list(vapply(outcomes, function(o) rob(r, o, "rmspe_pre"), numeric(1L))))
  })))

  tb$effects <- cbind(main, do.call(rbind, lapply(main$run, function(r) {
    x <- c(vapply(outcomes, function(o) rob(r, o, "mean_post_gap_pct_of_synthetic"), numeric(1L)),
           if (length(effect_cols) > length(outcomes))
             c(total_gfcf = rob(r, "total_gfcf", "mean_post_gap_pct_of_synthetic", optional = TRUE)))
    as.data.frame(as.list(x))
  })))

  tb$holdout <- cbind(main, do.call(rbind, lapply(main$run, function(r) {
    as.data.frame(as.list(c(vapply(outcomes, function(o) val(r, o), numeric(1L)),
                            branches_pooled = val_pooled(r))))
  })))

  tb$inference <- do.call(rbind, lapply(seq_len(nrow(main)), function(i) {
    p <- run_file(main$run[i], "inference", "permutation_test.csv")
    do.call(rbind, lapply(outcomes, function(o) {
      x <- p[p$outcome == o, ]
      cbind(main[i, ], outcome = o, units = one(x$units, "units"),
            rank = one(x$ratio_rank, "rank"), p_value = one(x$p_value, "p"))
    }))
  }))

  tb$leave_one_out <- do.call(rbind, lapply(seq_len(nrow(main)), function(i) {
    r <- main$run[i]
    paths <- run_file(r, "paths.csv")
    do.call(rbind, lapply(outcomes, function(o) {
      x <- paths[paths$outcome == o, ]
      gap_main <- pct_gap(x[x$run == "main", ])
      if (abs(gap_main - rob(r, o, "mean_post_gap_pct_of_synthetic")) > 1e-9 * max(1, abs(gap_main))) {
        stop(r, " [", o, "]: main gap in paths.csv differs from robustness_table.csv.", call. = FALSE)
      }
      loo <- x[x$run == "leave_one_out", ]
      dropped <- unique(loo$excluded)
      gaps <- vapply(dropped, function(d) pct_gap(loo[loo$excluded == d, ]), numeric(1L))
      cbind(main[i, ], outcome = o, gap_main = gap_main, loo_runs = length(gaps),
            gap_min = min(gaps), donor_min = dropped[which.min(gaps)],
            gap_max = max(gaps), donor_max = dropped[which.max(gaps)],
            gap_without_aut = if ("AUT" %in% dropped) gaps[["AUT"]] else NA_real_)
    }))
  }))

  tb$spill_trade <- cbind(spill, do.call(rbind, lapply(spill$run, function(r) {
    data.frame(donors = one(unique(robustness$donors[robustness$variant == r]), paste(r, "donors")),
               pre_fit_total = rob(r, "new_assets_total", "rmspe_pre"),
               as.list(stats::setNames(
                 vapply(outcomes, function(o) rob(r, o, "mean_post_gap_pct_of_synthetic"), numeric(1L)),
                 paste0("effect_", outcomes))),
               holdout_total = val(r, "new_assets_total"), holdout_branches_pooled = val_pooled(r))
  })))
  lapply(tb, function(x) { rownames(x) <- NULL; x })
}

# ---------------------------------------------------------------------------
# LaTeX
# ---------------------------------------------------------------------------

tex_escape <- function(x) gsub("([%&_#])", "\\\\\\1", x)
tex_minus <- function(x) gsub("-(?=[0-9])", "$-$", x, perl = TRUE)
fmt <- function(x, digits) ifelse(is.na(x), "--", formatC(x, format = "f", digits = digits))

#' A LaTeX table with group rows: `cells` is a character matrix (rows of
#' `rows`), `header` its column labels
tex_table <- function(rows, cells, header, caption, label, notes) {
  n <- ncol(cells) + 1L
  body <- character()
  for (g in unique(rows$group)) {
    body <- c(body, sprintf("\\multicolumn{%d}{l}{\\textit{%s}} \\\\", n, tex_escape(g)))
    for (i in which(rows$group == g)) {
      body <- c(body, paste0("\\quad ", tex_escape(rows$label[i]), " & ",
                             paste(tex_minus(cells[i, ]), collapse = " & "), " \\\\"))
    }
  }
  c("\\begin{table}[htbp]", "\\centering", "\\small",
    sprintf("\\caption{%s}", caption), sprintf("\\label{%s}", label),
    sprintf("\\begin{tabular}{l%s}", strrep("r", ncol(cells))), "\\hline",
    paste0(" & ", paste(tex_escape(header), collapse = " & "), " \\\\"), "\\hline",
    body, "\\hline", "\\end{tabular}",
    "\\par\\smallskip", "\\begin{minipage}{0.95\\linewidth}\\footnotesize",
    paste("\\textit{Notes:}", notes), "\\end{minipage}", "\\end{table}")
}

# The outcome's scale follows `index_scale` (01_; log index since 2026-10-24).
# "Not de-meaned" replaced "in levels" on 2026-10-25: with the log index,
# "levels" read as the level index.
scale_note <- if (index_scale == "log") {
  "real volume indices (1976--1978 = 100) in logs, $100 \\ln(\\mathrm{index}/100)$, gaps in log points;"
} else {
  "real volume indices, 1976--1978 = 100, gaps in index points;"
}
# Post-period of the run (01_ `post_end_year`): 1989--2002 by default,
# 1989--2006 in the Revision-2005 run (since 2026-11-04).
post_tex <- post_period_label("--")
# Columns of the effects table: total GFCF is not reported in the
# Revision-2005 run (01_ `multiout_reported_series`, 2026-11-05).
effect_cols <- c(outcomes, intersect("total_gfcf", multiout_reported_series$new_assets_branch))
common_note <- paste(
  if (treated_vintage == "rev2005") {
    paste("Arm 2: West10 new fixed assets (Neue Anlagen, VGRdL Revision 2005, chain-linked) by",
          "branch against the STAN gross fixed capital")
  } else {
    "Arm 2: West10 new fixed assets (Neue Anlagen) by branch against the STAN gross fixed capital"
  },
  "formation of 8 donors (AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA);", scale_note,
  "pre-period 1976--1988, first treated year 1989. Separate fits: one Synth fit per series with",
  "direct weights, not de-meaned. Multiple outcomes: one set of de-meaned weights fitted on the three",
  "branches (Sun et al. 2025; augsynth); the total is reported with these weights, not fitted;",
  "+ real GDP: total real GDP (index) added as a matched series, not reported.")

tex_tables <- function(tb) {
  main <- rows_of(main_groups)
  spill <- rows_of(spill_groups)
  num_cells <- function(x, cols, digits) {
    sapply(cols, function(cl) fmt(x[[cl]], digits))
  }
  out <- list()
  out$pre_fit <- tex_table(main, num_cells(tb$pre_fit, outcomes, 2), column_labels[outcomes],
    paste0("Arm 2: pre-treatment fit of the estimators (RMSPE, ", index_unit(), ", 1976--1988)"),
    "tab:arm2-pre-fit",
    paste(common_note, "Multiple-outcome RMSPE refers to the de-meaned fit."))
  out$effects <- tex_table(main, num_cells(tb$effects, effect_cols, 1),
    column_labels[effect_cols],
    paste0("Arm 2: estimated effects (mean gap ", post_tex, ", \\% of the synthetic control)"),
    "tab:arm2-effects",
    paste(common_note, if ("total_gfcf" %in% effect_cols) {
      paste("Total GFCF: West10's GFCF against the same donor totals, reported with the",
            "multiple-outcome weights (not available for the separate fits).")
    }))
  out$holdout <- tex_table(main, num_cells(tb$holdout, c(outcomes, "branches_pooled"), 2),
    column_labels[c(outcomes, "branches_pooled")],
    paste0("Arm 2: holdout performance (validation RMSPE 1984--1988, ", index_unit(), ")"),
    "tab:arm2-holdout",
    paste(common_note, "Each estimator is fitted to 1976--1983 and predicts 1984--1988. The same",
          "window served the estimator selection, so the comparison is indicative, not a test."))
  inf <- t(sapply(main$run, function(r) {
    x <- tb$inference[tb$inference$run == r, ]
    vapply(outcomes, function(o) sprintf("%d (%.3f)", x$rank[x$outcome == o], x$p_value[x$outcome == o]),
           character(1L))
  }))
  out$inference <- tex_table(main, inf, column_labels[outcomes],
    "Arm 2: permutation inference (West10's rank among 9 units and p-value)",
    "tab:arm2-inference",
    paste(common_note, "Ratio of post- to pre-treatment RMSPE (Abadie et al. 2010); every donor is",
          "treated in turn with West10 among its donors; p = rank / 9; smallest attainable p = 0.111."))
  loo <- t(sapply(main$run, function(r) {
    x <- tb$leave_one_out[tb$leave_one_out$run == r, ]
    vapply(outcomes, function(o) {
      y <- x[x$outcome == o, ]
      sprintf("%s [%s, %s]", fmt(y$gap_main, 1), fmt(y$gap_min, 1), fmt(y$gap_max, 1))
    }, character(1L))
  }))
  out$leave_one_out <- tex_table(main, loo, column_labels[outcomes],
    paste0("Arm 2: leave-one-out (mean gap ", post_tex,
           ", \\% of the synthetic control: main fit [range])"),
    "tab:arm2-leave-one-out",
    paste(common_note, "Range over the fits that drop one donor with weight above 0.01 in turn.",
          "The CSV file names the donors and gives the fit without Austria."))
  sp <- tb$spill_trade
  sp_cells <- cbind(as.character(sp$donors), fmt(sp$pre_fit_total, 2),
                    sapply(paste0("effect_", outcomes), function(cl) fmt(sp[[cl]], 1)),
                    fmt(sp$holdout_total, 2), fmt(sp$holdout_branches_pooled, 2))
  out$spill_trade <- tex_table(spill, sp_cells,
    c("Donors", "Pre-RMSPE total", paste("Effect", column_labels[outcomes]),
      "Holdout total", "Holdout branches"),
    "Arm 2: estimators without the trade-exposed donors (AUT, BEL, NLD)",
    "tab:arm2-spill-trade",
    paste(common_note, "Donors whose merchandise trade with West Germany is at least 10\\% of their",
          "GDP (mean 1984--1988) are excluded, leaving 5 donors. The check has limited decisive",
          "power: it removes the donors that carry most of the multiple-outcome weight and leaves a",
          paste0("very small donor pool. Effects in \\% of the synthetic control, ", post_tex,
                 "; holdout as in"),
          "Table \\ref{tab:arm2-holdout}."))
  out
}

if (sys.nframe() == 0L) {
  rel <- output_rel("tables", "arm2_estimator_comparison")
  assert_outputs_writable(rel)
  dir <- file.path(scm_root, rel)
  tables <- build_tables()
  tex <- tex_tables(tables)
  for (k in names(tables)) {
    write_csv_file(tables[[k]], file.path(dir, paste0(k, ".csv")))
    f <- file.path(dir, paste0(k, ".tex"))
    assert_writable_target(f)
    writeLines(tex[[k]], f, useBytes = TRUE)
  }
  write_run_record(dir)
  for (k in c("pre_fit", "effects", "holdout")) {
    cat("\n==", k, "\n")
    print(tables[[k]][setdiff(names(tables[[k]]), "group")], digits = 4, row.names = FALSE)
  }
  message("Written to ", rel)
}
