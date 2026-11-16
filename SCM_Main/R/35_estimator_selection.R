# Estimator selection by a pre-treatment holdout (README §2.0): the
# "second-order" SCM estimator of Kaul, Klößner, Pfeifer and Schieler (2022,
# §6). Each candidate (01_ `selection_candidates`: arm 1 `full_path` and
# `blocks1`-`blocks3`, arm 2 `full_path` and `blocks1`) is fitted with the
# first treated year moved to 1984 (`training_specification()`), so every
# window ends in 1983, and predicts West10's own outcome over 1984-1988 (arm
# 2: the total). The smallest validation RMSPE wins; candidates within 1% are
# tied, and the tie goes to direct weights, then to the first listed. Every
# candidate is refitted on the whole pre-period; the selected one is the
# headline, the runner-up the arm-1 complement. The validation years were also
# used in model development, so this is selection evidence, not an untouched
# test.
#
# Outputs (Output/[vintage_rev2005/]selection/): selection_table.csv (one row
# per arm and candidate), selection.csv (selected candidate and runner-up),
# selection_balance.csv, selection_weights.csv, selection_paths.csv,
# selection_fits.rds (the refits, read by run_robustness.R) and the run
# record. About 10 minutes per `blocks` fit. Run from the repository root:
#   Rscript SCM_Main/R/35_estimator_selection.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}

#' A candidate's specification with every window ending before the cutoff
training_specification <- function(spec, cutoff = selection_cutoff) {
  s <- complete_specification(modifyList(spec, list(treatment_year = cutoff)))
  s$variant_id <- paste0(spec$variant_id, "_train", cutoff - 1L)
  s$run_type <- "selection_training"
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
    # fitting the same design again (`selection_fit()`).
    saved[[candidate]] <- list(arm = arm, candidate = candidate, outcome = outcome,
                               specification = full, fit = lean_fit(rf))
    held <- tr$path$year %in% validation_years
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
#' listed.
#' Returns the winner's row and the tied rows.
pick_candidate <- function(table) {
  best <- min(table$rmspe_validation)
  tied <- which(table$rmspe_validation <= best * (1 + selection_tie_tolerance))
  preferred <- tied[table$v_selection[tied] == "direct"]
  list(winner = if (length(preferred)) preferred[1L] else tied[1L], tied = tied)
}

if (sys.nframe() == 0L) {
  if (length(commandArgs(trailingOnly = TRUE))) stop("This script takes no arguments.", call. = FALSE)
  rel <- selection_rel()
  dir <- file.path(scm_root, rel)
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
  # Input manifest (MD5s) and sessionInfo() of this run.
  write_run_record(dir)
  print(table[c("arm", "candidate", "outcome_predictors_training", "rmspe_training",
                "rmspe_validation", "mean_gap_validation_pct", "rmspe_refit_pre",
                "mean_post_gap_refit_pct", "active_donors_refit", "selected")], digits = 4,
              row.names = FALSE)
  print(selection, digits = 4, row.names = FALSE)
}
