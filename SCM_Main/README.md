# SCM_Main

Main analysis of the bachelor thesis: the effect of German reunification on
investment in West Germany (West10 = the ten old Länder excluding Berlin),
estimated with synthetic control methods in the tradition of Abadie, Diamond
and Hainmueller (2015, "ADH").

**Status (2026-09-26, updated later the same day): data preparation complete; no estimation code yet.**

The following exist:
- `R/00_setup.R`: paths, input registry, packages, seed, assert/write helpers.
- `R/01_specifications.R`: baseline specifications and variant registry.
- The data loaders (functions only, they write nothing):
  - `R/10_data_treated.R`: StaLa West10 series, real (1995 prices) and nominal (current prices, including total GDP for the `rate` variant);
  - `R/11_data_donors.R`: OECD SNA93 and STAN donors;
  - `R/12_data_covariates.R`: ADH covariates and the Tian et al. OECD extract.
- The panel builder `R/13_build_panel.R`: `build_panels()` writes every panel the registry needs to `Data/Prepared/<panel_id>.rds`; estimation reads them with `load_panel(spec)` (§7).
- The helper `R/15_shock_countries.R`.
- The helper `R/16_trade_exposure.R` (added 2026-09-26): donor trade exposure to West Germany for `spill_trade` (§4).
- The diagnostic `R/14_seam_diagnosis.R` (added 2026-09-26): StaLa vs VGRdL Revision 2005 at the 1990/91 seam (§6), outputs in `Output/diagnostics/seam/`.

*(Status line earlier on 2026-09-26, superseded: "The loaders only define functions and write nothing. There is no panel builder (`13_build_panel.R`) and no estimation code yet.")*

*(Status line of 2026-09-25, superseded: "`R/00_setup.R`, `R/01_specifications.R` and the helper `R/15_shock_countries.R` exist; there is no data-loading or estimation code yet.")*
This file records the structure and specification plan agreed in the planning
session of 2026-09-25. The full record of that discussion, with evidence and
reasoning, is in the root `project_context.md` (session update of 2026-09-25).
Data sources are catalogued in the root `SOURCES.md`. When this plan and the
context file disagree, the context file is the reference; update both.

The predecessor implementation is `SCM_Analysis_GCFC/StaLa_Baseline/` (and the
copy in `SCM_Main/Archive/`). It stays untouched as the reference. The first
milestone of this rebuild is to reproduce its headline numbers exactly.

---

## 1. Design in brief

| | Arm 1 (headline) | Arm 2 (branches) |
|---|---|---|
| Treated outcome | West10 real **gross fixed capital formation** (Bruttoanlageinvestitionen), StaLa BW delivery, ESVG 1995 before Revision 2005, 1995 prices | West10 real **new fixed assets** (Neue Anlagen): agriculture, producing industry, services (total = their sum) |
| Donor outcome | OECD SNA93 Table 1, `P51` / `V` | OECD STAN08BIS `GFCK` by branch |
| Donor pool | ADH-16: AUS, AUT, BEL, DNK, FRA, GRC, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA | the 8 ADH donors complete from 1976: AUS, AUT, BEL, ITA, NLD, NOR, ESP, USA |
| Pre-period | 1970–1989 | 1976–1989 |
| Treatment / post | 1990 / 1990–2002 (ADH timing) | 1990 / 1990–2002 |
| Outcome scaling | index, own pre-period mean = 100 | index, own pre-period mean = 100 |

Concept caveat for arm 2: the treated outcome is new fixed assets, while the donors report
GFCF. Results are described as West10 new-assets outcomes relative to counterfactuals
built from donor sectoral GFCF. The StaLa GFCF/new-assets bridge bounds the size of
this mismatch.

Why the pre-period and every predictor window end in 1989 (user, 2026-09-26): the Berlin
Wall fell in November 1989, so values from 1990 on are no longer pre-treatment. This
deliberately deviates from ADH (2015), whose predictor windows run to 1990.

---

## 2. Specification plan

Principle: **one baseline per arm, plus variants that change one dimension at a
time.** There is no full cross-product of all choices. The few combinations
that are wanted are declared explicitly. Every variant is fixed before its
results are seen.

**What "baseline" means (user clarification 2026-09-25).** The baseline is the
ADH (2015) design: the classic `Synth` estimator, the ADH donor pool of the arm
and the ADH covariates. It comes in **two forms**, which differ only in how the
outcome enters as a predictor and, as a consequence, in how V is chosen:

| Form | Variant id | Outcome predictor | V |
|---|---|---|---|
| averaged (as in ADH 2015) | `baseline` | **one** pre-period average of the outcome (as ADH's GDP per capita) | ADH cross-validation: training stage, V passed to the main stage through `custom.v` |
| full path | `full_path` | every pre-period year of the outcome | one-stage fit over the whole pre-period (ADH 2010; ADH 2015 fn. 17); footnote required (§2.4) |

Both forms use the ADH covariates. The averaged form is the specification returned by
`baseline_specification(arm)`, so the variants below are deltas against it (user
confirmation 2026-09-25). **The Synth variants of §2.1 are run on both forms**
(user decision 2026-09-25): each delta is applied to the averaged and to the
full-path specification. The exceptions are `v_onestage`, which for the full-path form
would equal `full_path` itself, and `mo_concat`/`mo_avg`, which are a different
estimator. This doubles the placebo runs, the slow part.

The appendix variants of §2.2 are not covered by that decision. **`rate` runs on the
averaged form only** (user decision 2026-09-25, "for now"). It changes the outcome
measure, not the design, and the question it answers (does the result depend on
measuring investment as a volume index or as a share of GDP?) is settled by
comparing it with the averaged baseline. A full-path `rate` run would add one fit
plus its placebos and would matter only for a side-by-side comparison of both forms;
it can be added later by giving the registry entry both forms. **`psc` runs on the
full-path form only** (user decision 2026-09-25): the authors match every
pre-treatment outcome value as a separate predictor (§9, pitfall 12).

### 2.1 Main text

| Variant id | Arm | Change against baseline |
|---|---|---|
| `baseline` | 1, 2 | baseline, averaged form: Synth; **one pre-period average of the outcome plus ADH covariates**, as in ADH (2015); V by ADH cross-validation. User decisions 2026-09-25; supersede the earlier plan "full pre-period outcome path plus ADH covariates" (see §2.4). |
| `full_path` | 1, 2 | baseline, full-path form: **every pre-period year of the outcome as a predictor, plus ADH covariates; V by one-stage fit over the whole pre-period**. Report the V shares: with the full path V usually lies practically entirely on the outcome lags (Kaul, Klößner, Pfeifer and Schieler 2022). |
| `v_onestage` | 1, 2 | averaged form with V chosen by fit over the whole pre-period (ADH footnote 17) |
| `no_shock` | 1, 2 | donors in `shock_countries` excluded (rule in §5). Currently JPN in arm 1; no STAN-8 donor qualifies, so in arm 2 the variant equals the baseline. |
| `donors_stan76` | 1 | GFCF against STAN-8 donors from 1976: bridge between the arms (same concept, other donors) |
| `timing_ant89` | 1, 2 | 1989 treated as anticipation year |
| `backdate` | 1, 2 | treatment date moved back (Abadie 2021): to **1984** when the pre-period starts in 1970 (arm 1), to **1987** when it starts in 1976 (arm 2; also the start of the arm-1 robustness `donors_stan76`). User decision 2026-09-25. |
| `no_aut` | 1, 2 | Austria excluded (main spillover candidate). In arm 2 it coincides with the LOO run without AUT. In arm 1 AUT currently has zero weight, so LOO does not cover it. |
| `spill_neighbours` | 1 | spillover trial, stage B: all direct neighbours excluded (AUT, CHE, FRA, NLD, BEL, DNK) |
| `spill_trade` | 1, 2 | donors whose merchandise trade with West Germany (exports + imports) is ≥ 10% of donor GDP, mean 1985–1989, excluded (§4). Arm 1 drops AUT, BEL, CHE, NLD; arm 2 drops AUT, BEL, NLD. *Was a to-do for arm 1 only until 2026-09-26.* |
| `mo_concat`, `mo_avg` | 2 | multiple-outcome SCM on the three branches (Sun, Ben-Michael and Feller 2025), via `augsynth_multiout` |

Each variant runs with in-space placebos, the in-time placebo (arm 1: 1980;
arm 2: 1983) and leave-one-out.

### 2.2 Appendix

| Variant id | Arm | Content |
|---|---|---|
| `rate` | 1, 2 | nominal investment / nominal GDP. The West10 GDP comes from the same StaLa vintage; branches use **total GDP**. ADH `invest60/70/80` are dropped as predictors. Donors: SNA93 `P51/C` and `B1_GE/C`; arm 2 uses the STAN nominal branch GFCF over SNA93 GDP. Averaged form only (§2, user decision 2026-09-25). |
| `psc` | 1 (2) | penalized SC (Abadie and L'Hour 2021) against non-unique weights, using the authors' code (§3). Full-path form only; V = identity on predictors standardized by their SD across all units; λ by leave-one-out over the donors (§9, pitfall 12). User decisions 2026-09-25. |
| `mo_concat`, `mo_avg` | 1 | the GFCF path plus ADH annual **GDP per capita (`gdp`), inflation (`infrate`) and trade openness (`trade`)**, 1970–1989, via `augsynth_multiout` |
| `sdid` | 1, 2 | synthetic DiD (`synthdid`). **Only if time and space allow.** Report the time weights λ. |
| `outcome_only` | 1 | full outcome path without covariates. Only if the full-path form (`full_path`) puts non-negligible V weight on the covariates; otherwise it is redundant (Kaul et al. 2022). Restated 2026-09-25; the earlier trigger referred to the baseline when that was planned with the full path. |

### 2.3 Outlook / not planned

- Inclusive SCM (Di Stefano and Mellace; working paper) for the spillover on Austria. It can be added later if time allows.
- A full re-estimation on VGRdL Revision-2005 data. VGRdL is used only for the seam diagnosis (§6).
  - *Addition 2026-09-26 (user):* the user may run the SCM on the Revision-2005 data as well, but **only after establishing that Bruttoanlageinvestitionen (GFCF) and Neue Anlagen are very well comparable**. Revision 2005 has West10 new assets for 1970–2008 but West10 GFCF only from 1991, so the pre-period would have to use new assets.
  - Not decided or implemented. Local data for the comparability check:
    - StaLa West10 GFCF against new assets, 1970–2002;
    - VGRdL r1b3 West10 GFCF (table 1) against new assets (2.1/6.1), 1991–2008;
    - Destatis Fachserie 18 Reihe 1.5 GFCF, tables 3.9/3.10, against r3b1 new assets, former territory, 1970–1991. This pair shares vintage and territory.
- Additional investment-specific covariates: none.
- SCMs on Bundesbank or Fachserie 18 data. These are descriptive only (public vs private, construction vs equipment).

### 2.4 Design points to settle before coding

- ~~**Cross-validated V with the full outcome path.** ADH transfer the training V to the main stage, so both stages need the same predictor structure. Candidate: equal-length lag windows. Arm 1 would use lags 1970–79 for training and 1980–89 for validation/main, the analogue of ADH's 10/10 split. Arm 2 would use 1976–82 and 1983–89. The one-stage variant uses all pre-period lags.~~ **Resolved 2026-09-25 (user decision):**
  - The averaged form of the baseline uses outcome averages plus covariates with ADH cross-validation. The full outcome path is used in the full-path form `full_path`, with one-stage V.
  - ADH (2015) themselves use window averages (6 predictors per stage; verified in `rep_updated.r`), so equal window lengths are not needed.
  - The number of outcome averages was first left open (1–3). **Later the same day: one average**, exactly as ADH (2015) do with GDP per capita (training window mean and main window mean).
  - The Milestone 1 specification (one outcome mean plus covariates) therefore has the same form as the averaged baseline.
- **Footnote for `full_path` (draft, to adapt in the thesis):** "In the full-path form of the baseline every pre-treatment value of the outcome enters as a separate predictor. The cross-validation procedure of the averaged form does not carry over. Transferring V from a training to a main stage requires the same predictors in both stages. With the full outcome path the training stage would need as many outcome lags before the validation window as the main stage uses, i.e. data before 1970 (1976 for the branch arm), which do not exist. Splitting the pre-period into equal halves (Abadie 2021) would limit the main-stage match to the last 10 (7) pre-treatment years and so defeat the purpose of this form. V is therefore chosen so that the synthetic control minimizes the outcome MSPE over the whole pre-treatment period, as in Abadie, Diamond and Hainmueller (2010) and the alternative in Abadie, Diamond and Hainmueller (2015, fn. 17), who report almost identical results for their application. With the full outcome path V places almost all weight on the outcome lags (Kaul et al. 2022); the V shares are reported."
- The exact shock rule (§5) and the spillover trade rule (§4).

---

## 3. Estimators and packages

**Rule (user, 2026-09-25):** whenever a top paper ships a package, use that
package and cite it correctly rather than implementing the method oneself.

| Method | Package / code | Cite | In `renv` |
|---|---|---|---|
| Classic SCM | `Synth` | ADH 2010, 2015; Abadie, Diamond and Hainmueller (2011, JSS) | yes |
| ADH in-space placebos | own loop following `rep_updated.r` (no package function) | ADH 2010, 2015 | – |
| Conformal inference | `augsynth`, `summary(..., inf_type = "conformal")` | Chernozhukov, Wüthrich and Zhu (2021, JASA); Ben-Michael, Feller and Rothstein (2021, JASA) | yes (0.2.0) |
| Multiple outcomes | `augsynth::augsynth_multiout`, `combine_method = "concat"` / `"avg"` | Sun, Ben-Michael and Feller (2025, REStat); Tian, Lee and Panchenko (2026, Econometrics Journal) | yes |
| Penalized SC | authors' code, <https://github.com/jeremylhour/pensynth> (MIT licence, © 2024 Jérémy L'Hour; scripts, not a package). Local clone: `Data/External/Abadie and L'Hour replication set/pensynth/` (SOURCES.md §4.4). Copy the paper-specific functions and keep the licence notice. Solver `LowRankQP` 1.0.6 (CRAN). | Abadie and L'Hour (2021, JASA) plus the repository; Ormerod and Wand (`LowRankQP`) | copied code; `LowRankQP` yes (2026-09-25) |
| SDID | `synthdid` | Arkhangelsky et al. (2021, AER) | yes |

Specification choices follow the respective paper as closely as possible. For
multiple outcomes this means `fixedeff = TRUE`, i.e. de-meaned estimators as in
Sun et al. §2 eq. (1), even though the package default is FALSE. It also means
the Sun et al. §4.5 diagnostics.

---

## 4. Inference, falsification and spillovers

**Inference** (`R/30_inference.R`):
- ADH permutation over all units. The test statistic is the post/pre RMSPE ratio, and the p-value uses **all** units.
- Conformal inference via `augsynth`. It runs on the outcome-path SCM fit, not on the Synth object with V, so report the `augsynth` point estimate next to Synth.
- Spaghetti plots are shown twice: with all units, and filtered to pre-period **MSPE** ≤ 5× the treated unit's (ADH 2010). The filter is used **only** for the plots, never for p-values.

**Falsification** (`R/31_falsification.R`):
- in-time placebos, leave-one-out (donors with weight > 0.001, full re-estimation);
- the in-time placebo uses its own index panel, normalized over its own fit years (arm 1: 1970–1979; arm 2: 1976–1982), with its own last pre-treatment year (fix of 2026-09-25). With the full pre-period as normalization window, treated and synthetic series would both average exactly 100 over it (the weights sum to 1), so the mean placebo gap after the placebo date would mechanically equal minus the mean gap before it. The in-time placebo results of the predecessor `StaLa_Baseline` have this leakage and are not falsification evidence;
- donor-order / V-stability audit (Klößner et al. 2018; `Synth` V is not unique).

**Spillovers** (`R/32_spillover.R`):
- Stage B exclusion (`spill_neighbours`) and `no_aut` now.
- ~~**To-do:** a trade rule, i.e. each donor's merchandise trade with West Germany as a share of its GDP (pre-treatment average, e.g. 1985–1989), with the threshold fixed ex ante. This needs bilateral trade for 1985–1989. The local IMF DOTS extract (`External/Price of War Data/data/01_raw/IMF/`) covers only 2010–2023. A new download needs approval and a `SOURCES.md` entry.~~ *Superseded 2026-09-26 by the implemented rule below; no download was needed, since TRADHIST v4 was already local.*
- **Trade rule (implemented 2026-09-26, user decisions):**
  - **Source:** CEPII TRADHIST v4 (`Data/Raw/CEPII/TRADHIST_v4.dta`; West Germany = `WDEU`), flows and GDP both in current GBP. Read with `haven` (added to renv 2026-09-26).
  - **Share:** 100 × (donor exports to WDEU + donor imports from WDEU) / donor nominal GDP, per year; the rule uses the **mean over 1985–1989**.
  - **Threshold:** ≥ 10%. Exposed: BEL 23.4, NLD 21.5, AUT 20.1, CHE 14.6. Next: DNK 9.9 (borderline, stays in; its exclusion is covered by `spill_neighbours`), NOR 7.6; all others below 7.5.
  - **Belgium:** TRADHIST reports Belgium–Luxembourg trade with WDEU jointly under `BEL` (LUX–WDEU empty in 1985–1989), so BEL's denominator is Belgian + Luxembourg GDP. The script stops if LUX–WDEU flows appear.
  - **Both arms.** Arm 2 drops AUT, BEL, NLD and keeps 5 STAN donors (AUS, ITA, NOR, ESP, USA); in arm 2 the rule coincides with the neighbour set.
  - **Caveats:** merchandise only; the shares were seen once before the 10% threshold was confirmed, so report the ranking and the borderline case.
  - **Script:** `R/16_trade_exposure.R` (`build_trade_exposure(years = 1985:1989, share_threshold = 10)`) → `Data/Prepared/trade_exposure_wdeu.csv` (one row per donor) and `trade_exposure_wdeu_yearly.csv`; read by `trade_exposed_donors()` in `R/01_specifications.R`.
- The thesis text must argue the **direction of the bias**. With donor spillovers s_j, the estimated gap equals the true gap minus Σ w_j s_j:
  - demand / import pull, about 1990–92: s > 0, so the gap is too negative;
  - interest rates / ERM (Bundesbank tightening, ERM crisis 1992–93): s < 0, so the gap is too little negative (conservative);
  - German investment redirected to the East: s < 0.
- The sign is therefore ambiguous a priori and changes over time. Exclusion also changes fit and composition, so report pre-RMSPE and hull position.

---

## 5. Shock-country rule (open)

ADH (2015, p. 500–501) exclude donors that "may have suffered large
idiosyncratic shocks to the outcome of interest during the study period" (they
drop CAN, FIN, SWE and IRL). The rule must be systematic and apply to both arms.

Local crisis sources found on 2026-09-25 (read-only):

| Source | Path | Coverage of ADH-16 | Crisis starts 1985–2002 among ADH-16 |
|---|---|---|---|
| Jordà–Schularick–Taylor Macrohistory R6, `crisisJST` (systemic banking crises) | `External/Price of War Data/data/01_raw/macrohistory/JSTdatasetR6.dta` | 13 of 16 (no AUT, GRC, NZL) | DNK 1987, NOR 1988, AUS 1989, ITA 1990, CHE 1991, GBR 1991, JPN 1997 |
| Global Macro Database 2025_01, `BankingCrisis` / `CurrencyCrisis` / `SovDebtCrisis` | `External/Price of War Data/data/01_raw/globalmacrodatabase/GMD.dta` | 16 of 16 | banking: NOR 1987, NZL 1987, AUS 1989, CHE 1990, JPN 1990/1997/2001, USA 1990, GBR 1991, DNK 1992, ITA 1992; currency: AUS 2002; sovereign debt: none |

**Implemented rule (user decisions 2026-09-25):**
- **Source:** Laeven and Valencia (IMF) *Systemic Banking Crises* database, 2026 (`Data/Raw/IMF/SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx`), sheet "Crisis Resolution and Outcomes".
- **Step 1:** keep crises that **reach the post-treatment period 1990–2002**:
  - at the start of the post-period the crisis *end* decides (end ≥ 1989, the last pre-treatment year);
  - at its end the crisis *start* decides (start ≤ 2002);
  - a crisis without an end year counts as ongoing.
- **Step 2:** of these, keep crises with an output loss above 10% (the source's definition, footnote 1/).
- **Script:** `R/15_shock_countries.R` (`build_shock_countries(min_end = 1989, post_end = 2002, loss_threshold = 10)`) → `Data/Prepared/shock_countries.csv` (the list `shock_countries`) and `Data/Prepared/imf_crises_in_window.csv` (step-1 rows with flags).

**Why the post-period only.**
- Literally, ADH define the "sample/study period" as the whole panel (ADH 2015: 1960–2003).
- But every exclusion they actually make concerns shocks *after* the intervention:
  - ADH 2015, fn. 14: CAN, FIN and SWE for early-1990s crises; IRL for the 1990s boom;
  - ADH 2010: programmes "in the 1989–2000 period";
  - Abadie 2021, fn. 15, cites the ADH 2010 case.
- A donor's post-treatment path stands in for the counterfactual. A pre-treatment shock shows up in the pre-treatment fit instead.
- Thesis wording: ADH state the rule for the whole study period but apply it only to post-treatment shocks; this analysis follows that application.

Result (run 2026-09-25):

| | |
|---|---|
| Crises ending ≥ 1989 and starting ≤ 2002 | 90 (17 without an output-loss value) |
| Crises above 10% | 42, in 40 countries |
| ADH-16 donors that qualify | **Japan** (1997–2001, 45.0%) only |
| ADH-16 donors that fail | Norway (1991–1993, 5.1%) |
| Also listed (not in the pool) | Finland 1991 and Sweden 1991, which ADH already excluded |

- **Superseded, same day:**
  - A first run used crisis starts 1970–2002. It also listed Spain, through its pre-period crisis of 1977–1981.
  - A second run required end ≥ 1990. The only difference from the current rule is Panama (1988–1989).
- **Caveat:** the source truncates crisis durations at 5 years (marker 5/), so a truncated end year is a lower bound. The truncated crises ending in 1985–1988 are Chile, Ecuador, Mexico and Uruguay, none of them donors.

Earlier assessment of JST/GMD (before the IMF file was added):
- A mechanical "any banking crisis in 1987–2002" rule would remove 7 (JST) to 9 (GMD) of 16 donors. That is too broad.
- A rule needs a **severity** criterion. Candidates are the systemic-crisis definition with output loss or fiscal cost in Laeven and Valencia (IMF), which is not held locally, or restricting to crises inside the post-period.
- Japan qualifies under every rule.
- The GMD crisis columns compile several underlying sources; check which for each row before citing.
- If used, copy the needed extract into `SCM_Main/Data/External/` without modifying the original, and record it in `SOURCES.md`.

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
| ADH covariates | `Data/External/Abadie et al 2015/repgermany_updated.dta` | covariates; MO auxiliary outcomes (`gdp`, `infrate`, `trade` are complete for 1970–1989) |
| Tian et al. data | `Data/External/Tian et al 2026/Data_Germany/` (renamed from "2025" on 2026-09-26) | **not used** for estimation. Only 1985–1990. *2026-09-26 (user request):* `all.xlsx` is loaded by `R/12_data_covariates.R` as a pool of **candidate** further MO outcomes (`tian_subject_catalog()`, `tian_outcomes_wide()`). No registered specification uses it yet; adding one needs a decision (§2). Cite Tian, Lee and Panchenko (2026) and OECD (SOURCES.md §4.5). |
| CEPII TRADHIST v4 | `Data/Raw/CEPII/TRADHIST_v4.dta` (copy of the Price of War file; `TRADHIST_BITRADE_BITARIFF_2.xlsx` holds identical flows, not used) | `spill_trade` rule (§4) |
| Bundesbank, Fachserie 18 | `Data/Raw/Bundesbank/`, `Data/Raw/Destatis/` | descriptive chapter only |

**Seam diagnosis (StaLa has no overlap year at 1990/91).**
- Compare West10 **nominal** new assets: StaLa against VGRdL Revision 2005 (15.x sheets), using the growth rates 1989/90, 1990/91 and 1991/92. Nominal values are additive, so there is no chain-linking problem.
- A real comparison needs a self-chained West10 index built from nominal previous-year weights. The Revision-2005 real data (sheet 16.1) are chain indices only and are **not additive**. Validate the procedure by reproducing the published former-territory index from its 11 units.
- In chained data the arm-2 total is not the sum of the branches. The StaLa 1995-price data are additive.
- *Historisches Heft 34* is not used for this.
- **Implemented 2026-09-26 (`R/14_seam_diagnosis.R`; run `Rscript SCM_Main/R/14_seam_diagnosis.R`).**
  - Total new assets, nominal and real, 1970–2002, as indices (own 1970–1989 mean = 100).
  - Revision-2005 West10: r3b1 15.1/16.1 to 1991, r1b3 2.1/6.1 from 1992. The real West10 chain is self-chained with previous-year nominal weights and reproduces both published aggregates (former territory 1971–1991, West10 1992–2008) within 6e-8 pp.
  - Statistics for 1989/90, 1990/91 and 1991/92: growth difference, ratio of growth rates, ratio of growth factors (the level shift) and a benchmark against the 31 ordinary intervals.
  - Result: no break at the seam (nominal −0.19 pp, real +0.23 pp; level shift −0.17% / +0.22%).
  - The StaLa real index ends 14.3 points below Revision 2005 in 2002, mainly through 2001 and the fixed-base vs chain drift. Details in `project_context.md` (2026-09-26, seam diagnosis).
- **Extended later on 2026-09-26 (user request): the three arm-2 branches**, from r3b1 15.2–15.4/16.2–16.4 and r1b3 2.2–2.4/6.2–6.4, each validated like the total (max. 2.2e-5 pp).
  - Headline measure is now the level shift 100 × [(1+g_StaLa)/(1+g_VGRdL) − 1] (user preference). The ordinary-year benchmark uses it; the ratio of growth rates is kept as a secondary column.
  - New column `shift_1990_1992_pct` separates a lasting break from a one-year 1991 blip.
  - Figures: one per series (`seam_<series>`) plus `seam_overview`.
  - Result: the total is clean, but the branches are not.

    | Branch | Level shift 1990/91 | Shift 1990→1992 | Pattern |
    |---|---|---|---|
    | Producing industry | −1.9% nominal (z −3.0) | −0.7% | partly reverts in 1991/92 |
    | Services | +0.7% nominal / +1.1% real | +0.8% | persists |
    | Agriculture | −9.2% nominal | −1.7% | blip; noisy series |

  - Branch composition at the seam is therefore vintage-dependent. See `project_context.md` (2026-09-26, seam diagnosis: branches).
- **Change 2026-09-27 (user decision): nominal only.**
  - The real comparison is removed from the script: StaLa at 1995 prices against the self-chained Revision-2005 volume index (r3b1 16.k, r1b3 6.k). This supersedes the "nominal and real" wording above; the real results stay in the record in `project_context.md`. The nominal results are unchanged.
  - Figures are now 1 × 2 per series; `seam_chain_validation.csv` is no longer written.
- **Classification check (2026-09-27):** StaLa uses WZ 93 and Revision 2005 uses WZ 2003 (AK VGRdL methods description ESVG 1995/Revision 2005, as of July 2011, pp. 29 and 72–73).
  - In the WZ 93 → WZ 2003 conversion key (Destatis, WZ 2003 with explanations, Annex 3), only a handful of small activities cross the three broad branches, e.g. meter reading by utilities, computer assembly and ordnance clearance.
  - A classification difference would also shift the level ratio in every year, not only at 1990/91. It is therefore not a plausible explanation of the branch seam. Details in `project_context.md` (2026-09-27).
- **Change later on 2026-09-27 (user request):**
  - The per-series figures show only the index overlay 1970–2002, with the 1990/91 level shift in the subtitle; the level-shift bar panel was removed.
  - New reporting table `seam_level_shift_1990_1991.csv`, nominal:

    | Series | Level shift 1990/91 |
    |---|---|
    | Total | −0.17% |
    | Agriculture, forestry, fishing | −9.17% |
    | Producing industry | −1.92% |
    | Services | +0.73% |

  - `seam_overview` is unchanged.

**Aggregation of STAN donor volumes (added 2026-09-26; explain briefly in the thesis).**
- STAN `GFCK` volumes are chain-linked and not additive, so producing industry (`1041` + `4500`) is not a plain sum. `R/11_data_donors.R` (`aggregate_volumes()`) follows the OECD STAN procedure (Horvát and Webb 2020, OECD STI Working Paper, https://doi.org/10.1787/ece98fd3-en, §5.2 step 7 and Annex 6): chained Laspeyres over previous-year prices by default, chained Fisher for USA, plain sum for ESP (fixed-base volumes, additive in the data).
- Check: the same method rebuilds the published STAN total `0199` from the four branches within 0.006% (0.13% for USA); a plain sum misses by up to 1.07%.
- Thesis wording (draft): "Sectoral donor investment volumes from OECD STAN are chain-linked and therefore not additive. Where a branch aggregate is not published (producing industry = industry including energy plus construction), it is aggregated following the OECD STAN procedure (Horvát and Webb 2020): components are converted to previous-year prices, summed and chain-linked (Laspeyres), with a Fisher chain for the United States and a plain sum for Spain, whose volumes are fixed-base, in line with national practice."

---

## 7. Code structure (planned)

```
SCM_Main/
├── README.md                 # this file
├── run_all.R                 # switches + run_variants() calls + summaries
├── R/
│   ├── 00_setup.R            # paths, packages, seed, assert_*/write helpers
│   ├── 01_specifications.R            # baseline_specification(arm), variant registry (modifyList deltas)
│   ├── 10_data_treated.R     # StaLa loaders (port of StaLa_Baseline/Code/01_prepare.R)
│   ├── 11_data_donors.R      # SNA93, STAN loaders
│   ├── 12_data_covariates.R  # ADH covariates / MO auxiliary outcomes
│   ├── 13_build_panel.R      # build_panels() -> Data/Prepared/<panel_id>.rds; load_panel(spec) (implemented 2026-09-26)
│   ├── 14_seam_diagnosis.R   # StaLa vs VGRdL Rev. 2005, nominal, total + 3 branches (implemented 2026-09-26; nominal only since 2026-09-27)
│   ├── 15_shock_countries.R  # IMF crises -> shock_countries (implemented 2026-09-25)
│   ├── 16_trade_exposure.R   # TRADHIST -> trade_exposure_wdeu (implemented 2026-09-26)
│   ├── 20_est_synth.R        # fit_synth(panel, specification, treated, donors)
│   ├── 21_est_multiout.R     # fit_multiout(...)  -> augsynth_multiout
│   ├── 22_est_psc.R          # fit_psc(...)       -> authors' pensynth code
│   ├── 23_est_sdid.R         # fit_sdid(...)      -> synthdid (appendix, optional)
│   ├── 30_inference.R        # ADH permutation + conformal (augsynth)
│   ├── 31_falsification.R    # in-time placebo, LOO, donor-order audit
│   ├── 32_spillover.R        # exclusion runs (stage B, AUT, trade rule)
│   ├── 40_outputs.R          # per-run tables and figures
│   └── 50_summaries.R        # cross-run robustness table, specification curve
├── Data/
│   ├── Raw/                  # as delivered, read-only
│   ├── External/             # third-party data, read-only
│   └── Prepared/             # derived panels
└── Output/
    ├── gfcf_total/<variant_id>/{specification.rds, weights.csv, paths.csv, placebos.csv, figures/}
    ├── new_assets_branch/<variant_id>/...
    ├── diagnostics/          # seam diagnosis, GFCF/new-assets bridge
    └── summary/              # robustness table, specification curve, run log
```

Code folder and file names are English.

**Design principles**
1. **The specification is the single source of truth.** Each specification is a plain list. Variants are `modifyList(baseline_specification(arm), delta)`. `variant_id` and a specification hash are derived from it, and `specification.rds` is written next to every output.
2. **All estimators share one interface.** Every `fit_*()` takes `(panel, specification, treated, donors)` and returns the same object: `weights`, `path` (year, treated, synthetic), `gap`, `rmspe_pre`, `rmspe_post` and `extra`. An estimator registry lets inference and falsification call any estimator for any unit, so placebos and LOO are written once.
3. **Preparation is separate from estimation.** Panels are built once into `Data/Prepared/`, and estimation only reads them.
4. **A runner iterates over the variants:** `run_variants(arm, variants, steps = c("fit", "placebo_space", "placebo_time", "loo"), force = FALSE)`.
   - It skips variants whose cache key is unchanged. Placebos are the slow part. The key (`run_cache_key()` in `00_setup.R`) covers the spec, the raw-input MD5s, the prepared panel file(s) and the code in `R/`, so revised data or code never reuse stale output.
   - Each variant is wrapped in `tryCatch`, so one failure does not stop the loop.
   - Status and headline metrics go to `Output/summary/run_log.csv`.
5. **`run_all.R` holds only the switches:** arms, variant groups (`main`, `appendix`), steps, `force`. It calls the runner and then `50_summaries.R`.
6. **Explicit seeds** where anything is stochastic.

**Prepared panels (`R/13_build_panel.R`, implemented 2026-09-26).**
- A panel depends only on arm, outcome measure and normalization window, as `panel_id` encodes (e.g. `gfcf_total_index_1970-1989`, `gfcf_total_rate`). Each panel holds all outcomes and the full donor pool of its arm (ADH-16 / STAN-8), so donor exclusions, leave-one-out and outcome selection happen at estimation. Years 1965–2002; outcomes from 1970 (arm 1) / 1976 (arm 2).
- Long format, one row per outcome × unit × year. Volume-index panels: `level_real`, `investment_index`. Rate panels: `investment_nominal`, `gdp_nominal`, `investment_rate` = 100 × investment / total GDP (branches also over total GDP). Both carry `level_unit` and the ADH predictors.
- Rate sources: West10 StaLa nominal investment over same-vintage StaLa nominal GDP (`BIP_BWS_jew.xls`, R1B1 table 1.1); arm-1 donors SNA93 `P51/C` over `B1_GE/C`; arm-2 donors STAN nominal `GFCF` over SNA93 `B1_GE/C` (a guard checks STAN total GFCF against SNA93 `P51/C` to catch currency or unit mismatches).
- **ADH covariates are kept as published for all years (user decision 2026-09-26).** The treated unit's values from 1990 on are in the panel but **unreliable and must not be used** as predictors or reported as effects (§9, pitfalls 5 and 13): they are affected by the treatment, the ADH "West Germany" row mixes territories after 1990 (`pop` unified Germany from 1991, `gdp` West German, the other covariates undocumented), and none is West10. No predictor window reaches 1990. *(Superseded, same day: the builder first set these values to NA; the user dropped that mask.)*
- `build_panels()` covers every ready, optional and conditional specification plus its in-time placebo and checks each panel against every run using it. 12 panels as of 2026-09-26.

---

## 8. Validation (lightweight by design)

Checks are inline `stopifnot`-style asserts, not separate audit reports:
- unique keys and the expected units and years after every import, join and reshape;
- no missing values in any estimation window;
- the Länder sums reconcile with the published StaLa aggregates;
- **control ids in ascending order before `Synth::dataprep()`** (known labelling quirk);
- `Y0 %*% w` equals the synthetic path;
- MD5 checksums of the raw inputs in an input manifest, plus `sessionInfo()`.

**Milestone 1:** the new pipeline reproduces the `StaLa_Baseline` headline numbers (arm 1: pre-RMSPE 4.06, mean post gap −5.74%, p = 0.353). Only then are new variants added.

---

## 9. Implementation pitfalls (check when implementing)

1. `augsynth_multiout()` defaults to `progfunc = "Ridge"`, which is **augmented** SCM. Pure MO-SCM needs `progfunc = "None", scm = TRUE`.
2. `fixedeff`: the package default is FALSE; the paper uses de-meaned estimators, so set TRUE. Verify that this reproduces Sun et al. eq. (1).
3. Standardization: the paper divides by each outcome's pre-treatment SD. `augsynth` uses the SD across control units (`avg`) or 1/(√T_k·SD) (`concat`). Check whether the difference matters.
4. `avg` needs identical pre-periods for all outcomes, which is why the annual ADH series are used for the MO auxiliary outcomes.
5. Post-1990 auxiliary outcomes: the ADH West Germany row switches to unified Germany in 1991. Do not report effects on `gdp`, `infrate` or `trade`. Check how `augsynth` treats these post values or NAs.
   **Addition 2026-09-26:** the prepared panels keep the treated unit's post-1990 ADH values as published (no NA mask; user decision). Precisely: from 1991 `pop` is unified Germany; `gdp` stays West German (Berlin undocumented) and is ADH's own outcome series; `trade`, `infrate`, `industry` and `schooling` are national series of undocumented territory, possibly unified Germany. All treated values from 1990 on are also affected by the treatment. In the MO runs they may enter the fit as post-period auxiliary values but must never be read as effects. The ADH file itself has post-1990 gaps (verified 2026-09-26): treated `trade` missing 1991–2002, treated `infrate` 2000–2002, treated `industry` 1990–2002; donor `trade` ends in 1998 (73 missing donor-years). `augsynth_multiout` will therefore meet NAs in the post period of `trade` and `infrate` regardless of any masking; `21_est_multiout.R` must handle this explicitly.
6. Sun et al. §4.5 recommend a combined-weights sensitivity. Check whether `combine_method = "avg_concat"` implements it.
7. Sun et al. §4.5 low-rank diagnostics: singular values of the stacked, standardized pre-treatment matrix; held-out fit per outcome.
8. Conformal inference runs on the `augsynth` fit (outcome path, no V, no covariates). It matches the Synth baseline only if V lies practically entirely on the outcome lags. Since the baseline uses outcome averages (2026-09-25), the `full_path` variant is the closer Synth counterpart to the conformal fit.
9. `Synth::dataprep()` mislabels X0/Y0 unless control ids are ascending. Add an assert.
10. Seam diagnosis: nominal first. A real comparison only through a validated self-chained index.
11. (Removed 2026-09-26 at the user's request; see `project_context.md`, 2026-09-26.)
12. Penalized SC: take the treatment of V (Synth V vs. standardized predictors with Γ = I) and the λ selection from the authors' code.
    **Findings from the authors' code (2026-09-25; `Data/External/Abadie and L'Hour replication set/pensynth/`, SOURCES.md §4.4):**
    - Objective (`functions/wsoll1.R`): min over the simplex of ‖X1 − X0 w‖²_V + λ Σ_j w_j ‖X1 − X0_j‖²_V, solved with `LowRankQP`. `TZero()` sets weights below 1e-6 to zero and rescales them to sum 1.
    - V is the identity everywhere and is never optimized. In the paper application (`examples/EXB_Lalonde.R`) the predictors are first divided by their SD among the treated units (incomes by a truncated SD). With one treated unit this rule cannot be applied as written.
    - λ (paper application): a grid (0, 1e-5, 0.01, 0.1, 0.15, then `seq(.25, 5, .1)`, i.e. 0.25–4.95 by 0.1; 53 values; corrected 2026-09-25 from "0.25–5"). Each selected control unit in turn plays the treated unit and gets a penalized synthetic control from the other controls; λ minimizes the RMSE (alternatively the absolute bias) of these placebo effects on the outcome. Seed 12071990.
    - Aggregate single-unit case: only `examples/EXA_CaliforniaTobacco.R`, marked "NOT IN THE PAPER … may not work" and absent from the working tree (read with `git show`). It uses V = I on **unscaled** covariates plus every pre-period outcome year. It chooses λ either by a time holdout (predictors to 1980, MSPE of the treated unit over 1983–1988) or by leave-one-out over the controls on post-period outcomes; in the latter the training predictors include the test years (apparently a leak).
    - **User decisions 2026-09-25** (implemented in `R/01_specifications.R`, entry `psc`; they resolve the open items of the line above):
      - standardization: each predictor divided by its SD across all units (treated unit and donors), without centring, as `Synth::synth` scales predictors; computed once on the full sample, as the paper scales once before its leave-one-out;
      - λ: leave-one-out over the controls, as close to the paper as possible. Each donor in turn plays the treated unit and gets a penalized synthetic control from the other donors (the treated unit excluded). Its placebo effects are its gaps over the run's post-treatment years, pooled over donors and years. Primary λ minimizes their RMSE; the bias-optimal λ is reported as well; ties go to the smallest λ. Unlike the paper, all donors enter (the paper's restriction to about 170 matched controls only limited computing time). The paper's grid is kept;
      - form: full path only, since the paper's application (re74, re75 as separate predictors) and the authors' aggregate example (every pre-period outcome year) never average the outcome;
      - solver: `LowRankQP` 1.0.6 installed from CRAN into the project `renv` library and recorded in `renv.lock`.
    - Transfer choices for one aggregate treated unit (proposed by the assistant, **confirmed by the user 2026-09-25**): (1) the placebo gaps are pooled over donors *and* post-treatment years (the paper has one outcome per unit); (2) all donors enter the leave-one-out (the paper's restriction to about 170 matched controls only limited computing time); (3) λ is re-selected by the same rule in every placebo and leave-one-out run (the paper's permutation test holds λ fixed at 0.1).
13. ADH covariates refer to West Germany **including** Berlin-West before 1990. Address this in a footnote: they are pre-1990 values only; West10 GDP per resident is 99.6–99.9% of the former territory; many covariates are national.
    **Correction 2026-09-26:** the territory is **not documented** by ADH (README, codebook). A check against StaLa GDP and GDP per resident found:
    - Only `pop` is verifiably the former territory including Berlin-West to 1990; from 1991 it is unified Germany.
    - For `gdp` before 1990, former territory and West10 cannot be told apart (0.3% per resident, below the PPP uncertainty).
    - After 1990 `gdp` stays West German (not unified); whether it includes Berlin is unknown. No West-incl.-Berlin-West-only series exists after 1990 in the StaLa vintage.
    - Footnote wording: "territory not documented by ADH; pre-1990 values only; West10 is 99.6–99.9% of the former territory per resident; most covariates are national". See `R/12_data_covariates.R` (`adh_variable_catalog$treated_territory`).
    **Addition 2026-09-26 (verified in `External/Abadie et al 2015 Replication Data/rep_updated.r`):** ADH use post-1990 values only for `gdp`, their outcome (`dependent = "gdp"`, `time.plot = 1960:2003`). The post-1990 values of `trade`, `infrate`, `industry`, `schooling`, `invest*` and `pop` enter no window, table or figure; the file keeps them without a documented reason. ADH's predictor windows run to 1990 (`time.predictors.prior = 1981:1990`); this project's end in 1989 on purpose (see §1).

---

## 10. Open decisions and to-dos

- [x] Shock rule with a severity criterion (§5): IMF systemic crisis ending ≥ 1989 and starting ≤ 2002 with output loss > 10% → JPN.
- [x] Trade rule for spillovers: bilateral trade data 1985–1989 (download needs approval) (§4). *Done 2026-09-26: `R/16_trade_exposure.R` with TRADHIST v4.*
- [x] ~~Cross-validation windows for the full outcome path (§2.4).~~ Resolved 2026-09-25: baseline uses outcome averages; full path only in `full_path` with one-stage V.
- [x] ~~Number (1–3) and windows of the outcome averages in the baseline, identical count in training and main stage (§2.4).~~ Resolved 2026-09-25: one average per stage, as ADH (2015); windows follow the stage's predictor window.
- [x] ~~Whether the §2.1 variants are run on the averaged form only or on both baseline forms.~~ Resolved 2026-09-25: both forms (exceptions `v_onestage`, `mo_*`; §2).
- [ ] Synchronize `renv`. Status on 2026-09-25: packages used by project code but not recorded (`boot`, `commonmark`, `digest`, `jsonlite`); packages used only by third-party code in `External/` and not installed; the optional `rstudioapi` in `Main/Main.R`. Proposed: `.renvignore` for `External/` and `tmp/`, then `renv::snapshot(packages = c("boot", "commonmark", "digest", "jsonlite"), update = TRUE)`. Not yet run (permission).
- [ ] SDID only if time and space allow.
- [x] ~~Backdate year for `backdate` (§2.1). `R/01_specifications.R` proposes 1987 and keeps the variant at status `open` until confirmed.~~ Resolved 2026-09-25 (user decision): 1984 with start 1970, 1987 with start 1976; the variant is `ready`.
- [ ] Inclusive SCM as outlook or later extension.
- [ ] Thesis text: briefly explain the aggregation of chain-linked STAN donor volumes (Laspeyres/Fisher/sum, Horvát and Webb 2020) in the data section; draft wording in §6.
- [x] ~~The raw folder `Data/External/Tian et al 2025` is named 2025, but the paper is cited as 2026. The name is kept.~~ Resolved 2026-09-26: the user renamed it to `Tian et al 2026`; `R/00_setup.R` points to the new name.
