# Balance and low-rank diagnostics of the arm-2 multiple-outcome designs
# (README §3, §4), from 21_'s `fit_multiout()` and `multiout_diagnostics()`:
#   - balance: one row per design and fitted series (the weights do not
#     depend on the reported outcome);
#   - for the concatenated designs, Sun et al.'s (2025, §4.5) low-rank
#     diagnostic (shares of the squared singular values of the stacked,
#     standardized pre-treatment matrix) and each series' held-out fit
#     (Online Appendix Fig. E.1), as MSPE relative to uniform donor weights;
#   - for the de-meaned concatenated designs (explanatory, not one of Sun et
#     al.'s checks): the share of the common component (the cross-unit mean
#     per year of the de-meaned, standardized series) in each series, and per
#     pair of series the correlations of the common and of the unit-specific
#     components (Sun et al. eq. 4).
#
# Outputs (Output/[vintage_rev2005/]diagnostics/mo/): mo_balance.csv,
# mo_singular_values.csv, mo_held_out.csv, mo_common_components.csv,
# mo_series_pairs.csv and the run record.
# Run from the repository root: Rscript SCM_Main/R/45_mo_diagnostics.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "21_est_mult_outcomes.R")) {
    source_module(f)
  }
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
  run <- data.frame(combine_method = spec$multiout$combine_method,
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

#' Diagnostics of every arm-2 multiple-outcome design
run_mo_diagnostics <- function() {
  specs <- Filter(function(s) s$estimator == "multiout", arm_specifications("new_assets_branch"))
  res <- lapply(specs, mo_variant_diagnostics)
  bind <- function(name) {
    x <- do.call(rbind, lapply(res, `[[`, name))
    rownames(x) <- NULL
    x
  }
  list(balance = bind("balance"), singular_values = bind("singular_values"),
       held_out = bind("held_out"), common_components = bind("common_components"),
       series_pairs = bind("series_pairs"))
}

if (sys.nframe() == 0L) {
  rel <- output_rel("diagnostics", "mo")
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
