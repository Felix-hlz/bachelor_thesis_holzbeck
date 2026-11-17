# Package declarations for renv. This file is never sourced or run.
#
# renv finds the packages the R files call (`pkg::`) and records their own
# dependencies too (implicit snapshot; e.g. Synth's optimizers optimx, kernlab
# and rgenoud, quadprog behind scinference). Only the packages of the
# third-party replication code in External/ (gitignored, so not scanned:
# ADH's rep_updated.r and Tian et al.'s Germany.R, used to check the
# project's implementation against the authors') are declared here.

if (FALSE) {
  library(gtools)
  library(xtable)
}
