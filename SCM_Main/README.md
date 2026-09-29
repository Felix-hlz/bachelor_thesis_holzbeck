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
| Classic SCM | `20_est_synth.R` | done; Milestone 1 reproduced (fit and weights) |
| Multiple outcomes, penalized SC, SDID | `21_`–`23_` | not started |
| Inference, falsification, spillovers | `30_`–`32_` | not started |
| Normalization check | `33_cv_normalization_check.R` | done (§2.5) |
| Pre-treatment holdout check | `34_holdout_check.R` | done (§2.5) |
| Outputs, summaries, runner | `40_`, `50_`, `run_all.R` | not started |

Run order from the repository root: `15` → `16` → `13` (then `14`, `20`, `33`, `34`).
`01_specifications.R` reads the outputs of `15` and `16`.

---

## 1. Design in brief

| | Arm 1 (headline) | Arm 2 (branches) |
|---|---|---|
| Treated outcome | West10 real **gross fixed capital formation** (Bruttoanlageinvestitionen), StaLa BW delivery, ESVG 1995 before Revision 2005, 1995 prices | West10 real **new fixed assets** (Neue Anlagen): agriculture, producing industry, services (total = their sum) |
| Donor outcome | OECD SNA93 Table 1, `P51` / `V` | OECD STAN08BIS `GFCK` by branch |
| Donor pool | ADH-16: AUS, AUT, BEL, DNK, FRA, GRC, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA | the 8 ADH donors complete from 1976: AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA |
| Pre-period | 1970–1989 | 1976–1989 |
| Treatment / post | 1990 / 1990–2002 (ADH timing) | 1990 / 1990–2002 |
| Outcome scaling | index, own 1976–1978 mean = 100 | index, own 1976–1978 mean = 100 |
| Headline design | full outcome path plus ADH covariates, V by the pre-treatment outcome fit (§2) | same |

- **Normalization base 1976–1978** for both arms: a common, multi-year anchor
  inside every fit window, including the in-time placebos' (§2.5).
- **Gaps are in index points** (each unit's 1976–1978 mean = 100), not in euros
  or in percent of GDP. Relative gaps are gap / synthetic in percent. Every
  table and figure states which one it shows.
- **Arm 2 concept caveat:** the treated outcome is new fixed assets, while the
  donors report GFCF. Results are described as West10 new-assets outcomes
  relative to counterfactuals built from donor sectoral GFCF. The StaLa
  GFCF/new-assets bridge bounds the size of this mismatch.
- **Pre-period and every predictor window end in 1989:** the Berlin Wall fell in
  November 1989, so values from 1990 on are no longer pre-treatment. This
  deliberately deviates from ADH (2015), whose predictor windows run to 1990.

---

## 2. Specification plan

Principle: **one baseline per arm, plus variants that change one dimension at a
time.** There is no full cross-product of all choices. Every variant is fixed
before its results are seen.

**Baseline.** The classic `Synth` estimator with the ADH donor pool of the arm
and the ADH covariates, with V chosen by the pre-treatment outcome fit (ADH 2015,
fn. 17). It comes in two forms:

| Form | Variant id | Outcome predictor | V | Role |
|---|---|---|---|---|
| full path | `baseline` | every pre-period year of the outcome | chosen by Synth's numerical search on the pre-treatment outcome fit (one stage) | **headline** |
| block averages | `block_avg` | the outcome averaged over 5-year blocks (arm 1: 1970–74, 75–79, 80–84, 85–89; arm 2: 1976–79, 80–84, 85–89) | chosen by the same search | sensitivity |

- **Optimizer (both forms):** Synth's default `optimxmethod`
  (Nelder-Mead, BFGS) with the ipop settings of ADH's `rep_updated.r`
  (`Margin.ipop = 0.005`, `Sigf.ipop = 7`, `Bound.ipop = 6`). Synth fixes its
  optimx tolerances internally; only the ipop settings of the W step can be
  set. These settings came closest to the attainable full-path fit (within 1%
  in all five series). Synth's default ipop settings and a tighter margin
  (5e-5) stopped further away, up to 19% in arm-2 total, where the donor
  weights and the mean post gap changed strongly (−1.5% vs −12% to −14%).
  The result of the numerical V search thus depends on solver settings;
  `fit_synth()` reports the attainable full-path pre-RMSPE
  (`extra$outcome_path_optimum_rmspe`) next to every full-path fit.
- **Headline and covariates.** The covariates enter with the V weights the
  search finds (headline: 9–23% of V in total). With the full outcome path, V
  is not unique: several V, including ones with zero covariate weight, reach
  (nearly) the same outcome fit (Kaul, Klößner, Pfeifer and Schieler 2022).
  The reported V is therefore one of many near-equivalent solutions, and the
  thesis explains this. V and the covariate balance are reported;
  `outcome_only` is the outcome-only benchmark.
- `baseline_specification(arm)` returns the headline form; variants are deltas
  against it. The Synth variants of §2.1 run on both forms, except
  `mo_concat`/`mo_avg` (a different estimator).
- `rate`, `norm_preperiod` and `norm_first_half` run on the headline form only;
  `psc` on the full path (the authors match every pre-treatment outcome value
  as a separate predictor; §9, pitfall 11).
- **ADH cross-validation is not used for results** (§2.5). It is kept as a
  documented reference (`cv_reference`, `cv_reference_preperiod`), fitted but
  without placebos.

### 2.1 Main text

| Variant id | Arm | Change against baseline |
|---|---|---|
| `baseline` | 1, 2 | headline: full outcome path plus ADH covariates; V by Synth's one-stage numerical search on the pre-treatment outcome fit |
| `block_avg` | 1, 2 | sensitivity: 5-year outcome averages plus ADH covariates; V by the same search |
| `no_shock` | 1, 2 | donors in `shock_countries` excluded (§5). Currently JPN in arm 1; no STAN-8 donor qualifies, so in arm 2 the variant equals the baseline. |
| `donors_stan76` | 1 | GFCF against the STAN-8 donors from 1976: bridge between the arms (same concept, other donors) |
| `timing_ant89` | 1, 2 | 1989 treated as anticipation year |
| `backdate` | 1, 2 | treatment date moved back (Abadie 2021): to **1984** when the pre-period starts in 1970 (arm 1), to **1987** when it starts in 1976 (arm 2 and `donors_stan76`) |
| `no_aut` | 1, 2 | Austria excluded (main spillover candidate). In arm 2 it coincides with the LOO run without AUT; in arm 1 AUT has zero weight, so LOO does not cover it. |
| `spill_neighbours` | 1 | spillover stage B: all direct neighbours excluded (AUT, BEL, CHE, DNK, FRA, NLD) |
| `spill_trade` | 1, 2 | donors whose merchandise trade with West Germany is ≥ 10% of donor GDP (mean 1985–1989) excluded (§5). Arm 1 drops AUT, BEL, CHE, NLD; arm 2 drops AUT, BEL, NLD. |
| `mo_concat`, `mo_avg` | 2 | multiple-outcome SCM on the three branches (Sun, Ben-Michael and Feller 2025), via `augsynth_multiout` |

Each variant runs with in-space placebos, the in-time placebo (arm 1: 1980;
arm 2: 1983) and leave-one-out.

### 2.2 Appendix

| Variant id | Arm | Content |
|---|---|---|
| `rate` | 1, 2 | nominal investment / nominal GDP. The West10 GDP comes from the same StaLa vintage; branches use **total GDP**. ADH `invest60/70/80` are dropped as predictors. Donors: SNA93 `P51/C` over `B1_GE/C`; arm 2 uses STAN nominal branch GFCF over SNA93 GDP. Headline form only. |
| `psc` | 1 (2) | penalized SC (Abadie and L'Hour 2021) against non-unique weights, using the authors' code (§3). Full-path form only; V = identity on predictors standardized by their SD across all units; λ by leave-one-out over the donors (§9, pitfall 12). |
| `mo_concat`, `mo_avg` | 1 | the GFCF path plus ADH annual **GDP per capita (`gdp`), inflation (`infrate`) and trade openness (`trade`)**, 1970–1989, via `augsynth_multiout` |
| `sdid` | 1, 2 | synthetic DiD (`synthdid`). **Only if time and space allow.** Report the time weights λ. |
| `norm_preperiod` | 1, 2 | index normalized over the whole pre-period, as in the predecessor. Headline form. |
| `norm_first_half` | 1 | index normalized over 1970–1974 (for arm 2 the first half of the training window equals the baseline base). Headline form. |
| `outcome_only` | 1, 2 | reference: full outcome path without covariates; outcome-only benchmark for the headline's fit and weights. |
| `cv_reference` | 1, 2 | reference: ADH (2015) cross-validation, one outcome average, base 1976–1978. Not used for results (§2.5). |
| `cv_reference_preperiod` | 1, 2 | reference: ADH cross-validation with the predecessor's whole-pre-period normalization; reproduces the predecessor (Milestone 1, §8). |

### 2.3 Priorities and potential changes (not decided)

- **Fixed commitments:** the baseline of both arms with its full set of checks
  (in-space and in-time placebos, leave-one-out, `backdate`), and the
  multiple-outcome variants `mo_concat`/`mo_avg` (promised to the supervisor).
- **Potential reduction if time runs short** (proposal only; no variant is
  dropped): core `baseline`, `block_avg`, `no_shock`, `spill_trade`, `backdate`;
  secondary `timing_ant89`, `no_aut`, `spill_neighbours`, `donors_stan76`;
  appendix `rate`, `psc`, `sdid`, `norm_*`. Running the §2.1 variants on the
  headline form only would halve the placebo runs; the block-average form is
  also the slow one (numerical V search, about 30–60 s per fit).

### 2.4 Outlook / not planned

- Inclusive SCM (Di Stefano and Mellace; working paper) for the spillover on Austria, if time allows.
- A re-estimation on VGRdL Revision-2005 data, **only after establishing that
  GFCF and new fixed assets are very well comparable**: Revision 2005 has West10
  new assets for 1970–2008 but West10 GFCF only from 1991, so the pre-period
  would have to use new assets. Not decided. Local data for the comparability check:
  - StaLa West10 GFCF against new assets, 1970–2002;
  - VGRdL r1b3 West10 GFCF (table 1) against new assets (2.1/6.1), 1991–2008;
  - Destatis Fachserie 18 Reihe 1.5 GFCF, tables 3.9/3.10, against r3b1 new assets, former territory, 1970–1991 (same vintage and territory).
- Additional investment-specific covariates: none.
- SCMs on Bundesbank or Fachserie 18 data: descriptive only (public vs private, construction vs equipment).

### 2.5 Design notes

- **Normalization base 1976–1978.** Normalizing each unit's index over the
  whole pre-period makes every unit's pre-period mean 100. Under ADH
  cross-validation the training outcome predictor is then a function of the
  unit's growth into the validation window, i.e. of validation-window outcomes.
  The fixed base 1976–1978 avoids this, is a common anchor for both arms, and
  lies inside every fit window, including the in-time placebos' (1970–1979 /
  1976–1982). `01_specifications.R` enforces these conditions.
- **Why ADH cross-validation is not used** (evidence in `project_context.md`,
  2026-09-28; `33_cv_normalization_check.R`, `34_holdout_check.R`):
  1. with the whole-pre-period base it leaks validation-window information into
     the training predictors;
  2. without the leak, transferring V from the training to the main stage fails
     (arm 1: validation-window RMSPE 3.89 with the training weights, 11.65
     after the transfer), and the final fit is poor (arm 1 pre-RMSPE 10.09
     against 3.30 for the full path), with almost no V on the outcome;
  3. in a pre-treatment holdout check the full path predicts better in arm 1 and
     services;
  4. choosing V by the outcome fit over the whole pre-period is the alternative
     of ADH (2015, fn. 17) and avoids the transfer; the pre-period is short
     (20 / 14 years).
- **Pre-treatment holdout** (`34_holdout_check.R`): fitting only to a cutoff
  before 1990, every design over-predicts West10 investment in the late 1980s
  (full path, cutoff 1985: mean gap −10.6% in 1985–1989). This weakens the
  credibility of interpreting the small post-reunification gap as a causal
  effect, despite the close full-sample pre-treatment fit; it is reported with
  the headline.
- **Footnote for the headline (draft, to adapt in the thesis):** "Every pre-treatment value of the outcome enters as a separate predictor, together with the ADH covariates, and V is chosen so that the synthetic control minimizes the outcome MSPE over the whole pre-treatment period (Abadie, Diamond and Hainmueller 2010; 2015, fn. 17). V is found numerically with the Synth package's default optimizer. With the full outcome path, V is not unique: many V, including ones that place no weight on the covariates, attain (nearly) the same outcome fit (Kaul, Klößner, Pfeifer and Schieler 2022). The V reported in Table X is one such solution; the covariates receive [x]% of it in total and their balance is shown in Table Y."

---

## 3. Estimators and packages

**Rule:** whenever a top paper ships a package, use that package and cite it
correctly rather than implementing the method oneself.

| Method | Package / code | Cite | In `renv` |
|---|---|---|---|
| Classic SCM | `Synth` | ADH 2010, 2015; Abadie, Diamond and Hainmueller (2011, JSS) | yes |
| ADH in-space placebos | own loop following `rep_updated.r` (no package function) | ADH 2010, 2015 | – |
| Conformal inference | `augsynth`, `summary(..., inf_type = "conformal")` | Chernozhukov, Wüthrich and Zhu (2021, JASA); Ben-Michael, Feller and Rothstein (2021, JASA) | yes (0.2.0) |
| Multiple outcomes | `augsynth::augsynth_multiout`, `combine_method = "concat"` / `"avg"` | Sun, Ben-Michael and Feller (2025, REStat); Tian, Lee and Panchenko (2026, Econometrics Journal) | yes |
| Penalized SC | authors' code, <https://github.com/jeremylhour/pensynth> (MIT licence, © 2024 Jérémy L'Hour; scripts, not a package). Local clone: `Data/External/Abadie and L'Hour replication set/pensynth/` (SOURCES.md §4.4). Copy the paper-specific functions and keep the licence notice. Solver `LowRankQP` 1.0.6 (CRAN). | Abadie and L'Hour (2021, JASA) plus the repository; Ormerod and Wand (`LowRankQP`) | copied code; `LowRankQP` yes |
| SDID | `synthdid` | Arkhangelsky et al. (2021, AER) | yes |

Specification choices follow the respective paper as closely as possible. For
multiple outcomes this means `fixedeff = TRUE`, i.e. de-meaned estimators as in
Sun et al. §2 eq. (1), even though the package default is FALSE, and the Sun et
al. §4.5 diagnostics.

---

## 4. Inference, falsification and spillovers

**Inference** (`R/30_inference.R`):
- ADH permutation over all units. The test statistic is the post/pre RMSPE ratio, and the p-value uses **all** units.
- Conformal inference via `augsynth`. It runs on the outcome-path SCM fit, not on the Synth object with V, so report the `augsynth` point estimate next to Synth.
- Spaghetti plots are shown twice: with all units, and filtered to pre-period **MSPE** ≤ 5× the treated unit's (ADH 2010). The filter is used **only** for the plots, never for p-values.

**Falsification** (`R/31_falsification.R`):
- in-time placebos and leave-one-out (donors with weight > 0.001, full re-estimation);
- the in-time placebo (arm 1: 1980, fit 1970–1979; arm 2: 1983, fit 1976–1982) uses the same design and the same 1976–1978 base as the main run; the base lies inside its fit window, so no year after the placebo date enters any unit's scale. (Normalizing over the placebo's whole fit window, as the predecessor did over the whole pre-period, would make the mean placebo gap after the placebo date mechanically equal minus the mean gap before it; the predecessor's in-time results are therefore not falsification evidence.);
- donor-order / V-stability audit (Klößner et al. 2018; `Synth` V is not unique).

**Spillovers** (`R/32_spillover.R`):
- exclusion runs `no_aut`, `spill_neighbours` (stage B) and `spill_trade` (§5).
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
- **Step 1:** keep crises that reach the post-treatment period 1990–2002: crisis end ≥ 1989 (the last pre-treatment year) and start ≤ 2002; a crisis without an end year counts as ongoing.
- **Step 2:** of these, keep crises with an output loss above 10% (the source's definition).
- **Result:** among the ADH-16 donors only **Japan** qualifies (1997–2001, output loss 45.0%); Norway (1991–1993, 5.1%) fails step 2. Finland and Sweden (1991) qualify but are not in the pool.
- **Why the post-period only:** ADH state the rule for the whole study period, but every exclusion they make concerns shocks after the intervention (ADH 2015 fn. 14; ADH 2010; Abadie 2021 fn. 15). A donor's post-treatment path stands in for the counterfactual; a pre-treatment shock shows up in the pre-treatment fit instead.
- **Caveat:** the source truncates crisis durations at 5 years, so a truncated end year is a lower bound; no donor is affected.
- **Script:** `R/15_shock_countries.R` → `Data/Prepared/shock_countries.csv` and `imf_crises_in_window.csv`.

**Trade exposure (`spill_trade`).**
- **Source:** CEPII TRADHIST v4 (`Data/Raw/CEPII/TRADHIST_v4.dta`; West Germany = `WDEU`), flows and GDP both in current GBP.
- **Share:** 100 × (donor exports to WDEU + donor imports from WDEU) / donor nominal GDP, mean over 1985–1989; **threshold ≥ 10%**.
- **Exposed:** BEL 23.4, NLD 21.5, AUT 20.1, CHE 14.6. Next: DNK 9.9 (borderline, stays in; its exclusion is covered by `spill_neighbours`), NOR 7.6; all others below 7.5. Arm 2 keeps 5 STAN donors (AUS, ITA, NOR, ESP, USA); there the rule coincides with the neighbour set.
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
| OECD SNA93 Table 1 | `Data/Raw/OECD/OECD SNA93.csv` | arm-1 donors; rate denominators |
| OECD STAN08BIS | `Data/Raw/OECD/OECD,DF_STAN08BIS,...csv` | arm-2 donors |
| ADH covariates | `Data/External/Abadie et al 2015/repgermany_updated.dta` | covariates; `pop` for the Table 2 donor mean; MO auxiliary outcomes (`gdp`, `infrate`, `trade` are complete for 1970–1989) |
| Tian et al. data | `Data/External/Tian et al 2026/Data_Germany/` | **not used** for estimation (only 1985–1990). `all.xlsx` is loaded by `R/12_data_covariates.R` as a pool of candidate further MO outcomes; no registered specification uses it; adding one needs a decision. Cite Tian, Lee and Panchenko (2026) and OECD (SOURCES.md §4.5). |
| CEPII TRADHIST v4 | `Data/Raw/CEPII/TRADHIST_v4.dta` | `spill_trade` rule (§5) |
| Bundesbank, Fachserie 18 | `Data/Raw/Bundesbank/`, `Data/Raw/Destatis/` | descriptive chapter only |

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

The total is clean; branch composition at the seam is vintage-dependent. A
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
├── run_all.R                 # switches + run_variants() calls + summaries
├── R/
│   ├── 00_setup.R            # paths, packages, seed, assert_*/write helpers (done)
│   ├── 01_specifications.R   # baseline_specification(arm), variant registry (modifyList deltas) (done)
│   ├── 10_data_treated.R     # StaLa loaders (done)
│   ├── 11_data_donors.R      # SNA93, STAN loaders (done)
│   ├── 12_data_covariates.R  # ADH covariates / MO auxiliary outcomes (done)
│   ├── 13_build_panel.R      # build_panels() -> Data/Prepared/<panel_id>.rds; load_panel(spec) (done)
│   ├── 14_seam_diagnosis.R   # StaLa vs VGRdL Rev. 2005, nominal, total + 3 branches (done)
│   ├── 15_shock_countries.R  # IMF crises -> shock_countries (done)
│   ├── 16_trade_exposure.R   # TRADHIST -> trade_exposure_wdeu (done)
│   ├── 20_est_synth.R        # fit_synth(panel, specification, treated, donors, outcome) (done)
│   ├── 21_est_multiout.R     # fit_multiout(...)  -> augsynth_multiout
│   ├── 22_est_psc.R          # fit_psc(...)       -> authors' pensynth code
│   ├── 23_est_sdid.R         # fit_sdid(...)      -> synthdid (appendix, optional)
│   ├── 30_inference.R        # ADH permutation + conformal (augsynth)
│   ├── 31_falsification.R    # in-time placebo, LOO, donor-order audit
│   ├── 32_spillover.R        # exclusion runs (stage B, AUT, trade rule)
│   ├── 33_cv_normalization_check.R  # normalization bases x designs, common million-euro scale (done)
│   ├── 34_holdout_check.R    # pre-treatment holdout of the candidate designs (done)
│   ├── 40_outputs.R          # per-run tables and figures
│   └── 50_summaries.R        # cross-run robustness table, specification curve
├── Data/
│   ├── Raw/                  # as delivered, read-only
│   ├── External/             # third-party data, read-only
│   └── Prepared/             # derived panels
└── Output/
    ├── gfcf_total/<variant_id>/{specification.rds, weights.csv, paths.csv, placebos.csv, figures/}
    ├── new_assets_branch/<variant_id>/...
    ├── diagnostics/          # seam diagnosis, CV normalization check, GFCF/new-assets bridge
    └── summary/              # robustness table, specification curve, run log
```

Code folder and file names are English.

**Design principles**
1. **The specification is the single source of truth.** Each specification is a plain list. Variants are `modifyList(baseline_specification(arm), delta)`. `variant_id` and a specification hash are derived from it, and `specification.rds` is written next to every output.
2. **All estimators share one interface.** Every `fit_*()` takes `(panel, specification, treated, donors)` and returns the same object: `weights`, `path` (year, treated, synthetic), `gap`, `rmspe_pre`, `rmspe_post` and `extra`. An estimator registry lets inference and falsification call any estimator for any unit, so placebos and LOO are written once. `fit_synth()` also takes `outcome` (arm 2 has four outcomes, fitted separately).
3. **Preparation is separate from estimation.** Panels are built once into `Data/Prepared/`, and estimation only reads them.
4. **A runner iterates over the variants:** `run_variants(arm, variants, steps = c("fit", "placebo_space", "placebo_time", "loo"), force = FALSE)`.
   - It skips variants whose cache key is unchanged. The key (`run_cache_key()` in `00_setup.R`) covers the spec, the raw-input MD5s, the prepared panel file(s) and the code in `R/`, so revised data or code never reuse stale output.
   - Each variant is wrapped in `tryCatch`, so one failure does not stop the loop.
   - Status and headline metrics go to `Output/summary/run_log.csv`.
5. **`run_all.R` holds only the switches:** arms, variant groups (`main`, `appendix`), steps, `force`. It calls the runner and then `50_summaries.R`.
6. **Explicit seeds** where anything is stochastic.

**Prepared panels (`R/13_build_panel.R`).**
- A panel depends only on arm, outcome measure and normalization window, as `panel_id` encodes (e.g. `gfcf_total_index_1970-1989`, `gfcf_total_rate`). Each panel holds all outcomes and the full donor pool of its arm (ADH-16 / STAN-8), so donor exclusions, leave-one-out and outcome selection happen at estimation. Years 1965–2002; outcomes from 1970 (arm 1) / 1976 (arm 2).
- Long format, one row per outcome × unit × year. Volume-index panels: `level_real`, `investment_index`. Rate panels: `investment_nominal`, `gdp_nominal`, `investment_rate` = 100 × investment / total GDP (branches also over total GDP). Both carry `level_unit`, the ADH predictors and ADH `pop` (not a predictor; it weights the donor mean in the ADH Table 2 balance table, using the last pre-treatment year where ADH use 1990).
- Rate sources: West10 StaLa nominal investment over same-vintage StaLa nominal GDP; arm-1 donors SNA93 `P51/C` over `B1_GE/C`; arm-2 donors STAN nominal `GFCF` over SNA93 `B1_GE/C` (a guard checks STAN total GFCF against SNA93 `P51/C` to catch currency or unit mismatches).
- **ADH covariates are kept as published for all years.** The treated unit's values from 1990 on are in the panel but **must not be used** as predictors or reported as effects (§9, pitfalls 5 and 13). No predictor window reaches 1990.
- `build_panels()` covers every ready, optional, conditional and reference specification and its in-time placebo, and checks each panel against every run using it. Under the fixed base all index variants of an arm, and their in-time placebos, share one panel (`*_index_1976-1978`); 9 panels in total.

---

## 8. Validation and milestones

Checks are inline `stopifnot`-style asserts, not separate audit reports:
- unique keys and the expected units and years after every import, join and reshape;
- no missing values in any estimation window;
- the Länder sums reconcile with the published StaLa aggregates;
- **control ids in ascending order before `Synth::dataprep()`** (known labelling quirk);
- `Y0 %*% w` equals the synthetic path;
- MD5 checksums of the raw inputs in an input manifest, plus `sessionInfo()`.

**Milestone 1 (met for fit and weights):** under the predecessor's settings
(`cv_reference_preperiod`: whole-pre-period normalization, ADH cross-validation,
Synth's default optimizer) the new pipeline reproduces the `StaLa_Baseline`
arm-1 numbers exactly: pre-RMSPE 4.06, mean post gap −5.74%, weights FRA 0.431,
CHE 0.254, GRC 0.189, NLD 0.126. With a more thorough V search the same
specification reaches a better fit (3.76, −5.51%), so the predecessor's numbers
were not at the optimum of its own objective. The permutation p-value 0.353 is
reproduced once, as a code check of `30_inference.R`, when that script exists.
Results of the new design are interpreted only once `30_`/`31_` exist; earlier
variant runs are code tests.

**Numerical check of the headline:** every full-path fit reports the directly
computed minimum of the pre-treatment outcome-path error (`LowRankQP`) next to
Synth's pre-RMSPE. It documents how close the numerical V search comes; it
does not stop a fit. Headline (2026-09-28): arm 1, arm-2 total and services at
the minimum; agriculture 3.710 vs 3.673, producing industry 2.476 vs 2.459.

---

## 9. Implementation pitfalls (check when implementing)

1. `augsynth_multiout()` defaults to `progfunc = "Ridge"`, which is **augmented** SCM. Pure MO-SCM needs `progfunc = "None", scm = TRUE`.
2. `fixedeff`: the package default is FALSE; the paper uses de-meaned estimators, so set TRUE. Verify that this reproduces Sun et al. eq. (1).
3. Standardization: the paper divides by each outcome's pre-treatment SD. `augsynth` uses the SD across control units (`avg`) or 1/(√T_k·SD) (`concat`). Check whether the difference matters.
4. `avg` needs identical pre-periods for all outcomes, which is why the annual ADH series are used for the MO auxiliary outcomes.
5. Post-1990 ADH values: the treated unit's values from 1990 on are affected by the treatment, and the ADH "West Germany" row mixes territories after 1990 (`pop` unified Germany from 1991; `gdp` West German, Berlin undocumented; `trade`, `infrate`, `industry`, `schooling` national series of undocumented territory). In MO runs they may enter the fit as post-period auxiliary values but must never be read as effects. The ADH file has post-1990 gaps: treated `trade` 1991–2002, treated `infrate` 2000–2002, treated `industry` 1990–2002; donor `trade` ends in 1998. `21_est_multiout.R` must handle these NAs explicitly.
6. Sun et al. §4.5 recommend a combined-weights sensitivity. Check whether `combine_method = "avg_concat"` implements it.
7. Sun et al. §4.5 low-rank diagnostics: singular values of the stacked, standardized pre-treatment matrix; held-out fit per outcome.
8. Conformal inference runs on the `augsynth` fit (outcome path, no V, no covariates). Its closest Synth counterpart is `outcome_only`; the headline also carries the covariates.
9. `Synth::dataprep()` mislabels X0/Y0 unless control ids are ascending. `fit_synth()` sorts and asserts this.
   Synth's default V optimizer can stop early (arm 1, fit to 1979: RMSPE 2.568 against an attainable 1.989), and where it stops depends on the ipop settings (§2). Compare `rmspe_pre` with `extra$outcome_path_optimum_rmspe` for every full-path run, including placebos.
   Covariate observation points move with the last pre-treatment year (`main_schooling()`, `main_invest()` in `01_specifications.R`, 2026-09-28): schooling at the last two five-yearly observations up to it; `invest80` only if the pre-period runs through 1989, otherwise `invest70`. The baseline keeps 1980/1985 and `invest80`. `backdate` arm 1 uses 1975/1980 and `invest70`; `backdate` arm 2 and `timing_ant89` use `invest70`. `check_stage_windows()` stops if a schooling year or a decade investment ratio lies after the fit window. In-time placebos have their own earlier points (1970/1975, `invest70`).
10. Seam diagnosis: nominal only. A real comparison would need a validated self-chained index.
11. Penalized SC (`22_est_psc.R`), from the authors' code (`Data/External/Abadie and L'Hour replication set/pensynth/`, SOURCES.md §4.4):
    - Objective (`functions/wsoll1.R`): min over the simplex of ‖X1 − X0 w‖²_V + λ Σ_j w_j ‖X1 − X0_j‖²_V, solved with `LowRankQP`. `TZero()` sets weights below 1e-6 to zero and rescales them to sum 1.
    - V is the identity and is never optimized. Standardization here: each predictor divided by its SD across all units (treated and donors), without centring, as `Synth::synth` scales predictors, computed once on the full sample.
    - λ grid of the paper: 0, 1e-5, 0.01, 0.1, 0.15, then 0.25–4.95 by 0.1 (53 values); seed 12071990.
    - λ selection: leave-one-out over the donors. Each donor in turn plays the treated unit and gets a penalized synthetic control from the other donors (treated unit excluded). Its placebo effects are its gaps over the run's post-treatment years, pooled over donors and years. The primary λ minimizes their RMSE; the bias-optimal λ is reported as well; ties go to the smallest λ. All donors enter.
    - λ is re-selected by the same rule in every placebo and leave-one-out run (the paper's permutation test holds λ fixed at 0.1).
    - Full-path form only.
12. ADH covariates: the territory is **not documented** by ADH. Only `pop` is verifiably the former territory including Berlin-West to 1990. For `gdp` before 1990, former territory and West10 cannot be told apart (0.3% per resident, below the PPP uncertainty). Footnote wording: "territory not documented by ADH; pre-1990 values only; West10 is 99.6–99.9% of the former territory per resident; most covariates are national". See `R/12_data_covariates.R` (`adh_variable_catalog$treated_territory`). ADH use post-1990 values only for `gdp`, their outcome.

---

## 10. Open decisions and to-dos

- [ ] Fixed covariate observation points under `backdate`/`timing_ant89` (§9, pitfall 9): shift them with the last pre-treatment year, or accept for the block-average form.
- [ ] Synchronize `renv`: packages used by project code but not recorded (`boot`, `commonmark`, `digest`, `jsonlite`). Proposed: `.renvignore` for `External/` and `tmp/`, then `renv::snapshot(packages = c("boot", "commonmark", "digest", "jsonlite"), update = TRUE)`. Not yet run (permission).
- [ ] SDID only if time and space allow.
- [ ] Inclusive SCM as outlook or later extension.
- [ ] Thesis text: briefly explain the aggregation of chain-linked STAN donor volumes in the data section; draft wording in §6.
- [ ] Thesis text: footnote on the ADH covariates' territory (§9, pitfall 12) and on the headline design (§2.5).
