# Robustness table: the main fit of every registered variant (README §2.1).
#
# Robustness variants are reported as estimates, not tested one by one (ADH
# 2010, 2015; Abadie 2021): each variant's gap is compared with the
# headline's gap and with the range of the headline's in-space placebo gaps.
# This script fits, per arm and outcome, the main West10 synthetic control of
#   - every variant with `checks = "fit_only"` and status "ready" or
#     "reference" (`donors_stan76`, `timing_1990`, `backdate`, and the
#     multiple-outcome SCM variants `mo_*` of 21_est_mult_outcomes.R), and
#   - the variants with `checks = "full"` (the selection candidates
#     `full_path`, `blocks1`-`blocks3`, and `spill_trade`, `rate`), so the
#     table is complete. Their placebos, leave-one-out and permutation tests
#     come from run_headline.R and 30_inference.R; their main fits here are
#     checked against those runs' fit.csv where it exists.
# `todo` and `superseded` variants (`adh_cv`, `outcome_only` since 2026-10-01)
# are not built; `two_avg` was removed on 2026-10-06.
#
# Base candidate (user decision 2026-10-06; 01_ `robustness_base()`): the
# robustness variants (`on_candidate` in the registry: `donors_stan76`,
# `timing_1990`, `backdate`, `spill_trade`, `rate`, `no_shock`) are deltas of
# the arm's selected candidate (Output/selection/selection.csv), since
# 2026-10-12 `full_path` in both arms (arm 1 `blocks3` until then), and are
# compared with that candidate's placebo range (Output/<arm>/<base>/inference/).
# They follow the selection when 35_ selects another candidate. Any other
# candidate (e.g. the tied arm-1 complement `blocks3`) can be named as an
# argument "<arm>:<candidate>";
# the variants then get the id "<variant>_on_<candidate>", that candidate's
# placebo range is used, and the outputs go to
# Output/summary/robustness_<arm>-<candidate>[_<arm>-<candidate>]/ instead of
# overwriting the headline table. Until 2026-10-06 the variants were deltas
# of `full_path` in both arms and compared with `full_path`'s placebo range.
#
# Unreliably computed candidates (user decision 2026-10-06): a candidate that
# the estimator selection excluded because genoud fits it materially better
# than optimx "All" (35_ reliability step; Output/selection/
# selection_table.csv, `excluded_unreliable`; currently arm-2 `blocks1`) is
# reported twice: the fit with the project's V search (row `<candidate>`;
# optimx "All", since 2026-10-12 with the multiple starts of 20_
# `multistart_synth()`) and Synth's plain genoud fit (row
# `<candidate>_genoud`), every outcome. Both must reproduce
# Output/selection/search_check.csv; the script stops otherwise. If any
# specification, data or tolerance changes, rerun 35_ first (it recomputes
# the exclusion and search_check.csv), then this script; the genoud rows then
# follow the new exclusions.
#
# Japan rule (README §2.1): if a reported arm-1 fit gives the shock-country
# donors (`shock_donors()`, currently JPN) a weight above
# `inference$relevant_weight` (1% since 2026-10-21; 0.001 until then), that fit is repeated without them
# and reported as an extra row (`<variant>_without_shock`); this is the
# conditional `no_shock` variant applied to that fit. Otherwise the thesis
# states that JPN receives no weight.
#
# Comparison with the headline: `mean_gap_1989_2002` is every fit's mean gap
# over 1989-2002, the headline's post-period (in the Revision-2005 run
# `mean_gap_1989_2006`, its post-period; 01_ `mean_gap_column()`), whatever the variant's own
# treatment date (for `timing_1990`, 1989 lies in its fit window; for
# `backdate`, 1983/1986-1988 are pseudo-post years not in this mean). The
# headline's placebo range is the smallest and largest mean post gap of the
# base candidate's in-space placebos (Synth::synth_placebos(),
# Output/<arm>/<base>/inference/permutation_ratios.csv); the treated row of
# that file must equal the base candidate's mean gap in this run. It is shown
# only for variants on the headline's scale (volume index); `rate` is
# compared with its own placebos in Output/<arm>/rate/inference/.
#
# Outputs (Output/summary/, or the subfolder above):
#   robustness_table.csv    one row per arm, variant and outcome; `base` is
#                           the candidate a robustness variant is built on,
#                           `v_search` how V was found
#   robustness_weights.csv  donor weights of every fit
#   robustness_paths.csv    treated, synthetic and gap by year (and at the
#                           attainable optimum for full-path designs)
#   input_manifest.csv, session_info.txt   run record
#
# Needs the prepared panels, Output/selection/ (35_) and the base candidates'
# inference output (run run_headline.R and 30_inference.R first). About
# 15 minutes with arm-1 `blocks3` as base (optimx "All" V searches) plus about
# 5 minutes per outcome for the genoud refits; since 2026-10-12 every one-stage
# V fit takes about 5 times longer (multiple starts).
# Run from the repository root:
#   Rscript SCM_Main/run_robustness.R
#   Rscript SCM_Main/run_robustness.R gfcf_total:blocks3
#
# Targeted refresh (2026-10-28, after the change of the backdate date): with
# `only=<variant>[,<variant>...]` (registry names, e.g. only=backdate) only
# those variants are refitted. Their rows, including any `_without_shock` and
# `_genoud` rows, replace the old ones in the existing outputs of the same
# folder; every other row is kept as read. The existing outputs must exist.
# Use it only when nothing else changed since the last full run (data,
# selection, tolerances, base candidates); otherwise run the whole table.
#   Rscript SCM_Main/run_robustness.R only=backdate
#   Rscript SCM_Main/run_robustness.R gfcf_total:blocks3 only=backdate

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(script)), "R", "00_setup.R"))
for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
            "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R",
            "21_est_mult_outcomes.R")) {
  source_module(f)
}

#' Base candidate of each arm: the selected one, or "<arm>:<candidate>"
#' arguments
robustness_bases <- function(args) {
  bases <- selected_variants()[names(arms)]
  for (x in args) {
    parts <- strsplit(x, ":", fixed = TRUE)[[1L]]
    if (length(parts) != 2L || !parts[1L] %in% names(arms) ||
        !parts[2L] %in% selection_candidates[[parts[1L]]]) {
      stop("Arguments are <arm>:<candidate> with a selection candidate, e.g. gfcf_total:full_path; got '",
           x, "'.", call. = FALSE)
    }
    bases[[parts[1L]]] <- parts[2L]
  }
  bases
}

#' Main fit of one outcome with the specification's estimator (Synth or the
#' multiple-outcome SCM, `mo_*`); both return the same fields
fit_estimator <- function(panel, spec, outcome) {
  switch(spec$estimator,
         synth = fit_synth(panel, spec, outcome = outcome),
         multiout = fit_multiout(panel, spec, outcome = outcome),
         stop(spec$variant_id, ": no estimator '", spec$estimator, "'.", call. = FALSE))
}

#' How V was found (20_ `v_search_label()`; since 2026-10-12 with the
#' multiple starts of the one-stage V search)
v_search <- function(spec) v_search_label(spec)

#' Stack a list of data frames that share their columns
stack <- function(x) {
  out <- do.call(rbind, x)
  rownames(out) <- NULL
  out
}

# Name of the column with every fit's mean gap over the run's post-period
# (01_ `mean_gap_column()`, since 2026-11-04): "mean_gap_1989_2002" in the
# default run, "mean_gap_1989_2006" in the Revision-2005 run. The column keeps
# its place in the tables.
gap_col <- mean_gap_column()
headline_gap_col <- paste0("headline_", gap_col)

#' Smallest and largest mean post gap of the base candidate's in-space placebos
headline_placebo_range <- function(arm, base) {
  file <- file.path(scm_root, "Output", variant_specification(arm, base)$output_dir, "inference",
                    "permutation_ratios.csv")
  if (!file.exists(file)) {
    stop("Missing ", file, ". Run run_headline.R and R/30_inference.R for ", arm, ":", base,
         " first.", call. = FALSE)
  }
  r <- utils::read.csv(file)
  do.call(rbind, lapply(split(r, r$outcome), function(x) {
    placebo <- x$mean_post_gap[!x$is_treated]
    out <- data.frame(outcome = x$outcome[1L], headline_gap = x$mean_post_gap[x$is_treated],
                      headline_placebo_gap_min = min(placebo), headline_placebo_gap_max = max(placebo))
    names(out)[names(out) == "headline_gap"] <- headline_gap_col
    out
  }))
}

#' Candidates of an arm excluded by 35_ as unreliably computed
unreliable_candidates <- function(arm) {
  t <- utils::read.csv(file.path(scm_root, output_rel("selection", "selection_table.csv")))
  require_columns(t, c("arm", "candidate", "excluded_unreliable"), "selection_table.csv")
  t$candidate[t$arm == arm & t$excluded_unreliable %in% TRUE]
}

#' Table row, weights and path of one main fit
fit_record <- function(fit, spec, label) {
  tol <- 0.001  # weights listed in the table (display only; relevance is `relevant_weight`)
  shock <- intersect(shock_donors(spec$donor_pool), spec$donors)
  w <- fit$weights
  top <- w[w$weight > tol, ]
  top <- top[order(-top$weight), ]
  common <- fit$path$year %in% seq.int(first_treated_year, post_end_year)
  opt <- fit$extra$outcome_path_optimum
  row <- data.frame(
    arm = spec$arm, variant = label, section = spec$section, status = spec$status,
    checks = spec$checks, base = if (is.null(spec$base)) NA_character_ else spec$base,
    form = spec$form, v_search = v_search(spec), outcome = fit$outcome, gap_unit = gap_unit(spec),
    first_treated_year = spec$treatment_year, fit_years = format_year_set(spec$fit_years),
    post_years = format_year_set(spec$post_years), donors = length(spec$donors),
    excluded = paste(setdiff(spec$donor_pool, spec$donors), collapse = ","),
    rmspe_pre = fit$rmspe_pre, rmspe_pre_attainable = fit$extra$outcome_path_optimum_rmspe,
    rmspe_post = fit$rmspe_post, post_pre_ratio = fit$extra$rmspe_ratio,
    mean_post_gap = fit$extra$post_mean_gap,
    mean_post_gap_pct_of_synthetic = fit$extra$post_mean_relative_gap_percent,
    mean_gap_window = mean(fit$path$gap[common]),
    shock_donor_weight = sum(w$weight[w$unit %in% shock]),
    weights = paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
  )
  names(row)[names(row) == "mean_gap_window"] <- gap_col
  path <- cbind(arm = spec$arm, variant = label, outcome = fit$outcome, fit$path,
                synthetic_optimum = if (is.null(opt)) NA_real_ else opt$path$synthetic,
                gap_optimum = if (is.null(opt)) NA_real_ else opt$path$gap)
  list(row = row, weights = cbind(arm = spec$arm, variant = label, outcome = fit$outcome,
                                  w[c("unit", "weight")]),
       path = path)
}

#' Main fit of a fully treated variant equals its run_headline.R fit
check_against_full_run <- function(row, spec) {
  file <- file.path(scm_root, "Output", spec$output_dir, "fit.csv")
  if (!file.exists(file)) {
    message(spec$output_dir, ": no fit.csv yet; main fit not cross-checked.")
    return(invisible(FALSE))
  }
  f <- utils::read.csv(file)
  f <- f[f$outcome == row$outcome, ]
  if (nrow(f) != 1L || abs(f$rmspe_pre - row$rmspe_pre) > 1e-9 * max(1, row$rmspe_pre) ||
      abs(f$mean_post_gap - row$mean_post_gap) > 1e-9 * max(1, abs(row$mean_post_gap))) {
    stop(spec$output_dir, " [", row$outcome, "]: main fit differs from fit.csv.", call. = FALSE)
  }
  invisible(TRUE)
}

#' The project's search and the genoud fit of an unreliable candidate
#' reproduce 35_'s search_check.csv (column `rmspe_search`, named
#' `rmspe_optimx_all` until 2026-10-12)
check_against_search_check <- function(spec, outcome, rmspe_search, rmspe_genoud) {
  s <- utils::read.csv(file.path(scm_root, output_rel("selection", "search_check.csv")))
  s <- s[s$arm == spec$arm & s$candidate == spec$variant_id & s$outcome == outcome, ]
  # A design with a fixed donor order (01_ `design_donor_orders`, since
  # 2026-11-07) searches in that order, while 35_ searched in the ascending
  # order; its row is checked against its own full run
  # (`check_against_full_run()`), only the genoud fit here.
  ok <- nrow(s) == 1L && !is.na(s$rmspe_genoud) &&
    (!is.null(spec$donor_order) || abs(s$rmspe_search - rmspe_search) <= 1e-6 * rmspe_search) &&
    abs(s$rmspe_genoud - rmspe_genoud) <= 1e-6 * rmspe_genoud
  if (!ok) {
    stop(spec$arm, " / ", spec$variant_id, " [", outcome, "]: fits differ from search_check.csv; ",
         "rerun R/35_estimator_selection.R after a specification change.", call. = FALSE)
  }
  invisible(TRUE)
}

args <- commandArgs(trailingOnly = TRUE)
only_args <- grep("^only=", args, value = TRUE)
only <- unique(unlist(strsplit(sub("^only=", "", only_args), ",", fixed = TRUE)))
if (length(only) && !all(only %in% names(variant_registry))) {
  stop("only=: unknown variant(s) ", paste(setdiff(only, names(variant_registry)), collapse = ", "),
       ".", call. = FALSE)
}
bases <- robustness_bases(setdiff(args, only_args))
selected <- selected_variants()[names(arms)]
override <- bases != selected
message("Robustness variants built on: ",
        paste(sprintf("%s %s%s", names(bases), bases, ifelse(override, " (not the selected candidate)", "")),
              collapse = "; "))

records <- list()
for (arm in names(arms)) {
  base <- if (override[[arm]]) bases[[arm]] else NULL
  specs <- arm_specifications(arm, statuses = c("ready", "reference"), base = base)
  headline_placebo_range(arm, bases[[arm]])  # stops early if the base's inference output is missing
  unreliable <- unreliable_candidates(arm)
  for (spec in specs) {
    if (length(only) && !spec$variant %in% only) next
    panel <- load_panel(spec)
    for (o in spec$outcomes) {
      fit <- fit_estimator(panel, spec, o)
      rec <- fit_record(fit, spec, spec$variant_id)
      if (identical(spec$checks, "full")) check_against_full_run(rec$row, spec)
      records[[length(records) + 1L]] <- rec
      # Japan rule: repeat the fit without shock-country donors that carry weight.
      if (rec$row$shock_donor_weight > spec$inference$relevant_weight) {
        s <- without_donors(spec, intersect(shock_donors(spec$donor_pool), spec$donors))
        rec <- fit_record(fit_estimator(panel, s, o), s,
                          paste0(spec$variant_id, "_without_shock"))
        records[[length(records) + 1L]] <- rec
      }
      # Unreliably computed candidate: also the genoud fit.
      if (spec$variant_id %in% unreliable) {
        g <- genoud_specification(spec)
        gen <- fit_synth(panel, g, outcome = o)
        check_against_search_check(spec, o, fit$rmspe_pre, gen$rmspe_pre)
        rec <- fit_record(gen, g, paste0(spec$variant_id, "_genoud"))
        rec$row$checks <- "fit_only"
        records[[length(records) + 1L]] <- rec
        message(sprintf("%s / %s_genoud / %s: pre-RMSPE %.3f, mean post gap %.2f (%.2f%%)", arm,
                        spec$variant_id, o, gen$rmspe_pre, gen$extra$post_mean_gap,
                        gen$extra$post_mean_relative_gap_percent))
      }
      message(sprintf("%s / %s / %s: pre-RMSPE %.3f, mean post gap %.2f (%.2f%%)", arm,
                      spec$variant_id, o, fit$rmspe_pre, fit$extra$post_mean_gap,
                      fit$extra$post_mean_relative_gap_percent))
    }
  }
}

if (!length(records)) stop("No variant fitted (only=", paste(only, collapse = ","), ").", call. = FALSE)
table <- stack(lapply(records, `[[`, "row"))
table$row_order <- seq_len(nrow(table))
ranges <- stack(lapply(names(arms), function(a) cbind(arm = a, headline_placebo_range(a, bases[[a]]))))
table <- merge(table, ranges, by = c("arm", "outcome"), all.x = TRUE, sort = FALSE)
table <- table[order(table$row_order), ]
table$row_order <- NULL
# The headline's placebo range only for variants on the headline's scale.
# (Rows in the volume index's unit: "log points ..." since 2026-10-24, "index
# points ..." until then; 01_ `index_unit()`.)
on_index_scale <- startsWith(table$gap_unit, index_unit())
table[!on_index_scale, c(headline_gap_col, "headline_placebo_gap_min",
                      "headline_placebo_gap_max")] <- NA
table$within_headline_placebo_range <- ifelse(
  on_index_scale, table[[gap_col]] >= table$headline_placebo_gap_min &
    table[[gap_col]] <= table$headline_placebo_gap_max, NA)
table$japan_rule_triggered <- table$shock_donor_weight >
  base_specification("gfcf_total")$inference$relevant_weight
rownames(table) <- NULL

weights <- stack(lapply(records, `[[`, "weights"))
paths <- stack(lapply(records, `[[`, "path"))

rel <- if (any(override)) {
  output_rel("summary", paste0("robustness_", paste(names(bases), bases, sep = "-", collapse = "_")))
} else {
  output_rel("summary")
}
dir <- file.path(scm_root, rel)
assert_outputs_writable(rel)

#' Targeted refresh: the refitted variants' rows (with their `_without_shock`
#' and `_genoud` rows) replace the old rows of the same arm, at the position
#' of the first old row; every other row is kept as read
replace_rows <- function(old, new, label) {
  if (!setequal(names(old), names(new))) {
    stop(label, ": columns of the existing file differ from this run's.", call. = FALSE)
  }
  ids <- unique(new$variant)
  drop_ids <- c(ids, paste0(ids, "_without_shock"), paste0(ids, "_genoud"))
  out <- old
  for (a in unique(new$arm)) {
    drop <- out$arm == a & out$variant %in% drop_ids
    if (!any(drop)) stop(label, ": no rows of ", paste(ids, collapse = ", "), " in ", a, ".", call. = FALSE)
    before <- sum(!drop[seq_len(min(which(drop)) - 1L)])
    keep <- out[!drop, , drop = FALSE]
    add <- new[new$arm == a, names(keep), drop = FALSE]
    out <- rbind(keep[seq_len(before), , drop = FALSE], add,
                 keep[setdiff(seq_len(nrow(keep)), seq_len(before)), , drop = FALSE])
  }
  rownames(out) <- NULL
  out
}
if (length(only)) {
  read_old <- function(f) {
    path <- file.path(dir, f)
    if (!file.exists(path)) stop("only=: ", path, " does not exist; run the whole table first.", call. = FALSE)
    x <- utils::read.csv(path)
    # `base` is NA for rows that are not robustness variants; read.csv returns
    # "" for it, which would be written back as a quoted empty string.
    if ("base" %in% names(x)) x$base[!is.na(x$base) & x$base == ""] <- NA_character_
    x
  }
  table <- replace_rows(read_old("robustness_table.csv"), table, "robustness_table.csv")
  weights <- replace_rows(read_old("robustness_weights.csv"), weights, "robustness_weights.csv")
  paths <- replace_rows(read_old("robustness_paths.csv"), paths, "robustness_paths.csv")
  message("Targeted refresh of ", paste(only, collapse = ", "), "; all other rows kept from ", rel, ".")
}
# The placebo file's treated row must be the base candidate's fit (of this run,
# or of the kept rows in a targeted refresh).
for (a in names(arms)) {
  r <- table[table$arm == a & table$variant == bases[[a]], ]
  if (!nrow(r) || any(abs(r[[gap_col]] - r[[headline_gap_col]]) >
                      1e-9 * pmax(1, abs(r[[gap_col]])))) {
    stop(a, ": the placebo range of ", bases[[a]], " does not belong to its fit in this run; ",
         "rerun run_headline.R and R/30_inference.R for it.", call. = FALSE)
  }
}
assert_unique_keys(table, c("arm", "variant", "outcome"), "robustness table")
assert_unique_keys(weights, c("arm", "variant", "outcome", "unit"), "robustness weights")
assert_unique_keys(paths, c("arm", "variant", "outcome", "year"), "robustness paths")
write_csv_file(table, file.path(dir, "robustness_table.csv"))
write_csv_file(weights, file.path(dir, "robustness_weights.csv"))
write_csv_file(paths, file.path(dir, "robustness_paths.csv"))
write_run_record(dir)

print(table[c("arm", "variant", "base", "outcome", "rmspe_pre", "rmspe_pre_attainable",
              "mean_post_gap_pct_of_synthetic", gap_col,
              "within_headline_placebo_range", "shock_donor_weight")],
      digits = 3, row.names = FALSE)
if (any(table$japan_rule_triggered)) {
  message("Japan rule triggered for: ",
          paste(table$variant[table$japan_rule_triggered], table$outcome[table$japan_rule_triggered],
                collapse = ", "), " (rows *_without_shock added).")
} else {
  message("Japan rule not triggered: no reported fit gives a shock-country donor a weight above ",
          base_specification("gfcf_total")$inference$relevant_weight, ".")
}
message("Written to ", rel)
