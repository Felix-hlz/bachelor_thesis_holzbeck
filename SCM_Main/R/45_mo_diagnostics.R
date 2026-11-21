# Diagnostics of the arm-2 multiple-outcome designs after Sun et al. (2025,
# §4.5): for the concatenated designs (21_ `multiout_singular_values()`), the
# shares of the squared singular values of the stacked, standardized
# pre-treatment matrix; for the concatenated and averaged designs with full
# checks (21_ `multiout_leave_one_out()`), the leave-one-outcome-out fit of their own
# objective and the fit of separate weights (Online Appendix Fig. E.1), as
# MSPE relative to uniform donor weights.
#
# Outputs (Output/[vintage_rev2005/]diagnostics/mo/): mo_singular_values.csv,
# mo_leave_one_out.csv and the run record.
# Run from the repository root: Rscript SCM_Main/R/45_mo_diagnostics.R

if (sys.nframe() == 0L) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  source_modules("01_specifications.R", "21_est_mult_outcomes.R")
  arm2 <- arm_specifications("new_assets_branch")
  # Each row of the outputs keyed by arm and design.
  by_design <- function(specs, f) {
    stack_rows(lapply(specs, function(spec) {
      cbind(arm = spec$arm, variant = spec$variant_id, f(load_panel(spec), spec))
    }))
  }
  concat <- Filter(function(s) identical(s$multiout$combine_method, "concat"), arm2)
  designs <- Filter(function(s) identical(s$estimator, "multiout") && identical(s$checks, "full") &&
                      s$multiout$combine_method %in% c("concat", "avg"), arm2)
  dir <- file.path(scm_root, output_rel("diagnostics", "mo"))
  write_csv_file(by_design(concat, multiout_singular_values), file.path(dir, "mo_singular_values.csv"))
  write_csv_file(by_design(designs, multiout_leave_one_out), file.path(dir, "mo_leave_one_out.csv"))
  write_run_record(dir)
}
