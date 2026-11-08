# Estimator selection by a pre-treatment holdout (README §2; user decisions
# 2026-10-01).
#
# The "second-order" SCM estimator of Kaul, Klößner, Pfeifer and Schieler
# (2022, §6): fit every candidate on the early pre-treatment years, predict
# the late ones, select the candidate with the smallest prediction error and
# refit it on the whole pre-period. Complete specifications are compared and
# the selected one is refitted, so no V is carried from one fit to another
# (unlike ADH 2015's cross-validation; Klößner et al. 2018).
#
# Design (01_specifications.R: `selection_candidates`, `selection_cutoff`,
# `selection_outcome`):
#   - candidates: arm 1 `full_path` (full outcome path, direct weights),
#     `blocks1`-`blocks3` (the 1-3 most recent five-year outcome averages plus
#     the covariates, one-stage V, optimx "All" search); arm 2
#     `full_path` and `blocks1` (a second training block would be 1976-1978,
#     the normalization base, constant 100);
#   - training: the candidate's specification with the first treated year
#     moved to 1984 (`complete_specification()`), so every window ends in
#     1983: fit 1970-1983 / 1976-1983, outcome blocks counted back from 1983
#     (1979-1983, 1974-1978, 1970-1973), covariates averaged over the last 8 /
#     6 years (1976-1983 / 1978-1983; since 2026-10-05 including the real
#     long-term rate and real GDP growth), schooling 1975/1980. The
#     normalization base 1976-1978 lies inside every training window, so no
#     validation year enters any unit's scale;
#   - validation: 1984-1988, West10's own pre-treatment outcomes. Criterion:
#     RMSPE over these five years. Candidates within `selection_tie_tolerance`
#     (relative) of the smallest are tied; the tie goes to a candidate with
#     direct weights (no V search, W unique), then to the first listed (user
#     decision 2026-10-12, following the supervisor's advice: with a
#     practically equal holdout fit, the full path is the main specification).
#     From 2026-10-02 to 2026-10-12 the tie went to a candidate whose donor
#     weights can respond to the covariates (not "direct"; README §2.0);
#   - arm 2 selects on the total (`new_assets_total`); the selected estimator
#     is applied to the three branches in run_headline.R;
#   - refit: every candidate on the whole pre-period (1970-1988 / 1976-1988),
#     reported for comparison; the selected one is the headline.
# The validation years 1985-1988 were already used in model development, so
# this is selection evidence, not an untouched test.
# The selected candidate's validation RMSPE is the minimum over candidates and
# not an independent assessment of it.
#
# Search check (user decision 2026-10-01): if a `blocks` candidate is
# selected, its refit main fit of every outcome of the arm is repeated with
# genoud (seed via `fit_synth()`) and compared with the project's own V search
# (optimx "All"; since 2026-10-12 with the multiple starts of 20_
# `multistart_synth()`); a diagnostic only. The genoud benchmark is Synth's
# plain genoud search, without the multiple starts (`genoud_specification()`).
# Under direct weights no V is searched and no check is run. Since 2026-10-12
# every tied candidate with a V search is checked, not only the pick: with
# direct weights preferred in a tie, the pick rarely has a V search, and the
# tied V-search candidates are reported next to the headline.
# Reliability step (user decision 2026-10-05; a deliberate exception to the
# tie-break for large numerical instability): if genoud fits a tied
# candidate's refit of the selection outcome better than the project's search
# by more than `fit_equivalence_tolerance` (relative 1%, the threshold of the
# MSCMT rule in 37_; 1e-4 until later on 2026-10-05), Synth does not compute
# the candidate reliably. It is then excluded from the headline, reported as
# robustness, and the rule is applied again to the remaining candidates.
# First case: arm-2 `blocks1` (genoud 11.7% better on the total), so arm 2
# keeps `full_path`. If the genoud run of a V-search candidate fails, it
# stays eligible and the failure is reported in `reliability_note` and as a
# warning (2026-10-07).
#
# Outputs (Output/selection/; with SCM_COVARIATES=adh under
# Output/covariates_adh/selection/, 01_specifications.R `output_rel()`):
#   selection_table.csv     one row per arm and candidate: windows, training,
#                           validation and refit fit, post gap, donors,
#                           `tied_with_best`, `selected`, `tie_break`
#   selection.csv           one row per arm: the selected candidate (read by
#                           run_headline.R and 30_inference.R), the runner-up
#                           among the candidates not excluded (NA if none)
#   selection_balance.csv   covariate balance (treated, synthetic, population-
#                           weighted donor mean) of every training and refit
#   selection_weights.csv   donor weights of every training and refit
#   selection_paths.csv     treated, synthetic and gap by year of every fit
#   search_check.csv        the genoud check of every tied candidate (NA rows
#                           for direct weights)
#   Figures/selection_gaps.{pdf,png}  training-fit gaps of all candidates
#   input_manifest.csv, session_info.txt  run record (write_run_record())
#
# Rate mode (user decisions 2026-10-06; argument `rate`): the same selection
# for the outcome of the variant `rate` (nominal investment / nominal GDP, the
# investment covariate dropped), i.e. `rate` on every candidate of
# `selection_candidates_rate` (01_): the index candidates plus arm-2
# `blocks2`, which only the index's normalization base excludes. The rate is
# selected on its own holdout and does not change the index selection.
# Outputs in Output/selection/rate/ (01_ `selection_rel()`); the selected
# candidates are read by `selected_variants("nominal_rate")` and run with
# `run_headline.R selected_rate` and `30_inference.R selected_rate`.
#
# Runtime: about 10 minutes (each arm-1 `blocks` fit about 70 s), plus about
# 5 minutes per outcome for the genoud check of a tied `blocks` candidate;
# since 2026-10-12 each `blocks` fit takes about 5 minutes (multiple starts).
# Run from the repository root (after 13_build_panel.R):
#   Rscript SCM_Main/R/35_estimator_selection.R
#   Rscript SCM_Main/R/35_estimator_selection.R rate

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/35_estimator_selection.R.",
       call. = FALSE)
}

#' A candidate's specification with every window ending before the cutoff
training_specification <- function(spec, cutoff = selection_cutoff) {
  s <- complete_specification(modifyList(spec, list(treatment_year = cutoff)))
  s$variant_id <- paste0(spec$variant_id, "_train", cutoff - 1L)
  s$run_type <- "selection_training"
  if (!all(s$normalization_years %in% s$fit_years) || max(s$fit_years) != cutoff - 1L) {
    stop(s$variant_id, ": training windows must end in ", cutoff - 1L,
         " and contain the normalization base.", call. = FALSE)
  }
  # No validation-window information in the training fit: every outcome,
  # covariate and loss window of every stage (and the untargeted
  # characteristics) ends before the cutoff.
  used <- unlist(lapply(s$stages, function(st) {
    c(st$optimize_years, if (length(st$regular)) st$predictor_years,
      unlist(lapply(st$special, `[[`, 2L)), unlist(lapply(st$untargeted, `[[`, 2L)))
  }))
  if (!length(used) && s$estimator == "synth") stop(s$variant_id, ": no stage windows.", call. = FALSE)
  if (any(used >= cutoff)) {
    stop(s$variant_id, ": a training window reaches the validation years (", cutoff, "+).",
         call. = FALSE)
  }
  s
}

#' Specification of a candidate for the index or, in rate mode, the variant
#' `rate` on that candidate (01_ `variant_specification(base = )`)
#'
#' The selection evaluates every candidate in the ascending donor order: a
#' design's fixed donor order (01_ `design_donor_orders`, since 2026-11-07:
#' the reported Revision-2005 `blocks3`) is dropped here, so the selection,
#' its reliability step and search_check.csv are those of the project's
#' standard search, as before.
candidate_specification <- function(arm, candidate, measure = "volume_index") {
  spec <- if (measure == "nominal_rate") variant_specification(arm, "rate", base = candidate)
  else variant_specification(arm, candidate)
  spec$donor_order <- NULL
  spec
}

#' Outcome blocks (or "annual") of a specification's main stage
outcome_predictor_label <- function(spec) {
  if (spec$outcome_predictor == "path") {
    return(paste("annual", format_year_set(spec$fit_years)))
  }
  outcome <- spec$outcome_definition$variable
  blocks <- Filter(function(x) identical(x[[1L]], outcome), spec$stages$main$special)
  paste(vapply(blocks, function(x) format_year_set(x[[2L]]), ""), collapse = " | ")
}

top_weights <- function(fit) {
  top <- fit$weights[fit$weights$weight > 0.001, ]
  top <- top[order(-top$weight), ]
  paste(sprintf("%s %.3f", top$unit, top$weight), collapse = ", ")
}

#' Training and refit of every candidate of one arm on its selection outcome
run_selection_arm <- function(arm, measure = "volume_index") {
  outcome <- selection_outcome[[arm]]
  validation_years <- seq.int(selection_cutoff, first_treated_year - 1L)
  rows <- balance <- weights <- paths <- list()
  for (candidate in candidates_of(arm, measure)) {
    full <- candidate_specification(arm, candidate, measure)
    train <- training_specification(full)
    fits <- list(training = fit_synth(load_panel(train), train, outcome = outcome),
                 refit = fit_synth(load_panel(full), full, outcome = outcome))
    tr <- fits$training
    rf <- fits$refit
    held <- tr$path$year %in% validation_years
    if (sum(held) != length(validation_years) || any(tr$path$period[held] != "post")) {
      stop(arm, " / ", candidate, ": validation years missing from the training path.",
           call. = FALSE)
    }
    rf_post <- rf$path$period == "post"
    rows[[candidate]] <- data.frame(
      arm = arm, outcome = outcome, outcome_measure = full$outcome_measure,
      candidate = candidate, form = full$form,
      v_selection = full$v_selection,
      outcome_predictors_training = outcome_predictor_label(train),
      outcome_predictors_refit = outcome_predictor_label(full),
      covariate_window_training = format_year_set(train$stages$main$predictor_years),
      covariate_window_refit = format_year_set(full$stages$main$predictor_years),
      fit_years_training = format_year_set(train$fit_years),
      validation_years = format_year_set(validation_years),
      rmspe_training = tr$rmspe_pre,
      rmspe_validation = rmspe(tr$path$gap[held]),
      mean_gap_validation = mean(tr$path$gap[held]),
      mean_gap_validation_pct = mean(relative_gap_percent(
        tr$path$gap[held], tr$path$synthetic[held], full$outcome_definition$scale)),
      rmspe_refit_pre = rf$rmspe_pre,
      rmspe_refit_post = rf$rmspe_post,
      mean_post_gap_refit = rf$extra$post_mean_gap,
      mean_post_gap_refit_pct = rf$extra$post_mean_relative_gap_percent,
      gap_unit = gap_unit(full),
      active_donors_refit = sum(rf$weights$weight > 0.001),
      top_weights_refit = top_weights(rf)
    )
    for (sample in names(fits)) {
      f <- fits[[sample]]
      key <- data.frame(arm = arm, outcome = outcome, candidate = candidate, sample = sample)
      b <- f$extra$balance
      b <- b[!grepl(paste0("^special\\.", full$outcome_definition$variable, "\\."), b$predictor), ]
      balance[[length(balance) + 1L]] <- cbind(key, b)
      weights[[length(weights) + 1L]] <- cbind(key, f$weights)
      paths[[length(paths) + 1L]] <- cbind(key, f$path)
    }
    message(sprintf("%s / %s: training %.3f, validation %.3f, refit %.3f, post gap %.2f%%",
                    arm, candidate, tr$rmspe_pre, rows[[candidate]]$rmspe_validation,
                    rf$rmspe_pre, rf$extra$post_mean_relative_gap_percent))
  }
  bind <- function(x) { out <- do.call(rbind, x); rownames(out) <- NULL; out }
  table <- bind(rows)
  table$tied_with_best <- table$rmspe_validation <=
    min(table$rmspe_validation) * (1 + selection_tie_tolerance)
  table$validation_rank <- rank(table$rmspe_validation, ties.method = "first")
  # Selection with the reliability step (header): pick among the tied
  # candidates, check every tied candidate's V search, exclude those for which
  # genoud is materially better, pick again if the pick was excluded.
  table$excluded_unreliable <- FALSE
  table$reliability_note <- ""
  checks <- list()
  repeat {
    pick <- pick_candidate(table, table$candidate[table$excluded_unreliable])
    for (i in pick$tied) {
      candidate <- table$candidate[i]
      if (!is.null(checks[[candidate]])) next
      checks[[candidate]] <- search_check(arm, candidate, measure)
      main <- checks[[candidate]][checks[[candidate]]$outcome == outcome, ]
      # NA: direct weights (no V search, nothing to check) or a failed genoud
      # run. Either way the candidate stays eligible; a failed run is reported.
      if (is.na(main$genoud_better_pct)) {
        if (table$v_selection[i] != "direct") {
          table$reliability_note[i] <- paste("not verified:", main$note)
          warning(arm, " / ", candidate, ": reliability not verified (", main$note, ")", call. = FALSE)
        }
        next
      }
      if (main$genoud_better_pct / 100 <= fit_equivalence_tolerance) next
      table$excluded_unreliable[i] <- TRUE
      table$reliability_note[i] <- sprintf(
        "excluded from the headline: genoud refit of %s %.1f%% better than the project's V search (unreliable V search); robustness",
        outcome, main$genoud_better_pct)
    }
    if (!table$excluded_unreliable[pick$winner]) break
  }
  table$selected <- seq_len(nrow(table)) == pick$winner
  excluded <- table$candidate[table$excluded_unreliable]
  table$tie_break <- ifelse(table$selected, paste0(
    if (length(pick$tied) > 1L) {
      paste0("tie with ", paste(table$candidate[setdiff(pick$tied, pick$winner)], collapse = ", "),
             " (relative tolerance ", selection_tie_tolerance,
             "); candidate with direct weights (no V search) preferred")
    } else "",
    if (length(excluded)) paste0(if (length(pick$tied) > 1L) "; " else "",
                                 paste(excluded, collapse = ", "), " excluded (unreliable V search)")
  ), "")
  list(table = table, balance = bind(balance), weights = bind(weights), paths = bind(paths),
       checks = bind(checks))
}

#' The tie rule among the candidates not `excluded`: smallest validation
#' RMSPE; candidates within `selection_tie_tolerance` (relative) of it are
#' tied; among them a candidate with direct weights (no V search, W unique)
#' is preferred, then the first listed (user decision 2026-10-12, following
#' the supervisor's advice). From 2026-10-02 to 2026-10-12 a candidate whose
#' W can respond to the covariates (not "direct") was preferred (user
#' decisions 2026-10-02, 2026-10-05). Returns the winner's row and the tied
#' rows.
pick_candidate <- function(table, excluded) {
  ok <- !table$candidate %in% excluded
  best <- min(table$rmspe_validation[ok])
  tied <- which(ok & table$rmspe_validation <= best * (1 + selection_tie_tolerance))
  preferred <- tied[table$v_selection[tied] == "direct"]
  list(winner = if (length(preferred)) preferred[1L] else tied[1L], tied = tied)
}

#' genoud check of a candidate's refit (every outcome of the arm)
#'
#' `rmspe_search` is the project's V search (`v_search_label()`; until
#' 2026-10-12 optimx "All" alone, column `rmspe_optimx_all`), `rmspe_genoud`
#' Synth's plain genoud search (`genoud_specification()`).
search_check <- function(arm, candidate, measure = "volume_index") {
  spec <- candidate_specification(arm, candidate, measure)
  if (spec$v_selection == "direct") {
    return(data.frame(arm = arm, candidate = candidate, outcome = spec$outcomes,
                      search = v_search_label(spec), rmspe_search = NA_real_, rmspe_genoud = NA_real_,
                      genoud_better_pct = NA_real_, weight_shift = NA_real_,
                      note = "direct weights: no V search, no check needed"))
  }
  panel <- load_panel(spec)
  g <- genoud_specification(spec)
  do.call(rbind, lapply(spec$outcomes, function(o) {
    kept <- fit_synth(panel, spec, outcome = o)
    gen <- tryCatch(fit_synth(panel, g, outcome = o), error = function(e) e)
    failed <- inherits(gen, "error")
    message(arm, " / ", candidate, " / ", o, ": ", v_search_label(spec), " ", signif(kept$rmspe_pre, 6),
            if (failed) " genoud failed" else paste0(", genoud ", signif(gen$rmspe_pre, 6)))
    data.frame(
      arm = arm, candidate = candidate, outcome = o,
      search = v_search_label(spec),
      rmspe_search = kept$rmspe_pre,
      rmspe_genoud = if (failed) NA_real_ else gen$rmspe_pre,
      # Positive: genoud fits better than the project's search (percent).
      genoud_better_pct = if (failed) NA_real_ else 100 * (kept$rmspe_pre / gen$rmspe_pre - 1),
      weight_shift = if (failed) NA_real_ else sum(abs(kept$weights$weight - gen$weights$weight)) / 2,
      note = if (failed) paste("genoud error:", conditionMessage(gen)) else ""
    )
  }))
}

#' Gaps of every candidate's training fit, one panel per arm; validation years
#' right of the dotted line
draw_selection_gaps <- function(paths, table) {
  x <- paths[paths$sample == "training" & paths$year < first_treated_year, ]
  arms_run <- unique(x$arm)
  old <- graphics::par(mfrow = c(1L, length(arms_run)), mar = c(4, 4, 3, 1), oma = c(0, 0, 2, 0))
  on.exit(graphics::par(old))
  for (a in arms_run) {
    g <- x[x$arm == a, ]
    cands <- unique(g$candidate)
    graphics::plot(NA, xlim = range(g$year), ylim = range(g$gap), xlab = "",
                   ylab = paste0("gap (", table$gap_unit[table$arm == a][1L], ")"),
                   main = paste(a, unique(g$outcome)), cex.main = 0.9)
    graphics::abline(h = 0, col = "grey60")
    graphics::abline(v = selection_cutoff - 0.5, lty = 3)
    for (i in seq_along(cands)) {
      y <- g[g$candidate == cands[i], ]
      sel <- table$selected[table$arm == a & table$candidate == cands[i]]
      graphics::lines(y$year, y$gap, lty = i, lwd = if (sel) 2.5 else 1.2)
    }
    labels <- vapply(cands, function(cn) {
      r <- table[table$arm == a & table$candidate == cn, ]
      sprintf("%s: validation RMSPE %.2f%s", cn, r$rmspe_validation, if (r$selected) " (selected)" else "")
    }, "")
    graphics::legend("bottomleft", legend = labels, lty = seq_along(cands),
                     lwd = ifelse(grepl("selected", labels), 2.5, 1.2), cex = 0.7, bg = "white")
  }
  graphics::mtext(sprintf("Fit to %d, validation %d-%d (right of the dotted line)",
                          selection_cutoff - 1L, selection_cutoff, first_treated_year - 1L),
                  outer = TRUE, cex = 0.8)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(setdiff(args, "rate"))) stop("The only argument is `rate`.", call. = FALSE)
  measure <- if ("rate" %in% args) "nominal_rate" else "volume_index"
  rel <- selection_rel(measure)
  dir <- file.path(scm_root, rel)
  assert_outputs_writable(rel)
  res <- lapply(names(selection_candidates), run_selection_arm, measure = measure)
  names(res) <- names(selection_candidates)
  bind <- function(part) {
    out <- do.call(rbind, lapply(res, `[[`, part))
    rownames(out) <- NULL
    out
  }
  table <- bind("table")
  assert_unique_keys(table, c("arm", "candidate"), "selection table")
  selection <- table[table$selected, c("arm", "outcome", "candidate", "rmspe_validation", "tie_break")]
  names(selection)[names(selection) == "candidate"] <- "selected"
  # Runner-up: the best candidate neither selected nor excluded as unreliable
  # (NA if there is none).
  runner_up <- lapply(selection$arm, function(a) {
    t <- table[table$arm == a & !table$selected & !table$excluded_unreliable, ]
    if (!nrow(t)) return(list(candidate = NA_character_, rmspe_validation = NA_real_))
    t[which.min(t$rmspe_validation), c("candidate", "rmspe_validation")]
  })
  selection$runner_up <- vapply(runner_up, function(r) r$candidate, "")
  selection$rmspe_validation_runner_up <- vapply(runner_up, function(r) r$rmspe_validation, numeric(1L))
  selection$excluded_unreliable <- vapply(selection$arm, function(a) {
    paste(table$candidate[table$arm == a & table$excluded_unreliable], collapse = ", ")
  }, "")
  selection$selection_rule <- sprintf(
    paste("smallest RMSPE over %d-%d of the fit to %d (Kaul et al. 2022, sec. 6); ties within",
          "relative %g broken in favour of a candidate with direct weights (no V search); a tied",
          "candidate whose genoud refit of the selection outcome beats the project's V search by",
          "more than relative %g is excluded as unreliably computed"),
    selection_cutoff, first_treated_year - 1L, selection_cutoff - 1L, selection_tie_tolerance,
    fit_equivalence_tolerance)
  checks <- bind("checks")

  write_csv_file(table, file.path(dir, "selection_table.csv"))
  write_csv_file(selection, file.path(dir, "selection.csv"))
  write_csv_file(bind("balance"), file.path(dir, "selection_balance.csv"))
  write_csv_file(bind("weights"), file.path(dir, "selection_weights.csv"))
  write_csv_file(bind("paths"), file.path(dir, "selection_paths.csv"))
  write_csv_file(checks, file.path(dir, "search_check.csv"))
  files <- file.path(dir, "Figures", paste0("selection_gaps", c(".png", ".pdf")))
  for (f in files) assert_writable_target(f)
  dir.create(file.path(dir, "Figures"), recursive = TRUE, showWarnings = FALSE)
  paths <- bind("paths")
  grDevices::png(files[1], width = 12, height = 4.8, units = "in", res = 200)
  tryCatch(draw_selection_gaps(paths, table), finally = grDevices::dev.off())
  grDevices::pdf(files[2], width = 12, height = 4.8)
  tryCatch(draw_selection_gaps(paths, table), finally = grDevices::dev.off())
  # Input manifest (MD5s) and sessionInfo() of this run.
  write_run_record(dir)
  print(table[c("arm", "candidate", "outcome_predictors_training", "rmspe_training",
                "rmspe_validation", "mean_gap_validation_pct", "rmspe_refit_pre",
                "mean_post_gap_refit_pct", "active_donors_refit", "selected")], digits = 4,
              row.names = FALSE)
  print(selection, digits = 4, row.names = FALSE)
  print(checks, digits = 4, row.names = FALSE)
}
