# Estimator selection by a pre-treatment holdout: the
# "second-order" SCM estimator of Kaul, Klößner, Pfeifer and Schieler (2022).
# each candidate (01_ `selection_candidates`: arm 1 `full_path` and
# `blocks1`-`blocks3`, arm 2 `full_path` and `blocks1`) is fitted with the
# first treated year moved to 1984 (01_ `training_specification()`), so every
# window ends in 1983, and predicts West10's own outcome over 1984-1988 (arm
# 2: the total). The smallest validation RMSPE wins; candidates within 1% are
# tied, and the tie goes to direct weights (mainly because it doesn't suffer
# from numeric instability), then to the first listed. Every
# candidate is refitted on the whole pre-period; the selected one is the
# headline, the runner-up the arm-1 complement. The validation years were also
# used in model development, so this is selection evidence, not an untouched
# test.
#
# Outputs (Output/[vintage_rev2005/]selection/): selection_table.csv (one row
# per arm and candidate), selection.csv (selected candidate and runner-up),
# selection_fits.rds (the refits, read by run_robustness.R) and the run
# record. Run from the repository root:
#   Rscript SCM_Main/R/35_estimator_selection.R

if (sys.nframe() == 0L) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_modules("01_specifications.R", "20_est_synth.R")
}

#' Training and refit of every candidate of one arm on its selection outcome
run_selection_arm <- function(arm) {
  outcome <- selection_outcome[[arm]]
  rows <- saved <- list()
  for (candidate in selection_candidates[[arm]]) {
    full <- variant_specification(arm, candidate)
    train <- training_specification(full)
    tr <- fit_synth(load_panel(train), train, outcome = outcome)
    rf <- fit_synth(load_panel(full), full, outcome = outcome)
    # The refit is the candidate's main fit on the whole pre-period, saved with
    # its specification for run_robustness.R (without the large dataprep and
    # Synth objects).
    saved[[candidate]] <- list(
      arm = arm, candidate = candidate, outcome = outcome, specification = full,
      fit = c(rf[c("outcome", "weights", "path", "rmspe_pre", "rmspe_post")],
              list(extra = rf$extra[c("rmspe_ratio", "post_mean_gap", "post_mean_relative_gap_percent")])))
    held <- tr$path$year %in% validation_years
    rows[[candidate]] <- data.frame(
      arm = arm, candidate = candidate, v_selection = full$v_selection,
      fit_years_training = format_year_set(train$fit_years),
      rmspe_training = tr$rmspe_pre,
      rmspe_validation = rmspe(tr$path$gap[held]),
      mean_gap_validation = mean(tr$path$gap[held]),
      rmspe_refit_pre = rf$rmspe_pre
    )
    message(sprintf("%s / %s: training %.3f, validation %.3f, refit %.3f", arm, candidate,
                    tr$rmspe_pre, rows[[candidate]]$rmspe_validation, rf$rmspe_pre))
  }
  table <- stack_rows(rows)
  # Tie rule: candidates within `selection_tie_tolerance` (relative) of the
  # smallest validation RMSPE are tied; among them a candidate with direct
  # weights (no V search, W unique) is preferred, then the first listed.
  tied <- which(table$rmspe_validation <= min(table$rmspe_validation) * (1 + selection_tie_tolerance))
  preferred <- tied[table$v_selection[tied] == "direct"]
  winner <- if (length(preferred)) preferred[1L] else tied[1L]
  table$tied_with_best <- seq_len(nrow(table)) %in% tied
  table$selected <- seq_len(nrow(table)) == winner
  rest <- table[-winner, ]
  list(table = table, fits = unname(saved),
       selection = data.frame(arm = arm, selected = table$candidate[winner],
                              runner_up = rest$candidate[which.min(rest$rmspe_validation)]))
}

if (sys.nframe() == 0L) {
  dir <- file.path(scm_root, selection_rel())
  res <- lapply(names(selection_candidates), run_selection_arm)
  table <- stack_rows(lapply(res, `[[`, "table"))
  selection <- stack_rows(lapply(res, `[[`, "selection"))
  write_csv_file(table, file.path(dir, "selection_table.csv"))
  write_csv_file(selection, file.path(dir, "selection.csv"))
  write_rds_file(unlist(lapply(res, `[[`, "fits"), recursive = FALSE),
                 file.path(dir, "selection_fits.rds"))
  write_run_record(dir)
  print(table, digits = 4, row.names = FALSE)
}
