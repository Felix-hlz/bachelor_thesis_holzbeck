# SCM_Main: code documentation

How the code works, for reading it alongside the thesis. How to run it is in
the [root README](../README.md); the method and its reasons are in the thesis;
data sources, releases and units are in [`SOURCES.md`](../SOURCES.md).

## 1. Scripts

```
SCM_Main/
├── run_all.R              # the whole pipeline, one vintage or both, with step times
├── run_headline.R         # full runs: fit, weights, balance, in-time and in-space placebos, leave-one-out
├── run_robustness.R       # main fit of every registered design -> robustness table
├── R/
│   ├── 00_setup.R         # paths, raw-input registry, seed, assertions, writers, shared helpers
│   ├── 01_specifications.R # arms, base specification, variant registry
│   ├── 10_data_treated.R  # West10 series, StaLa and Revision 2005 (functions)
│   ├── 11_data_donors.R   # SNA93 and STAN donors (functions)
│   ├── 12_data_covariates.R # ADH covariates, interest rates, real GDP (functions)
│   ├── 13_build_panel.R   # prepared panels -> Data/Prepared/
│   ├── 14_seam_diagnosis.R # StaLa seam and concept drift -> Output/diagnostics/seam/
│   ├── 16_trade_exposure.R # TRADHIST trade shares -> Data/Prepared/trade_exposure_wdeu.csv
│   ├── 20_est_synth.R     # fit_synth(), V search (functions)
│   ├── 21_est_mult_outcomes.R # fit_multiout(), fit_estimator(), diagnostics (functions)
│   ├── 30_inference.R     # permutation test
│   ├── 35_estimator_selection.R # holdout selection -> Output/selection/
│   ├── 40_outputs.R       # thesis figures and tables -> Output/thesis/
│   ├── 41_conformal_cwz.R # conformal inference (Chernozhukov, Wüthrich and Zhu 2021)
│   ├── 45_mo_diagnostics.R # multiple-outcome diagnostics -> Output/diagnostics/mo/
│   └── 48_backdate.R      # backdated fits and holdout -> Output/diagnostics/backdate/
├── Data/
│   ├── Raw/, External/    # read-only inputs (not in the repository)
│   └── Prepared/          # derived panels; vintage_rev2005/ for the Revision-2005 run
└── Output/                # StaLa run; vintage_rev2005/ with the same structure
```

The number prefix gives a script's role, not its place in the run order:
`0x` setup and specifications, `1x` data, `2x` estimators (functions only),
`3x` inference and selection, `4x` checks and thesis outputs. `run_all.R`
sets the order: data (`16_`, `13_`), estimator selection (`35_`), full runs
with placebos (`run_headline.R`, `30_`), seam diagnosis (`14_`, StaLa only),
conformal inference (`41_`), multiple-outcome diagnostics (`45_`), robustness
table (`run_robustness.R`), backdating (`48_`) and the thesis outputs (`40_`,
from saved results only). Every step can also be run on its own from the
repository root, e.g. `Rscript SCM_Main/R/35_estimator_selection.R`.

**Vintage.** `SCM_TREATED_VINTAGE=rev2005` runs a step on the VGRdL
Revision 2005 series; unset, it uses the StaLa delivery. Only the West10
series switch; donors and covariates are shared. The Revision-2005 run reads
`Data/Prepared/vintage_rev2005/`, writes to `Output/vintage_rev2005/`, and
reuses the StaLa run's trade shares and (for the overview figure
`fig_overview_a1` and the earlier-vintage column of `tab_robustness`) its
arm-1 fits.

**Design principles.**
1. The specification is the single source of truth. Each result folder holds
   its `specification.rds`, and every reader of a saved run checks it against
   the current specification (`check_saved_specification()`).
2. All estimators share one interface (`fit_estimator()`): weights, path
   (year, treated, synthetic), gap and pre/post RMSPE, so placebos and
   leave-one-out call the same code.
3. Preparation is separate from estimation: panels are built once into
   `Data/Prepared/`, and estimation only reads them.

## 2. Specifications

Every design is a specification in `R/01_specifications.R`: a plain list
built from `base_specification(arm)` and a registry delta (`modifyList()`),
completed by `complete_specification()`, which derives all windows,
predictors, the in-time placebo, the panel and the output folder.

| | Arm 1 (`gfcf_total`) | Arm 2 (`new_assets_branch`) |
|---|---|---|
| Treated outcome | West10 real GFCF (StaLa) or total new fixed assets (Revision 2005, which has no West10 GFCF before 1991; `arm1_treated_concept`) | West10 real new fixed assets: total, agriculture, producing industry, services |
| Donor outcome | OECD SNA93 total GFCF (`P51`, `V`) | OECD STAN08BIS GFCF volumes by branch (`GFCK`) |
| Donors | ADH-16: AUS, AUT, BEL, DNK, FRA, GRC, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA | AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA |
| Pre-period | 1970–1988 | 1976–1988 |
| Post-period | 1989–2002 (StaLa), 1989–2006 (Revision 2005) | the same |
| In-time placebo | 1980 (fit 1970–1979) | 1983 (fit 1976–1982) |

Outcome: log volume index 100 × ln(I / 100), each unit's 1976–1978 mean of
I = 100. Each arm-2 branch is fitted separately.

**Predictors.** ADH's `gdp`, `trade`, `infrate`, `industry` (from 1971) and
`schooling` (last two five-yearly observations before the window's end), the
nominal GFCF share of GDP (`gfcf_share`), the real long-term interest rate and
real GDP growth, averaged over the last 8 (arm 1) or 6 (arm 2) pre-treatment
years. Windows move with the treatment date (`covariate_window()`,
`schooling_points()`). In `full_path` the covariates enter the balance table
only.

**Estimator selection (`35_`).** Candidates are fitted to 1983 and predict
West10 over 1984–1988 (arm 2: the total); the smallest RMSPE wins, candidates
within 1% are tied, and a tie goes to direct weights, then to the first
listed. In arm 1 the runner-up (the complement) also gets a full run.

| Candidate | Outcome predictors | V | Arms |
|---|---|---|---|
| `full_path` | every pre-period outcome year | none: fixed V, W minimizes the pre-period outcome MSPE | 1, 2 |
| `blocks1`–`blocks3` | the 1–3 most recent five-year outcome averages, plus the covariates | one-stage search (§4) | 1; arm 2 `blocks1` only |

**Variants** are deltas of the arm's selected candidate
(`robustness_base()`). **full** = main fit, in-space placebos with the
permutation test, in-time placebo and leave-one-out (`run_headline.R`,
`30_`); **fit only** = a row of the robustness table (`run_robustness.R`).

| Variant | Arms | Change | Checks |
|---|---|---|---|
| `spill_trade` | 1, 2 | donors with trade exposure ≥ 10% excluded (§3) | full |
| `rate` | 1, 2 | nominal investment / nominal total GDP in percentage points, not logged; `gfcf_share` dropped | full |
| `donors_stan76` | 1 | GFCF against the STAN-8 donors from 1976 | fit only |
| `timing_1990` | 1, 2 | first treated year 1990 (ADH timing) | fit only |
| `backdate` | 1, 2 | first treated year 1984; plotted through the post-period by `48_` | fit only |
| `mo_concat`, `mo_avg`, `mo_combined` | 2 | one set of weights for the three branches (concatenated, averaged or combined objective; §4) | full |
| `mo_*_plus_gdp` | 2 | the same with total real GDP as a matched, unreported series | full |
| `mo_*_spill` (four) | 2 | the concatenated and averaged designs (with and without real GDP) without trade-exposed donors | fit only |
| `mo_concat_rate` | 2 | the branch rates fitted jointly | full |

Leave-one-out drops every donor with a weight above 1%
(`inference$relevant_weight`).

## 3. Data construction

Raw inputs are registered in `00_` (`input_files`) and read through
`input_file()`, which stops if a file is missing.

**West10, Revision 2005 (`10_`).** Chain-linked volumes are not additive, so
West10 is chained over the ten Länder with previous-year nominal weights to
1991 and follows the published West10 index from 1992; nominal West10 is the
Land sum to 1991 and the published column from 1992. The chaining reproduces
the published indices within 1e-3 and the Land sums the published totals
within 0.05 million EUR (`check_chain()`, `check_sum()`).

**STAN donor volumes (`11_`).** Producing industry (`1041` + `4500`) is not
published as an aggregate, so `aggregate_volumes()` follows the OECD STAN
procedure (Horvát and Webb 2020): chained Laspeyres over
previous-year prices, chained Fisher for the USA, a plain sum for Spain
(fixed-base volumes). The same method rebuilds the published STAN total within
0.006% (0.13% for the USA).

**Trade exposure (`16_`).** 100 × (donor exports to West Germany + imports
from West Germany) / donor nominal GDP, mean over 1984–1988, CEPII TRADHIST v4
(West Germany = `WDEU`; merchandise trade). TRADHIST reports
Belgium–Luxembourg jointly under `BEL`, so BEL's denominator is Belgian plus
Luxembourg GDP. Excluded at ≥ 10%: BEL, NLD, AUT, CHE (arm 1), BEL, NLD, AUT
(arm 2).

**Prepared panels (`13_`).** One panel per arm and outcome measure
(`panel_id()`), long format with one row per outcome, unit and year, 1965 to
the end of the post-period, with the arm's full donor pool, so donor
exclusions and leave-one-out happen at estimation. Volume-index panels carry
`level_real` and `investment_index`; rate panels `investment_nominal`,
`gdp_nominal` and `investment_rate`; both carry the predictors.

**Seam diagnosis (`14_`, StaLa only).** The StaLa series joins a 1970–1990
backcast and the 1991–2002 block without an overlap year. The script compares
StaLa's nominal growth of new fixed assets at 1990/91 with Revision 2005's
(one vintage across the seam) against ordinary years, and checks the implicit
deflators, the GFCF / new-assets ratio (`seam_price_check()`) and the concept
drift between new fixed assets and GFCF (`seam_concept_drift()`).

## 4. Estimators

| Method | Package |
|---|---|
| Classic SCM, in-space placebos | `Synth` 1.2-0 (`synth()`, `synth_placebos()`, `synth_mspe_test()`) |
| Multiple-outcome SCM | `augsynth::augsynth_multiout()` |
| Conformal inference | `scinference` |

**Classic SCM (`20_`).** `fit_synth()` follows ADH's replication code
(`rep_updated.r`) for any treated unit and donor set: one `Synth::synth()`
call with ADH's ipop settings (`Margin.ipop = 0.005, Sigf.ipop = 7,
Bound.ipop = 6`) and `optimxmethod = "All"`. `full_path` passes a fixed V
(`direct_custom_v()`).

**One-stage V search.** For the `blocks` designs, `multistart_synth()` runs
two searches and keeps the lower pre-period MSPE: Synth's own search restarted
from 10 log-normal perturbations of its V (log SDs 1, 2, 3), and Synth's
genoud search. The winning V goes back to `synth()` as `custom.v`. Placebos run
the same search (`multistart_placebos()`) on `SCM_WORKERS` parallel R
processes.

**Multiple outcomes (`21_`).** `augsynth_multiout(progfunc = "None",
scm = TRUE, fixedeff = TRUE)`: plain, de-meaned SCM (Sun et al. 2025).
Combined weights: nu·q_avg + (1−nu)·q_cat with nu = √(q_avg / q_cat) at the
concatenated weights (Sun et al. 2025); `combined_weights()` translates nu to
the package's squared objective, and the runs' `fit.csv` records nu. The
combined weights appear only in `tab_arm2_fit` and `tab_arm2_estimators_all`;
the other arm-2 figures and tables show the separate fits and the concatenated
and averaged weights. Diagnostics (`45_`, Sun et al. §4.5): the
singular-value shares of the stacked, standardized pre-treatment matrix, and
the leave-one-outcome-out fit of the concatenated and averaged designs, i.e. every matched series'
pre-treatment MSPE relative to uniform donor weights under the design's
weights fitted on the other series and under separate weights fitted on one
series (`tab_mo_leave_one_out`, laid out as their Online Appendix Fig. E.1).

**Permutation test (`30_`).** Every donor in turn is treated, with the other
donors and West10 as its pool; RMSPE ratio, p = rank / units, ties against
West10, as in `synth_mspe_test()`.

**Conformal inference (`41_`).** `scinference` for `full_path`: the joint
test of no effect in any post-treatment year (moving-block permutations) and
the per-year tests at the 10% level, each under a zero null.

**Package installation.** The three packages that are not on CRAN in the
version used are specific commits of their GitHub repositories: `Synth`
(`j-hai/Synth`, commit `b3e2eaa`), `augsynth` (`ebenmichael/augsynth`, commit
`7e70072`) and `scinference` (`kwuthrich/scinference`, commit `567c688`). The
GitHub source archives of these commits are copied into `renv/local/`, so that
`renv::restore()` installs them from the repository and does not depend on the
GitHub pages. The archives are unchanged, except that the `scinference`
archive's `Meta/` folder (a leftover of a package build, which makes renv treat
the archive as a binary package) is removed.
`renv.lock` reads CRAN packages from two dated Posit Package Manager
snapshots (2026-09-23 and 2025-06-20), which together hold Windows binaries
of every pinned version, so on Windows no package needs compiling.

## 5. Outputs

`<run>` is `Output/` (StaLa) or `Output/vintage_rev2005/`.

- `<run>/thesis/`: every thesis figure (`figures/<id>.pdf`, `.png`) and table
  (`tables/<id>.tex`, `.csv`), written by `40_` from saved results only,
  except the covariates of the concatenated weights in `tab_balance_a2`: the
  donors' predictor values of the separate fits (`Synth::dataprep()` on the
  prepared panel) weighted with the concatenated weights. The
  ±1 SD band of the pre-treatment gap in the path figures is switched by
  `sd_band` in `run_all.R`.
- `<run>/selection/`: the estimator selection.
- `<run>/<arm>/<design>/`: each full run: `fit.csv`, `weights.csv`,
  `balance.csv` (predictor balance), `v.csv`, `paths.csv` (main fit,
  placebos, leave-one-out), `specification.rds` and `inference/`.
- `<run>/summary/`: the robustness table.
- `<run>/diagnostics/`: `backdate/`, `mo/` and (StaLa) `seam/`.
- Every result folder holds a run record: `input_manifest.csv` (MD5 checksums
  of the raw and prepared inputs; inputs not present are listed with
  `present = FALSE`) and `session_info.txt`.

## 6. Validation

Checks are inline assertions that stop the run: unique keys and the expected
units and years after every import, join and reshape, and no missing values in
any estimation window (`00_` `assert_unique_keys()`, `assert_panel_coverage()`,
`assert_no_missing()`; `13_` `check_panel()`); the Revision-2005 chaining and
Land sums (§3); and saved runs against the current specification
(`check_saved_specification()`).

## 7. Implementation pitfalls

1. `augsynth_multiout()` defaults to `progfunc = "Ridge"`, which is
   augmented SCM; plain multiple-outcome SCM needs `progfunc = "None",
   scm = TRUE`.
2. Its `fixedeff` default is FALSE; Sun et al.'s estimators are de-meaned,
   so `21_` sets it to TRUE.
3. `augsynth_multiout()` fits units sorted alphabetically but labels the
   weights in data order. `multiout_weights()` passes unit keys that sort in
   the run's order and checks the package's data matrix. The package also
   needs a post-treatment year, so one placeholder year is passed; its
   predictions are not used. The averaged objective silently averages over
   whichever series exist in a year, so `21_` requires identical years.
4. The package mixes the squared imbalances in the combined objective, the
   paper the unsquared ones; `combined_weights()` translates nu (§4).
5. ADH covariates: the treated unit's values from 1990 on are affected by
   the treatment and mix territories, and ADH do not document whether "West
   Germany" includes West Berlin. No predictor window reaches 1990, and
   only `timing_1990` includes 1989; West10 is 99.6–99.9% of the former
   territory per resident (`12_`).
6. `Synth::dataprep()` mislabels the donor matrices unless the control ids
   are ascending; `fit_synth()` sorts them.
7. Covariate windows move with the last pre-treatment year, so in-time
   placebos, `backdate` and `timing_1990` never use years after their own
   pre-period.
8. The seam comparison with Revision 2005 is nominal only (§3); a real
   comparison would mix the data revision with the change from fixed-price to
   chain-linked volumes.
9. `scinference`'s default solver (`lsei_type = 1`) fails at many null values
   without a check (negative weights). `41_` uses `lsei_type = 2`.
10. The multiple-start V search uses internals of Synth 1.2-0 (`fn.V`, the
    placebos' donor swap); `synth_internal()` stops for another version. The
    CRAN release 1.1-10 gives the same `synth()` results but lacks
    `synth_placebos()` and `synth_mspe_test()`.
11. `augsynth` returns tiny negative weights (about −1e-8); `40_`
    `clean_weights()` sets them to zero for display only.
