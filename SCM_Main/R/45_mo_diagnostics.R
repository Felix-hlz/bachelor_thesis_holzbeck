# Balance and low-rank diagnostics of the multiple-outcome runs (user request
# 2026-10-08; README §3, §4).
#
# 21_est_mult_outcomes.R computes a balance table per multiple-outcome variant
# (`fit_multiout()$extra$balance`, the analogue of Tian et al.'s Table 2) and
# Sun et al.'s (2025, §4.5) low-rank diagnostics (`multiout_diagnostics()`),
# but prints them only in script mode. This script writes them for every
# multiple-outcome variant with status "ready" or "reference", both arms:
#   - balance: the weights do not depend on the reported outcome, so there is
#     one table per variant, one row per fitted series: matching years,
#     treated, synthetic and unweighted donor means, SD over the donors, and
#     pre-treatment RMSPE of the synthetic control and of the donor mean
#     (de-meaned if the variant is);
#   - diagnostics, as in 21_ only for concatenated variants (`mo_avg`,
#     `mo_avg_1970` and `mo_combined` fit the series of a concatenated
#     variant): the share of the squared singular values of the stacked,
#     standardized pre-treatment matrix, and each series' held-out fit. The
#     held-out fit uses the concatenated weights of the other series and,
#     since 2026-10-08, also the combined weights with nu = 0.5, as in Sun et
#     al.'s Online Appendix Fig. E.1. Both are read, as Sun et al. read them,
#     as MSPE relative to uniform donor weights;
#   - since 2026-10-08 (user request to document the shared structure
#     precisely; explanatory, not one of Sun et al.'s checks; wording in
#     terms of factors, user correction the same day), for the de-meaned
#     concatenated variants: each series split along Sun et al.'s factor
#     model (eq. 4: component phi_i' mu_tk, loadings phi_i, factors mu_tk).
#       * Common component: the cross-unit mean per year of the de-meaned,
#         standardized series. It estimates the factors weighted by the
#         average loading (plus averaged noise). Any weights summing to one
#         balance it (Sun et al. eq. 3), so it does not inform the weights.
#       * Unit-specific component: each unit's deviation from it, i.e. the
#         factors weighted by the unit's loading minus the average loading
#         (plus noise). This is what the weights must reproduce.
#     Reported per series: the share of the common component in the
#     variation. Per pair of series: the correlation of their common
#     components, of their unit-specific components (all units and years),
#     and the mean within-unit correlation over the years. Correlated common
#     components mean that factors move both series. Uncorrelated
#     unit-specific components are consistent with loadings that are not
#     shared across the series, but also with factor paths that differ by
#     series, or with noise. Sun et al.'s held-out check tests the shared
#     loadings directly.
#
# Outputs (Output/diagnostics/mo/; with SCM_COVARIATES=adh under
# Output/covariates_adh/, 01_ `output_rel()`):
#   mo_balance.csv          one row per arm, variant and fitted series
#   mo_singular_values.csv  one row per arm, concatenated variant and component
#   mo_held_out.csv         one row per arm, concatenated variant and series:
#                           pre-treatment RMSPE in SDs over the donors under
#                           the series' own weights, the other series'
#                           concatenated and combined (nu = 0.5) weights and
#                           uniform weights; MSPE relative to uniform weights
#   mo_common_components.csv  one row per arm, de-meaned concatenated
#                           variant and series: share of the common component
#   mo_series_pairs.csv     one row per arm, de-meaned concatenated variant
#                           and pair of series: correlations of the common
#                           and of the unit-specific components
#   input_manifest.csv, session_info.txt   run record
# Reads the prepared panels only. Run from the repository root:
#   Rscript SCM_Main/R/45_mo_diagnostics.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "21_est_mult_outcomes.R")) {
    source_module(f)
  }
}
if (!exists("fit_multiout") || !exists("multiout_diagnostics")) {
  stop("Source R/00_setup.R, 01_, 13_ and 21_ before R/45_mo_diagnostics.R.", call. = FALSE)
}

#' Common and unit-specific components of the fitted series (header)
factor_components <- function(panel, spec) {
  units <- c(spec$treated_unit, spec$donors)
  series <- c(spec$multiout$fitted_outcomes, spec$multiout$auxiliary_outcomes)
  Z <- lapply(multiout_centre(multiout_series(panel, spec, series, units), spec$multiout$fixedeff),
              function(Y) Y / stats::sd(Y[-1L, ]))
  m <- lapply(Z, colMeans)
  D <- Map(function(z, mm) sweep(z, 2L, mm), Z, m)
  shares <- data.frame(series = series,
                       share_common_component = mapply(function(z, d) 1 - sum(d^2) / sum(z^2), Z, D))
  pairs <- lapply(utils::combn(series, 2L, simplify = FALSE), function(p) {
    if (!identical(colnames(Z[[p[1L]]]), colnames(Z[[p[2L]]]))) return(NULL)
    within <- vapply(seq_along(units), function(i) stats::cor(D[[p[1L]]][i, ], D[[p[2L]]][i, ]),
                     numeric(1L))
    data.frame(series_1 = p[1L], series_2 = p[2L],
               cor_common_components = stats::cor(m[[p[1L]]], m[[p[2L]]]),
               cor_unit_components = stats::cor(as.numeric(D[[p[1L]]]), as.numeric(D[[p[2L]]])),
               mean_within_unit_cor = mean(within))
  })
  rownames(shares) <- NULL
  list(shares = shares, pairs = do.call(rbind, pairs))
}

#' Balance table and, for a concatenated variant, the low-rank diagnostics
mo_variant_diagnostics <- function(spec) {
  panel <- load_panel(spec)
  fit <- fit_multiout(panel, spec, outcome = spec$outcomes[1L])
  key <- data.frame(arm = spec$arm, variant = spec$variant_id)
  run <- data.frame(section = spec$section, status = spec$status,
                    combine_method = spec$multiout$combine_method,
                    fixedeff = spec$multiout$fixedeff, donors = length(spec$donors),
                    fit_years = format_year_set(spec$fit_years),
                    nu = if (is.null(fit$extra$nu)) NA_real_ else fit$extra$nu,
                    nu_package = if (is.null(fit$extra$nu_package)) NA_real_ else fit$extra$nu_package)
  out <- list(balance = cbind(key, run, fit$extra$balance))
  if (spec$multiout$combine_method == "concat") {
    d <- multiout_diagnostics(panel, spec)
    out$singular_values <- cbind(key, d$singular_values)
    out$held_out <- cbind(key, d$held_out)
    if (isTRUE(spec$multiout$fixedeff)) {
      cs <- factor_components(panel, spec)
      out$common_components <- cbind(key, cs$shares)
      out$series_pairs <- cbind(key, cs$pairs)
    }
  }
  out
}

#' Diagnostics of every multiple-outcome variant of both arms
run_mo_diagnostics <- function() {
  specs <- unlist(lapply(names(arms), function(arm) {
    Filter(function(s) s$estimator == "multiout",
           arm_specifications(arm, statuses = c("ready", "reference")))
  }), recursive = FALSE)
  res <- lapply(specs, mo_variant_diagnostics)
  bind <- function(name) {
    x <- do.call(rbind, lapply(res, `[[`, name))
    rownames(x) <- NULL
    x
  }
  out <- list(balance = bind("balance"), singular_values = bind("singular_values"),
              held_out = bind("held_out"), common_components = bind("common_components"),
              series_pairs = bind("series_pairs"))
  assert_unique_keys(out$balance, c("arm", "variant", "series"), "MO balance")
  assert_unique_keys(out$singular_values, c("arm", "variant", "component"), "MO singular values")
  assert_unique_keys(out$held_out, c("arm", "variant", "series"), "MO held-out fit")
  assert_unique_keys(out$common_components, c("arm", "variant", "series"), "MO common components")
  assert_unique_keys(out$series_pairs, c("arm", "variant", "series_1", "series_2"), "MO series pairs")
  out
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "mo")
  assert_outputs_writable(rel)
  res <- run_mo_diagnostics()
  dir <- file.path(scm_root, rel)
  write_csv_file(res$balance, file.path(dir, "mo_balance.csv"))
  write_csv_file(res$singular_values, file.path(dir, "mo_singular_values.csv"))
  write_csv_file(res$held_out, file.path(dir, "mo_held_out.csv"))
  write_csv_file(res$common_components, file.path(dir, "mo_common_components.csv"))
  write_csv_file(res$series_pairs, file.path(dir, "mo_series_pairs.csv"))
  write_run_record(dir)
  print(res$balance[c("arm", "variant", "series", "fitted_as", "years", "treated_mean",
                      "synthetic_mean", "rmspe_pre", "rmspe_pre_sd", "rmspe_pre_donor_mean")],
        digits = 3, row.names = FALSE)
  sv <- res$singular_values[res$singular_values$component <= 3L, ]
  print(stats::reshape(sv[c("arm", "variant", "component", "cumulative_share")],
                       idvar = c("arm", "variant"), timevar = "component", direction = "wide"),
        digits = 3, row.names = FALSE)
  print(res$held_out[c("arm", "variant", "series", "rmspe_pre_sd_own_weights", "rmspe_pre_sd_held_out",
                       "rmspe_pre_sd_uniform", "mspe_held_out_vs_uniform",
                       "mspe_held_out_combined05_vs_uniform")], digits = 3, row.names = FALSE)
  print(res$common_components, digits = 3, row.names = FALSE)
  print(res$series_pairs, digits = 3, row.names = FALSE)
  message("Written to ", rel)
}
