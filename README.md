# The Effect of German Reunification on Investment in Western Germany: A Synthetic Control Analysis

*Bachelor thesis, working title.*

This repository contains the code and documentation for a bachelor thesis on the causal effect of German reunification on investment in West Germany. The effect is estimated with the Synthetic Control Method (SCM), following Abadie, Diamond and Hainmueller (2015, "ADH"), with GDP replaced by investment outcomes.

> What causal effect did German reunification have on investment in West Germany?

**Status:** data preparation is complete (scripts `00`–`16` in `SCM_Main/R/`). The classic SCM estimator (`20_est_synth.R`) fits the headline and two design alternatives; optimizer and holdout diagnostics exist (`33_`, `34_`). The headline and three further designs run with placebos, leave-one-out and ADH permutation inference (`run_headline.R`, `30_`); the other robustness variants are fitted once for a robustness table (`run_robustness.R`). Conformal inference, the multiple-outcome estimator and the thesis figures are in progress.

## Repository structure

```text
Bachelor_Thesis_Holzbeck/
├── SCM_Main/                          Main analysis (see SCM_Main/README.md)
│   ├── R/                             Numbered pipeline scripts
│   ├── Data/
│   │   ├── Raw/                       Source files (local only, not in Git)
│   │   ├── External/                  Third-party replication data (local only)
│   │   └── Prepared/                  Prepared SCM panels and helper tables
│   ├── Output/                        Generated diagnostics
│   └── README.md                      Design, specification plan and data inputs
├── SOURCES.md                         Catalogue of all data sources
├── renv.lock                          Recorded R package versions
├── renv/, .Rprofile                   renv project setup
└── Bachelor_Thesis_Holzbeck.Rproj
```

[`SCM_Main/README.md`](SCM_Main/README.md) documents the research design (treated unit, donor pools, outcomes, pre- and post-periods), the specification plan, the data inputs and open decisions.

## Data preparation pipeline

| Script | Role |
|---|---|
| `00_setup.R` | Paths, input registry, packages, seed and helper functions |
| `01_specifications.R` | Baseline specifications and variant registry |
| `10_data_treated.R` | West10 treated series from the StaLa BW deliveries (real and nominal) |
| `11_data_donors.R` | Donor series from OECD SNA93 and STAN |
| `12_data_covariates.R` | ADH (2015) covariates and the Tian et al. (2026) OECD extract |
| `13_build_panel.R` | Builds all prepared panels in `SCM_Main/Data/Prepared/` |
| `14_seam_diagnosis.R` | Diagnostic: StaLa vs VGRdL Revision 2005 at the 1990/91 seam |
| `15_shock_countries.R` | Donors with a systemic banking crisis (Laeven–Valencia) |
| `16_trade_exposure.R` | Donor trade exposure to West Germany (CEPII TRADHIST) |

Scripts `10`–`12` only define functions. Scripts `13`–`16` write outputs. `13_build_panel.R` needs the outputs of `15` and `16`, so run those first from the repository root:

```powershell
Rscript SCM_Main/R/15_shock_countries.R
Rscript SCM_Main/R/16_trade_exposure.R
Rscript SCM_Main/R/13_build_panel.R
Rscript SCM_Main/R/14_seam_diagnosis.R
```

## Estimation

| Script | Role |
|---|---|
| `run_headline.R` | **Start here.** The headline of both arms step by step: specification, panel, `dataprep()`/`synth()`, path and fit, ADH Tables 1–2, in-time and in-space placebos, leave-one-out; writes `SCM_Main/Output/<arm>/baseline/` (about 6 minutes). With variant ids as arguments it runs the other fully treated designs the same way (`two_avg`, `spill_trade`, `rate`; `SCM_Main/Output/<arm>/<variant>/`) |
| `run_robustness.R` | Main fit of every registered variant (robustness checks fitted once, no placebos) with the headline's placebo range for comparison; applies the Japan rule; writes `SCM_Main/Output/summary/` (about 2 minutes) |
| `20_est_synth.R` | Classic synthetic control (`Synth`), adapted from the ADH (2015) replication code: `fit_synth()` for any treated unit and donor set, with V by ADH cross-validation or one-stage fit |
| `30_inference.R` | ADH permutation inference (post/pre RMSPE ratio, p-value over all units) from the saved placebo paths of `run_headline.R`, for Synth's default fit and the attainable optimum, for every fully treated variant; tables and figures in `SCM_Main/Output/<arm>/<variant>/inference/` (seconds) |
| `33_optimizer_check.R` | Diagnostic: Synth's default optimizer vs the attainable optimum (headline) or the best fit of stronger Synth searches (two-average design), all arm-1 runs; about an hour |
| `34_holdout_check.R` | Diagnostic: headline and two-average design fitted to 1984, evaluated on 1985–1988 |

`20_est_synth.R` reads the prepared panels and writes nothing. Run on its own, it fits the headline and the two design alternatives of both arms and prints the results. The first treated year is 1989 (pre-period to 1988); see `SCM_Main/README.md` §2 for the designs.

```powershell
Rscript SCM_Main/run_headline.R baseline two_avg spill_trade rate
Rscript SCM_Main/R/30_inference.R
Rscript SCM_Main/run_robustness.R
Rscript SCM_Main/R/20_est_synth.R
Rscript SCM_Main/R/33_optimizer_check.R
Rscript SCM_Main/R/34_holdout_check.R
```

## Data availability

The raw data are **not** included in this repository because of their size (about 1.7 GB, including a 1.1 GB CEPII file) and because several providers restrict redistribution. [`SOURCES.md`](SOURCES.md) records each source: provider, release, variables, years, units, geography and the expected local path. To rerun the pipeline, place the source files at the paths listed in `SOURCES.md` and in the input registry in `SCM_Main/R/00_setup.R`.

The estimation scripts (`run_headline.R`, `run_robustness.R`, `20_`, `30_`, `33_`, `34_`) need only the prepared panels in `SCM_Main/Data/Prepared/`, which are in the repository; the raw files are needed only to rebuild the panels and helper tables (`13_`–`16_`). A script that needs a missing raw file stops with "Missing input" and writes nothing.

The prepared panels in `SCM_Main/Data/Prepared/` are included. Estimation can therefore start from them without rebuilding the raw data.

## Reproducibility

- R packages are managed with `renv`. Run `renv::restore()` to install the versions recorded in `renv.lock`.
- renv's sandbox of the R system library is disabled in `.Rprofile` (`RENV_CONFIG_SANDBOX_ENABLED = "FALSE"`; user decision 2026-10-07). The system library holds only R's own base and recommended packages, so the packages the project sees are unchanged. The sandbox's startup lock had made new R processes wait for up to 93 minutes while a long run held it.
- Raw source files are treated as read-only. Derived data are written only to `SCM_Main/Data/Prepared/` and `SCM_Main/Output/`.
- Nominal, real, index and GDP-share variables are named and documented separately.

## Earlier analysis

An earlier exploratory implementation (`Main/`, `R/`, `Code/`, `docs/`) was removed from the current branch on 2026-09-27. Its last state is preserved in the Git tag [`legacy-analysis-2026-09`](../../tree/legacy-analysis-2026-09).
