# SCM_Main

Main analysis of the bachelor thesis: the effect of German reunification on
investment in West Germany (West10 = the ten old Länder excluding Berlin),
estimated with synthetic control methods in the tradition of Abadie, Diamond
and Hainmueller (2015, "ADH").

This file describes the project as it currently stands: design, specification
plan, methods, data and code structure. The history of decisions, with
evidence, results and superseded choices, is in the root `project_context.md`;
data sources are catalogued in the root `SOURCES.md`. When this file and the
context file disagree, the context file is the reference; update both. The
previous version of this README, with the dated planning history up to
2026-09-28, is kept (locally, not in Git) as
`SCM_Main/Archive/README_Old_Structure.md`.

The predecessor implementation (`SCM_Analysis_GCFC/StaLa_Baseline/`, copy in
`SCM_Main/Archive/`) stays untouched as the reference for Milestone 1 (§8).

## Current status

| Step | Script | Status |
|---|---|---|
| Setup, specifications | `00_setup.R`, `01_specifications.R` | done |
| Data loaders | `10_data_treated.R`, `11_data_donors.R`, `12_data_covariates.R` | done (functions only) |
| Prepared panels | `13_build_panel.R` | done |
| Seam diagnosis | `14_seam_diagnosis.R` | done |
| Donor exclusion rules | `15_shock_countries.R`, `16_trade_exposure.R` | done |
| Classic SCM | `20_est_synth.R` | done: every design is one `Synth::synth()` call (2026-10-02): direct full-path weights via `custom.v`, the `blocks` candidates with an optimx `"All"` V search; superseded designs still buildable |
| Multiple outcomes | `21_est_mult_outcomes.R` | done: `mo_concat`, `mo_avg`, `mo_tian` (Tian et al.'s code, §3), fit only, in `run_robustness.R`; no placebos or inference yet |
| Penalized SC, SDID | `22_`, `23_` | not started |
| Inference: ADH permutation | `30_inference.R` | default: the selected estimator of each arm (`selected`, 2026-10-01); p-value from `Synth::synth_mspe_test()` on `Synth::synth_placebos()` (Synth 1.2-0, 2026-10-02; named `mspe_test()` / `generate_placebos()` before commit `b3e2eaa`, 2026-10-04), recomputed from `paths.csv` as a check; `two_avg` outputs stem from the superseded design (§4); conformal: separate scripts `39_` (Synth 1.2-0 band) and `41_` (CWZ, `scinference`), 2026-10-04 |
| Placebo engine check | `36_placebo_check.R` | own `fit_synth()` loop against the package's placebos (2026-10-02) |
| Prediction band of Synth 1.2-0 (`synth_inference`, conformal option) | `39_conformal_band.R` | done 2026-10-04 (§4): 90% band for arm 1 `blocks3` and `full_path`, arm 2 `full_path`, with an in-time diagnostic; not the CWZ procedure (user decision to report it for discussion) |
| Conformal inference of Chernozhukov, Wüthrich and Zhu (2021) with `scinference` | `41_conformal_cwz.R` | done 2026-10-04 (§4; user decision): `full_path`, both arms, 90%; joint moving-block test, per-year intervals by test inversion, in-time diagnostic, comparison with the Synth 1.2-0 band of the same fits; package solver option `lsei_type = 2` (its default fails, §9 pitfall 13); not applicable to `blocks3`. Numbered 41 because `40_` is reserved for the thesis outputs |
| Donor-order sensitivity (one-stage V designs) | `38_donor_order_check.R` | done 2026-10-02 for arm-1 `blocks3` (§4): main fit and package placebo test under 10 random donor orders (seed `spec$seed`); robustness report, headline unchanged (user decision) |
| Optimality check of the main fit (MSCMT) | `37_mscmt_check.R` | done 2026-10-02 for arm-1 `blocks3` (§4); `MSCMT::improveSynth()` plus the exact inner W; main fit only (user decision) |
| Falsification, spillovers | `run_headline.R`, `run_robustness.R` | covered there; `31_`/`32_` not created (user decision 2026-09-30, §4) |
| Optimizer check (arm 1: headline and `two_avg`) | `Archive/33_optimizer_check.R` | done (§2.5) for the superseded design; **retired 2026-10-02** (user decision): obsolete since every fit uses optimx "All", and incompatible with the new `optimizer` (would pass `optimxmethod` twice); moved to `SCM_Main/Archive/`, outputs in `Output/diagnostics/optimizer/` kept |
| Pre-treatment holdout | `34_holdout_check.R` | done (§2.5); superseded by the estimator selection (2026-10-01), not rerun |
| Estimator selection (Kaul et al. 2022, §6) | `35_estimator_selection.R` | done 2026-10-01 (§2.0) |
| Full-treatment runs, step by step | `run_headline.R [variants]` | default `selected`: the selected estimator of each arm (§2.0); fits, ADH Tables 1–2, in-time/in-space placebos, leave-one-out. Rerun 2026-10-02 with plain `synth()` calls and package placebos for arm 1 `blocks3` (headline), `full_path` (both arms; arm-2 headline; id `baseline` until 2026-10-04, outputs regenerated under the new id and identical), `spill_trade`, `rate`. Outputs of `two_avg` stem from the superseded design |
| Robustness table (fit-only variants and all main fits) | `run_robustness.R` | rerun 2026-10-02 with the plain `synth()` calls; variants still deltas of the full path and the placebo range still read from `full_path` (to be moved to the selected estimator, later step, 2026-10-01); Japan rule applied automatically |
| Outputs (figures, tables for the thesis) | `40_` | not started |

Run order from the repository root: `15` → `16` → `13` (then `14`, `20`, `21`, `34`) → `35_estimator_selection.R` → `run_headline.R` (selected estimator) → `30_inference.R` → `36_placebo_check.R` → `37_mscmt_check.R` → `38_donor_order_check.R` → `39_conformal_band.R` → `41_conformal_cwz.R` → `run_robustness.R` (not yet adapted, §2.0).
Until 2026-10-01: `run_headline.R baseline two_avg spill_trade rate` → `30` → `run_robustness.R`.
`01_specifications.R` reads the outputs of `15` and `16`.

The normalization check and the candidate-design holdout of 2026-09-28 are
archived with their outputs in `SCM_Main/Archive/SCM_Main_2026-09-29/`
(local; in Git up to commit `99fd2bc`).

---

## 1. Design in brief

| | Arm 1 (headline) | Arm 2 (branches) |
|---|---|---|
| Treated outcome | West10 real **gross fixed capital formation** (Bruttoanlageinvestitionen), StaLa BW delivery, ESVG 1995 before Revision 2005, 1995 prices | West10 real **new fixed assets** (Neue Anlagen): agriculture, producing industry, services (total = their sum) |
| Donor outcome | OECD SNA93 Table 1, `P51` / `V` | OECD STAN08BIS `GFCK` by branch |
| Donor pool | ADH-16: AUS, AUT, BEL, DNK, FRA, GRC, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA | the 8 ADH donors complete from 1976: AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA |
| Pre-period | 1970–1988 | 1976–1988 |
| Treatment / post | first treated year 1989 / 1989–2002 | 1989 / 1989–2002 |
| Outcome scaling | index, own 1976–1978 mean = 100 | index, own 1976–1978 mean = 100 |
| Headline design | `blocks3`: three five-year outcome averages plus covariates (tie with the full path in the holdout, broken on economic grounds; full path kept as robustness; §2.0) | `full_path`: full outcome path, direct weights (holdout winner over one block plus covariates; §2.0) |

- **First treated year 1989** (supervisor's decision, 2026-09-29): the Wall fell
  in November 1989; the pre-period and every predictor window end in 1988.
  ADH (2015) treat 1990 as the intervention year; `timing_1990` keeps that date.
- **Normalization base 1976–1978** for both arms: a common, multi-year anchor
  inside every fit window, including the in-time placebos' and the 1985
  holdout's (§2.5).
- **Gaps are in index points** (each unit's 1976–1978 mean = 100), not in euros
  or in percent of GDP. Relative gaps are gap / synthetic in percent. Every
  table and figure states which one it shows.
- **Arm 2 concept caveat:** the treated outcome is new fixed assets, while the
  donors report GFCF. Results are described as West10 new-assets outcomes
  relative to counterfactuals built from donor sectoral GFCF. The StaLa
  GFCF/new-assets bridge quantifies how West10 new assets and GFCF differ; it
  does not bound the comparability of the donors' GFCF or the resulting bias
  (review 2026-09-30).
- **Arm 2 branches are not additive:** each branch is fitted separately with
  its own donor weights, and each index has its own base, so the branch gaps
  do not add up to the total's gap and are not a decomposition of it. A
  common-weights run (the branches with the total's weights) is planned for
  that purpose (§2.3).

---

## 2. Specification plan

Principle: **one headline per arm, two design alternatives, and robustness
variants of the headline that change one dimension at a time.** There is no
full cross-product of all choices. Every variant is fixed before its results
are seen.

### 2.0 Estimator selection (user decisions 2026-10-01)

**Naming (2026-10-04, user decision):** the full-path candidate's variant id `baseline` was renamed **`full_path`** (its form name), because "baseline" suggests the main model although it is the arm-1 robustness model and the arm-2 headline; `baseline_specification()` was renamed **`base_specification()`** (the base of all robustness deltas). Output folders moved from `Output/<arm>/baseline/` to `Output/<arm>/full_path/` (regenerated, results identical). Dated records below (first runs, checks, decisions before 2026-10-04) keep the old id `baseline`; in the section "Designs before 2026-10-01", `baseline` denotes the superseded headline design (full path with Synth's V search). In the thesis: "full outcome path SCM (direct weights)" and "block-average SCM (`blocks3`)"; "main specification" only for the reported model of each arm.

The headline estimator of each arm is chosen by a pre-treatment holdout, the
"second-order" SCM estimator of Kaul, Klößner, Pfeifer and Schieler (2022,
§6): every candidate is fitted on the early pre-treatment years, predicts
1984–1988, and the one with the smallest RMSPE there is refitted on the whole
pre-period (`35_estimator_selection.R`). Complete specifications are compared,
so no V is carried from one fit to another.

| Candidate | Arm | Outcome predictors (training → refit) | Covariates | W / V |
|---|---|---|---|---|
| `full_path` | 1, 2 | every pre-period year | balance table only | **direct**: W minimizes the pre-period outcome MSPE (no V search; `v_selection = "direct"`; `Synth::synth()` with `custom.v` = outcome-row variances, 0 on covariates) |
| `blocks1` | 1, 2 | 1979–1983 → 1984–1988 | ADH set + `gfcf_share` | V by the one-stage outcome fit over the whole fit window; optimx `"All"` search |
| `blocks2` | 1 | + 1974–1978 → + 1979–1983 | same | same |
| `blocks3` | 1 | + 1970–1973 → + 1974–1978 | same | same |

- **Training:** first treated year moved to 1984, so every window ends in
  1983 (fit 1970–1983 / 1976–1983; covariates over 1976–1983 / 1978–1983,
  schooling 1975/1980). Outcome blocks are counted back from the last fit year
  in five-year steps (`outcome_block_windows()`); candidate *k* uses the *k*
  most recent ones. **Validation:** 1984–1988, smallest RMSPE wins. Ties
  (within a relative 1e-4, `selection_tie_tolerance`) go to a candidate whose
  donor weights can respond to the covariates, then to the first listed
  (user decision 2026-10-02; see "Arm-1 headline" below). **Refit:** the selected candidate on 1970–1988 /
  1976–1988; it is the headline and gets the full checks (`run_headline.R`,
  `30_inference.R`, default `selected`). All candidates' refits are reported in
  `Output/selection/selection_table.csv`.
- **Why the full path has no covariates in the fit:** with every pre-period
  outcome as a separate predictor, the nested Synth problem attains the
  direct outcome-only optimum whatever the covariates (Kaul et al. 2022,
  §3.1); the V search is redundant and can stop early (`33_optimizer_check.R`).
  The direct solution equals the attainable optimum of the earlier headline
  (arm 1: pre-RMSPE 3.330, mean post gap −4.23%). W is unique there (checked
  2026-09-28).
- **The 1970–1973 block** is not a refit predictor: with the 1983 cutoff the
  training window holds only three blocks, so a four-block model has no
  validated counterpart. Those years still enter every candidate's fit
  through the outcome MSPE that chooses V.
- **Arm 2** compares `full_path` and `blocks1` on the total (`new_assets_total`)
  and applies the winner to the three branches: its second training block
  would be 1976–1978, the normalization base, constant 100.
- **Searches (until 2026-10-02):** the `blocks` candidates ran Synth's default and
  `optimxmethod = "All"` in every fit (training, refit, placebos,
  leave-one-out) and kept the lower pre-period MSPE (timing test 2026-10-01,
  arm-1 `two_avg`: default 7.8 s / RMSPE 6.24, "All" 60 s / 3.52, genoud 285 s
  / 3.52). If a `blocks` candidate is selected, its refit is checked once with
  genoud (`search_check.csv`).
- **Plain Synth calls (user decision 2026-10-02):** every fit is one
  `Synth::synth()` call with the same arguments everywhere
  (`specification$optimizer`): the ipop settings of ADH's `rep_updated.r`
  (`Margin.ipop = 0.005`, `Sigf.ipop = 7`, `Bound.ipop = 6`) and
  `optimxmethod = "All"`. Synth's default ipop settings were tried first and
  rejected: they solved the direct weights up to 2.4% above the exact
  optimum (ADH settings: within 0.014%) and that solver error flipped the
  arm-2 selection to `blocks1`. "All" runs every optimx method from Synth's two
  starting values, a superset of the default Nelder-Mead/BFGS, so it cannot
  stop above the default search; the best-of-two machinery was redundant (in
  all 23 recorded `blocks3` runs "All" reached the better fit). The direct
  weights are `Synth::synth()` with `custom.v` equal to each outcome-year
  row's variance across units and 0 on the covariates, which undoes Synth's
  row scaling (`direct_custom_v()`, Kaul et al. 2022); the exact LowRankQP
  optimum is kept as a diagnostic (`rmspe_pre_attainable`). The in-space
  placebos are run by `Synth::synth_placebos()` (until 2026-10-04
  `generate_placebos()`) with the same arguments (§4). Synth is the GitHub
  release 1.2-0 (commit `7ad2c8f`, `renv.lock`; since 2026-10-04 commit
  `b3e2eaa`, results bit-identical, §4), whose `synth()` is bit-identical to
  CRAN 1.1-10 (checked on 8 fits). Code
  and outputs before the change: `Archive/SCM_Main_2026-10-02_pre_synth_refactor/`.
- **Caveats:** 1985–1988 were used in earlier model development
  (`34_holdout_check.R`), so this is selection evidence, not an untouched test;
  the winner's validation RMSPE is the minimum over candidates and does not
  assess it independently; a winner can still predict poorly.
- **First run (2026-10-01; `Output/selection/`).** Validation RMSPE
  1984–1988 (training pre-RMSPE; refit pre-RMSPE; refit mean post gap):

  | Arm | `baseline` | `blocks1` | `blocks2` | `blocks3` |
  |---|---|---|---|---|
  | 1 GFCF | 14.343 (1.848; 3.330; −4.23%) | 19.666 (2.524; 6.327; −11.73%) | 24.277 (3.699; 3.766; −2.53%) | 14.343 (1.848; 3.541; −1.77%) |
  | 2 total new assets | **11.773** (0.761; 3.185; −3.29%) | 11.874 (0.797; 3.823; −13.28%) | – | – |

  - **Arm 2: `baseline` selected** (full path, direct weights), applied to
    the branches; full checks and permutation test run (`run_headline.R
    new_assets_branch:baseline`, `30_inference.R`).
  - **Arm 1: tie between `baseline` and `blocks3`, broken in favour of
    `blocks3`** (user decision 2026-10-02; reasoning below).
  - The stronger search mattered: `blocks2` refit 6.235 (default) vs 3.766
    ("All"), `blocks3` refit 3.778 vs 3.541. The genoud check of `blocks3`'s
    refit found a worse fit (5.792 vs 3.541).
#### Arm-1 headline: `blocks3` (user decision 2026-10-02)

**The headline of arm 1 is `blocks3`**: the three most recent five-year
GFCF-index averages before 1989 (1984–1988, 1979–1983, 1974–1978) plus the
covariates (ADH `gdp`, `trade`, `infrate`, `industry`, `schooling`, and
`gfcf_share`), V by the one-stage fit of the 1970–1988 outcome path. **The
full outcome path (`baseline`, direct weights) is kept as the main
robustness check** with the same full set of checks. Arm 2 is unaffected
(`baseline`, a clear holdout winner).

*Why the holdout does not decide arm 1.* In training (fit 1970–1983)
`blocks3`'s V search reached exactly the donor weights of the full path
(NLD 0.391, CHE 0.230, AUS 0.226, GRC 0.153; differences ≤ 1e-6). The two
candidates are the same estimator there, so their 1984–1988 predictions
coincide: validation RMSPE 14.3429 for both, a difference of 2.1e-6
(relative 1.5e-7) that is solver precision, not evidence. The selection
step therefore cannot rank them; any choice between them is a tie-break.

*Tie-break rule: economic reasoning.* Among tied candidates the one in
which the covariates can influence the donor weights is preferred. Rationale:
- Covariates with predictive power for the outcome should be allowed to
  shape the synthetic control (ADH 2015, cited by Kaul et al. 2022, §7;
  Abadie 2021, §3.4). In the full path they cannot: with every pre-period
  outcome as a predictor they drop out of the fit by construction (Kaul et
  al. 2022, §3.1). In `blocks3` they can, and whether they do is a result,
  not an assumption.
- That result is informative. In the training fit V gives the covariates
  only 5.4% (mostly schooling), and they serve as levers to reproduce the
  outcome-optimal weights, not to balance the covariates: with their V set
  to zero the fit worsens to 4.28 and 52% of the weight moves. In the refit
  (1970–1988) the covariates take 36.5% of V, almost all trade openness,
  and the weights move away from the outcome optimum (17% of the weight;
  BEL enters, NLD leaves). The model uses this to match trade openness
  almost exactly (synthetic 56.36 vs West10 56.47; full path 60.39), at a
  small cost in early outcome fit. Inflation (11.82 vs 2.54; full path
  10.65), schooling (33.47 vs 55.5; 35.12) and `gfcf_share` (23.34 vs
  20.79; 23.17) are not improved. The finding is stated through balance,
  not through V, because V is not uniquely identified (Kaul et al. 2022;
  Klößner et al. 2018). (Scratch check 2026-10-02; project_context.md.)
- Pre-treatment fit of the refits (RMSPE, index points):

  | Period | `baseline` (full path) | `blocks3` |
  |---|---|---|
  | 1970–1988 | 3.330 | 3.541 |
  | 1970–1979 | 3.510 | 4.457 |
  | 1980–1983 | 2.905 | 1.584 |
  | 1984–1988 | 3.279 | 2.432 |
  | gap in 1988 | −4.90 | −3.42 |

  `blocks3` fits worse overall only because of 1970–1973 (gaps 9.2, 7.8,
  −0.4, −6.0 vs 7.1, 6.0, 0.3, −4.9), the block that is not a refit
  predictor by design; it fits the 1980s, closest to the treatment, better.

*Full checks (2026-10-02; `Output/gfcf_total/blocks3/`, `Output/gfcf_total/baseline/`;
`run_headline.R gfcf_total:baseline gfcf_total:blocks3`, `30_inference.R` with the same
targets; selection rerun with the tie rule reproduced every number):*

| | `blocks3` (headline) | `baseline` (robustness) |
|---|---|---|
| donor weights | GRC 0.414, CHE 0.285, ITA 0.235, BEL 0.062, FRA 0.004 | GRC 0.357, CHE 0.236, ITA 0.235, NLD 0.172 |
| pre-RMSPE 1970–1988 | 3.541 | 3.330 |
| mean post gap 1989–2002 | −3.34 index points (−1.77%) | −7.10 (−4.23%) |
| post/pre RMSPE ratio, rank of 17, p | 3.17, 11, 0.647 | 4.31, 10, 0.588 |
| in-time placebo 1980 (pre-RMSPE; mean gap 1980–1988) | 2.637; −5.64% | 1.989; −2.35% |
| leave-one-out mean post gap | −8.78% (BEL), −3.25% (FRA), −15.06% (GRC), −2.56% (ITA), −0.71% (CHE) | −15.85% (GRC), −5.48% (ITA), −3.35% (NLD), −7.08% (CHE) |

Neither model finds a gap that stands out from the placebos. In the
`blocks3` runs the optimx "All" search was kept in 18 of 23 runs; Synth's
default alone would have stopped more than 1% above the kept fit in 8 runs
(up to 65.6%, leave-one-out without ITA: 6.235 vs 3.766; main fit 3.778 vs
3.541) (`searches.csv`). No search failed.

*Caveats to state in the thesis.* (1) The holdout supports `blocks3` only
as far as it supports the full path: the refit of `blocks3`, which uses the
covariates, was never evaluated out of sample. (2) The choice is a
documented tie-break taken after seeing the selection results; it is
stated as such. (3) Both candidates predict 1984–1988 poorly (synthetic
far above West10, gap about −20 index points in 1988). (4) Outside the
pre-specified candidates, the three blocks without covariates predicted
1984–1988 much better (RMSPE 4.4–4.6) but fit the full pre-period poorly
(7.3–7.6; mean post gap about −17%); they were not added after the fact,
but this shows how fragile the 1984–1988 criterion is.

- **Superseded on 2026-10-01** (status `superseded`, still buildable for the
  diagnostics; scripts before the change in
  `SCM_Main/Archive/SCM_Main_2026-10-01_pre_selection/`): the headline
  "full path plus covariates with Synth's V search", `two_avg`, `adh_cv`
  (V transferred between stages can be ambiguous; Klößner et al. 2018) and
  `outcome_only`. The design table below and §2.1–§2.5 describe the state
  before 2026-10-01 where they refer to these designs.
- **Not yet adapted:** the robustness variants are still deltas of the
  full-path base specification (`full_path`, direct weights); moving
  them to the selected estimator is a later step.

**Designs before 2026-10-01** (user decisions 2026-09-29; superseded by §2.0). All use the classic `Synth` estimator
with the ADH donor pool of the arm and the covariates below:

| Variant id | Form | Outcome predictors | V | Role |
|---|---|---|---|---|
| `baseline` | `full_path` | every pre-period year of the outcome | Synth's numerical search on the pre-treatment outcome fit (one stage; ADH 2015, fn. 17) | **headline** |
| `two_avg` | `two_avg` | outcome means 1976–1984 and 1985–1988 | same one-stage search | Alternative 2 (sensitivity), full treatment (§2.1) |
| `adh_cv` | `averaged` | one outcome mean over the stage's window | ADH (2015) cross-validation: training 1971–1980 / 1976–1982, V chosen on the validation window 1981–1988 / 1983–1988 and passed to the main stage (`custom.v`) | Alternative 1, as close to ADH as the data allow; **fit only** (status `reference`, no placebos) |

- **Covariates (all designs):** ADH `gdp`, `trade`, `infrate` and `industry`
  (from 1971) averaged over the stage's window; `schooling` at the last two
  five-yearly observations before the window's last year (ADH's rule:
  1980/1985 in the baseline, 1970/1975 in the arm-1 training stage); and the
  **nominal GFCF share of GDP** (`gfcf_share`, 100 × nominal GFCF / nominal
  GDP; West10 from StaLa, donors from SNA93), which replaces ADH's
  `invest60/70/80` because ADH's 1980s ratio covers 1989. `gfcf_share` is
  nominal and GFCF-only, ADH's Barro–Lee ratio real and broader (levels lower;
  cross-country correlation with `invest80` 0.84 in arm 1). A documented
  deviation from ADH's covariate set, also in `adh_cv`.
- **Covariate windows:** the one-stage designs average over the last 8 (arm 1)
  / 6 (arm 2) pre-treatment years, 1981–1988 / 1983–1988 in the baseline; the
  window shifts with the treatment date (`backdate`, in-time placebo,
  holdout). Under cross-validation the training stage uses the training
  window, the main stage the validation window (equal to the one-stage window
  at the baseline date).
- **Two averages under moved dates:** both are truncated at the last
  pre-treatment year; a one-year late average is merged into the early one, an
  empty one is left out (e.g. 1976–1979 in the arm-1 in-time placebo, 1976–1984
  in the 1985 holdout). Covariates are never dropped.
- **Optimizer (every fit):** Synth's default `optimxmethod` (Nelder-Mead,
  BFGS) with the ipop settings of ADH's `rep_updated.r` (`Margin.ipop = 0.005`,
  `Sigf.ipop = 7`, `Bound.ipop = 6`) in every V search. Exception, as in
  `rep_updated.r`: the main stage of `adh_cv` receives only the training V
  (`custom.v`), so its W uses Synth's default ipop settings (with the recorded
  settings producing industry's pre-RMSPE would be 5.278 instead of 5.403;
  other series change by at most 0.015; review 2026-09-30). No genoud, no `optimxmethod = "All"`
  (user decision 2026-09-29: standard practice; both are slower and neither is
  reliably at the optimum). The default search can stop before the optimum;
  the size of this problem is shown for the arm-1 headline in
  `33_optimizer_check.R` (§2.5).
- **Headline, V and W.** With the full outcome path the attainable fit is known
  exactly: the direct minimum of the pre-period outcome error over the simplex,
  a convex problem that `fit_synth()` solves (`extra$outcome_path_optimum`:
  pre-RMSPE, weights, path) and that some V attains (Kaul, Klößner, Pfeifer and
  Schieler 2022). At that optimum **W is unique** (checked 2026-09-28 for all
  five series) but **V is not**: many V, including ones with zero weight on the
  covariates, give the same W. The covariate balance of the headline is
  therefore determined by W and is reported; the covariate shares of V carry
  no information and are not interpreted. Differences in gaps between runs of
  the same design come from the search stopping early, not from the
  non-uniqueness of V. For `two_avg` and `adh_cv` no such benchmark exists,
  and V genuinely steers W.
- `baseline_specification(arm)` (since 2026-10-04 `base_specification(arm)`) returned the headline; variants are deltas
  against it. Robustness variants (§2.1, §2.2) run on the headline form only
  (user decision 2026-09-29). Each registry entry records its `checks`
  (`"full"` or `"fit_only"`, §2.1).

### 2.1 Main text

| Variant id | Arm | Change against baseline |
|---|---|---|
| `baseline` | 1, 2 | headline: full outcome path plus covariates; V by Synth's one-stage search on the pre-treatment outcome fit |
| `two_avg` | 1, 2 | Alternative 2: two outcome averages (1976–1984, 1985–1988) plus covariates; V by the same search |
| `adh_cv` | 1, 2 | Alternative 1: ADH (2015) cross-validation, one outcome average; fit only |
| `no_shock` | 1, 2 | donors in `shock_countries` excluded (§5). Currently JPN in arm 1; no STAN-8 donor qualifies, so in arm 2 the variant equals the baseline. **Conditional** (user decision 2026-09-30): run only if a reported arm-1 West10 fit gives JPN a weight above 0.001 (the leave-one-out tolerance); see the Japan rule below. |
| `donors_stan76` | 1 | GFCF against the STAN-8 donors from 1976: bridge between the arms (same concept, other donors) |
| `timing_1990` | 1, 2 | ADH timing: first treated year 1990, pre-period to 1989 |
| `backdate` | 1, 2 | treatment date moved back (Abadie 2021): to **1983** when the pre-period starts in 1970 (arm 1), to **1986** when it starts in 1976 (arm 2 and `donors_stan76`); six / three pseudo-post years before 1989 |
| `rate` | 1, 2 | nominal investment / nominal GDP. The West10 GDP comes from the same StaLa vintage; branches use **total GDP**. The investment covariate `gfcf_share` is dropped (in arm 1 it equals the outcome). Donors: SNA93 `P51/C` over `B1_GE/C`; arm 2 uses STAN nominal branch GFCF over SNA93 GDP. Short entry in the main text; **full treatment** (user decisions 2026-09-30): the whole headline is rerun on the rate outcome (fit, ADH Tables 1–2, in-space placebos with the permutation test, in-time placebo, leave-one-out). |
| `spill_trade` | 1, 2 | donors whose merchandise trade with West Germany is ≥ 10% of donor GDP (mean 1984–1988) excluded (§5). Arm 1 drops AUT, BEL, CHE, NLD; arm 2 drops AUT, BEL, NLD. The single spillover check ("no spillovers"; user decision 2026-09-30); **full treatment**. |
| `mo_concat`, `mo_avg` | 2 | multiple-outcome SCM (Tian, Lee and Panchenko 2026; Sun, Ben-Michael and Feller 2025), `21_est_mult_outcomes.R`: one set of de-meaned weights fitted on the three branches jointly (concatenated or averaged objective); the total is reported with these weights but not fitted (it is the sum of the branches). Fit only (§3). |

**Scope of the checks (user decisions 2026-09-30).** Inference is carried out
for the main estimates, not for every robustness variant (ADH 2010, 2015;
Abadie 2021):
- **Full treatment** (fit, ADH Tables 1–2, in-space placebos with the
  permutation test of `30_inference.R`, in-time placebo (arm 1: 1980; arm 2:
  1983), leave-one-out): the headline, `two_avg`, `spill_trade` and `rate`
  (registry `checks = "full"`), run by `run_headline.R` with the variant ids
  as arguments; the permutation test by `30_inference.R`.
- **Fit only:** the other robustness variants (`donors_stan76`,
  `timing_1990`, `backdate`, `outcome_only`, `mo_concat`, `mo_avg`, `mo_tian`, and
  `no_shock` if triggered),
  reported in one robustness table with pre-RMSPE, attainable pre-RMSPE, mean
  post gap, weights and path, and compared with the headline's gap and the
  range of the headline's placebo gaps (`run_robustness.R`, which also holds
  the main fits of the fully treated variants). `adh_cv` is fitted only.
- `psc` and `sdid` are registered with status `todo` until their estimators
  (`22_`, `23_`) exist; they are not built before that. `mo_concat` and
  `mo_avg` are `ready` since 2026-09-30 (`21_est_mult_outcomes.R`).

**Japan rule** (user decision 2026-09-30). ADH's shock-country rule (§5)
excludes JPN in arm 1. As long as no reported arm-1 West10 fit gives JPN a
weight above 0.001, the thesis names Japan's banking crisis (1997–2001, output
loss 45%) and states that JPN receives no weight, so excluding it would not
change the estimate; `no_shock` is not run. If any reported fit (headline,
`spill_trade`, `rate` or a fit-only variant) gives JPN a weight above 0.001,
that fit is also reported with JPN excluded. Headline arm 1 (2026-09-30): JPN
weight 2.6e-8. Synth's weights are never exactly zero, hence the threshold.
`run_robustness.R` applies the rule to every reported fit and adds a
`<variant>_without_shock` row where it triggers. First run (2026-09-30):
triggered for `adh_cv` (JPN 0.084) and `backdate` (JPN 0.0053) in arm 1, so
both are also reported without JPN; all other arm-1 fits give JPN at most
2.4e-5.

**Austria** (raised specifically as a spillover candidate; user decision
2026-09-30): no separate exclusion variant. Where AUT has a weight above
0.001 in a fully treated run, the leave-one-out run without AUT is the check
(headline: arm-2 agriculture, AUT weight 0.505). Where it has none (headline:
arm 1 and the other three arm-2 series, all ≤ 1e-6), excluding it leaves the
attainable optimum essentially unchanged (W is unique there), which the
thesis states.
`spill_trade` excludes AUT as well. Inclusive SCM for Austria stays an outlook
(§2.4).

### 2.2 Appendix

| Variant id | Arm | Content |
|---|---|---|
| `psc` | 1 (2) | penalized SC (Abadie and L'Hour 2021) against non-unique weights, using the authors' code (§3). Full-path form only; V = identity on predictors standardized by their SD across all units; λ by leave-one-out over the donors (§9, pitfall 11). |
| `mo_concat`, `mo_avg` | 1 | the GFCF path plus ADH annual **GDP per capita (`gdp`), inflation (`infrate`) and trade openness (`trade`)** over the fit years 1970–1988, `21_est_mult_outcomes.R` (§3); the auxiliary series are fitted only, never reported as effects |
| `mo_tian` | 1 | the analogue of Tian et al.'s German exercise (user decision 2026-09-30): the GFCF index plus **Tian et al.'s nine outcomes** (private social expenditure, energy supply per GDP, electricity generation and triadic patents per capita, real GDP growth, CPI inflation, trade openness, tax revenue, GDP per capita; built as in `Germany.R`), matched **in levels over 1985–1988**, the pre-treatment years of their OECD extract; concatenated objective. Tian's data replace ADH's where both have a variable: CPI inflation instead of `infrate`; GDP per capita and trade openness are ADH's values in both (Tian's `repgermany`). Private social expenditure is matched in 1985 and 1988 only (NOR missing 1986–1987), with weight 1/#years (Tian et al. Online Appendix B.3.2). 1970–1984 are not matched; the pre-RMSPE over 1970–1988 therefore includes an out-of-window check. No in-time placebo or backdating (the data start in 1985). Prepared data: `Data/Prepared/tian_outcomes_1985-1988.csv`. |
| `sdid` | 1, 2 | synthetic DiD (`synthdid`). **Only if time and space allow.** Report the time weights λ. |
| `outcome_only` | 1, 2 | reference: full outcome path without covariates; outcome-only benchmark for the headline's fit and weights |

Removed on 2026-09-29 (user decision; in Git up to `99fd2bc`): the
block-average form `block_avg`, the cross-validation references
`cv_reference` / `cv_reference_preperiod` (the latter reproduced the
predecessor, Milestone 1, §8) and `norm_first_half`.

Removed from the plan and from the registry on 2026-09-30 (user decisions;
the four `norm_preperiod` panels were deleted with the user's confirmation):
- `no_aut` (Austria excluded): covered by leave-one-out where Austria has
  weight, stated in the text where it has none (Austria rule, §2.1);
- `spill_neighbours` (all direct neighbours excluded): one spillover rule
  only, `spill_trade`;
- `norm_preperiod` (index over the whole pre-period, as in the predecessor):
  the choice of the 1976–1978 base is argued in the text instead (§2.5).

### 2.3 Priorities and potential changes (not decided)

- **Fixed commitments:** the headline of both arms with its full set of checks
  (in-space and in-time placebos, leave-one-out, `backdate`), the two
  alternatives, and the multiple-outcome variants `mo_concat`/`mo_avg`
  (promised to the supervisor). Added 2026-09-30 (user decisions): full
  treatment of `two_avg`, `spill_trade` and `rate` (§2.1).
- **Planned, not implemented (user decisions 2026-09-30): arm-2 branches with
  the total's weights**, following Born, Müller, Schularick and Sedláček
  (2019), `SCM_Unmatched_Components.m` (their Figure 7; checked in the local
  replication package). Their procedure: the GDP synthetic control's weights
  `w` (saved by `SCM_Main.m`, not re-estimated) are applied to each GDP
  component's series; each component's synthetic series is shifted by its mean
  pre-treatment difference from the UK; a components-based GDP synthetic is
  built with expenditure shares (0.65 C + 0.16 I + 0.26 X − 0.26 M + 0.19 G, on
  log series normalized to 1995) and shown next to the direct GDP synthetic;
  no inference, only a band of ±1 SD of each series' pre-treatment gap. The
  project follows it:
  1. weights: the headline W of arm-2 total new assets, not re-estimated;
  2. each branch's synthetic index = Σ_j w_j × donor j's branch index (own
     base 1976–1978);
  3. shift: each branch's synthetic path moved by its mean 1976–1988 gap, so
     the mean pre-treatment gap is zero (the branch paths are not matched by
     W, so a constant pre-treatment level difference would otherwise appear
     as a lasting gap; trend differences are not removed);
  4. aggregation: components-based total = Σ_b s_b × branch synthetic with
     West10's 1976–1978 branch shares in 1995 prices (agriculture 0.031,
     producing industry 0.240, services 0.730). For West10 this is exact:
     StaLa 1995 prices are additive, so the total index equals the
     share-weighted branch indices (checked 2026-09-30, deviation < 1e-13),
     and the total gap splits exactly into branch contributions s_b × gap_b.
     The components-based total is shown next to the headline's direct
     synthetic total as a consistency check (they differ because the donors'
     branch shares differ from West10's and STAN volumes are chain-linked);
  5. no inference; the ±1 SD band of the pre-treatment gap, as in Born et al.
  Not in the registry yet.
- **Potential reduction if time runs short** (proposal only; updated
  2026-09-30 for the removed variants): core `baseline`, `two_avg`, `adh_cv`,
  `spill_trade`, `rate`, `backdate`; secondary `timing_1990`,
  `donors_stan76`; appendix `psc`, `sdid`; `no_shock` only if its trigger
  holds (§2.1).

### 2.4 Outlook / not planned

- Inclusive SCM (Di Stefano and Mellace; working paper) for the spillover on Austria, if time allows.
- A re-estimation on VGRdL Revision-2005 data, **only after establishing that
  GFCF and new fixed assets are very well comparable**: Revision 2005 has West10
  new assets for 1970–2008 but West10 GFCF only from 1991, so the pre-period
  would have to use new assets. Not decided. Local data for the comparability check:
  - StaLa West10 GFCF against new assets, 1970–2002;
  - VGRdL r1b3 West10 GFCF (table 1) against new assets (2.1/6.1), 1991–2008;
  - Destatis Fachserie 18 Reihe 1.5 GFCF, tables 3.9/3.10, against r3b1 new assets, former territory, 1970–1991 (same vintage and territory).
- Additional investment-specific covariates: none beyond `gfcf_share`.
- SCMs on Bundesbank or Fachserie 18 data: descriptive only (public vs private, construction vs equipment).

### 2.5 Design notes

- **Normalization base 1976–1978.** Normalizing each unit's index over the
  whole pre-period makes every unit's pre-period mean 100. Under ADH
  cross-validation the training outcome predictor is then a function of the
  unit's growth into the validation window, i.e. of validation-window outcomes.
  The fixed base 1976–1978 avoids this, is a common anchor for both arms, and
  lies inside every fit window, including the in-time placebos' (1970–1979 /
  1976–1982) and the 1985 holdout's. It ends before both cross-validation
  windows (1981 / 1983). `01_specifications.R` enforces these conditions.
  **Thesis text** (needed since `norm_preperiod` was dropped, 2026-09-30):
  argue why the index is not normalized over the whole pre-period, as the
  predecessor did. (1) Under cross-validation (Alternative 1, `adh_cv`) the
  training-stage outcome predictor would contain validation-window outcomes,
  so the V chosen on the validation window, and with it the donor weights,
  can be distorted by information the training stage should not have. (2) In
  the in-time placebo, normalizing over the placebo's own fit window makes the
  mean gap over that window zero (every unit's mean is 100 and the weights sum
  to one), so the placebo gaps after the placebo date mechanically offset
  those before it (§4) and the check carries no information.
- **Alternative 1 (`adh_cv`)** is reported for its fit, as the reason the
  cross-validation design is not pursued further. First fit (2026-09-29, 1989
  date): pre-RMSPE arm 1 9.48 against 3.33 for the headline; arm 2 4.98–5.75
  against 2.69–3.77. Its V puts 90–100% on the covariates. It has no in-time
  placebo: under the 1976–1978 base a cross-validated placebo is not defined.
  If its fit had been close to the headline's, this would be reconsidered.
- **Optimizer check** (`33_optimizer_check.R`, arm-1 headline, 2026-09-29):
  the main fit is at the attainable optimum (3.330). The default search stops
  above it in the in-time placebo (2.58 vs 1.99; mean placebo gap −10.0% vs
  −2.4%), in 4 of 16 in-space placebos by more than 1% (up to 4.7%; PRT moves
  89% of its donor weight) and in 2 of 4 leave-one-out runs (up to 2.4%; mean
  gap without GRC −11.5% vs −15.9%). West10's rank of the post/pre RMSPE ratio
  is 10 of 17 under both. This documents the optimization problem for the
  thesis; the estimates use the default.
- **Pre-treatment holdout** (`34_holdout_check.R`): fitted to 1984 and
  evaluated on 1985–1988, both designs over-predict West10 investment in the
  late 1980s (arm 1: mean gap −10.6% full path, −15.4% two averages; held-out
  RMSPE 13.3 / 20.1). This weakens the credibility of interpreting the
  post-1989 gap as a causal effect, despite the close full-sample fit; it is
  reported with the headline. Several arm-2 holdout fits stop above the
  attainable optimum (e.g. total 2.15 vs 1.66; held-out RMSPE 11.5 vs 8.4 at
  the optimum).
- **Two averages and the default search** (`33_optimizer_check.R`, arm-1
  `two_avg`, 2026-09-30): no exact optimum exists for this design, so the
  comparator is the best fit among Synth's default, `optimxmethod = "All"`
  and `genoud = TRUE` (seed 2015), a best found, not a proven optimum. The
  main fit stops far above it: pre-RMSPE 6.24 vs 3.52 (`"All"` and genoud
  agree), mean post gap −11.1% vs −2.2%, and 67% of the donor weight moves
  (BEL 0.44, FRA 0.29, CHE 0.27 → GRC 0.40, CHE 0.29, ITA 0.25, BEL 0.06,
  close to the headline's donors). In-time placebo 4.06 vs 3.42 (mean gap
  −9.7% vs −11.4%); 7 of 16 in-space placebos and 1 of 3 leave-one-out runs
  are more than 1% above the comparator (up to 10.2%). West10's rank of the
  post/pre RMSPE ratio: 11 of 17 (default) vs 10 of 17. genoud failed in 3
  runs (NZL, GBR placebos; LOO without CHE), which keep the default/`"All"`
  comparison. The default estimate of this design is therefore not reliable.
  **Reporting (user decision 2026-09-30):** the default estimate is reported
  with the better (best-found) fit next to it.
- **`two_avg` in arm 2: no stronger searches yet (user decision 2026-09-30,
  to be discussed with the supervisor first).** The best-found comparison
  above exists for arm 1 only. Consequences until it is decided:
  - arm-2 `two_avg` (full treatment since 2026-09-30) is reported with
    Synth's default fit only: main fit, placebos, leave-one-out and
    permutation p-value all rest on the default search, which is known to
    stop far above the best fit for this design in arm 1 (6.24 vs 3.52)
    and, in the scratch evaluation of 2026-09-29, missed the attained fit in
    arm-2 total and services (project_context.md, entry of 2026-09-29). The
    user decision to report the best-found fit next to the default can
    therefore not yet be met in arm 2;
  - the arm-1 best-found fits are not used in the permutation test either:
    `30_inference.R` reports `two_avg` under the default only.
  What adding them would take (assessed 2026-09-30, not implemented):
  1. `33_optimizer_check.R` passes no `outcome` to `fit_synth()` (arm 1
     has one outcome); arm 2 needs an outcome loop in `run_optimizer_check()`
     and `comparator_fit()`, and an `outcome` column in its tables and keys;
  2. West10's rank of the post/pre RMSPE ratio per outcome in the summary;
  3. script mode per arm, with the arm as an argument, so the arm-1 run
     (about an hour; byte-identical on rerun, 2026-09-30) is not repeated;
  4. figures per arm and outcome; the in-time label "(1980)" is hard-coded
     and must come from the specification (arm 2: 1983).
  About 40–60 lines of mechanical changes. Runtime: about 50 runs (4
  outcomes × main, in-time, 8 in-space placebos, 1–5 leave-one-out), three
  searches each; the V search has about as many predictors as in arm 1, so
  roughly 1–2 hours. The headline part is quick (exact optimum only). As in
  arm 1, genoud can fail in single runs and the comparator is a best found,
  not a proven optimum. Optional follow-up: `30_inference.R` could read the
  best-found placebo gaps (`optimizer_paths.csv`, `gap_comparator`) as a
  second solution for `two_avg`.
- **Footnote for the headline (draft, to adapt in the thesis):** "Every pre-treatment value of the outcome enters as a separate predictor, together with the covariates, and V is chosen so that the synthetic control minimizes the outcome MSPE over the whole pre-treatment period (Abadie, Diamond and Hainmueller 2010; 2015, fn. 17). V is found numerically with the Synth package's default optimizer. Two problems follow. First, V is not unique: many V, including ones that place no weight on the covariates, yield the same donor weights (Kaul, Klößner, Pfeifer and Schieler 2022; Klößner et al. 2018); the weights themselves are unique at the optimum, so the covariate balance in Table Y is well defined, but the covariate shares of V are not interpreted. Second, the numerical search can stop before the optimum. For this design the optimum can be computed directly; the main estimate reaches it, while some placebo runs stop above it (Appendix Z)."

---

## 3. Estimators and packages

**Rule:** whenever a top paper ships a package, use that package and cite it
correctly rather than implementing the method oneself.

| Method | Package / code | Cite | In `renv` |
|---|---|---|---|
| Classic SCM | `Synth` | ADH 2010, 2015; Abadie, Diamond and Hainmueller (2011, JSS) | yes |
| ADH in-space placebos | `Synth::synth_placebos()` and `Synth::synth_mspe_test()` (Synth 1.2-0, since 2026-10-02; named `generate_placebos()` / `mspe_test()` before commit `b3e2eaa`). Until 2026-10-02 an own loop following `rep_updated.r`; now the check `36_placebo_check.R` | ADH 2010, 2015 | yes (with Synth) |
| Conformal inference | `augsynth`, `summary(..., inf_type = "conformal")` | Chernozhukov, Wüthrich and Zhu (2021, JASA); Ben-Michael, Feller and Rothstein (2021, JASA) | yes (0.2.0) |
| Conformal inference, CWZ procedure for the full-path design (`41_conformal_cwz.R`, 2026-10-04) | `scinference` by Kaspar Wüthrich (CWZ co-author), GitHub `kwuthrich/scinference`, commit `567c688` (0.0.0.9000, no CRAN release); options `estimation_method = "sc"`, `lsei_type = 2` (§9, pitfall 13) | Chernozhukov, Wüthrich and Zhu (2021, JASA); the package (GitHub) | yes (added 2026-10-04, with `limSolve` 2.0.3 and `CVXR` 1.9.2 from Posit Package Manager) |
| Multiple outcomes | authors' code of Tian, Lee and Panchenko (2026), `Germany.R` (replication package doi:10.5281/zenodo.18931234; local copy `Archive/External/Tian et al 2026 replication set Germany/`): `fn_W()` copied verbatim, solver `quadprog` 1.5-8 (CRAN). Averaged objective of Sun et al. with the same solver. Cross-checked against `augsynth::augsynth_multiout` (§9, pitfall 3). | Tian, Lee and Panchenko (2026, Econometrics Journal); Sun, Ben-Michael and Feller (2025, REStat); Turlach and Weingessel (`quadprog`) | `quadprog` yes (added 2026-09-30) |
| Penalized SC | authors' code, <https://github.com/jeremylhour/pensynth> (MIT licence, © 2024 Jérémy L'Hour; scripts, not a package). Local clone: `Data/External/Abadie and L'Hour replication set/pensynth/` (SOURCES.md §4.4). Copy the paper-specific functions and keep the licence notice. Solver `LowRankQP` 1.0.6 (CRAN). | Abadie and L'Hour (2021, JASA) plus the repository; Ormerod and Wand (`LowRankQP`) | copied code; `LowRankQP` yes |
| SDID | `synthdid` | Arkhangelsky et al. (2021, AER) | yes |

Installing `scinference` (2026-10-04): `renv::install("kwuthrich/scinference@567c6889ce0a1d269a62d415b88aa6baf723a3fe")` downloads the archive but renv 1.2.4's installer reports "install failed" without output (its worker leaves no package behind); the same archive installs with `install.packages(<archive>, repos = NULL, type = "source")`. It was therefore installed from renv's downloaded archive (identical to the commit's files) with the GitHub fields `RemoteType`, `RemoteUsername`, `RemoteRepo`, `RemoteRef` and `RemoteSha` added to its DESCRIPTION, as renv records them, and recorded with `renv::snapshot(packages = c("scinference", "limSolve", "CVXR"), update = TRUE)`. `renv::restore()` may hit the same renv failure; then install it the same way.

Specification choices follow the respective paper as closely as possible. For
multiple outcomes this means `fixedeff = TRUE`, i.e. de-meaned estimators as in
Sun et al. §2 eq. (1), even though the package default is FALSE, and the Sun et
al. §4.5 diagnostics.

**Multiple outcomes (2026-09-30, user instruction: copy Tian et al.'s code).**
`21_est_mult_outcomes.R` copies `fn_W()` and the construction of the matching
matrix (V = 1/ncol(Z), scaling without centring, synthetic = t(Y0) W) from
`Germany.R`. Deviations: (1) every fit year of each series is a matching
variable (Tian: 1989 only); (2) de-meaned outcomes, as in Sun et al. eq. (1)
and Tian et al.'s Online Appendix B.1 and Sweden application (`Germany.R`
matches a single year, where de-meaning is impossible); (3) one SD per series
(its de-meaned pre-treatment values over all units and fit years) instead of
`Germany.R`'s one SD per column, as Sun et al. §4.5 recommend: under the
1976–1978 index base the cross-unit SD of a year is 2.2 in 1977 and 21.9 in
1988 (arm 1, not de-meaned), so column-wise scaling would weight 1977 about
100 times as much as 1988. With one year per outcome, as in Tian's fit, both
rules coincide. Checks: the copied `fn_W()` reproduces Tian et al.'s Table 2
from their data; GFCF alone, not de-meaned, reproduces the headline's
attainable optimum (pre-RMSPE 3.330202); with `augsynth`'s scaling (SD over
the controls only) the weights equal `augsynth_multiout(progfunc = "None",
fixedeff = TRUE)` to 4e-7 for both objectives and both arms. The SD over all
units (Tian's `apply(Z, 2, sd)`) instead of the controls moves weights by at
most 0.012.

---

## 4. Inference, falsification and spillovers

**Inference** (`R/30_inference.R`; every variant with `checks = "full"`):
- ADH permutation over all units (ADH 2010 §3.3; ADH 2015 Figure 5, `rep_updated.r`). Every donor in turn is treated, with the other donors and West10 as its pool. The test statistic is the post/pre MSPE ratio (reported as its square root, the RMSPE ratio, which ranks identically); p = rank / N, rank 1 = largest ratio, ties counted against West10, over **all** units. The smallest attainable p is 1/N: 1/17 in arm 1, 1/9 in arm 2.
- **Package route (2026-10-02):** the placebos are run by `Synth::synth_placebos()` (Synth 1.2-0; `generate_placebos()` until commit `b3e2eaa`, 2026-10-04) in `run_headline.R` with the main fit's `synth()` arguments (each donor swapped into the treated slot, West10 into its column) and saved as `placebos_<outcome>.rds`; `run_headline.R` stops if a refit fails. `30_inference.R` refits nothing: its p-value is `Synth::synth_mspe_test()`'s, and it recomputes ratios, rank and p from `paths.csv` and stops if they differ. `36_placebo_check.R` refits every placebo with the project's own `fit_synth()` loop (donor pool in ascending id order) and compares (`placebo_engine_check.csv`, `placebo_engine_test.csv`). Cross-validated designs (`adh_cv`) have no package route (the training V would be transferred from West10 to every placebo).
- **Synth pinned to commit `b3e2eaa` (2026-10-04; user decision; was `7ad2c8f`):** the newest 1.2-0 commit renames the placebo functions (`generate_placebos()` -> `synth_placebos()`, `mspe_test()` -> `synth_mspe_test()`; calls renamed in `run_headline.R`, `30_inference.R`, `38_donor_order_check.R`; `00_setup.R` now requires `synth_placebos()`) and fixes `dataprep()` labels/ordering and `predictors.op` for the controls (no effect here: ascending ids, operator "mean"). `synth_inference()` is unchanged; the conformal-rank and post-period fixes listed in its NEWS predate `7ad2c8f`. Validation: before the switch, the arm-1 `blocks3` fit, the five `full_path` fits, their prediction bands and the arm-2 placebo tests were bit-identical under both commits (scratch library); after the switch, `run_headline.R` + `30_inference.R` for `spill_trade` and `rate` (both arms) and `41_conformal_cwz.R` rewrote identical outputs (CSV and rds byte- or object-identical; `permutation_test.csv` differs only in the label `Synth::synth_mspe_test`; PDFs differ by their embedded date), and donor order 1 of `38_` recomputed through `synth_placebos()` equals the saved object. **Pending:** `run_headline.R`/`30_`/`39_` for `blocks3` and `full_path` recomputed the same numbers but wrote nothing, because three PDFs in their `inference/Figures/` were open in another program; rerun once they are closed. *Completed the same day:* rerun after the PDFs were closed; 54 files byte-identical (placebo rds, paths, weights, band CSVs), the 3 `permutation_test.csv` identical up to the renamed label, PDFs differ only by date, `specification.rds` only by the day's new `cwz_*` fields and wording. `36_placebo_check.R` not rerun (its inputs, the placebo rds, are unchanged).
- **Two solutions (until 2026-10-02):** Synth's default fit (the estimate) and, for full-path designs, the attainable optimum (`synthetic_optimum`, `gap_optimum` in `paths.csv`, from `extra$outcome_path_optimum`). Dropped with the package route: no current design has a V search over the full path, and the package placebos have no optimum.
- Spaghetti plots are shown twice: with all units, and filtered to pre-period **MSPE** ≤ 5× the treated unit's (ADH 2010). The filter is used **only** for the plots, never for p-values.
- Headline result (2026-09-30), identical ranks under both solutions: arm 1 GFCF rank 10 of 17 (p = 0.588); arm 2 total 8 of 9 (0.889), agriculture 1 of 9 (0.111), producing industry 1 of 9 (0.111), services 8 of 9 (0.889). With 9 units, 0.111 is the smallest p-value arm 2 can produce.
- Fully treated variants (2026-09-30; code outputs, not yet interpreted; rank of West10, p = rank / N; Synth default, with the attainable optimum where it differs):
  - `two_avg` (default only): arm 1 11 of 17 (0.647); arm 2 total 7/9 (0.778), agriculture 1/9 (0.111), producing industry 1/9 (0.111), services 8/9 (0.889);
  - `spill_trade` (13 units in arm 1, 6 in arm 2; smallest p 1/13 and 1/6): arm 1 11 of 13 (0.846); arm 2 total 5/6 (0.833), agriculture 1/6 (0.167; optimum 2/6, 0.333), producing industry 1/6 (0.167), services 5/6 (0.833). Arm-2 total: the default search stops far above the optimum (pre-RMSPE 5.60 vs 4.67; mean post gap −13.1% vs +1.0%);
  - `rate` (gaps in percentage points of GDP): arm 1 10 of 17 (0.588; optimum 8/17, 0.471); arm 2 total 2/9 (0.222), agriculture 9/9 (1.000), producing industry 1/9 (0.111), services 4/9 (0.444; optimum 5/9, 0.556).
- **Package route, results (2026-10-02; `36_placebo_check.R`):** headline unchanged: arm 1 `blocks3` rank 11 of 17 (p = 0.647), arm 2 `baseline` total 8/9 (0.889), agriculture 1/9 (0.111), producing industry 1/9 (0.111), services 8/9 (0.889); `baseline` arm 1 10/17 (0.588); `spill_trade` and `rate` now at the exact direct optimum (e.g. arm-2 `spill_trade` total 5/6, mean post gap +1.0%). Under direct weights (a convex problem) package and own-loop placebos agree to 3e-11. Under `blocks3` (numerical V search) 10 of 16 placebo fits differ between the two routes, which differ only in the donor column order (pre-RMSPE up to 8% apart, e.g. NLD 5.547 package vs 5.139 own, AUT 3.028 vs 3.279): the V search does not reach a unique optimum in these runs. West10's rank and p-value are identical under both routes.
- **MSCMT check of the `blocks3` main fit (2026-10-02; `37_mscmt_check.R`, MSCMT 1.4.4; Becker and Klößner 2018; Abadie 2021, fn. 7):** Synth's (V, W) pre-RMSPE 3.5411, mean post gap −1.77%; exact inner W for Synth's V (WNNLS) 3.5386 (−0.07%), −1.74%, weight shift 0.004 (Synth's ipop W is not exactly optimal for its V; the inner problem is nearly flat); MSCMT's global V search (DEoptC) finds no better V: 3.5974 (+1.7%), −4.70%, weight shift 0.29. **Decision (user, 2026-10-02): `blocks3` stays the arm-1 headline with Synth's results**; the deviations are too small to matter. The decision rule proposed by the assistant before the run (switch to `baseline` if MSCMT's pre-RMSPE is more than 1e-4 lower) was judged too strict and not applied; it was literally triggered by the inner precision only (−0.07%), not by the V search. **To report in the thesis:** MSCMT produced very comparable results: solving the inner problem exactly for Synth's V changes the pre-RMSPE by −0.07% and the mean post gap from −1.77% to −1.74%, and MSCMT's global V search found no V with a better fit (its best solution, pre-RMSPE 3.597, lies elsewhere: mean post gap −4.70%; to be stated as a local alternative with a worse fit, not as a comparable result).
- **Synth 1.2-0 prediction band (2026-10-04; `39_conformal_band.R`; user decision, α = 0.10 in `inference$conformal_alpha`):** `Synth::synth_inference(method = "conformal")` on the main fit: synthetic ± q, q = order statistic k = ⌈(n+1)(1−α)⌉ of the absolute pre-period gaps. **Not** the Chernozhukov–Wüthrich–Zhu procedure (no null refit with post-period data, no held-out calibration; CWZ 2021, p. 1850); labelled "Synth 1.2-0 prediction band" and reported next to the permutation test. Post years outside the 90% band (main fit / in-time placebo without treatment): arm 1 `blocks3` 6 of 14 (q 7.77) / 5 of 9 (q 4.93); arm 1 `full_path` 9 of 14 (q 6.02) / 6 of 9 (q 3.72); arm 2 `full_path` total 6, agriculture 10, producing industry 12, services 6 of 14 (q 6.84, 8.43, 4.49, 5.60) / in-time band infinite (7 pre-years, k = 8 > n). The in-time placebo, with no treatment, has 5–6 of 9 years outside a nominal 90% band (about 1 expected): the band is too narrow for these data, so years outside it in the main fit are not evidence of an effect (permutation p 0.647 / 0.588 for the same fits). Outputs: `inference/conformal_band.csv`, `conformal_summary.csv`, `Figures/conformal_band_<outcome>`.
- **CWZ conformal inference with `scinference` (2026-10-04; `41_conformal_cwz.R`; user decision, α = 0.10 as for the band):** the Chernozhukov–Wüthrich–Zhu procedure for `full_path` (the package's SC estimator is simplex least squares on the outcome path; on the fit years it reproduces the fits: pre-RMSPE within 0.05%, weights within 0.003). Joint test of no effect in all post years with moving-block permutations (package default; iid as a check); per-year p-value and interval by refitting on the fit years plus that year under each null value (grid step 0.1, ±250 index points around the gaps; no limit binds; every accepted set is one interval).
  - Results (`inference/cwz_summary.csv`, `cwz_conformal.csv`, `Figures/cwz_conformal_<outcome>`), joint moving-block p / years rejected at 10% / median interval width; Synth 1.2-0 band years outside; ADH permutation p of the same fit:
    - arm 1 `gfcf_total`: 0.152 (smallest attainable 0.030) / 2 of 14 (2001, 2002) / 36.6 index points; band 9 of 14 (width 12.0); permutation p 0.588;
    - arm 2 total: 0.074 (smallest 0.037) / 2 of 14 (1997, 1998) / 71.7; band 6 (13.7); p 0.889;
    - agriculture: 0.963 / 0 / 49.1; band 10 (16.9); p 0.111;
    - producing industry: 0.481 / 10 of 14 (1993–2002, each at the smallest attainable p 1/14) / 60.9; band 12 (9.0); p 0.111;
    - services: 0.037 (= smallest attainable) / 0 / 78.7; band 6 (11.2); p 0.889.
  - In-time diagnostic (no treatment): arm 1, 1 of 9 years rejected (1988, p 0.091 at the smallest attainable 1/11; about 0.9 expected at 10%), joint p 0.474, against 6 of 9 years outside the Synth 1.2-0 band. Arm 2 (7 fit years): per-year intervals infinite (smallest per-year p 1/8 > 0.10); joint p 0.46, 0.46, 0.077 (producing industry, = smallest attainable), 0.38.
  - Reading: the CWZ intervals are about 3–7 times wider than the band, asymmetric (long towards negative effects, where fast-growing donors let the refit absorb a high counterfactual) and widen over time; they reject far fewer years than the band, and in the in-time placebo they reject about the nominal share while the band does not. iid permutations give much smaller joint p-values (arm 1 0.0014, arm 2 total 0.0006) because they ignore the serial correlation of the persistent post-period gaps; the moving-block test is the one CWZ recommend under serial dependence and the package default. In arm 2 the joint test has little power: 14 post against 13 fit years, so the null refit on all periods absorbs much of the post-period gap (producing industry: joint p 0.48 although 10 single years are rejected).
  - Not done: the cross-check with `augsynth`'s conformal inference (proposed in the package assessment, thesis notes A5).
- Conformal inference via `augsynth` (not started; later, possibly for the headline and the multiple-outcome variants). It runs on the outcome-path SCM fit, not on the Synth object with V, so report the `augsynth` point estimate next to Synth.

**Falsification** (in `run_headline.R` for every fully treated variant; `31_falsification.R` not created, user decision 2026-09-30):
- in-time placebos and leave-one-out (donors with weight > 0.001, full re-estimation);
- the in-time placebo (arm 1: 1980, fit 1970–1979; arm 2: 1983, fit 1976–1982) uses the same design and the same 1976–1978 base as the main run; the base lies inside its fit window, so no year after the placebo date enters any unit's scale. (Normalizing over the placebo's whole fit window, as the predecessor did over the whole pre-period, would make the mean placebo gap after the placebo date mechanically equal minus the mean gap before it; the predecessor's in-time results are therefore not falsification evidence.);
- ~~donor-order / V-stability audit (Klößner et al. 2018; `Synth` V is not unique).~~ Dropped 2026-09-30 (user decision): at the attainable optimum W is unique and V's non-uniqueness is documented and not interpreted (§2); `33_optimizer_check.R` shows where the search stops.
- **Donor-order sensitivity, reopened 2026-10-02 for the one-stage V designs** (user decision; `38_donor_order_check.R`): the 2026-09-30 argument holds for the full path (unique W), not for `blocks3`'s numerical V search, whose placebo fits depended on the donor column order (`36_placebo_check.R`). West10's main fit and the package placebo test are rerun under 10 random donor orders (columns of the canonical `dataprep()` permuted, pitfall 9); the range of pre-RMSPE, post gap, rank and p is reported (Abadie 2021, fn. 7). No switching rule. **Results (2026-10-02, `inference/donor_order_check.csv`, canonical + 10 orders):** the near-optimal fits (pre-RMSPE 3.530–3.552; orders 0, 4, 5, 9) give mean post gaps of −1.59% to −1.90% and rank 11 of 17 throughout; the best fit found (order 5, 3.5303) is 0.3% below the canonical 3.5411. In 6 of 10 orders the V search stops more than 1% above the best fit (3.597 twice, the solution MSCMT found, gap −4.70%; 3.69–3.77; 4.508; 5.379), with gaps from −0.21% to −5.36%. West10's rank is 10–16 of 17 in every run (p 0.588–0.941). Inference conclusion robust to donor order; single-run point estimates are not robust to optimizer failure.

**Spillovers** (`spill_trade` in `run_headline.R`; `32_spillover.R` not created, user decision 2026-09-30):
- one exclusion run, `spill_trade` (§5), with full treatment; Austria through leave-one-out or the zero-weight statement (§2.1). `no_aut` and `spill_neighbours` were removed on 2026-09-30 (§2.2).
- The thesis text must argue the **direction of the bias**. With donor spillovers s_j, the estimated gap equals the true gap minus Σ w_j s_j:
  - demand / import pull, about 1990–92: s > 0, so the gap is too negative;
  - interest rates / ERM (Bundesbank tightening, ERM crisis 1992–93): s < 0, so the gap is too little negative (conservative);
  - German investment redirected to the East: s < 0.
- The sign is therefore ambiguous a priori and changes over time. Exclusion also changes fit and composition, so report pre-RMSPE and hull position.

---

## 5. Donor exclusion rules

**Shock countries (`no_shock`).** ADH (2015, pp. 500–501) exclude donors that
"may have suffered large idiosyncratic shocks to the outcome of interest during
the study period" (they drop CAN, FIN, SWE and IRL). The rule is systematic and
applies to both arms:
- **Source:** Laeven and Valencia (IMF) *Systemic Banking Crises* database, 2026 (`Data/Raw/IMF/SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx`), sheet "Crisis Resolution and Outcomes".
- **Step 1:** keep crises that reach the post-treatment period 1989–2002: crisis end ≥ 1988 (the last pre-treatment year; 1989 before the 2026-09-29 date change) and start ≤ 2002; a crisis without an end year counts as ongoing.
- **Step 2:** of these, keep crises with an output loss above 10% (the source's definition).
- **Result:** among the ADH-16 donors only **Japan** qualifies (1997–2001, output loss 45.0%); Norway (1991–1993, 5.1%) and the United States (1988, 0%) fail step 2. Finland and Sweden (1991) qualify but are not in the pool. The 1988 cutoff adds four crises to the window (Madagascar, Nepal, Tanzania, USA), none above 10%, so the list is unchanged.
- **Why the post-period only:** ADH state the rule for the whole study period, but every exclusion they make concerns shocks after the intervention (ADH 2015 fn. 14; ADH 2010; Abadie 2021 fn. 15). A donor's post-treatment path stands in for the counterfactual; a pre-treatment shock shows up in the pre-treatment fit instead.
- **Caveat:** the source truncates crisis durations at 5 years, so a truncated end year is a lower bound; no donor is affected.
- **Script:** `R/15_shock_countries.R` → `Data/Prepared/shock_countries.csv` and `imf_crises_in_window.csv`.

**Trade exposure (`spill_trade`).**
- **Source:** CEPII TRADHIST v4 (`Data/Raw/CEPII/TRADHIST_v4.dta`; West Germany = `WDEU`), flows and GDP both in current GBP.
- **Share:** 100 × (donor exports to WDEU + donor imports from WDEU) / donor nominal GDP, mean over 1984–1988, the last five pre-treatment years (1985–1989 before the 2026-09-29 date change); **threshold ≥ 10%**.
- **Exposed:** BEL 23.4, NLD 21.8, AUT 19.7, CHE 14.2. Next: DNK 9.9 (borderline, stays in; its exclusion was covered by `spill_neighbours`, removed 2026-09-30, so the borderline case is reported with DNK's weight), NOR 8.1; all others below 7. The exposed set is the same as under 1985–1989. Arm 2 keeps 5 STAN donors (AUS, ITA, NOR, ESP, USA); there the rule coincides with the neighbour set.
- **Belgium:** TRADHIST reports Belgium–Luxembourg trade with WDEU jointly under `BEL`, so BEL's denominator is Belgian + Luxembourg GDP. The script stops if LUX–WDEU flows appear.
- **Caveats:** merchandise only; the shares were seen once before the threshold was confirmed, so report the ranking and the borderline case.
- **Script:** `R/16_trade_exposure.R` → `Data/Prepared/trade_exposure_wdeu.csv` and `trade_exposure_wdeu_yearly.csv`, read by `trade_exposed_donors()` in `R/01_specifications.R`.

---

## 6. Data inputs

All inputs are read, never modified. Raw folder names stay as delivered.

| Input | Path | Use |
|---|---|---|
| StaLa BW investment 1970–1990 (constant and current prices) | `Data/Raw/VGRdL/StaLa BaWu/Investitionen/BAI_NAnl_kon.xls`, `BAI_NAnl_jew.xls` | treated outcomes, arms 1 and 2; rate numerators |
| StaLa BW investment 1991–2002 (R1B3 BS2004) | `Data/Raw/VGRdL/StaLa BaWu/Investitionen/TabellenteilR1B3_BS2004.xlsx` (+ `TextteilR1B3_BS2004.xlsx`) | same |
| StaLa BW GDP 1970–1990 and R1B1 BS2004 | `Data/Raw/VGRdL/StaLa BaWu/BIP/` | same-vintage GDP denominator; West10 GDP per resident for the covariate footnote |
| VGRdL Revision 2005 | `Data/Raw/VGRdL/Revision 2005/` | **seam diagnosis only** |
| OECD SNA93 Table 1 | `Data/Raw/OECD/OECD SNA93.csv` | arm-1 donors; rate denominators; donors' `gfcf_share` covariate (`P51/C` over `B1_GE/C`) |
| OECD STAN08BIS | `Data/Raw/OECD/OECD,DF_STAN08BIS,...csv` | arm-2 donors |
| ADH covariates | `Data/External/Abadie et al 2015/repgermany_updated.dta` | covariates `gdp`, `trade`, `infrate`, `industry`, `schooling` (`invest60/70/80` carried, not used; stored as shares for 1960s/70s and in percent for the 1980s); `pop` for the Table 2 donor mean; MO auxiliary outcomes (`gdp`, `infrate`, `trade` are complete for 1970–1989) |
| Tian et al. data | `Data/External/Tian et al 2026/Data_Germany/` | used only by `mo_tian` (2026-09-30): `R/12_data_covariates.R` (`tian_matching_variables()`) builds Tian et al.'s nine outcomes from `all.xlsx` and their `repgermany.csv` as in `Germany.R`; `R/13_build_panel.R` (`build_tian_outcomes()`) writes them for 1985–1988 to `Data/Prepared/tian_outcomes_1985-1988.csv`. Only 1985–1990 exist, so they cannot enter the 1970/1976 designs. Cite Tian, Lee and Panchenko (2026) and OECD (SOURCES.md §4.5). |
| CEPII TRADHIST v4 | `Data/Raw/CEPII/TRADHIST_v4.dta` | `spill_trade` rule (§5) |
| Bundesbank, Fachserie 18 | `Data/Raw/Bundesbank/`, `Data/Raw/Destatis/` | descriptive chapter only |

### Candidate long-term interest-rate predictor (not yet imported)

The directly verified institutional-source combination for the ADH-16 donor pool
and treated West Germany is **OECD Economic Outlook 119 plus European Commission
AMECO**. These are candidate *annual nominal sovereign long-term interest
rates*, used as a proxy for financing conditions, not firms' borrowing rates.
The selections below were checked in the publishers' explorers on 2026-10-02;
the OECD and AMECO releases can subsequently be revised.

| Explorer and exact dataset | Select in the explorer | Needed observations and definition |
|---|---|---|
| [OECD Data Explorer — Economic Outlook 119](https://data-explorer.oecd.org/vis?bp=true&df%5Bag%5D=OECD.ECO.MAD&df%5Bds%5D=dsDisseminateFinalDMZ&df%5Bid%5D=DSD_EO%40DF_EO&dq=CHE..A&lo=5&lom=LASTNPERIODS&ly%5Bcl%5D=TIME_PERIOD&ly%5Brw%5D=MEASURE%2CCOMBINED_UNIT_MEASURE&snb=3&to%5BTIME_PERIOD%5D=false&vw=tb); SDMX dataflow `OECD.ECO.MAD,DSD_EO@DF_EO,1.5` | **Measure** → **Monetary data** → **Long-term interest rate on government bonds** (`IRL`); **Frequency of observation & Time period** → **Annual**, Start **1980**, End **1988** (clear the default “Last 5 period(s)”); **Reference area** → AUS, AUT, BEL, DNK, FRA, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA. Apply the filters and download the selected data. | All 15 listed donors have 1980–1988 values (135/135 country-years). The explorer displays the unit as **Points** (annual nominal interest-rate levels, numerically percentage points). Greece and Germany have no 1980–1988 `IRL` observations in this release. [Exact SDMX CSV query](https://sdmx.oecd.org/public/rest/data/OECD.ECO.MAD,DSD_EO@DF_EO,1.5/.IRL.A?startPeriod=1980&endPeriod=1988&dimensionAtObservation=AllDimensions&format=csvfile) (all areas; filter to the 15 codes). This is **Economic Outlook**, not the `OECD.SDD.STES:DSD_KEI@DF_KEI(4.0)` / `IRLT` Key short-term economic indicators export. |
| [European Commission Economy and Finance Data Browser — AMECO → Monetary Variables → Interest rates](https://webgate.ec.europa.eu/ecfin/redisstat/databrowser/view/ameco_chapter13-02/default/table?lang=en&category=CHAPTER13); online data code `ameco_chapter13-02` | **AMECO item** → **[ILN] Nominal long-term interest rates**; **AMECO reference area** → **[D_W] West Germany** and **[GRC] Greece**; **Time period or range** → **1980–1988**. Keep **Frequency: Annual**, **AMECO transformation: Levels (and moving arithmetic mean for time periods)**, **AMECO unit: Original units (e.g. national currency, persons, etc.)**, and **AMECO reference: No reference**. Select the explicit **West Germany** entry, not **[DEU] Germany ("linked")**. | Both series have 1980–1988 values (18/18 country-years), in **percent**. In the [Spring 2026 AMECO download](https://economy-finance.ec.europa.eu/economic-research-and-databases/economic-databases/ameco-database/download-annual-data-set-macro-economic-database-ameco_en) (last update 2026-06-03), choose **Monetary Variables**; `ameco13.zip` contains `AMECO13.TXT`, with series codes `D_W.1.1.0.0.ILN` and `GRC.1.1.0.0.ILN`. |

Together these yield 153/153 treated-plus-donor country-years for 1980–1988
in the checked releases, with no duplicate country-year keys or missing rates.
Before use, document the cross-source bond/instrument comparability and the
pre-1990 West German geography. The present 1976–1983 predictor window for
the 1984 selection cutoff would need a deliberate 1980–1983 yield window, and
the in-time placebo ending in 1979 cannot use this series as it stands. No
interest-rate data have been imported and no estimation specification has been
changed. The verification record is in `../project_context.md` (2026-10-02
“direct OECD Economic Outlook plus AMECO yields” audit).

**Seam diagnosis (`R/14_seam_diagnosis.R`; outputs in `Output/diagnostics/seam/`).**
StaLa joins two calculation statuses at 1990/91 without an overlap year. The
script compares West10 **nominal** new fixed assets (total and three branches)
from StaLa with VGRdL Revision 2005, which has one vintage across the seam. The
headline measure is the level shift 100 × [(1+g_StaLa)/(1+g_VGRdL) − 1],
benchmarked against the ordinary intervals; `shift_1990_1992_pct` separates a
lasting break from a one-year blip. Result (nominal):

| Series | Level shift 1990/91 | Pattern |
|---|---|---|
| Total | −0.17% | no break |
| Agriculture, forestry, fishing | −9.17% | blip; noisy series |
| Producing industry | −1.92% (z −3.0) | partly reverts in 1991/92 |
| Services | +0.73% | persists |

The new-assets total shows no break. The estimation series are all real (1995
prices), but this comparison uses nominal new assets, and the headline is real
GFCF: Revision 2005 has West10 GFCF only from 1991 and is chain-linked, so the
real GFCF seam cannot be tested directly against it. Two StaLa-internal steps
connect the check to the headline (`seam_price_check.csv`, review 2026-09-30):

- **Nominal → real:** the implicit deflators (nominal / real) show no break.
  Their growth at 1990/91 (GFCF 4.34%, new assets 4.46%) is in line with
  1989/90 (4.46% / 4.53%) and 1991/92 (4.08% / 4.06%), and the two deflators
  move almost identically.
- **New assets → GFCF:** the real GFCF / new-assets ratio rises from 0.977
  (1990) to 0.984 (1991) and falls back to 0.979 (1992). The change at the seam
  (+0.0070) is the largest in 1970–2002, but close to the largest ordinary one
  (−0.0063, 2001; SD of ordinary changes 0.0022). The ratio already rose in
  1990 (+0.0048), within one calculation status. The nominal ratio moves the
  same way, so this is not a price effect; whether it is statistical or
  reflects used-asset transactions around reunification cannot be told.

The continuity of the VGRdL Revision 2005 series across the seam, together
with the close relationship between new fixed assets (Neue Anlagen) and GFCF
(Bruttoanlageinvestitionen), makes a continuous headline series plausible; it
is not verified. The 1991 ratio change (+0.7%, partly reversed in 1992)
indicates the order of magnitude of a possible GFCF level shift at the seam;
it is not a bound, since the check itself rests on the continuity of Revision
2005 and on StaLa-internal relations. Branch composition at the seam is
vintage-dependent. A
classification difference (StaLa WZ 93, Revision 2005 WZ 2003) is not a
plausible explanation: only a few small activities cross the broad branches,
and it would shift the level ratio in every year. In chained data the arm-2
total is not the sum of the branches; the StaLa 1995-price data are additive.

**Aggregation of STAN donor volumes (explain briefly in the thesis).**
- STAN `GFCK` volumes are chain-linked and not additive, so producing industry (`1041` + `4500`) is not a plain sum. `R/11_data_donors.R` (`aggregate_volumes()`) follows the OECD STAN procedure (Horvát and Webb 2020, OECD STI Working Paper, https://doi.org/10.1787/ece98fd3-en, §5.2 step 7 and Annex 6): chained Laspeyres over previous-year prices by default, chained Fisher for USA, plain sum for ESP (fixed-base volumes, additive in the data).
- Check: the same method rebuilds the published STAN total `0199` from the four branches within 0.006% (0.13% for USA); a plain sum misses by up to 1.07%.
- Thesis wording (draft): "Sectoral donor investment volumes from OECD STAN are chain-linked and therefore not additive. Where a branch aggregate is not published (producing industry = industry including energy plus construction), it is aggregated following the OECD STAN procedure (Horvát and Webb 2020): components are converted to previous-year prices, summed and chain-linked (Laspeyres), with a Fisher chain for the United States and a plain sum for Spain, whose volumes are fixed-base, in line with national practice."

---

## 7. Code structure

Planned structure; scripts marked *(done)* exist, the others are placeholders.

```
SCM_Main/
├── README.md                 # this file
├── run_headline.R            # full-treatment variants step by step: fit, ADH Tables 1-2, placebos, LOO (done)
├── run_robustness.R          # main fit of every variant -> robustness table; Japan rule (done)
├── R/
│   ├── 00_setup.R            # paths, packages, seed, assert_*/write helpers (done)
│   ├── 01_specifications.R   # base_specification(arm), variant registry (modifyList deltas) (done)
│   ├── 10_data_treated.R     # StaLa loaders (done)
│   ├── 11_data_donors.R      # SNA93, STAN loaders (done)
│   ├── 12_data_covariates.R  # ADH covariates / MO auxiliary outcomes (done)
│   ├── 13_build_panel.R      # build_panels() -> Data/Prepared/<panel_id>.rds; load_panel(spec); build_tian_outcomes() (done)
│   ├── 14_seam_diagnosis.R   # StaLa vs VGRdL Rev. 2005, nominal, total + 3 branches; StaLa price check (done)
│   ├── 15_shock_countries.R  # IMF crises -> shock_countries (done)
│   ├── 16_trade_exposure.R   # TRADHIST -> trade_exposure_wdeu (done)
│   ├── 20_est_synth.R        # fit_synth(panel, specification, treated, donors, outcome) (done)
│   ├── 21_est_mult_outcomes.R # fit_multiout(...) -> Tian et al.'s fn_W (quadprog); mo_concat, mo_avg, mo_tian; Sun et al. diagnostics (done)
│   ├── 22_est_psc.R          # fit_psc(...)       -> authors' pensynth code
│   ├── 23_est_sdid.R         # fit_sdid(...)      -> synthdid (appendix, optional)
│   ├── 30_inference.R        # ADH permutation: Synth::synth_mspe_test() on the package placebos, checked against paths.csv (done); conformal (augsynth) planned
│   ├── 36_placebo_check.R    # own fit_synth() placebo loop against Synth::synth_placebos() (check)
│   ├── 37_mscmt_check.R      # MSCMT::improveSynth() and exact inner W for the blocks main fit (check)
│   ├── 38_donor_order_check.R # main fit and package placebo test under random donor orders (robustness)
│   ├── 39_conformal_band.R   # Synth 1.2-0 prediction band (synth_inference) with in-time diagnostic
│   ├── 41_conformal_cwz.R    # CWZ conformal inference (scinference) for full_path, in-time diagnostic, comparison with the band
│   ├── 34_holdout_check.R    # headline and two_avg fitted to 1984, held out 1985-1988 (done)
│   └── 40_outputs.R          # per-run tables and figures for the thesis
├── Data/
│   ├── Raw/                  # as delivered, read-only
│   ├── External/             # third-party data, read-only
│   └── Prepared/             # derived panels
└── Output/
    ├── gfcf_total/<variant>/ # run_headline.R (full_path, blocks3, spill_trade, rate; two_avg superseded): fit.csv, weights.csv (ADH Table 1), balance.csv (ADH Table 2),
    │                         #   v.csv, paths.csv (main, in-time, in-space, LOO; default and optimum path),
    │                         #   specification.rds, run record; inference/ (30_: permutation tables, figures)
    ├── new_assets_branch/<variant>/  # the same, one block per outcome
    ├── diagnostics/          # seam diagnosis, optimizer check, holdout
    └── summary/              # run_robustness.R: robustness_table.csv, robustness_weights.csv, robustness_paths.csv, run record
```

Code folder and file names are English.

**Design principles.**
1. **The specification is the single source of truth.** Each specification is a plain list. Variants are `modifyList(base_specification(arm), delta)`; `complete_specification()` derives every window from the choices. Each result folder holds its `specification.rds`.
2. **All estimators share one interface.** Every `fit_*()` takes `(panel, specification, treated, donors)` and returns the same object: `weights`, `path` (year, treated, synthetic), `gap`, `rmspe_pre`, `rmspe_post` and `extra`, so placebos and leave-one-out call the same code. `fit_synth()` also takes `outcome` (arm 2 has four outcomes, fitted separately).
3. **Preparation is separate from estimation.** Panels are built once into `Data/Prepared/`, and estimation only reads them. Raw inputs are checked only when a loader reads them (`input_file()`), so estimation runs from the committed panels without the raw data.
4. **Plain entry scripts, no framework.** `run_headline.R` runs the headline, and any variant with `checks = "full"` given as an argument, step by step (specification → panel → `dataprep()`/`synth()` → path, fit, ADH Tables 1–2 → in-time and in-space placebos, leave-one-out → results and run record). `run_robustness.R` fits every variant once for the robustness table; `30_inference.R` tests. Figures get an equally short script. A caching runner (`run_variants()`, cache keys) was planned and dropped as unnecessary for this project (user decision 2026-09-30).
5. **Explicit seeds** where anything is stochastic, and a run record (input MD5s, `sessionInfo()`) next to every result.

**Prepared panels (`R/13_build_panel.R`).**
- A panel depends only on arm, outcome measure and normalization window, as `panel_id` encodes (e.g. `gfcf_total_index_1976-1978`, `gfcf_total_rate`). Each panel holds all outcomes and the full donor pool of its arm (ADH-16 / STAN-8), so donor exclusions, leave-one-out and outcome selection happen at estimation. Years 1965–2002; outcomes from 1970 (arm 1) / 1976 (arm 2).
- Long format, one row per outcome × unit × year. Volume-index panels: `level_real`, `investment_index`. Rate panels: `investment_nominal`, `gdp_nominal`, `investment_rate` = 100 × investment / total GDP (branches also over total GDP). Both carry `level_unit`, the ADH predictors, ADH `pop` (not a predictor; it weights the donor mean in the ADH Table 2 balance table, using the last pre-treatment year where ADH use 1990) and the investment covariate `gfcf_share` (100 × nominal GFCF / nominal GDP, the total economy; West10 from StaLa, donors from SNA93 `P51/C` over `B1_GE/C`; complete 1970–2002, NA before; equal to the arm-1 rate outcome).
- Rate sources: West10 StaLa nominal investment over same-vintage StaLa nominal GDP; arm-1 donors SNA93 `P51/C` over `B1_GE/C`; arm-2 donors STAN nominal `GFCF` over SNA93 `B1_GE/C` (a guard checks STAN total GFCF against SNA93 `P51/C` to catch currency or unit mismatches).
- **ADH covariates are kept as published for all years.** The treated unit's values from 1989 on are in the panel but **must not be used** as predictors or reported as effects (§9, pitfalls 5 and 12). No predictor window reaches 1989 (`timing_1990`: 1990).
- `build_panels()` covers every ready, optional, conditional and reference specification and its in-time placebo, and checks each panel against every run using it. Under the fixed base all index variants of an arm, and their in-time placebos, share one panel (`*_index_1976-1978`); 4 panels in total since 2026-09-30: the two base panels and the two rate panels (the four `norm_preperiod` panels, 1970–1988 / 1976–1988 and their in-time panels 1970–1979 / 1976–1982, were deleted with the variant; 8 panels from 2026-09-29 to 2026-09-30).

---

## 8. Validation and milestones

Checks are inline `stopifnot`-style asserts, not separate audit reports:
- unique keys and the expected units and years after every import, join and reshape;
- no missing values in any estimation window;
- the Länder sums reconcile with the published StaLa aggregates;
- **control ids in ascending order before `Synth::dataprep()`** (known labelling quirk);
- `Y0 %*% w` equals the synthetic path;
- MD5 checksums of the raw inputs in an input manifest, plus `sessionInfo()`
  (`write_run_record()`): written next to the outputs of `run_headline.R`, `run_robustness.R`, `30_`, `33_` and `34_`
  (`input_manifest.csv`, `session_info.txt`; inputs not present locally are
  listed with `present = FALSE`).

**Milestone 1 (met 2026-09-27, historical):** under the predecessor's settings
(whole-pre-period normalization, ADH cross-validation with the predecessor's
windows, Synth's default optimizer) the pipeline reproduced the
`StaLa_Baseline` arm-1 numbers exactly: pre-RMSPE 4.06, mean post gap −5.74%,
weights FRA 0.431, CHE 0.254, GRC 0.189, NLD 0.126. The variant that did this
(`cv_reference_preperiod`) was removed on 2026-09-29 with the new design (1989
date, ADH windows); it is in Git up to `99fd2bc`. The planned p-value code
check (0.353) is therefore dropped. Results of the new design are interpreted
only once `30_`/`31_` exist; earlier variant runs are code tests.

**Numerical check of the headline:** every full-path fit reports the directly
computed minimum of the pre-treatment outcome-path error (`LowRankQP`) and the
weights and path at that minimum (`extra$outcome_path_optimum`) next to
Synth's fit. It documents how close the numerical V search comes; it does not
stop a fit. Headline (2026-09-29, 1989 date): arm 1 at the minimum (3.330);
arm-2 total 3.199 vs 3.185, agriculture 3.773 vs 3.758, producing industry
2.686 vs 2.542, services 3.105 vs 3.053. All runs of the arm-1 headline:
`33_optimizer_check.R` (§2.5).

---

## 9. Implementation pitfalls (check when implementing)

1. `augsynth_multiout()` defaults to `progfunc = "Ridge"`, which is **augmented** SCM. Pure MO-SCM needs `progfunc = "None", scm = TRUE`.
2. `fixedeff`: the package default is FALSE; the paper uses de-meaned estimators, so set TRUE. Verify that this reproduces Sun et al. eq. (1).
3. Standardization: the paper divides by each outcome's pre-treatment SD. `augsynth` uses the SD across control units (`avg`) or 1/(√T_k·SD) (`concat`). Check whether the difference matters.
4. `avg` needs identical pre-periods for all outcomes, which is why the annual ADH series are used for the MO auxiliary outcomes.
   *Resolved 2026-09-30 for pitfalls 1–4 and 7:* the project does not use `augsynth_multiout()` but Tian et al.'s code (§3), de-meaned, one SD per series, and `multiout_diagnostics()` (singular values; held-out fit). The cross-check with `augsynth_multiout()` found a further pitfall: its weights are labelled in the order of the data's rows but fitted on units sorted alphabetically, so with the project's unit-id order the labels are wrong (weights off by up to 0.31); sort the units alphabetically before calling it.
5. Post-1990 ADH values: the treated unit's values from 1990 on are affected by the treatment, and the ADH "West Germany" row mixes territories after 1990 (`pop` unified Germany from 1991; `gdp` West German, Berlin undocumented; `trade`, `infrate`, `industry`, `schooling` national series of undocumented territory). In MO runs they may enter the fit as post-period auxiliary values but must never be read as effects. The ADH file has post-1990 gaps: treated `trade` 1991–2002, treated `infrate` 2000–2002, treated `industry` 1990–2002; donor `trade` ends in 1998. `21_est_multiout.R` must handle these NAs explicitly. *(2026-09-30: `21_est_mult_outcomes.R` uses the auxiliary series only over the fit years, where they are complete, and stops on any missing value.)*
6. Sun et al. §4.5 recommend a combined-weights sensitivity. Check whether `combine_method = "avg_concat"` implements it. *(2026-09-30: not implemented in `21_`; open, §10.)*
7. Sun et al. §4.5 low-rank diagnostics: singular values of the stacked, standardized pre-treatment matrix; held-out fit per outcome.
8. Conformal inference runs on the `augsynth` fit (outcome path, no V, no covariates). Its closest Synth counterpart is `outcome_only`; the headline also carries the covariates.
9. `Synth::dataprep()` mislabels X0/Y0 unless control ids are ascending. `fit_synth()` sorts and asserts this.
   Synth's default V optimizer can stop early (arm-1 in-time placebo: RMSPE 2.58 against an attainable 1.99), and where it stops depends on the ipop settings (§2). Compare `rmspe_pre` with `extra$outcome_path_optimum_rmspe` for every full-path run, including placebos.
   Covariate windows move with the last pre-treatment year (`covariate_window()`, `schooling_points()` in `01_specifications.R`, 2026-09-29): the one-stage designs average `gdp`, `trade`, `infrate`, `industry` and `gfcf_share` over the last 8 (arm 1) / 6 (arm 2) pre-treatment years; schooling at the last two five-yearly observations before the window's last year (ADH's rule). Baseline 1981–1988 / 1983–1988 and 1980/1985; `backdate` arm 1 1975–1982 and 1975/1980; in-time placebo arm 1 1972–1979 and 1970/1975. `check_stage_windows()` stops if a schooling year or a window lies after the fit window, and under cross-validation if the training window reaches the validation window.
10. Seam diagnosis: the comparison with Revision 2005 is nominal only; a real comparison would need a validated self-chained index. The real headline is linked to it only by the StaLa-internal price check (`seam_price_check()`, §6).
11. Penalized SC (`22_est_psc.R`), from the authors' code (`Data/External/Abadie and L'Hour replication set/pensynth/`, SOURCES.md §4.4):
    - Objective (`functions/wsoll1.R`): min over the simplex of ‖X1 − X0 w‖²_V + λ Σ_j w_j ‖X1 − X0_j‖²_V, solved with `LowRankQP`. `TZero()` sets weights below 1e-6 to zero and rescales them to sum 1.
    - V is the identity and is never optimized. Standardization here: each predictor divided by its SD across all units (treated and donors), without centring, as `Synth::synth` scales predictors, computed once on the full sample.
    - λ grid of the paper: 0, 1e-5, 0.01, 0.1, 0.15, then 0.25–4.95 by 0.1 (53 values); seed 12071990.
    - λ selection: leave-one-out over the donors. Each donor in turn plays the treated unit and gets a penalized synthetic control from the other donors (treated unit excluded). Its placebo effects are its gaps over the run's post-treatment years, pooled over donors and years. The primary λ minimizes their RMSE; the bias-optimal λ is reported as well; ties go to the smallest λ. All donors enter.
    - λ is re-selected by the same rule in every placebo and leave-one-out run (the paper's permutation test holds λ fixed at 0.1).
    - Full-path form only.
12. ADH covariates: the territory is **not documented** by ADH. Only `pop` is verifiably the former territory including Berlin-West to 1990. For `gdp` before 1990, former territory and West10 cannot be told apart (0.3% per resident, below the PPP uncertainty). Footnote wording: "territory not documented by ADH; pre-1989 values only; West10 is 99.6–99.9% of the former territory per resident; most covariates are national". See `R/12_data_covariates.R` (`adh_variable_catalog$treated_territory`). ADH use post-1990 values only for `gdp`, their outcome.
13. `scinference`'s default `lsei_type = 1` (`limSolve::lsei`, Fortran solver) fails at many null values of the test inversion: `IsError = TRUE` and negative weights (down to −18), which the package does not check (found 2026-10-04: 2,832 of 8,414 grid fits in arm 1 failed; the decision at the 10% level differed at 2,050 grid values). The failed fits split the accepted sets into spurious pieces far from the gap (e.g. 1990: [−13, 12] plus [66, 242]). `lsei_type = 2` (quadprog) failed in none of 42,070 grid fits of the five outcomes, never had a larger residual sum of squares than a successful type-1 fit, and gives one interval per year. `41_conformal_cwz.R` therefore sets `lsei_type = 2` (`inference$cwz_lsei_type`) and checks with a per-year sweep through the public function that every accepted set is one interval with the package's bounds.

---

## 10. Open decisions and to-dos

- [x] **ADH Table 1 regression weights** (user decision 2026-09-30): dropped. ADH's Table 1 compares the synthetic weights with the implicit weights of a regression; those are undefined for the full-path headline (more regressors than donors: 19 + 6 vs 16 in arm 1, 13 + 6 vs 8 in arm 2). Table 1 reports the synthetic weights only; `fit_synth()` no longer computes regression weights.

- [x] Covariate observation points under moved dates (§9, pitfall 9): shifted with the last pre-treatment year (2026-09-28; windows of the last 8 / 6 years since 2026-09-29).
- [x] Deleted the three prepared panels no longer produced after the 2026-09-29 rebuild (`gfcf_total_index_1970-1974.rds`, `gfcf_total_index_1970-1989.rds`, `new_assets_branch_index_1976-1989.rds`; user confirmation 2026-09-30).
- [ ] Thesis text: short paragraph on non-unique V and early optimizer stops, with `33_optimizer_check.R` as evidence (§2.5 footnote draft).
- [ ] Implement the arm-2 common-weights run (branches with the total's W, after Born et al. 2019; design fixed in §2.3).
- [x] Rerun `33_optimizer_check.R` to write its run record (2026-09-30, user request): all result CSVs byte-identical to the previous run.
- [ ] Synchronize `renv`: packages used by project code but not recorded (`boot`, `commonmark`, `digest`, `jsonlite`). Proposed: `.renvignore` for `External/` and `tmp/`, then `renv::snapshot(packages = c("boot", "commonmark", "digest", "jsonlite"), update = TRUE)`. Not yet run (permission).
- [ ] SDID only if time and space allow.
- [ ] Inclusive SCM as outlook or later extension.
- [ ] Thesis text: briefly explain the aggregation of chain-linked STAN donor volumes in the data section; draft wording in §6.
- [ ] Thesis text: footnote on the ADH covariates' territory (§9, pitfall 12) and on the headline design (§2.5).
- [x] Registry (`01_specifications.R`) matched to the decisions of 2026-09-30: `no_aut`, `spill_neighbours`, `norm_preperiod` removed; `no_shock` conditional; `rate` in the main text; `checks = "full"` for `baseline`, `two_avg`, `spill_trade`, `rate`; the four unused `norm_preperiod` panels deleted (user confirmation).
- [x] Variant runs (2026-09-30): full treatment for `baseline`, `two_avg`, `spill_trade`, `rate` (`run_headline.R` with variant ids), permutation test for all four (`30_`), robustness table with every main fit (`run_robustness.R`).
- [x] Japan rule (§2.1): automated in `run_robustness.R`; triggered for `adh_cv` and `backdate` (arm 1), both also reported without JPN.
- [ ] Thesis text: Japan (crisis 1997–2001, zero weight) and Austria (zero weight or leave-one-out) sentences (§2.1); argument for the 1976–1978 base instead of whole-pre-period normalization (§2.5).
- [ ] Conformal inference: later, possibly for both the headline and the multiple-outcome variants (user, 2026-09-30).
  - 2026-10-04: implemented for discussion: the Synth 1.2-0 band (`39_`, `blocks3` and `full_path`) and the CWZ procedure with `scinference` (`41_`, `full_path` only; §4). Open: which result the thesis reports; the `augsynth` cross-check; CWZ for the multiple-outcome variants.
- [ ] Multiple outcomes (`21_est_mult_outcomes.R`, 2026-09-30): decide whether `mo_concat` (arm 2 in the main text) gets full treatment (placebos, leave-one-out, permutation test as in Tian et al. Online Appendix B.3.3; `fit_multiout()` already has the `fit_synth()` interface), whether to add Sun et al.'s combined-weights sensitivity, and whether `mo_avg` stays in arm 1, where it averages GFCF with inflation and trade openness.
- [ ] `two_avg`, arm 2: stronger searches (optimx "All", genoud) as for arm 1, to be discussed with the supervisor first (user decision 2026-09-30); what it takes and the consequences until then: §2.5.
- [ ] `spill_trade` holdout: `34_holdout_check.R` covers `baseline` and `two_avg` only; the user's criterion for giving `spill_trade` more weight rests on holdout performance (project_context.md, entry of 2026-09-30), so its holdout (at the default and the attainable optimum) is needed after the thresholds are fixed.
- [ ] Open: operational thresholds for the user's `spill_trade` criterion (better holdout performance, or similar holdout performance with more confidence in the design; recorded 2026-09-30 before its results): what counts as similar held-out RMSPE, and which pre-treatment diagnostics count as more robust. Its post-1989 results (2026-09-30) must not enter the choice.
