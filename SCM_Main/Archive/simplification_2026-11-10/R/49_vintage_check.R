# Vintage check of the treated series (user request 2026-11-04: "Add the
# vintage check to the pipeline"; README §4, "Vintage check (49_)").
#
# Question: do the headline estimates depend on the statistical vintage of the
# West10 series? The headline uses the StaLa BW delivery (ESVG 1995 before
# Revision 2005, fixed 1995 prices). VGRdL Revision 2005 publishes West10 new
# fixed assets (Neue Anlagen) as chain-linked volumes, as one vintage across
# 1990/91 (r3b1 BS2006 for 1970-1991, r1b3 BS2010 from 1991, with an overlap
# year). In current prices the two vintages agree closely until 2000 (14_,
# README §6); they differ in how volumes are measured.
#
# 1. Revision-2005 West10 real series (new fixed assets; k = 1 total,
#    2 agriculture, 3 producing industry, 4 services): the ten Laender of
#    r3b1 16.k (volume index, 1991 = 100) chained with previous-year nominal
#    weights (r3b1 15.k) for 1970-1991; from 1992 the growth of the published
#    "alte Bundeslaender ohne Berlin" index of r1b3 6.k. Checks: the same
#    chaining over the eleven western Laender reproduces the published
#    former-territory index (r3b1), and over the ten old Laender the published
#    West10 index (r1b3, 1992-2002).
# 2. Arm 1 (GFCF): Revision 2005 has no West10 GFCF before 1991 (SOURCES.md),
#    so the arm-1 series is StaLa GFCF moved to the Revision-2005 volume path
#    of new fixed assets: GFCF_t x r_t, with r_t the Revision-2005 / StaLa
#    ratio of real new fixed assets (1991 = 1). Reported check: the nominal
#    GFCF / new-assets ratio of the two vintages, 1991-2002.
# 3. Refits of the headline `full_path` of each arm (direct weights, exact):
#    once on the current panel (StaLa) and once on the same panel with West10's
#    outcome replaced by the Revision-2005 log index (own 1976-1978 mean);
#    donors, covariates, windows and estimator unchanged. Per fit: weights,
#    path, pre- and post-RMSPE, mean gaps 1989-2002, 1989-2000 (before the
#    2001 revision) and 1995-2002; in-space placebos (Synth::synth_placebos(),
#    West10 among the placebo donors, as in run_headline.R) and West10's rank
#    of the post/pre RMSPE ratio; the selection holdout (35_
#    training_specification(): fit to 1983, RMSPE 1984-1988, backdated gap
#    1989-2002); leave-one-out over the donors with weight above
#    `inference$relevant_weight`.
# 4. OECD comparison: the OECD's own German series against both vintages, for
#    the same territory and years: SNA93 Table 1 DEU P51/V (arm 1's source;
#    1970-1990 are OECD estimates, status "E") against the former territory
#    (1971-1990) and Germany (1992-2002); STAN08BIS DEU GFCK by branch (arm 2's
#    source) against Germany's new fixed assets (1992-2002); and STAN's nominal
#    DEU levels against Revision 2005's (reported, not required).
#
# Checks (stop on failure, before anything is written): the chain
# validations; the StaLa levels read from the raw files rebuild each panel's
# West10 outcome; the substituted panel differs from the current one only in
# West10's outcome; the StaLa refit reproduces the saved headline (fit.csv,
# weights.csv, inference/permutation_ratios.csv, the leave-one-out runs in
# paths.csv) and the holdout (Output/diagnostics/backdate/backdate_fits.csv).
#
# Outputs (Output/diagnostics/vintage/; with SCM_COVARIATES=adh under
# Output/covariates_adh/):
#   vintage_series.csv      outcome, year: West10 under both vintages (levels,
#                           log index 1976-1978 = 0, difference)
#   vintage_fits.csv        one row per arm, outcome and vintage: fit, mean
#                           gaps, rank and p of the permutation test, holdout,
#                           leave-one-out range
#   vintage_weights.csv, vintage_paths.csv, vintage_ratios.csv (post/pre RMSPE
#                           ratio of every unit), vintage_loo.csv
#   vintage_oecd_series.csv, vintage_oecd_comparison.csv
#   vintage_checks.csv      every check with its value, tolerance and role
#   input_manifest.csv, session_info.txt
# Run from the repository root after run_headline.R and 30_inference.R for the
# `full_path` runs and after 48_backdate.R (about two minutes):
#   Rscript SCM_Main/R/49_vintage_check.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "14_seam_diagnosis.R",
              "20_est_synth.R", "35_estimator_selection.R")) {
    source_module(f)
  }
}
if (!exists("read_vgrdl_post_block") || !exists("read_stan_donors") || !exists("fit_synth") ||
    !exists("training_specification") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 10_, 11_, 13_, 14_, 20_ and 35_ before R/49_vintage_check.R.",
       call. = FALSE)
}
# The check compares the default (StaLa) runs with Revision 2005; the full
# Revision-2005 run (SCM_TREATED_VINTAGE=rev2005, since later on 2026-11-04)
# has its own outputs under Output/vintage_rev2005/.
if (!identical(treated_vintage, "stala")) {
  stop("R/49_vintage_check.R belongs to the default run; run it without SCM_TREATED_VINTAGE.",
       call. = FALSE)
}

vintage_arms <- c("gfcf_total", "new_assets_branch")
vintage_design <- "full_path"
vintage_names <- c("stala", "rev2005")
vintage_window <- arms$gfcf_total$start_year:post_end_year
# Anchor of the arm-1 vintage ratio. Any year gives the same log index, since
# the index is normalized to its own 1976-1978 mean.
vintage_link_year <- 1991L
gap_windows <- list(`1989_2002` = first_treated_year:post_end_year,
                    `1989_2000` = first_treated_year:2000L,
                    `1995_2002` = 1995L:post_end_year)
holdout_years <- selection_cutoff:(first_treated_year - 1L)
chain_tolerance_pp <- 1e-3        # as in the earlier real seam check (2026-09-26)
reproduction_tolerance <- 1e-9    # relative, as in 48_

# ---------------------------------------------------------------------------
# 1. West10 under both vintages
# ---------------------------------------------------------------------------

#' Chain-linked aggregate of component volume indices with previous-year
#' nominal weights (annual overlap, Laspeyres). Rows are consecutive years;
#' returns the aggregate index with the first year = 1.
chain_volumes <- function(volume, nominal) {
  n <- nrow(volume)
  if (n < 2L || !identical(dim(volume), dim(nominal)) || anyNA(volume) || anyNA(nominal) ||
      any(volume <= 0) || any(nominal <= 0)) {
    stop("chain_volumes(): invalid input.", call. = FALSE)
  }
  link <- rowSums(nominal[-n, , drop = FALSE] * volume[-1L, , drop = FALSE] /
                    volume[-n, , drop = FALSE]) / rowSums(nominal[-n, , drop = FALSE])
  cumprod(c(1, link))
}

#' Annual log growth in percentage points, named by the year it grows into
log_growth <- function(x, years) {
  stats::setNames(100 * diff(log(as.numeric(x))), years[-1L])
}

check_row <- function(check, outcome, value, tolerance, role) {
  data.frame(check = check, outcome = outcome, value = value, tolerance = tolerance, role = role,
             pass = if (is.na(tolerance)) NA else value <= tolerance)
}

#' Revision-2005 West10 real new fixed assets, 1970-2002 (volume index,
#' 1991 = 100), with the two chain validations
build_rev2005_west10 <- function(table, outcome, branch_text) {
  r3b1 <- input_file("vgrdl_rev2005_r3b1")
  r1b3 <- input_file("vgrdl_rev2005_r1b3")
  sheet <- c(hist_nominal = paste0("15.", table), hist_volume = paste0("16.", table),
             post_nominal = paste0("2.", table), post_volume = paste0("6.", table))
  nominal_text <- c("Neue Anlagen in jeweiligen Preisen", "Mill. Euro", branch_text)
  volume_text <- c("Neue Anlagen (preisbereinigt, verkettet)", branch_text)
  check_vgrdl_meta(r3b1, sheet[["hist_nominal"]], nominal_text)
  check_vgrdl_meta(r3b1, sheet[["hist_volume"]], volume_text)
  check_vgrdl_meta(r1b3, sheet[["post_nominal"]], nominal_text)
  check_vgrdl_meta(r1b3, sheet[["post_volume"]], volume_text)
  if (!grepl("Index (1991 = 100)", read_cells(r3b1, sheet[["hist_volume"]], "A27:A27")[[1L]], fixed = TRUE) ||
      !grepl("Index (2000 = 100)", read_cells(r1b3, sheet[["post_volume"]], "A23:A23")[[1L]], fixed = TRUE)) {
    stop("VGRdL ", sheet[["hist_volume"]], " / ", sheet[["post_volume"]],
         ": the index block is not where expected.", call. = FALSE)
  }
  hist_n <- read_vgrdl_historical_block(sheet[["hist_nominal"]], 6:27, 1970:1991)
  hist_x <- read_vgrdl_historical_block(sheet[["hist_volume"]], 28:49, 1970:1991)
  post_n <- read_vgrdl_post_block(sheet[["post_nominal"]], 6:23, 1991:2008)
  post_x <- read_vgrdl_post_block(sheet[["post_volume"]], 24:41, 1991:2008)

  # Validation against the office's own chained aggregates.
  territory <- chain_volumes(hist_x[, 1:11], hist_n[, 1:11])
  check_territory <- max(abs(log_growth(territory, 1970:1991) -
                               log_growth(hist_x[, "former_territory"], 1970:1991)))
  post_years <- as.character(1991:post_end_year)
  west10_post <- chain_volumes(post_x[post_years, vgrdl_post_west10],
                               post_n[post_years, vgrdl_post_west10])
  check_west10 <- max(abs(log_growth(west10_post, 1991:post_end_year) -
                            log_growth(post_x[post_years, "west10"], 1991:post_end_year)))
  checks <- rbind(
    check_row("rev2005_chain_eleven_laender_vs_former_territory_pp", outcome, check_territory,
              chain_tolerance_pp, "stop"),
    check_row("rev2005_chain_ten_laender_vs_published_west10_pp", outcome, check_west10,
              chain_tolerance_pp, "stop")
  )
  if (any(!checks$pass)) {
    stop("Revision-2005 chaining (", outcome, ") does not reproduce the published aggregates: ",
         paste(sprintf("%s %.2g pp", checks$check, checks$value), collapse = "; "), call. = FALSE)
  }

  west10_hist <- chain_volumes(hist_x[, vgrdl_hist_west10], hist_n[, vgrdl_hist_west10])
  index <- c(100 * west10_hist / west10_hist[length(west10_hist)],
             100 * post_x[as.character(1992:post_end_year), "west10"] / post_x["1991", "west10"])
  series <- data.frame(
    outcome = outcome, year = vintage_window, rev2005 = unname(index),
    rev2005_source = ifelse(vintage_window <= 1991L,
                            paste0("r3b1 ", sheet[["hist_volume"]], ", ten Laender chained with ",
                                   sheet[["hist_nominal"]], " weights"),
                            paste0("r1b3 ", sheet[["post_volume"]], ", published West10 growth"))
  )
  list(series = series, checks = checks)
}

#' West10 under both vintages for the five outcomes, with log indices over
#' `normalization` and the arm-1 GFCF series on the Revision-2005 path
vintage_series <- function(normalization) {
  stala <- build_stala_series("real")
  stala_value <- function(o) {
    x <- stala[stala$outcome == o, ]
    x <- x[order(x$year), ]
    if (!identical(as.integer(x$year), vintage_window)) {
      stop("StaLa ", o, " does not cover ", format_year_set(vintage_window), ".", call. = FALSE)
    }
    x[[stala_value_column[["real"]]]]
  }
  rev <- lapply(seq_len(nrow(seam_outcomes)), function(i) {
    build_rev2005_west10(seam_outcomes$table[i], seam_outcomes$outcome[i], seam_outcomes$branch_text[i])
  })
  rev_series <- do.call(rbind, lapply(rev, `[[`, "series"))
  checks <- do.call(rbind, lapply(rev, `[[`, "checks"))

  rows <- lapply(seam_outcomes$outcome, function(o) {
    data.frame(outcome = o, year = vintage_window, stala = stala_value(o),
               stala_unit = "million EUR, constant 1995 prices",
               rev2005 = rev_series$rev2005[rev_series$outcome == o],
               rev2005_unit = "chain-linked volume index, 1991 = 100",
               rev2005_source = rev_series$rev2005_source[rev_series$outcome == o])
  })
  # Arm 1: StaLa GFCF moved to the Revision-2005 volume path of new fixed assets.
  na <- rows[[match("new_assets_total", seam_outcomes$outcome)]]
  ratio <- na$rev2005 / na$stala
  ratio <- ratio / ratio[vintage_window == vintage_link_year]
  gfcf <- stala_value("gfcf_total")
  rows[["gfcf_total"]] <- data.frame(
    outcome = "gfcf_total", year = vintage_window, stala = gfcf,
    stala_unit = "million EUR, constant 1995 prices", rev2005 = gfcf * ratio,
    rev2005_unit = paste0("million EUR: StaLa GFCF x Revision-2005 / StaLa ratio of real new ",
                          "fixed assets (", vintage_link_year, " = 1)"),
    rev2005_source = "StaLa GFCF; ratio from r3b1 16.1/15.1 and r1b3 6.1 against StaLa new fixed assets"
  )
  series <- do.call(rbind, rows)
  rownames(series) <- NULL
  for (v in vintage_names) {
    series[[paste0(v, "_log_index")]] <- unlist(lapply(split(series, series$outcome)[unique(series$outcome)],
      function(x) log_index(normalize_index(x[[v]], x$year, normalization))))
  }
  series$rev2005_minus_stala_log_points <- series$rev2005_log_index - series$stala_log_index
  assert_unique_keys(series, c("outcome", "year"), "vintage series")
  if (anyNA(series[c("stala", "rev2005")]) || any(series$stala <= 0) || any(series$rev2005 <= 0)) {
    stop("Vintage series: missing or non-positive values.", call. = FALSE)
  }

  # Reported support of the arm-1 series: the nominal GFCF / new-assets ratio
  # agrees across the two vintages (StaLa against r1b3 tables 1. and 2.1).
  r1b3 <- input_file("vgrdl_rev2005_r1b3")
  check_vgrdl_meta(r1b3, "1.", c("Bruttoanlageinvestitionen in jeweiligen Preisen", "Mill. Euro"))
  years <- as.character(1991:post_end_year)
  rev_ratio <- read_vgrdl_post_block("1.", 6:23, 1991:2008)[years, "west10"] /
    read_vgrdl_post_block("2.1", 6:23, 1991:2008)[years, "west10"]
  nominal <- build_stala_series("nominal")
  stala_nominal <- function(o) {
    x <- nominal[nominal$outcome == o & nominal$year %in% 1991:post_end_year, ]
    x[[stala_value_column[["nominal"]]]][order(x$year)]
  }
  stala_ratio <- stala_nominal("gfcf_total") / stala_nominal("new_assets_total")
  ratio_gap <- abs(100 * log(rev_ratio / stala_ratio))
  checks <- rbind(checks,
    check_row("nominal_gfcf_new_assets_ratio_rev2005_vs_stala_1991_log_points", "gfcf_total",
              ratio_gap[1L], NA_real_, "report"),
    check_row("nominal_gfcf_new_assets_ratio_rev2005_vs_stala_1992_2002_max_log_points", "gfcf_total",
              max(ratio_gap[-1L]), NA_real_, "report"))
  list(series = series, checks = checks)
}

#' The panel with West10's outcome replaced by the log index of the `level`
#' column of `series` (normalized over the specification's window); every
#' other cell unchanged
west10_substituted_panel <- function(panel, spec, series, level) {
  variable <- spec$outcome_definition$variable
  out <- panel
  for (o in spec$outcomes) {
    rows <- which(out$outcome == o & out$unit == spec$treated_unit & !is.na(out[[variable]]))
    s <- series[series$outcome == o, ]
    value <- s[[level]][match(out$year[rows], s$year)]
    if (!length(rows) || anyNA(value)) {
      stop(spec$variant_id, " [", o, "]: no ", level, " value for every panel year.", call. = FALSE)
    }
    out[[variable]][rows] <- log_index(normalize_index(value, out$year[rows], spec$normalization_years))
  }
  changed <- out$outcome %in% spec$outcomes & out$unit == spec$treated_unit
  other <- setdiff(names(panel), variable)
  if (!identical(out[other], panel[other]) ||
      !identical(out[[variable]][!changed], panel[[variable]][!changed])) {
    stop(spec$variant_id, ": the substitution changed more than West10's outcome.", call. = FALSE)
  }
  attr(out, "panel_id") <- attr(panel, "panel_id")
  attr(out, "panel_info") <- c(attr(panel, "panel_info"), list(treated_vintage = level))
  out
}

# ---------------------------------------------------------------------------
# 2. Refits
# ---------------------------------------------------------------------------

#' Post/pre RMSPE ratio of every unit: West10 from the fit, the donors from
#' Synth::synth_placebos() with the fit's arguments (as run_headline.R)
vintage_ratios <- function(fit, spec) {
  placebos <- with_seed(seed = spec$seed, quietly(do.call(Synth::synth_placebos, c(
    list(synth.res = fit$extra$synth_main, dataprep.res = fit$extra$dataprep_main,
         treatment_time = spec$treatment_year),
    fit$extra$synth_args
  ))))
  label <- paste0(spec$variant_id, " [", fit$outcome, "]")
  if (any(placebos$failed)) {
    stop(label, ": placebo refit(s) failed for ",
         paste(placebos$donor_names[placebos$failed], collapse = ", "), ".", call. = FALSE)
  }
  if (!identical(sort(placebos$donor_names), sort(spec$donors)) ||
      !identical(as.integer(placebos$time), fit$path$year) ||
      max(abs(placebos$treated$gap - fit$path$gap)) > 1e-10) {
    stop(label, ": package placebos do not match the fit.", call. = FALSE)
  }
  pre <- fit$path$period == "pre"
  post <- fit$path$period == "post"
  gaps <- c(list(fit$path$gap), lapply(placebos$placebos, `[[`, "gap"))
  out <- data.frame(unit = c(spec$treated_unit, placebos$donor_names),
                    rmspe_pre = vapply(gaps, function(g) rmspe(g[pre]), numeric(1L)),
                    rmspe_post = vapply(gaps, function(g) rmspe(g[post]), numeric(1L)))
  out$post_pre_ratio <- out$rmspe_post / out$rmspe_pre
  out
}

mean_gap <- function(path, years) mean(path$gap[path$year %in% years])

#' Headline fit of one arm and outcome on `panel`, with placebos, holdout and
#' leave-one-out
vintage_fit <- function(panel, spec, outcome, vintage) {
  f <- fit_synth(panel, spec, outcome = outcome)
  ratios <- vintage_ratios(f, spec)
  west10 <- ratios$post_pre_ratio[ratios$unit == spec$treated_unit]
  rank <- sum(ratios$post_pre_ratio >= west10)   # ties against West10, as Synth::synth_mspe_test()
  h <- fit_synth(panel, training_specification(spec), outcome = outcome)
  hold <- h$path$year %in% holdout_years
  relevant <- f$weights$unit[f$weights$weight > spec$inference$relevant_weight]
  loo <- do.call(rbind, lapply(relevant, function(d) {
    l <- fit_synth(panel, without_donors(spec, d), outcome = outcome)
    data.frame(excluded = d, weight = f$weights$weight[f$weights$unit == d],
               rmspe_pre = l$rmspe_pre, mean_gap_1989_2002 = mean_gap(l$path, gap_windows$`1989_2002`))
  }))
  key <- data.frame(arm = spec$arm, outcome = outcome, vintage = vintage)
  post <- f$path$period == "post"
  gaps <- vapply(gap_windows, function(y) mean_gap(f$path, y), numeric(1L))
  fit_row <- cbind(key, data.frame(
    fit_years = format_year_set(spec$fit_years), donors = length(spec$donors),
    rmspe_pre = f$rmspe_pre, rmspe_post = f$rmspe_post, post_pre_ratio = west10,
    ratio_rank = rank, units = nrow(ratios), p_value = rank / nrow(ratios),
    mean_gap_1989_2002 = gaps[["1989_2002"]],
    mean_gap_1989_2002_pct = mean(relative_gap_percent(f$path$gap[post], f$path$synthetic[post],
                                                       spec$outcome_definition$scale)),
    mean_gap_1989_2000 = gaps[["1989_2000"]], mean_gap_1995_2002 = gaps[["1995_2002"]],
    holdout_fit_years = format_year_set(h$path$year[h$path$period == "pre"]),
    holdout_rmspe_training = h$rmspe_pre, holdout_rmspe_validation = rmspe(h$path$gap[hold]),
    holdout_mean_gap = mean(h$path$gap[hold]),
    backdated_mean_gap_1989_2002 = mean_gap(h$path, gap_windows$`1989_2002`),
    loo_runs = nrow(loo), loo_min_gap = min(loo$mean_gap_1989_2002),
    loo_max_gap = max(loo$mean_gap_1989_2002),
    weights_above_relevant = paste(sprintf("%s %.3f", relevant, f$weights$weight[match(relevant, f$weights$unit)]),
                                   collapse = ", ")
  ))
  list(fit = fit_row, weights = cbind(key, f$weights), paths = cbind(key, f$path[c("year", "treated", "synthetic", "gap", "period")]),
       ratios = cbind(key, ratios), loo = cbind(key, loo))
}

#' The StaLa refit reproduces the saved headline run and the backdated fit
check_reproduction <- function(res, spec, outcome) {
  dir <- file.path(scm_root, "Output", spec$output_dir)
  read <- function(...) {
    path <- file.path(dir, ...)
    if (!file.exists(path)) stop("Missing ", path, "; run run_headline.R and 30_inference.R.", call. = FALSE)
    utils::read.csv(path)
  }
  rel <- function(a, b) abs(a - b) / max(1, abs(b))
  fit <- read("fit.csv"); fit <- fit[fit$outcome == outcome, ]
  w <- read("weights.csv"); w <- w[w$outcome == outcome, ]
  r <- read("inference", "permutation_ratios.csv"); r <- r[r$outcome == outcome, ]
  p <- read("paths.csv"); p <- p[p$outcome == outcome & p$run == "leave_one_out", ]
  b <- utils::read.csv(file.path(scm_root, output_rel("diagnostics", "backdate", "backdate_fits.csv")))
  b <- b[b$arm == spec$arm & b$design == vintage_design & b$outcome == outcome, ]
  if (nrow(fit) != 1L || nrow(b) != 1L || b$treatment_year != selection_cutoff) {
    stop(spec$arm, " [", outcome, "]: saved fit or backdate row not unique, or the backdate year is not ",
         selection_cutoff, "; rerun 48_backdate.R.", call. = FALSE)
  }
  x <- res$fit
  loo_saved <- vapply(res$loo$excluded, function(d) {
    y <- p[p$excluded == d & p$period == "post", ]
    if (nrow(y) != length(gap_windows$`1989_2002`)) NA_real_ else mean(y$gap)
  }, numeric(1L))
  values <- c(
    fit_rmspe_pre = rel(x$rmspe_pre, fit$rmspe_pre),
    fit_mean_post_gap = rel(x$mean_gap_1989_2002, fit$mean_post_gap),
    weights = max(abs(res$weights$weight[match(w$unit, res$weights$unit)] - w$weight)),
    permutation_ratios = max(abs(res$ratios$post_pre_ratio[match(r$unit, res$ratios$unit)] - r$post_pre_ratio) /
                               pmax(1, abs(r$post_pre_ratio))),
    permutation_rank = abs(x$ratio_rank - r$ratio_rank[r$is_treated]),
    leave_one_out = if (anyNA(loo_saved) || length(setdiff(unique(p$excluded), res$loo$excluded))) Inf
                    else max(abs(res$loo$mean_gap_1989_2002 - loo_saved) / pmax(1, abs(loo_saved))),
    holdout_rmspe_training = rel(x$holdout_rmspe_training, b$rmspe_pre),
    holdout_rmspe_validation = rel(x$holdout_rmspe_validation, b$rmspe_placebo),
    holdout_mean_gap = rel(x$holdout_mean_gap, b$mean_gap_placebo),
    backdated_mean_gap = rel(x$backdated_mean_gap_1989_2002, b$mean_gap_post)
  )
  if (anyNA(values)) values[is.na(values)] <- Inf
  out <- check_row(paste0("stala_refit_reproduces_saved_", names(values)), outcome, unname(values),
                   reproduction_tolerance, "stop")
  if (any(!out$pass)) {
    stop(spec$arm, " [", outcome, "]: the StaLa refit does not reproduce the saved outputs (",
         paste(out$check[!out$pass], collapse = ", "), "). Rerun run_headline.R, 30_inference.R and ",
         "48_backdate.R first.", call. = FALSE)
  }
  out
}

# ---------------------------------------------------------------------------
# 3. OECD comparison
# ---------------------------------------------------------------------------

#' One StaLa column: the former territory of a historical sheet (column M,
#' 1970-1990) or Germany of a post-1991 sheet (column R, 1991-2002), real
read_stala_column <- function(block, sheet) {
  if (block == "historical") {
    file <- input_file("stala_invest_real_1970_1990")
    header <- unlist(read_cells(file, sheet, "A3:M3"))
    ok <- identical(unname(normalize_historical_label(header)),
                    normalize_historical_label(expected_historical_labels))
    meta <- unlist(read_cells(file, sheet, "A1:B1"))
    x <- read_cells(file, sheet, "A7:M27")
    years <- 1970:1990
    column <- 13L
  } else {
    file <- input_file("stala_invest_1991_2002")
    header <- unlist(read_cells(file, sheet, "A3:R3"))
    ok <- length(header) == 18L && grepl("Deutschland", header[18L])
    meta <- unlist(read_cells(file, sheet, "A1:B5"))
    x <- read_cells(file, sheet, "A6:R17")
    years <- 1991:post_end_year
    column <- 18L
  }
  if (!ok || !any(grepl(stala_price_marker[["real"]], meta)) ||
      !identical(as.integer(x[[1L]]), years)) {
    stop("StaLa sheet ", sheet, ": unexpected layout for the ", block, " column.", call. = FALSE)
  }
  stats::setNames(numeric_matrix(x[column], paste("StaLa sheet", sheet))[, 1L], years)
}

#' Growth of `a` minus growth of `b` (pp a year) over the years grown into
growth_comparison <- function(comparison, outcome, series_a, series_b, a, b, years) {
  d <- log_growth(a, as.integer(names(a)))[as.character(years)] -
    log_growth(b, as.integer(names(b)))[as.character(years)]
  if (anyNA(d)) stop("OECD comparison ", comparison, " (", outcome, "): missing years.", call. = FALSE)
  data.frame(comparison = comparison, outcome = outcome, series = series_a, reference = series_b,
             period = format_year_set(years), years = length(years),
             mean_growth_difference_pp = mean(d), mean_abs_growth_difference_pp = mean(abs(d)),
             cumulative_log_points = sum(d))
}

oecd_germany_comparison <- function() {
  sna <- read_sna93_donors("P51", "V", donors = "DEU", years = vintage_window)
  raw <- utils::read.csv(input_file("oecd_sna93"), check.names = FALSE)
  status <- raw$OBS_STATUS[raw$LOCATION == "DEU" & raw$TRANSACT == "P51" & raw$MEASURE == "V"]
  status <- stats::setNames(status, raw$TIME_PERIOD[raw$LOCATION == "DEU" & raw$TRANSACT == "P51" &
                                                      raw$MEASURE == "V"])
  oecd <- stats::setNames(sna$value, sna$year)
  stala_territory <- read_stala_column("historical", "BAI")
  stala_germany <- read_stala_column("post", "2.")
  rev_territory <- read_vgrdl_historical_block("16.1", 28:49, 1970:1991)[, "former_territory"]
  rev_germany <- function(k, years = 1991:post_end_year) {
    read_vgrdl_post_block(paste0("6.", k), 24:41, 1991:2008)[as.character(years), "germany"]
  }
  pre <- 1971:1990
  post_all <- 1992:post_end_year
  post_2000 <- 1992:2000
  out <- list(
    growth_comparison("sna93_deu_p51", "gfcf_total", "StaLa former territory, GFCF (fixed 1995 prices)",
                      "OECD SNA93 DEU P51/V (status E)", stala_territory, oecd[as.character(1970:1990)], pre),
    growth_comparison("sna93_deu_p51", "gfcf_total",
                      "Revision 2005 former territory, new fixed assets (chain-linked)",
                      "OECD SNA93 DEU P51/V (status E)", rev_territory[as.character(1970:1990)],
                      oecd[as.character(1970:1990)], pre)
  )
  for (years in list(post_all, post_2000)) {
    out <- c(out, list(
      growth_comparison("sna93_deu_p51", "gfcf_total", "StaLa Germany, GFCF (fixed 1995 prices)",
                        "OECD SNA93 DEU P51/V", stala_germany, oecd[as.character(1991:post_end_year)], years),
      growth_comparison("sna93_deu_p51", "gfcf_total",
                        "Revision 2005 Germany, new fixed assets (chain-linked)", "OECD SNA93 DEU P51/V",
                        rev_germany(1L), oecd[as.character(1991:post_end_year)], years)
    ))
  }
  stan_k <- read_stan_donors("GFCK", donors = "DEU", years = 1991:post_end_year)
  stan_n <- read_stan_donors("GFCF", donors = "DEU", years = 1991:post_end_year)
  identity <- list()
  for (i in seq_len(nrow(seam_outcomes))) {
    o <- seam_outcomes$outcome[i]
    k <- seam_outcomes$table[i]
    s <- stan_k[stan_k$outcome == o, ]
    s <- stats::setNames(s$value[order(s$year)], sort(s$year))
    stala_sheet <- stala_outcome_catalog$post_sheet[stala_outcome_catalog$outcome == o]
    out <- c(out, list(
      growth_comparison("stan_deu_gfck", o, "StaLa Germany, new fixed assets (fixed 1995 prices)",
                        "OECD STAN08BIS DEU GFCK", read_stala_column("post", stala_sheet), s, post_all),
      growth_comparison("stan_deu_gfck", o, "Revision 2005 Germany, new fixed assets (chain-linked)",
                        "OECD STAN08BIS DEU GFCK", rev_germany(k), s, post_all)
    ))
    n <- stan_n[stan_n$outcome == o, ]
    rev_nominal <- read_vgrdl_post_block(paste0("2.", k), 6:23, 1991:2008)[as.character(sort(n$year)), "germany"]
    identity[[o]] <- check_row("stan_deu_nominal_vs_rev2005_germany_new_assets_max_rel", o,
                               max(abs(n$value[order(n$year)] / 1e6 / rev_nominal - 1)), NA_real_, "report")
  }
  # West10 itself: Revision 2005 against StaLa (the treated series' drift)
  w <- list(pre = 1971:1988, seam = 1991L, post = post_all, post_2000 = post_2000)
  series <- list(
    sna93 = data.frame(source = "OECD SNA93 Table 1", series = "DEU P51/V",
                       territory = "Germany (OECD; 1970-1990 estimates)",
                       outcome = "gfcf_total", year = as.integer(names(oecd)), value = unname(oecd),
                       unit = paste0("million EUR, constant prices, national base year ",
                                     unique(sna$base_year), " (measure V)"),
                       status = unname(status[names(oecd)])),
    stan = data.frame(source = "OECD STAN08BIS", series = "DEU GFCK", territory = "Germany",
                      outcome = stan_k$outcome, year = stan_k$year, value = stan_k$value,
                      unit = "EUR, volumes, reference year 2000 (GFCK)", status = "")
  )
  list(comparison = do.call(rbind, out), identity = do.call(rbind, identity),
       series = do.call(rbind, series), windows = w)
}

#' Drift of West10's Revision-2005 series against StaLa, by period
west10_drift <- function(series, windows) {
  do.call(rbind, lapply(unique(series$outcome), function(o) {
    s <- series[series$outcome == o, ]
    a <- stats::setNames(s$rev2005, s$year)
    b <- stats::setNames(s$stala, s$year)
    do.call(rbind, lapply(windows, function(y) {
      growth_comparison("west10_rev2005_vs_stala", o, "Revision 2005 West10", "StaLa West10", a, b, y)
    }))
  }))
}

# ---------------------------------------------------------------------------
# 4. Run
# ---------------------------------------------------------------------------

run_vintage_check <- function() {
  specs <- lapply(stats::setNames(vintage_arms, vintage_arms), variant_specification, variant = vintage_design)
  normalization <- unique(lapply(specs, `[[`, "normalization_years"))
  if (length(normalization) != 1L) stop("The two arms use different normalization years.", call. = FALSE)
  if (!all(vapply(specs, function(s) s$v_selection == "direct", logical(1L)))) {
    stop(vintage_design, " must use direct weights.", call. = FALSE)
  }
  vs <- vintage_series(normalization[[1L]])
  checks <- list(vs$checks)
  out <- list()
  for (arm in vintage_arms) {
    spec <- specs[[arm]]
    panel <- load_panel(spec)
    # The StaLa levels from the raw files rebuild the panel's West10 outcome.
    rebuilt <- west10_substituted_panel(panel, spec, vs$series, "stala")
    variable <- spec$outcome_definition$variable
    rebuild_error <- max(abs(rebuilt[[variable]] - panel[[variable]]), na.rm = TRUE)
    checks[[paste(arm, "rebuild")]] <- check_row("stala_levels_rebuild_panel_west10_log_index", arm,
                                                 rebuild_error, reproduction_tolerance, "stop")
    if (rebuild_error > reproduction_tolerance) {
      stop(arm, ": the StaLa levels do not rebuild the panel's West10 outcome (", signif(rebuild_error, 3),
           "); rebuild the panels (13_).", call. = FALSE)
    }
    panels <- list(stala = panel, rev2005 = west10_substituted_panel(panel, spec, vs$series, "rev2005"))
    for (o in spec$outcomes) {
      for (v in vintage_names) {
        res <- vintage_fit(panels[[v]], spec, o, v)
        if (v == "stala") checks[[paste(arm, o)]] <- check_reproduction(res, spec, o)
        out[[paste(arm, o, v)]] <- res
        message(sprintf(paste0("%s / %s / %-7s: pre-RMSPE %.2f, mean gap 1989-2002 %6.2f (1989-2000 %6.2f), ",
                               "rank %d of %d, holdout %.2f / %.2f"),
                        arm, o, v, res$fit$rmspe_pre, res$fit$mean_gap_1989_2002, res$fit$mean_gap_1989_2000,
                        res$fit$ratio_rank, res$fit$units, res$fit$holdout_rmspe_training,
                        res$fit$holdout_rmspe_validation))
      }
    }
  }
  oecd <- oecd_germany_comparison()
  bind <- function(k) {
    x <- do.call(rbind, lapply(out, `[[`, k))
    rownames(x) <- NULL
    x
  }
  res <- list(
    series = vs$series, fits = bind("fit"), weights = bind("weights"), paths = bind("paths"),
    ratios = bind("ratios"), loo = bind("loo"), oecd_series = oecd$series,
    oecd_comparison = rbind(oecd$comparison, west10_drift(vs$series, oecd$windows)),
    checks = do.call(rbind, c(checks, list(oecd$identity)))
  )
  rownames(res$checks) <- NULL
  assert_unique_keys(res$fits, c("arm", "outcome", "vintage"), "vintage fits")
  assert_unique_keys(res$weights, c("arm", "outcome", "vintage", "unit"), "vintage weights")
  assert_unique_keys(res$paths, c("arm", "outcome", "vintage", "year"), "vintage paths")
  assert_unique_keys(res$ratios, c("arm", "outcome", "vintage", "unit"), "vintage ratios")
  assert_unique_keys(res$loo, c("arm", "outcome", "vintage", "excluded"), "vintage leave-one-out")
  res
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "vintage")
  assert_outputs_writable(rel)
  dir <- file.path(scm_root, rel)
  res <- run_vintage_check()
  write_csv_file(res$series, file.path(dir, "vintage_series.csv"))
  write_csv_file(res$fits, file.path(dir, "vintage_fits.csv"))
  write_csv_file(res$weights, file.path(dir, "vintage_weights.csv"))
  write_csv_file(res$paths, file.path(dir, "vintage_paths.csv"))
  write_csv_file(res$ratios, file.path(dir, "vintage_ratios.csv"))
  write_csv_file(res$loo, file.path(dir, "vintage_loo.csv"))
  write_csv_file(res$oecd_series, file.path(dir, "vintage_oecd_series.csv"))
  write_csv_file(res$oecd_comparison, file.path(dir, "vintage_oecd_comparison.csv"))
  write_csv_file(res$checks, file.path(dir, "vintage_checks.csv"))
  write_run_record(dir)
  print(res$fits[c("arm", "outcome", "vintage", "rmspe_pre", "mean_gap_1989_2002", "mean_gap_1989_2000",
                   "ratio_rank", "units", "holdout_rmspe_validation", "loo_min_gap", "loo_max_gap")],
        digits = 3, row.names = FALSE)
  print(res$oecd_comparison[c("comparison", "outcome", "series", "period", "mean_growth_difference_pp",
                              "cumulative_log_points")], digits = 3, row.names = FALSE)
  message("Written to ", rel)
}
