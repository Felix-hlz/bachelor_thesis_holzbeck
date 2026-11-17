# SCM_Main

Code for the bachelor thesis on the effect of German reunification on
investment in West Germany (West10: the ten old Länder excluding Berlin),
estimated with synthetic control methods. The first part of this page explains
how to reproduce the results; §1–§9 document the method and the code as they
currently stand. Data sources are catalogued in [`../SOURCES.md`](../SOURCES.md).
The history of decisions and earlier results is kept in
[`../project_context.md`](../project_context.md).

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
run, VGRdL total new fixed assets in the Revision-2005 run (§1); the donors'
GFCF is the same.

## Requirements

- R 4.4.3 with the package versions in `../renv.lock`: open the project
  (`Bachelor_Thesis_Holzbeck.Rproj`) and run `renv::restore()`. This installs
  the packages into a project library; packages installed elsewhere on the
  machine are neither used nor changed. `Rscript` must be started in the
  repository root so that the root `.Rprofile` activates that library.
- Three packages come from GitHub, so the restore needs access to GitHub:
  `Synth` 1.2-0 (`j-hai/Synth`, commit `b3e2eaa`), `augsynth`
  (`ebenmichael/augsynth`, commit `7e70072`) and `scinference`
  (`kwuthrich/scinference`, commit `567c688`). Synth must be 1.2-0, not the
  CRAN release 1.1-10: its `synth()` gives the same results, but only 1.2-0
  has `synth_placebos()` and `synth_mspe_test()`, which run the permutation
  test; the V search stops with a message for any other Synth version
  (§9, pitfall 10). If `scinference` fails to install, see §3.
- For the full run: the input data in `Data/Raw/` and `Data/External/`
  (read-only; never changed by the code; not in the repository). Derived
  panels are written to `Data/Prepared/`.
- Without the raw data: nothing beyond the repository. The prepared files in
  `Data/Prepared/` are tracked, and `run_all.R --from-prepared` starts from
  them (next section).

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

This skips the data steps that read `Data/Raw/` and `Data/External/` (`16_`,
`13_`) and the seam diagnosis of the StaLa series (`14_`; the
thesis outputs read its saved results in `Output/`), and runs every estimation
step from the tracked prepared files. It combines with a vintage, e.g.
`run_all.R --from-prepared rev2005`. The script stops at the first
failing step and writes the time of every step to `Output/run_all_times.csv`
and `Output/vintage_rev2005/run_all_times.csv`.

Run time on a laptop with 6 parallel workers (environment variable
`SCM_WORKERS`, default 6): about 6 hours for both vintages (2 h 32 for StaLa,
3 h 23 for Revision 2005; measured 2026-11-17). Most of it is the estimator
selection (`R/35_`) and the full runs with placebos (`run_headline.R`). Every
stochastic step uses the seed 2015 (`R/00_setup.R`).

The path figures show a grey band of ±1 SD of the pre-treatment gap around
the synthetic control (Born et al. 2019, Fig. 2). Set `sd_band <- FALSE` at
the top of `run_all.R` (or the environment variable `SCM_SD_BAND=FALSE` for
`R/40_outputs.R` alone) to draw them without it.

## Where the results are

- `<run>/thesis/`: every figure (`figures/`) and table (`tables/`, `.tex` and
  `.csv`) used in the thesis (written by `R/40_outputs.R` from saved results
  only); captions and notes are in the thesis text.
- `<run>/selection/`: the estimator selection (`selection_table.csv`,
  `selection.csv`).
- `<run>/gfcf_total/<design>/`, `<run>/new_assets_branch/<design>/`: each full
  run (weights, balance, paths, placebos, leave-one-out; `inference/` for the
  permutation and conformal tests).
- `<run>/summary/`: the robustness table of all variants.
- `<run>/diagnostics/`: backdated fits and holdouts (`backdate/`),
  multiple-outcome diagnostics (`mo/`) and, StaLa run only, the seam
  diagnosis (`seam/`).
- Every result folder holds its `specification.rds` and a run record
  (`input_manifest.csv` with input checksums, `session_info.txt`).

`<run>` is `Output/vintage_rev2005` or `Output`.

## Run order

| Step | Script |
|---|---|
| Data: trade exposure, panels | `R/16_`, `R/13_` (`R/10_`–`R/12_` hold the loaders) |
| Estimator selection | `R/35_estimator_selection.R` |
| Full runs and permutation tests | `run_headline.R`, `R/30_inference.R` |
| Seam diagnosis of the StaLa series (StaLa only) | `R/14_seam_diagnosis.R` |
| Conformal inference | `R/41_conformal_cwz.R` |
| Multiple-outcome diagnostics | `R/45_mo_diagnostics.R` |
| Robustness table | `run_robustness.R` |
| Backdated fits and the arm-2 holdout | `R/48_backdate.R` |
| Thesis figures and tables | `R/40_outputs.R` |

Shared code: `R/00_setup.R` (paths, seed, helpers),
`R/01_specifications.R` (every design and variant), `R/20_est_synth.R`
(synthetic control with `Synth`), `R/21_est_mult_outcomes.R` (multiple outcomes
with `augsynth`). Every step can also be run on its own from the repository
root, e.g. `Rscript SCM_Main/R/35_estimator_selection.R`; set
`SCM_TREATED_VINTAGE=rev2005` for the Revision-2005 run. `Archive/` holds
retired scripts and outputs; it is not part of the run and is kept locally
only (not in the repository).

---

## 1. Design

| | Arm 1 (`gfcf_total`) | Arm 2 (`new_assets_branch`) |
|---|---|---|
| Treated outcome | West10 total investment, real: StaLa GFCF (Bruttoanlageinvestitionen, 1995 prices) or Revision-2005 total new fixed assets (chain-linked) | West10 new fixed assets (Neue Anlagen), real: total, agriculture, producing industry, services |
| Donor outcome | OECD SNA93 Table 1, total GFCF (`P51`, constant prices `V`) | OECD STAN08BIS GFCF volumes by branch (`GFCK`) |
| Donor pool | ADH-16: AUS, AUT, BEL, DNK, FRA, GRC, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA | the 8 ADH donors with complete STAN branch series from 1976: AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA |
| Pre-period | 1970–1988 | 1976–1988 |
| Post-period | 1989–2002 (StaLa), 1989–2006 (Revision 2005) | the same |

- **First treated year 1989.** The Wall fell in November 1989; the
  pre-period and every predictor window end in 1988. ADH (2015) use 1990;
  the variant `timing_1990` keeps that date.
- **Outcome scale.** Each unit's real investment is turned into an index I
  with its own 1976–1978 mean = 100, and enters as the log index
  L = 100 × ln(I / 100), as in Born et al. (2019). Gaps are therefore in log
  points; in percent of the synthetic control they are
  100 × (exp(gap / 100) − 1). Back-transformed, the synthetic control is a
  weighted geometric mean of the donors' indices.
- **Normalization base 1976–1978.** A common anchor for both arms that lies
  inside every fit window, including the in-time placebos' and the holdout's.
  Normalizing over the whole pre-period instead would make every unit's
  pre-period mean 100, so in an in-time placebo the gaps after the placebo
  date would mechanically offset those before it.
- **Arm-2 concept difference.** The treated outcome is new fixed assets,
  the donors report GFCF. Results are West10 new-assets outcomes against
  counterfactuals built from donor GFCF. The StaLa run's seam diagnosis (§6)
  measures how West10 new fixed assets and GFCF differ; it does not bound the
  resulting bias.
- **Arm-2 branches are not additive.** Each branch is fitted separately with
  its own weights and its own index base, so the branch gaps do not add up to
  the total's gap.
- **Treated vintage.** The environment variable `SCM_TREATED_VINTAGE=rev2005`
  (`01_` `treated_vintage`) runs the whole pipeline on VGRdL Revision 2005;
  unset, it uses the StaLa delivery. Only the West10 series switch: real and
  nominal investment of both arms, nominal GDP (rate denominator and
  `gfcf_share`) and real GDP (`10_` `build_treated_series()`,
  `build_treated_real_gdp()`). Donors, ADH covariates, interest rates and
  trade shares are shared.
  - *Construction:* chain-linked volumes are not additive, so West10 is
    chained over the ten Länder with previous-year nominal weights to 1991 and
    follows the published West10 ("alte Bundesländer ohne Berlin") index from
    1992; nominal West10 is the Land sum to 1991 and the published column from
    1992. The chaining reproduces the published indices within 1e-3 and the
    Land sums the published totals within 0.05 million EUR (`10_`
    `check_chain()`, `check_sum()`).
  - *Arm 1:* Revision 2005 has no West10 GFCF before 1991, so arm 1 uses
    total new fixed assets in this run (the series of the arm-2 total). The
    arm id stays `gfcf_total`; labels say "new fixed assets" for West10 and
    GFCF for the donors (`01_` `arm1_treated_concept`).
  - *Post-period 1989–2006:* Australia's STAN series end in 2006, and the
    2007–2008 financial crises would hit most donors. `40_` also reports the
    main results over 1989–2002, the StaLa post-period.
  - *Separation:* the run reads its own panels in
    `Data/Prepared/vintage_rev2005/` and writes to `Output/vintage_rev2005/`.
    `14_` runs in the StaLa run only. The overview figure `fig_overview_a1`
    of the Revision-2005 run also reads the StaLa run's arm-1 fits
    (read-only).

## 2. Specifications

Every design is a specification in `R/01_specifications.R`: a plain list
built from `base_specification(arm)` and a registry delta
(`modifyList()`), completed by `complete_specification()`, which derives all
windows, predictors, the in-time placebo, the panel and the output folder.

**Predictors.** The covariate set "investment": ADH's GDP per capita
(`gdp`), trade openness (`trade`), inflation (`infrate`), industry share
(`industry`, from 1971) and schooling (`schooling`, the last two five-yearly
observations before the window's end), the nominal GFCF share of GDP
(`gfcf_share`, replacing ADH's `invest60/70/80`; for West10 in the
Revision-2005 run the share of new fixed assets), the real long-term interest
rate and real GDP growth. They are averaged over the last 8 (arm 1) or 6
(arm 2) pre-treatment years; the windows move with the treatment date. In the
`full_path` design the covariates enter the balance table only.

### 2.1 Estimator selection (`35_`)

Following Kaul, Klößner, Pfeifer and Schieler (2022, §6), each candidate is
fitted with the first treated year moved to 1984 (fit to 1983) and predicts
West10's own outcome over 1984–1988 (arm 2: the total). The smallest
validation RMSPE wins; candidates within 1% of it are tied, and a tie goes to
direct weights, then to the first listed.

| Candidate | Outcome predictors | V | Arms |
|---|---|---|---|
| `full_path` | every pre-period outcome year | none: W minimizes the pre-period outcome MSPE directly | 1, 2 |
| `blocks1`, `blocks2`, `blocks3` | the 1, 2 or 3 most recent five-year outcome averages, plus the covariates | one-stage search on the pre-period outcome fit (§3) | 1 (arm 2: `blocks1` only, since in its holdout fit the second block would be the normalization base) |

The selected candidate is the headline of its arm. In arm 1 the runner-up
(the complement) also gets a full run. The validation years were also used
in model development, so the selection is evidence for the choice, not an
untouched test.

### 2.2 Variants and checks

Robustness variants are deltas of the arm's selected candidate
(`robustness_base()`). Checks: **full** = main fit, in-space placebos with the
permutation test, in-time placebo and leave-one-out (`run_headline.R`,
`30_`); **fit only** = a row of the robustness table (`run_robustness.R`).

| Variant | Arms | Change | Checks |
|---|---|---|---|
| `spill_trade` | 1, 2 | trade-exposed donors excluded (§5) | full |
| `rate` | 1, 2 | outcome nominal investment / nominal total GDP (branches also over total GDP), in percentage points, not logged; `gfcf_share` dropped from the covariates | full |
| `donors_stan76` | 1 | GFCF against the STAN-8 donors from 1976: a bridge between the arms | fit only |
| `timing_1990` | 1, 2 | first treated year 1990 (ADH timing) | fit only |
| `backdate` | 1, 2 | first treated year 1984 (Abadie 2021); also plotted through the post-period by `48_` | fit only |
| `mo_concat`, `mo_avg`, `mo_combined` | 2 | multiple-outcome SCM: one set of weights fitted on the three branches jointly (concatenated, averaged or combined objective; §3); the total is reported with these weights | full |
| `mo_concat_plus_gdp`, `mo_avg_plus_gdp`, `mo_combined_plus_gdp` | 2 | the same with total real GDP (log index) as a matched, unreported series | full |
| `mo_*_spill` (six) | 2 | the six multiple-outcome designs without the trade-exposed donors | fit only |
| `mo_concat_rate` | 2 | the branch rates fitted jointly | fit only |

The robustness table compares every fit with the headline's gap and with the
range of the headline's in-space placebo gaps (ADH 2010, 2015; Abadie 2021).
In the StaLa run, the arm-2 multiple-outcome runs also report West10's real
GFCF against the donors' STAN total GFCF (`total_gfcf`), with the weights fitted
on the branches.

## 3. Estimators and packages

Wherever a paper ships a package, the package is used and cited.

| Method | Package | Cite |
|---|---|---|
| Classic SCM, in-space placebos | `Synth` 1.2-0 (`synth()`, `synth_placebos()`, `synth_mspe_test()`) | Abadie, Diamond and Hainmueller (2010, 2011, 2015) |
| Multiple-outcome SCM | `augsynth::augsynth_multiout()` | Sun, Ben-Michael and Feller (2025); Tian, Lee and Panchenko (2026) for the concatenated estimator |
| Conformal inference | `scinference` | Chernozhukov, Wüthrich and Zhu (2021) |

**Classic SCM (`20_est_synth.R`).** `fit_synth()` follows ADH's replication
code (`rep_updated.r`) for any treated unit and donor set, so main fits,
placebos, leave-one-out and variants share one code path. Every design is one
`Synth::synth()` call with ADH's ipop settings for W
(`Margin.ipop = 0.005, Sigf.ipop = 7, Bound.ipop = 6`) and
`optimxmethod = "All"` for V. `full_path` passes a fixed V
(`direct_custom_v()`), so W minimizes the pre-period outcome MSPE directly.

**One-stage V search.** Synth's V is not unique, and its numerical search can
stop above the best fit. For the `blocks` designs, `multistart_synth()`
therefore runs two searches and keeps the lower pre-period MSPE: Synth's own
search restarted from 10 log-normal perturbations of its V (log SDs cycling
over 1, 2, 3), and Synth's genoud search. The winning V is passed back to
`synth()` as `custom.v`. Placebos run the same search (`multistart_placebos()`)
on `SCM_WORKERS` parallel R processes. The covariate shares of V are not
interpreted.

**Multiple outcomes (`21_est_mult_outcomes.R`).** Weights from
`augsynth_multiout(progfunc = "None", scm = TRUE, fixedeff = TRUE)`: plain,
de-meaned SCM as in Sun et al. (eq. 1). The package scales each series by its
SD over the donors (concatenated: also by √#years). Sun et al. (§4.1) show
that the concatenated weights equal Tian et al.'s estimator (eq. 2.6).
Combined weights follow Sun et al. (p. 18): nu·q_avg + (1−nu)·q_cat with
nu = √(q_avg / q_cat) at the concatenated weights; since the package solves
the squared objective, `combined_weights()` finds the package's nu at which
both optima coincide. Synthetic paths are each unit's mean plus the weighted
donor deviations. Multiple-outcome weights do not depend on the reported
outcome, so they are fitted once per design.

**Installing `scinference`.** `renv::restore()` may report "install failed"
for `scinference` without further output (renv 1.2.4). The archive renv
downloaded installs with
`install.packages(<archive>, repos = NULL, type = "source")`; add the
GitHub fields (`RemoteType`, `RemoteUsername`, `RemoteRepo`, `RemoteRef`,
`RemoteSha`) to its DESCRIPTION as renv records them.

## 4. Inference and falsification

- **Permutation test (`30_inference.R`; ADH 2010 §3.3, 2015 Fig. 5).** Every
  donor in turn is treated, with the other donors and West10 as its pool.
  The statistic is the post/pre MSPE ratio, reported as the RMSPE ratio. The
  p-value is rank / units, ties counted against West10, as in
  `synth_mspe_test()`; the smallest attainable p is 1/17 in arm 1 and 1/9 in
  arm 2. The same test is used for the multiple-outcome designs (Sun et al.
  2025, §4.4). No pre-fit filter enters the p-value. It is read as West10's
  position in an in-space placebo distribution: an exact randomization
  interpretation would need an assignment mechanism that reunification does
  not have (Abadie 2021, §3.5).
- **In-time placebo.** The treatment date moved into the pre-period (arm 1:
  1980, fit 1970–1979; arm 2: 1983, fit 1976–1982), same design and base.
- **Backdating and holdout (`48_`).** Each design refitted with the first
  treated year 1984 and carried through the post-period: over 1984–1988 it
  predicts West10's own outcome (holdout, Kaul et al. 2022), from 1989 it
  should follow the full fit (Abadie 2021). Covers the headline of each arm,
  the arm-1 complement and, in arm 2, `spill_trade` and the multiple-outcome
  designs on the volume index.
- **Leave-one-out.** Every donor with a weight above 1% is dropped in turn
  and the design re-estimated (`inference$relevant_weight`).
- **Conformal inference (`41_`).** The procedure of Chernozhukov, Wüthrich
  and Zhu (2021) with `scinference` for `full_path` (the package's SC
  estimator is simplex least squares on the outcome path) at the 90% level: a
  joint test of no effect in any post year (moving-block permutations; iid as
  a check) and per-year intervals by test inversion, with an in-time
  diagnostic. Not applicable to the `blocks` designs, which are defined on
  the pre-period only. Reported in the appendix as a supplement: with few
  donors and pre-treatment years its conditions are not met.
- **Multiple-outcome diagnostics (`45_`).** Sun et al.'s (2025, §4.5)
  low-rank diagnostics of the concatenated arm-2 designs: shares of the
  squared singular values of the stacked, standardized pre-treatment matrix,
  and each series' held-out fit relative to uniform weights.

## 5. Donor exclusion rules

- **Trade exposure (`spill_trade`, `16_trade_exposure.R`).** Share
  100 × (donor exports to West Germany + imports from West Germany) / donor
  nominal GDP, mean over 1984–1988, from CEPII TRADHIST v4 (flows and GDP in
  current GBP; West Germany = `WDEU`). Donors at or above 10% are excluded:
  BEL, NLD, AUT and CHE in arm 1, BEL, NLD and AUT in arm 2. TRADHIST reports
  Belgium–Luxembourg trade jointly under `BEL`, so BEL's denominator is
  Belgian plus Luxembourg GDP. Merchandise trade only.
- **Shock countries.** ADH (2015) drop donors hit by large idiosyncratic
  shocks. Among the ADH-16 donors only Japan had a systemic banking crisis
  with an output loss above 10% in the post-period (1997–2001, 45%; Laeven
  and Valencia, IMF database). This is reported in the text; no variant
  excludes it.

## 6. Data inputs

All inputs are read, never modified; sources, releases and units are in
`../SOURCES.md`.

| Input | Path | Use |
|---|---|---|
| StaLa BW investment and GDP, 1970–1990 and 1991–2002 (R1B3/R1B1 BS2004) | `Data/Raw/VGRdL/StaLa BaWu/` | West10 series of the StaLa run (`10_`) |
| VGRdL Revision 2005 (r3b1, r1b3, r1b1) | `Data/Raw/VGRdL/Revision 2005/` | West10 series of the Revision-2005 run; seam diagnosis (`14_`) |
| OECD SNA93 Table 1 | `Data/Raw/OECD/OECD SNA93.csv` | arm-1 donors (`P51`/`V`); nominal GFCF and GDP (`P51`/`C`, `B1_GE`/`C`) for the rate and `gfcf_share`; real GDP (`B1_GE`/`V`) |
| OECD STAN08BIS | `Data/Raw/OECD/` | arm-2 donors (`GFCK`; nominal `GFCF` for the rate) |
| ADH covariates | `Data/External/Abadie et al 2015/repgermany_updated.dta` | `gdp`, `trade`, `infrate`, `industry`, `schooling`; `pop` weights the donor mean in the balance table |
| Long-term interest rates | `Data/Raw/Bond Yields/` (OECD Economic Outlook 119 `IRL`; AMECO `ILN` for West Germany and Greece) | real long-term rate (minus ADH `infrate`) |
| CEPII TRADHIST v4 | `Data/Raw/CEPII/TRADHIST_v4.dta` | trade exposure (§5) |

**Aggregation of STAN donor volumes.** STAN `GFCK` volumes are chain-linked
and not additive. Producing industry (`1041` + `4500`) is not published as an
aggregate, so `11_` `aggregate_volumes()` follows the OECD STAN procedure
(Horvát and Webb 2020, §5.2 and Annex 6): chained Laspeyres over
previous-year prices, chained Fisher for the USA, a plain sum for Spain
(fixed-base volumes). The same method rebuilds the published STAN total
within 0.006% (0.13% for the USA).

**Seam diagnosis (`14_seam_diagnosis.R`, StaLa run only).** The StaLa
series joins a 1970–1990 backcast and the 1991–2002 BS2004 block without an
overlap year. For nominal new fixed assets (total and branches) the script
compares StaLa's growth at 1990/91 with Revision 2005's, which has one
vintage across the seam, against the ordinary years. Nominal values are
compared because they are additive in both vintages, so differences reflect
data revisions only. Two StaLa-internal checks link this to the real GFCF
series: the implicit deflators and the GFCF / new-assets ratio across the
seam (`seam_price_check()`), and the concept drift between new fixed assets
and GFCF after 1989 (`seam_concept_drift()`).

## 7. Code structure

```
SCM_Main/
├── README.md
├── run_all.R              # the whole pipeline, one vintage or both, with step times
├── run_headline.R         # full runs: fit, ADH Tables 1-2, in-time and in-space placebos, leave-one-out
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
│   ├── 41_conformal_cwz.R # CWZ conformal inference
│   ├── 45_mo_diagnostics.R # multiple-outcome diagnostics -> Output/diagnostics/mo/
│   ├── 48_backdate.R      # backdated fits and holdout -> Output/diagnostics/backdate/
│   └── _dependencies.R    # package declarations for renv (never sourced)
├── Data/
│   ├── Raw/, External/    # read-only inputs (not in the repository)
│   └── Prepared/          # derived panels (tracked); vintage_rev2005/ for the Revision-2005 run
└── Output/                # StaLa run; vintage_rev2005/ with the same structure
```

The number prefix gives a script's role, not its place in the run order:
`0x` setup and specifications, `1x` data, `2x` estimators (functions only),
`3x` inference and selection, `4x` checks and thesis outputs (`40_` runs
last). Numbers of archived scripts are not reused. The run order is set in
`run_all.R`.

**Design principles.**
1. The specification is the single source of truth. Each result folder holds
   its `specification.rds`, and every reader of a saved run checks it against
   the current specification (`check_saved_specification()`).
2. All estimators share one interface (`fit_estimator()`): weights, path
   (year, treated, synthetic), gap and pre/post RMSPE, so placebos and
   leave-one-out call the same code.
3. Preparation is separate from estimation: panels are built once into
   `Data/Prepared/`, and estimation only reads them.
4. Explicit seeds where anything is stochastic, and a run record next to every
   result.

**Prepared panels (`13_`).** One panel per arm and outcome measure
(`01_` `panel_id()`, e.g. `gfcf_total_logindex_1976-1978`,
`new_assets_branch_rate`), long format with one row per outcome, unit and
year, 1965 to the end of the post-period. Each holds the arm's full donor
pool, so donor exclusions, leave-one-out and outcome choice happen at
estimation. Volume-index panels carry `level_real` and the log index
`investment_index`; rate panels `investment_nominal`, `gdp_nominal` and
`investment_rate`. Both carry the ADH predictors, `pop`, `gfcf_share`,
`long_term_rate`, `real_long_rate` and `real_gdp_growth`; volume-index panels
also `real_gdp_index` and, in the StaLa arm-2 panel, `total_gfcf`.

**Outputs.** Per full run (`Output/<arm>/<variant>/`): `fit.csv`,
`weights.csv` (ADH Table 1), `balance.csv` (ADH Table 2), `v.csv`,
`paths.csv` (main fit, in-time and in-space placebos, leave-one-out),
`specification.rds`, the run record and `inference/`. `40_` writes every
thesis figure (`figures/<id>.pdf`, `.png`) and table (`tables/<id>.tex`,
`.csv`) to `Output/thesis/` from saved outputs only.

## 8. Validation

Checks are inline assertions that stop the run, not separate reports:
- unique keys and the expected units and years after every import, join and
  reshape, and no missing values in any estimation window (`00_`
  `assert_unique_keys()`, `assert_panel_coverage()`, `assert_no_missing()`;
  `13_` `check_panel()` on every panel it builds);
- Land sums against the published totals, and the Revision-2005 chaining
  against the published indices (`10_`);
- saved runs match the current specification before they are read or reused
  (`01_` `check_saved_specification()`: estimator, sample, windows, panel,
  predictors, optimizer settings, V search, seed, in-time placebo and
  leave-one-out threshold);
- a run record next to every result: MD5 checksums of the raw and prepared
  inputs (`input_manifest.csv`; inputs not present locally are listed with
  `present = FALSE`) and `sessionInfo()` (`00_` `write_run_record()`).

## 9. Implementation pitfalls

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
   paper the unsquared ones; `combined_weights()` translates nu (§3).
5. ADH covariates: the treated unit's values from 1990 on are affected by
   the treatment and mix territories, and ADH do not document whether "West
   Germany" includes West Berlin (only `pop` is verifiably the former
   territory). No predictor window reaches 1990, and only `timing_1990`
   (ADH's timing) includes 1989; West10 is 99.6–99.9% of the
   former territory per resident (`12_`).
6. `Synth::dataprep()` mislabels the donor matrices unless the control ids
   are ascending; `fit_synth()` sorts them.
7. Covariate windows move with the last pre-treatment year
   (`covariate_window()`, `schooling_points()`), so in-time placebos,
   `backdate` and `timing_1990` never use years after their own pre-period.
8. The seam comparison with Revision 2005 is nominal only (§6); a real
   comparison would mix the data revision with the change from fixed-price to
   chain-linked volumes.
9. `scinference`'s default solver (`lsei_type = 1`) fails at many null values
   of the test inversion without a check (negative weights), which splits the
   accepted sets into spurious pieces. `41_` uses `lsei_type = 2` and saves
   the outer bounds of each accepted set. In the Revision-2005 run one set
   (arm-2 agriculture, 2004) consists of two intervals; the per-year p-values
   and `tab_conformal` do not depend on this.
10. The multiple-start V search uses internals of Synth 1.2-0 (`fn.V`, the
    placebos' donor swap); `synth_internal()` stops for another version.
11. `augsynth` returns tiny negative weights (about −1e-8); `40_`
    `clean_weights()` sets them to zero for display only.
