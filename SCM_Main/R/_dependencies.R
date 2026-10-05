# Package declarations for renv. This file is never sourced or run.
#
# renv finds a project's packages by scanning its R files for `library()` and
# `pkg::` calls. `00_setup.R` checks packages with `requireNamespace()` on a
# character vector, which that scan cannot see, and the scan skips folders
# excluded by .gitignore. Without this file, `renv::status()` reports these
# packages as unused and a later `renv::snapshot()` would drop them from
# renv.lock.
#
# Keep in sync with `required_packages` and `optional_packages` in 00_setup.R.

if (FALSE) {
  # Required (checked when 00_setup.R is sourced)
  library(Synth)
  library(augsynth)
  library(readxl)
  library(foreign)
  library(optimx)
  library(kernlab)

  # Optional (checked by the module that uses them)
  library(synthdid)
  library(LowRankQP)
  library(quadprog)
  library(haven)
  library(MSCMT)
  library(scinference)
}
