# Package declarations for renv. This file is never sourced or run.
#
# renv finds a project's packages by scanning its R files for `library()` and
# `pkg::` calls. Some packages are used only indirectly (Synth's optimizers
# optimx, kernlab and rgenoud; quadprog behind scinference's solver) or only
# in third-party code in folders excluded by .gitignore. Without this file,
# `renv::status()` would report them as unused and a later `renv::snapshot()`
# would drop them from renv.lock.

if (FALSE) {
  # Estimators and their optimizers: Synth (classic SCM; GitHub j-hai/Synth
  # 1.2-0), augsynth (multiple outcomes), scinference (CWZ conformal
  # inference) and quadprog (its lsei_type 2 solver).
  library(Synth)
  library(augsynth)
  library(optimx)
  library(kernlab)
  library(rgenoud)
  library(scinference)
  library(quadprog)

  # Readers and figures: readxl (StaLa, VGRdL), foreign (ADH .dta), haven
  # (the Stata 13+ TRADHIST file) and ggplot2 (40_).
  library(readxl)
  library(foreign)
  library(haven)
  library(ggplot2)

  # Third-party replication code in External/ (gitignored, so the scan skips
  # it): ADH's rep_updated.r and Tian et al.'s Germany.R, used to check the
  # project's implementation against the authors'.
  library(gtools)
  library(xtable)
}
