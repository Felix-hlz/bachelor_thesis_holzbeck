##########################################################################
# Donor-order sensitivity of the one-stage V designs (robustness report).
#
# Synth's V search (`v_selection = "one_stage"`, the `blocks` designs) can
# stop at different local solutions depending on the order of the donor
# columns: 10 of 16 `blocks3` placebo fits differed between the package's and
# the project's placebo routes (36_placebo_check.R, 2026-10-02). Abadie (2021,
# fn. 7) asks researchers to show that results are not overly sensitive to
# the choice of V. This script reruns West10's main fit and the full package
# placebo test (Synth::synth_placebos(), Synth::synth_mspe_test(), the route of
# run_headline.R and 30_inference.R) under `donor_order_count` random donor
# orders and reports the range of the results.
#
# Pre-specified (user decision 2026-10-02): a robustness report only. The
# headline stays the fit in the canonical order (ascending unit ids); there is
# no rule that switches estimators or picks the best order.
#
# Since 2026-10-12 (user decision, supervisor's advice) every fit here uses the
# multiple-start V search of the estimator (20_ `multistart_synth()`, placebos
# by `multistart_placebos()`), so the check shows how much order sensitivity
# remains after the restarts. The results with Synth's single search (until
# 2026-10-12) are in Git (commit b71b22c) and copied to
# SCM_Main/Archive/blocks3_single_start_2026-10-12/. `blocks3` is the arm-1
# complement since 2026-10-12, not the headline.
#
# Donor order: Synth::dataprep() mislabels the columns unless the control ids
# are ascending (README §9, pitfall 9), so the dataprep object is built in the
# canonical order and its donor columns (X0, Z0, Y0plot) are then permuted
# together, as Synth::synth_placebos() permutes columns when it swaps a
# donor into the treated slot. The data are unchanged; only the column order
# the optimizer sees differs. Order 0 is the canonical order: its main fit
# must reproduce the headline's fit.csv and weights.csv (check of this
# script); its placebo results are taken from the headline's saved
# inference/permutation_ratios.csv.
#
# Orders are drawn once with the specification's seed (`spec$seed`), so they
# are reproducible. Each order is saved as
# Output/<arm>/<variant>/inference/donor_order/order_<k>.rds, so the orders
# can run in separate processes; the summary is written once all exist.
# Each file also stores the inputs it was computed from (2026-10-07, external
# code review): a saved order is reused only if they are unchanged, otherwise
# it is recomputed. The draw depends only on the donor list and the seed, so a
# check of the donor order alone would reuse results after a change of the
# data, covariates or settings.
#
# Outputs (Output/<arm>/<variant>/inference/):
#   donor_order_check.csv     one row per outcome and order (0 = canonical):
#                             donor order, West10's pre-RMSPE, post gap,
#                             ratio, rank, p
#   donor_order_weights.csv   West10's donor weights per outcome and order
#   donor_order_placebos.csv  pre-RMSPE, post/pre ratio and mean post gap of
#                             every placebo per outcome and order
#   donor_order/order_<k>_<outcome>.rds per-order results; run record files
#
# Runtime: about 10 minutes per order for arm-1 `blocks3` with Synth's single
# search, about 1.5 hours with the multiple starts. Run from the
# repository root after run_headline.R and 30_inference.R, with the variant
# ids as arguments (default: `selected`; designs without a V search are
# skipped). `--orders=1,2` computes only those orders and does not write the
# summary; without `--orders`, missing orders are computed and the summary is
# written:
#   Rscript SCM_Main/R/38_donor_order_check.R
#   Rscript SCM_Main/R/38_donor_order_check.R gfcf_total:blocks3 --orders=1,2
##########################################################################

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "20_est_synth.R")) {
    source_module(f)
  }
}
if (!exists("fit_synth") || !exists("load_panel")) {
  stop("Source R/00_setup.R, 01_, 13_ and 20_est_synth.R before R/38_donor_order_check.R.",
       call. = FALSE)
}

# Number of random donor orders (pre-specified, user decision 2026-10-02).
donor_order_count <- 10L

#' The random donor orders of a specification (canonical order excluded)
donor_orders <- function(spec, canonical, k = donor_order_count) {
  with_seed(seed = spec$seed, {
    out <- list()
    while (length(out) < k) {
      p <- sample(canonical)
      if (!identical(p, canonical) && !any(vapply(out, identical, logical(1L), p))) {
        out[[length(out) + 1L]] <- p
      }
    }
    out
  })
}

#' Permute the donor columns of a dataprep object (X0, Z0, Y0plot together)
permute_donors <- function(dataprep, perm) {
  out <- dataprep
  for (m in c("X0", "Z0", "Y0plot")) out[[m]] <- dataprep[[m]][, perm, drop = FALSE]
  if (!identical(colnames(out$X0), colnames(out$Z0)) ||
      !identical(colnames(out$X0), colnames(out$Y0plot))) {
    stop("donor columns of X0, Z0 and Y0plot differ after permutation.", call. = FALSE)
  }
  out
}

#' West10's main fit and the package placebo test for one donor order
#'
#' `fit` is the canonical fit_synth() result; `order` the donor units in the
#' order to use. Returns the main-fit summary, weights and placebo table.
order_result <- function(fit, spec, order, run_placebos = TRUE) {
  dp0 <- fit$extra$dataprep_main
  ids <- colnames(dp0$X0)
  unit_of <- stats::setNames(fit$weights$unit, as.character(fit$extra$weights$unit_id))
  perm <- match(order, unit_of[ids])
  if (anyNA(perm) || anyDuplicated(perm)) stop("donor order does not match the fit's donors.", call. = FALSE)
  dp <- permute_donors(dp0, perm)
  args <- synth_arguments(spec, dp, spec$outcome_definition$variable)
  multistart <- v_multistart_of(spec)
  so <- with_seed(seed = spec$seed, quietly(multistart_synth(dp, args, multistart)))
  w <- stats::setNames(as.numeric(so$solution.w), unit_of[rownames(so$solution.w)])
  synthetic <- as.numeric(dp$Y0plot %*% so$solution.w)
  gap <- as.numeric(dp$Y1plot) - synthetic
  pre <- fit$path$period == "pre"
  post <- fit$path$period == "post"
  main <- data.frame(
    donor_order = paste(order, collapse = " "),
    rmspe_pre = rmspe(gap[pre]),
    # Pre-RMSPE of Synth's own two starts (NA without multiple starts).
    rmspe_pre_synth_starts = if (is.null(so$v_multistart)) NA_real_ else
      so$v_multistart$rmspe_pre[so$v_multistart$round == 0L],
    rmspe_post = rmspe(gap[post]),
    post_pre_ratio = rmspe(gap[post]) / rmspe(gap[pre]),
    mean_post_gap = mean(gap[post]),
    mean_post_gap_pct = mean(relative_gap_percent(gap[post], synthetic[post],
                                                  spec$outcome_definition$scale)),
    weight_shift_vs_canonical = sum(abs(w[fit$weights$unit] - fit$weights$weight)) / 2
  )
  placebos <- NULL
  if (run_placebos) {
    pl <- if (!is.null(multistart) && multistart$starts > 0) {
      multistart_placebos(so, dp, spec$treatment_year, args, multistart, spec$seed)
    } else {
      with_seed(seed = spec$seed, quietly(do.call(Synth::synth_placebos, c(
        list(synth.res = so, dataprep.res = dp, treatment_time = spec$treatment_year), args
      ))))
    }
    if (any(pl$failed)) {
      stop("placebo refit(s) failed for ", paste(pl$donor_names[pl$failed], collapse = ", "),
           call. = FALSE)
    }
    test <- Synth::synth_mspe_test(pl)
    ratios <- c(test$mspe_ratio_treated, test$mspe_ratios_placebos)
    main$ratio_rank <- sum(ratios >= test$mspe_ratio_treated)
    main$units <- length(ratios)
    main$p_value <- test$pvalue
    placebos <- data.frame(
      unit = pl$donor_names,
      rmspe_pre = sqrt(vapply(pl$placebos, function(x) x$pre_mspe, numeric(1L))),
      post_pre_ratio = sqrt(test$mspe_ratios_placebos),
      mean_post_gap = vapply(pl$placebos, function(x) mean(x$gap[pl$post_idx]), numeric(1L))
    )
  }
  list(main = main, weights = data.frame(unit = names(w), weight = unname(w)),
       placebos = placebos)
}

#' Canonical order (order 0): main fit recomputed and checked against the
#' headline outputs; placebo results from the saved permutation test
canonical_result <- function(fit, spec) {
  canonical <- fit$weights$unit
  r <- order_result(fit, spec, canonical, run_placebos = FALSE)
  dir <- file.path(scm_root, "Output", spec$output_dir)
  saved_fit <- utils::read.csv(file.path(dir, "fit.csv"))
  saved_fit <- saved_fit[saved_fit$outcome == fit$outcome, ]
  saved_w <- utils::read.csv(file.path(dir, "weights.csv"))
  saved_w <- saved_w[saved_w$outcome == fit$outcome, ]
  ratios <- utils::read.csv(file.path(dir, "inference", "permutation_ratios.csv"))
  ratios <- ratios[ratios$outcome == fit$outcome, ]
  test <- utils::read.csv(file.path(dir, "inference", "permutation_test.csv"))
  test <- test[test$outcome == fit$outcome, ]
  if (nrow(saved_fit) != 1L || nrow(test) != 1L ||
      abs(r$main$rmspe_pre - saved_fit$rmspe_pre) > 1e-9 * max(1, saved_fit$rmspe_pre) ||
      max(abs(r$weights$weight - saved_w$weight[match(r$weights$unit, saved_w$unit)])) > 1e-9) {
    stop(spec$output_dir, ": canonical order does not reproduce the headline fit.", call. = FALSE)
  }
  r$main$ratio_rank <- test$ratio_rank
  r$main$units <- test$units
  r$main$p_value <- test$p_value
  pl <- ratios[!ratios$is_treated, ]
  r$placebos <- data.frame(unit = pl$unit, rmspe_pre = pl$rmspe_pre,
                           post_pre_ratio = pl$post_pre_ratio, mean_post_gap = pl$mean_post_gap)
  r
}

#' Write the summary tables once every order of every outcome exists
#'
#' `results`: one list per outcome (named by outcome) of the per-order
#' results (named by order). All outcomes go into one file per table; until
#' 2026-10-21 each outcome was written separately to the same file names, so
#' a design with several outcomes kept only the last (static code review).
write_donor_order_summary <- function(spec, results) {
  bind <- function(part) {
    out <- do.call(rbind, lapply(names(results), function(o) {
      do.call(rbind, lapply(names(results[[o]]), function(k) {
        cbind(variant = spec$variant_id, outcome = o, order = as.integer(k),
              results[[o]][[k]][[part]])
      }))
    }))
    rownames(out) <- NULL
    out
  }
  rel <- file.path("Output", spec$output_dir, "inference")
  dir <- file.path(scm_root, rel)
  assert_outputs_writable(rel)
  main <- bind("main")
  write_csv_file(main, file.path(dir, "donor_order_check.csv"))
  write_csv_file(bind("weights"), file.path(dir, "donor_order_weights.csv"))
  write_csv_file(bind("placebos"), file.path(dir, "donor_order_placebos.csv"))
  write_run_record(dir)
  main
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- grep("^--orders=", args, value = TRUE)
  args <- setdiff(args, opt)
  requested <- if (length(opt)) {
    as.integer(strsplit(sub("^--orders=", "", opt[1L]), ",", fixed = TRUE)[[1L]])
  } else {
    seq_len(donor_order_count)
  }
  if (anyNA(requested) || any(!requested %in% seq_len(donor_order_count))) {
    stop("--orders must list integers between 1 and ", donor_order_count, ".", call. = FALSE)
  }
  targets <- run_targets(args)
  for (k in seq_len(nrow(targets))) {
    v <- targets$variant[k]
    arm <- targets$arm[k]
    spec <- variant_specification(arm, v)
    if (!identical(spec$v_selection, "one_stage")) {
      message(arm, " / ", v, ": skipped (v_selection \"", spec$v_selection,
              "\"; donor order cannot matter without a V search).")
      next
    }
    panel <- load_panel(spec)
    results <- list()
    for (o in spec$outcomes) {
      fit <- fit_synth(panel, spec, outcome = o)
      orders <- donor_orders(spec, fit$weights$unit)
      odir <- file.path(scm_root, "Output", spec$output_dir, "inference", "donor_order")
      file_of <- function(i) file.path(odir, sprintf("order_%02d_%s.rds", i, o))
      dp <- fit$extra$dataprep_main
      for (i in requested) {
        # What the order is computed from: data and predictors, Synth settings
        # and seed. A saved order is reused only if they are unchanged.
        inputs <- list(order = orders[[i]], seed = spec$seed,
                       dataprep = dp[c("X0", "X1", "Z0", "Z1", "Y0plot", "Y1plot")],
                       synth_args = synth_arguments(spec, dp, spec$outcome_definition$variable),
                       v_multistart = v_multistart_of(spec))
        if (file.exists(file_of(i)) && identical(readRDS(file_of(i))$inputs, inputs)) next
        t0 <- Sys.time()
        res <- order_result(fit, spec, orders[[i]])
        res$inputs <- inputs
        write_rds_file(res, file_of(i))
        message(sprintf("%s / %s / %s: order %d done in %.0f min (rank %d of %d, pre-RMSPE %.4f)",
                        arm, v, o, i, as.numeric(Sys.time() - t0, units = "mins"),
                        res$main$ratio_rank, res$main$units, res$main$rmspe_pre))
      }
      if (length(opt)) next
      results[[o]] <- c(list(`0` = canonical_result(fit, spec)),
                        stats::setNames(lapply(seq_len(donor_order_count), function(i) readRDS(file_of(i))),
                                        seq_len(donor_order_count)))
    }
    if (length(opt)) next
    main <- write_donor_order_summary(spec, results)
    print(main[c("outcome", "order", "rmspe_pre", "mean_post_gap_pct", "post_pre_ratio", "ratio_rank",
                 "units", "p_value", "weight_shift_vs_canonical")], digits = 5, row.names = FALSE)
  }
}
