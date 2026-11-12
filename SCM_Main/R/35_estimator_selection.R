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
#     the covariates, one-stage V: multiple starts and, separately, genoud,
#     the better V kept; 20_ `multistart_synth()`); arm 2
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
# Outputs (Output/selection/, 01_specifications.R `output_rel()`):
#   selection_table.csv     one row per arm and candidate: windows, training,
#                           validation and refit fit, post gap, donors,
#                           `tied_with_best`, `selected`, `tie_break`
#   selection.csv           one row per arm: the selected candidate (read by
#                           run_headline.R and 30_inference.R) and the
#                           runner-up
#   selection_balance.csv   covariate balance (treated, synthetic, population-
#                           weighted donor mean) of every training and refit
#   selection_weights.csv   donor weights of every training and refit
#   selection_paths.csv     treated, synthetic and gap by year of every fit
#   selection_fits.rds      every candidate's refit on the selection outcome,
#                           with its specification; read by run_robustness.R
#                           instead of fitting the same design again (since
#                           2026-11-10)
#   Figures/selection_gaps.{pdf,png}  training-fit gaps of all candidates
#   input_manifest.csv, session_info.txt  run record (write_run_record())
#
# The selection is made once per arm, on the volume index. Every robustness
# variant, the investment rate included, is built on the selected candidate
# (01_ `robustness_base()`). The runner-up is the arm-1 complement run (01_
# `complement_variant()`). Until 2026-11-10 the rate had a selection of its
# own (argument `rate`); removed (user decision).
#
# Runtime: about 10 minutes per `blocks` fit (multiple starts about 5.5,
# genoud about 5), two fits (training and refit) per candidate.
# Run from the repository root (after 13_build_panel.R):
#   Rscript SCM_Main/R/35_estimator_selection.R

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
  # covariate and loss window of every stage ends before the cutoff.
  used <- unlist(lapply(s$stages, function(st) {
    c(st$optimize_years, if (length(st$regular)) st$predictor_years,
      unlist(lapply(st$special, `[[`, 2L)))
  }))
  if (!length(used) && s$estimator == "synth") stop(s$variant_id, ": no stage windows.", call. = FALSE)
  if (any(used >= cutoff)) {
    stop(s$variant_id, ": a training window reaches the validation years (", cutoff, "+).",
         call. = FALSE)
  }
  s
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
run_selection_arm <- function(arm) {
  outcome <- selection_outcome[[arm]]
  validation_years <- seq.int(selection_cutoff, first_treated_year - 1L)
  rows <- balance <- weights <- paths <- saved <- list()
  for (candidate in candidates_of(arm)) {
    full <- variant_specification(arm, candidate)
    train <- training_specification(full)
    fits <- list(training = fit_synth(load_panel(train), train, outcome = outcome),
                 refit = fit_synth(load_panel(full), full, outcome = outcome))
    tr <- fits$training
    rf <- fits$refit
    # The refit is the candidate's main fit on the whole pre-period; it is
    # saved with its specification so that run_robustness.R reads it instead of
    # fitting the same design again (since 2026-11-10; `selection_fit()`).
    saved[[candidate]] <- list(arm = arm, candidate = candidate, outcome = outcome,
                               specification = full, fit = lean_fit(rf))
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
  pick <- pick_candidate(table)
  table$selected <- seq_len(nrow(table)) == pick$winner
  table$tie_break <- ifelse(table$selected & length(pick$tied) > 1L, paste0(
    "tie with ", paste(table$candidate[setdiff(pick$tied, pick$winner)], collapse = ", "),
    " (relative tolerance ", selection_tie_tolerance, "); ",
    if (table$v_selection[pick$winner] == "direct") {
      "candidate with direct weights (no V search) preferred"
    } else {
      "no tied candidate has direct weights, first listed taken"
    }), "")
  list(table = table, balance = bind(balance), weights = bind(weights), paths = bind(paths),
       fits = unname(saved))
}

#' The parts of a fit that run_robustness.R's `fit_record()` reads (no
#' dataprep or Synth objects, which are large and not needed there)
lean_fit <- function(fit) {
  keep <- c("outcome_path_optimum", "outcome_path_optimum_rmspe", "rmspe_ratio", "post_mean_gap",
            "post_mean_relative_gap_percent")
  list(outcome = fit$outcome, weights = fit$weights, path = fit$path, rmspe_pre = fit$rmspe_pre,
       rmspe_post = fit$rmspe_post, extra = fit$extra[intersect(keep, names(fit$extra))])
}

#' The tie rule: smallest validation RMSPE; candidates within
#' `selection_tie_tolerance` (relative) of it are tied; among them a candidate
#' with direct weights (no V search, W unique) is preferred, then the first
#' listed (user decision 2026-10-12, following the supervisor's advice).
#' Returns the winner's row and the tied rows.
pick_candidate <- function(table) {
  best <- min(table$rmspe_validation)
  tied <- which(table$rmspe_validation <= best * (1 + selection_tie_tolerance))
  preferred <- tied[table$v_selection[tied] == "direct"]
  list(winner = if (length(preferred)) preferred[1L] else tied[1L], tied = tied)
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
  if (length(commandArgs(trailingOnly = TRUE))) stop("This script takes no arguments.", call. = FALSE)
  rel <- selection_rel()
  dir <- file.path(scm_root, rel)
  assert_outputs_writable(rel)
  res <- lapply(names(selection_candidates), run_selection_arm)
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
  # Runner-up: the best candidate not selected.
  runner_up <- lapply(selection$arm, function(a) {
    t <- table[table$arm == a & !table$selected, ]
    t[which.min(t$rmspe_validation), c("candidate", "rmspe_validation")]
  })
  selection$runner_up <- vapply(runner_up, function(r) r$candidate, "")
  selection$rmspe_validation_runner_up <- vapply(runner_up, function(r) r$rmspe_validation, numeric(1L))
  selection$selection_rule <- sprintf(
    paste("smallest RMSPE over %d-%d of the fit to %d (Kaul et al. 2022, sec. 6); ties within",
          "relative %g broken in favour of a candidate with direct weights (no V search),",
          "then of the first listed"),
    selection_cutoff, first_treated_year - 1L, selection_cutoff - 1L, selection_tie_tolerance)

  write_csv_file(table, file.path(dir, "selection_table.csv"))
  write_csv_file(selection, file.path(dir, "selection.csv"))
  write_csv_file(bind("balance"), file.path(dir, "selection_balance.csv"))
  write_csv_file(bind("weights"), file.path(dir, "selection_weights.csv"))
  write_csv_file(bind("paths"), file.path(dir, "selection_paths.csv"))
  fits_file <- file.path(dir, "selection_fits.rds")
  assert_writable_target(fits_file)
  saveRDS(unlist(lapply(res, `[[`, "fits"), recursive = FALSE), fits_file)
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
}
