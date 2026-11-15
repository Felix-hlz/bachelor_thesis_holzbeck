# SCM_Main: how to reproduce the results

Code for the bachelor thesis on the effect of German reunification on
investment in West Germany (the ten old Länder excluding Berlin), estimated
with synthetic control methods. This page is the short guide. The full design,
the specification registry and the history of every decision are in
[`README.md`](README.md); the data sources are catalogued in
[`../SOURCES.md`](../SOURCES.md).

## Design in one paragraph

Two arms. **Arm 1** compares West Germany's total investment with total gross
fixed capital formation (GFCF) of 16 OECD countries. West Germany's series is
GFCF in the StaLa run and total new fixed assets (Neue Anlagen) in the
Revision-2005 run (see the next section), so the arm-1 vintage comparison
changes both the data vintage and the treated unit's investment concept.
**Arm 2** compares new fixed assets in total and in three branches
(agriculture, producing industry, services) with 8 OECD countries (STAN).
The outcome is a log volume index of investment, 100 × ln(I / 100) with each
unit's 1976–1978 mean of I = 100, so the gaps are in log points; the treatment
starts in 1989. For each arm, a pre-treatment holdout (fit to 1983,
predict 1984–1988; Kaul et al. 2022) selects the estimator among the full outcome
path (direct weights) and designs with one to three predictor blocks; the
selected design is the headline and every check is built on it. The
selection's runner-up in arm 1 gets its own full run as the complement.
Inference is the ADH permutation test, with conformal inference
(Chernozhukov, Wüthrich and Zhu 2021) as a supplement. Arm 2 is also estimated
with multiple-outcome synthetic control (`augsynth`).

## Two vintages of the West German series

| Run | Treated series | Post-period | Outputs |
|---|---|---|---|
| Revision 2005 (thesis main run) | VGRdL Revision 2005, chain-linked | 1989–2006 (tables also 1989–2002) | `Output/vintage_rev2005/` |
| StaLa (vintage robustness check; code default) | Statistisches Landesamt delivery, 1995 prices | 1989–2002 | `Output/` |

Donors, covariates, designs, selection and inference are the same in both runs.
In arm 1 the treated series differs in concept as well: StaLa GFCF in the StaLa
run, VGRdL total new fixed assets in the Revision-2005 run (`R/10_data_treated.R`,
`build_rev2005_series()`); the donors' GFCF is the same.

## Requirements

- R 4.4.3 with the package versions in `../renv.lock`: open the project
  (`Bachelor_Thesis_Holzbeck.Rproj`) and run `renv::restore()`. This installs
  the packages into a project library; packages installed elsewhere on the
  machine are neither used nor changed.
- Three packages come from GitHub, so the restore needs access to GitHub:
  `Synth` 1.2-0 (`j-hai/Synth`, commit `b3e2eaa`), `augsynth` and
  `scinference`. Synth must be 1.2-0, not the CRAN release 1.1-10: its
  `synth()` gives the same results, but only 1.2-0 has `synth_placebos()` and
  `synth_mspe_test()`, which run the permutation test. `R/00_setup.R` stops
  with a message if an older Synth is loaded. If `scinference` fails to
  install, see README §3 ("Installing `scinference`").
- For the full run: the input data in `Data/Raw/` and `Data/External/`
  (read-only; never changed by the code; not in the repository). Derived
  panels are written to `Data/Prepared/`.
- Without the raw data: nothing beyond the repository. The prepared files in
  `Data/Prepared/` are tracked, and `run_all.R --from-prepared` starts from
  them (next section).
- On Windows, clone into a short path or enable long paths
  (`git clone -c core.longpaths=true ...`): some archived output paths in the
  repository are up to 159 characters long.

## Run everything

From the repository root:

```bash
Rscript SCM_Main/run_all.R
```

This runs both vintages, StaLa first (the Revision-2005 run reuses two inputs
that the StaLa run prepares). One vintage only: `Rscript SCM_Main/run_all.R stala`
or `... rev2005` (run `stala` first at least once). Without the raw data:

```bash
Rscript SCM_Main/run_all.R --from-prepared
```

This skips the data steps that read `Data/Raw/` and `Data/External/` (`15_`,
`16_`, `18_`, `13_`) and the seam diagnosis of the StaLa series (`14_`; the
thesis outputs read its saved results in `Output/`), and runs every estimation
step from the tracked prepared files. It combines with a vintage, e.g.
`run_all.R --from-prepared rev2005`. The script stops at the first
failing step and writes the time of every step to `Output/run_all_times.csv`
and `Output/vintage_rev2005/run_all_times.csv`.

Run time on a laptop with 6 parallel workers (environment variable
`SCM_WORKERS`, default 6): 6 h 45 for both vintages (measured 2026-11-10);
about one hour less since the robustness table reuses the selection's fits
(not yet measured end to end). Every stochastic step uses the seed 2015
(`R/00_setup.R`).

The path figures show a grey band of ±1 SD of the pre-treatment gap around
the synthetic control (Born et al. 2019, Fig. 2). Set `sd_band <- FALSE` at
the top of `run_all.R` (or the environment variable `SCM_SD_BAND=FALSE` for
`R/40_outputs.R` alone) to draw them without it.

## Where the results are

- `<run>/thesis/`: every figure (`figures/`) and table (`tables/`, `.tex` and
  `.csv`) used in the thesis, with a preview `catalogue.pdf` (written by
  `R/40_outputs.R` from saved results only).
- `<run>/selection/`: the estimator selection (`selection_table.csv`,
  `selection.csv`).
- `<run>/gfcf_total/<design>/`, `<run>/new_assets_branch/<design>/`: each full
  run (weights, balance, paths, placebos, leave-one-out; `inference/` for the
  permutation tests).
- `<run>/summary/`: the robustness table of all variants.
- Every result folder holds its `specification.rds` and a run record
  (`input_manifest.csv` with input checksums, `session_info.txt`).

`<run>` is `Output/vintage_rev2005` or `Output`.

## Scripts in run order

| Step | Script |
|---|---|
| Data: shock countries, trade exposure, bond yields, panels | `R/15_`, `R/16_`, `R/18_`, `R/13_` (`R/10_`–`R/12_` hold the loaders) |
| Estimator selection | `R/35_estimator_selection.R` |
| Full runs and permutation tests | `run_headline.R`, `R/30_inference.R` |
| Seam diagnosis of the StaLa series (StaLa only) | `R/14_seam_diagnosis.R` |
| Conformal inference | `R/41_conformal_cwz.R` |
| Holdouts and multiple-outcome diagnostics | `R/42_`, `R/44_`, `R/45_` |
| Robustness table | `run_robustness.R` |
| Backdated fits | `R/48_` |
| Thesis figures and tables | `R/40_outputs.R` |

Shared code: `R/00_setup.R` (paths, packages, seed, helpers),
`R/01_specifications.R` (every design and variant), `R/20_est_synth.R`
(synthetic control with `Synth`), `R/21_est_mult_outcomes.R` (multiple outcomes
with `augsynth`). `Archive/` holds retired scripts and outputs and is not part
of the run.
