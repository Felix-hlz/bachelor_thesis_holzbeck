# Low-rank diagnostics of the concatenated arm-2 multiple-outcome designs
# (README §3, §4; 21_ `multiout_diagnostics()`): Sun et al.'s (2025, §4.5)
# shares of the squared singular values of the stacked, standardized
# pre-treatment matrix, and each series' held-out fit (Online Appendix
# Fig. E.1), as MSPE relative to uniform donor weights.
#
# Outputs (Output/[vintage_rev2005/]diagnostics/mo/): mo_singular_values.csv,
# mo_held_out.csv and the run record.
# Run from the repository root: Rscript SCM_Main/R/45_mo_diagnostics.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R", "11_data_donors.R",
              "12_data_covariates.R", "13_build_panel.R", "21_est_mult_outcomes.R")) {
    source_module(f)
  }
}

if (sys.nframe() == 0L) {
  specs <- Filter(function(s) identical(s$multiout$combine_method, "concat"),
                  arm_specifications("new_assets_branch"))
  res <- lapply(specs, function(spec) {
    d <- multiout_diagnostics(load_panel(spec), spec)
    key <- data.frame(arm = spec$arm, variant = spec$variant_id)
    list(singular_values = cbind(key, d$singular_values), held_out = cbind(key, d$held_out))
  })
  bind <- function(name) {
    x <- do.call(rbind, lapply(res, `[[`, name))
    rownames(x) <- NULL
    x
  }
  dir <- file.path(scm_root, output_rel("diagnostics", "mo"))
  write_csv_file(bind("singular_values"), file.path(dir, "mo_singular_values.csv"))
  write_csv_file(bind("held_out"), file.path(dir, "mo_held_out.csv"))
  write_run_record(dir)
  message("Written to ", output_rel("diagnostics", "mo"))
}
