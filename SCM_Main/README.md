# SCM_Main

Main analysis of the bachelor thesis: the effect of German reunification on
investment in West Germany (West10 = the ten old Länder excluding Berlin),
estimated with synthetic control methods in the tradition of Abadie, Diamond
and Hainmueller (2015, "ADH").

*Short guide to reproducing the results (one command, outputs, run time):
[`HANDIN.md`](HANDIN.md) (2026-11-10).*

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

## How to run

**1. Set up the package environment (once).** The project uses `renv`: the
root `.Rprofile` activates a project library, so the packages used here are
kept apart from those installed elsewhere on the machine. In R, started in the
repository root (or by opening `Bachelor_Thesis_Holzbeck.Rproj`):

```r
renv::restore()
```

This installs the 77 packages recorded in the root `renv.lock` (R 4.4.3; CRAN
packages from Posit Package Manager) into the project library. Notes:

- **Synth comes from GitHub, not CRAN.** `renv.lock` pins Synth 1.2-0 from
  `j-hai/Synth`, commit `b3e2eaa`. Its `synth()`, `dataprep()` and
  `synth.tab()` give the same results as the CRAN release 1.1-10, but only
  1.2-0 has `synth_placebos()` and `synth_mspe_test()`, which run the
  permutation test (§4). An older Synth installed in the user library is not
  used and not changed. If the scripts are run outside the project library,
  `R/00_setup.R` stops with a message asking for `renv::restore()`.
- **Two more GitHub packages:** `augsynth` (`ebenmichael/augsynth`, commit
  `7e70072`) and `scinference` (`kwuthrich/scinference`, commit `567c688`).
  The restore therefore needs access to GitHub. The three GitHub packages
  contain no compiled code; Rtools is needed only if a CRAN package has to be
  built from source (for example under an R version other than 4.4.3).
- **If `scinference` fails to install** (renv 1.2.4 reported "install failed"
  without output for it), install it from the archive renv downloaded, as
  described in §3 ("Installing `scinference`").
- `renv::status()` should then report that the project is in a consistent
  state.

**2. Run the analysis.** From the repository root, in a shell:

```bash
Rscript SCM_Main/run_all.R                  # both vintages: StaLa, then Revision 2005
Rscript SCM_Main/run_all.R rev2005          # Revision 2005 only (run stala once first)
Rscript SCM_Main/run_all.R --from-prepared  # without Data/Raw and Data/External
```

`Rscript` must be started in the repository root so that `.Rprofile`
activates the project library. The full run takes about 6 h 45 for both
vintages with 6 parallel workers (`SCM_WORKERS`, default 6; measured
2026-11-10). Outputs, run order and the `--from-prepared` mode are described in
[`HANDIN.md`](HANDIN.md); the individual scripts are listed in §7.

## Current status

**State on 2026-10-29 (summary; details in the dated entries below and in §10):**
- **Analysis complete.** Main specification `full_path` (full outcome path, direct weights) in both arms on the log index (since 2026-10-24); arm-1 complement `blocks3` with multiple starts; 19 runs with full checks and permutation tests; robustness table in `Output/summary/`; backdated fits (`48_`, placebo date 1984); thesis figures and tables from `40_` (35 figures, 22 tables, `Output/thesis/catalogue.pdf`). No further estimators (user, 2026-10-21); `22_`/`23_` will not be created.
- **Current headline numbers (log points, mean gap 1989–2002; `Output/<arm>/full_path/fit.csv`):** arm 1 −4.88 (rank 7 of 17, p 0.41); arm-2 total −3.40 (rank 6 of 9), agriculture −20.81, producing industry −18.91 (rank 1 of 9, p 0.111), services +2.24. Selection holdout (training / validation RMSPE, `Output/selection/selection_table.csv`): arm 1 1.80 / 11.59, arm-2 total 0.78 / 9.68.
- **Last computation added:** the concept-drift refit of the arm-2 total on the log index (2026-10-29; §2.0, "Direction of the Neue Anlagen–GFCF drift").
- **Remaining:** the thesis text and its to-dos (§10). The root `README.md` was moved to `../Archive/README.md` by the user on 2026-10-29; this file and the root `project_context.md` are the current descriptions.
- **Added 2026-11-04 (user request):** the vintage check `49_vintage_check.R` (§4, "Vintage check (`49_`)"). With West10 from VGRdL Revision 2005 (chain-linked; the vintage of the OECD's own German data) instead of StaLa, the mean gaps 1989–2002 are arm 1 −0.56 (rank 11 of 17), arm-2 total −0.38 (rank 8 of 9), agriculture −16.83 and producing industry −16.45 (both rank 1 of 9), services +5.91; the pre-1989 holdout fits as well or better. How the thesis reports this, and whether to run the full pipeline on Revision 2005, is open (§10).
- **Added 2026-11-05 (user request: "Implement the full revision-2005 run such that both arm 1 and arm 2 can be fully run on this revision", in addition to the StaLa analysis):** the whole pipeline also runs on VGRdL Revision 2005 (`SCM_TREATED_VINTAGE=rev2005`; §1, "Treated vintage"; results §4, "Full Revision-2005 run"), post-period 1989–2006, outputs in `Output/vintage_rev2005/` (preview `Output/vintage_rev2005/thesis/catalogue.pdf`). The StaLa analysis stays the default and is unchanged (all 817 earlier files of `Output/` and `Data/Prepared/` byte-identical). Mean gaps 1989–2006: arm 1 −3.79 (rank 9 of 17, p 0.53); arm-2 total −2.30 (rank 7 of 9), agriculture −20.00 and producing industry −21.60 (both rank 1 of 9, p 0.111), services +4.26. Pre-1989 holdout better than on StaLa except services (about unchanged).
- **Added 2026-11-06 (user: "Yes, switch it", scope "Everything pure"):** in the Revision-2005 run, arm 1's West10 series is Revision 2005's total new fixed assets, with no StaLa input (§1, "Treated vintage"). Rerun from `15_` to `40_` on 2026-11-05/06 (§4, "Revision-2005 run with pure new fixed assets"). Arm 1, mean gap 1989–2006: −4.04 (rank 7 of 17, p 0.41; before −3.79). Arm 2 is unchanged. Pre-1989 holdout: arm-1 validation RMSPE 10.12 → 9.65, slightly better, not material. New: the selection now excludes arm-1 `blocks3` as unreliably computed (genoud fits it 13% better), and its estimate depends on the optimizer (−4.72 with the project's V search, −0.71 with genoud; §10). The StaLa analysis is unchanged.
- **Added 2026-11-07 (user decisions; §4, "Revision 2005 as the main run"):** the thesis reports the **Revision-2005 run as its main run** (`Output/vintage_rev2005/`), with the StaLa run (`Output/`) as the vintage robustness check ("okay, do this"). The code default stays StaLa (`SCM_TREATED_VINTAGE` unset), so no output folder moves. The post-period stays 1989–2006, and `40_` also writes the main result tables over **1989–2002** (`tab_windows` and `*_1989_2002`; 01_ `report_sub_end_year`). Arm-1 `blocks3` in that run is reported at the best optimum over all searches, Synth's search with the donor columns in order 7 of `38_` (01_ `design_donor_orders`; "Yes, use the better one"); every fit of the design uses that order, the selection and the genoud benchmark do not. *Rerun done 2026-11-08 (§4, same section, "Rerun"):* `blocks3` 2.751, mean gap −0.67, p 0.588; the thesis outputs and catalogue of `Output/vintage_rev2005/thesis/` are current.
- **Added 2026-11-08/09 (user decisions; §4, "One V search for every fit"):** every one-stage V fit runs the multiple-start search and, separately, genoud, and keeps the better one; `36_`–`38_` archived; committed as `d7284c2`.
- **Added 2026-11-10 (user decisions; §4, "Simplification for the hand-in run"):** the whole analysis runs with one command, `Rscript SCM_Main/run_all.R`, in 6 h 45 for both vintages (StaLa 3 h 07, Revision 2005 3 h 39; measured 2026-11-10). The rate is estimated on the selected design only; no variant runs on a design the selection did not pick; the arm-1 complement is the selection's runner-up (`blocks3` today); conformal inference is CWZ only; `39_`, `49_` and the covariate switch are retired (`Archive/simplification_2026-11-10/`); new fit-only row `mo_concat_rate`. No headline number changed. The only changed estimate shown anywhere is the StaLa arm-1 rate (−0.69 → −0.74 pp, now on the full path).
- **Added later on 2026-11-10 (user decisions; §4, "Simplification for the hand-in run", "Second round"):** the Tian et al. outcome variants (`mo_tian`, `mo_tian_1970`, arm-1 Tian outcomes) and the prepared Tian file are removed; `43_common_weights.R` is archived; the registry entry `sdid` and the package `synthdid` are removed (`adh_cv`, `psc`, `outcome_only` and arm-1 `mo_concat`/`mo_avg` stay); `run_robustness.R` reads the blocks fits from the selection (`Output/selection/selection_fits.rds`) instead of refitting them (45/48 → 17/18 min). No headline, selection or holdout number changed.
- **Added 2026-11-11 (user decision: "delete adh_cv, psc, and outcome only"):** the three never-run registry entries are removed (§4, "Simplification for the hand-in run", "Third step"); the headline `full_path`, the outcome-only design chosen by the holdout, is unchanged. *Later on 2026-11-11 (user: "delete the unused cross-validation code that only adh_cv used"):* the two-stage cross-validation code is removed as well (same section). *Also 2026-11-11 (user: "clean up 1-3 and 5"):* stale arm-1 multiple-outcome outputs of the Revision-2005 run archived, `synthdid` dropped from `renv.lock`, three unused functions and the covariate set "adh" with its untargeted characteristics removed; no result changed (§4, "Fourth step"). *Then (user: "remove only 7 for now"):* the unused normalization option `"pre_period"` removed; no result changed.
- **Added 2026-11-12 (user decision: "Switch to GDP only"):** arm-1 `mo_concat_gdp` matches GFCF and real GDP only; trade openness dropped (§4, "Arm-1 multiple outcomes without trade openness"). Mean gap −5.47 (StaLa, 1989–2002) / −4.84 (Revision 2005, 1989–2006), before −6.34 / −6.25; no other result changed.
- **Added 2026-11-14 (user request: share code and prepared data):** `run_all.R --from-prepared [stala|rev2005]` runs the pipeline without `Data/Raw/` and `Data/External/`: it skips `15_`, `16_`, `18_`, `13_` and `14_` and starts from the tracked files in `Data/Prepared/` (`40_` reads the saved `14_` outputs). Without the flag nothing changes. Usage in `HANDIN.md`; test in a fresh clone without raw data: see the root `project_context.md`, change log 2026-11-14.
- **Added 2026-11-15 (user decision):** the path figures of `40_` show a grey band of ±1 SD of the pre-treatment gap around the synthetic control, as in Born et al. (2019, Figs. 2 and 7); `sd_band <- FALSE` in `run_all.R` (environment variable `SCM_SD_BAND`) switches it off (§4, "±1 SD band of the pre-treatment gap in the path figures"). No estimate changed.
- **Added later on 2026-11-15 (user decision: "Both co-equal"):** arm 2 has **two co-equal main specifications**: the separate full outcome path fits (`full_path`) and the concatenated multiple-outcome SCM (`mo_concat`, best arm-2 holdout: validation RMSPE 7.63 vs 8.71 for the total, Revision 2005, `Output/vintage_rev2005/diagnostics/holdout_mo/holdout_mo_summary.csv`). This supersedes, for arm 2, "main specification `full_path` in both arms" in the status line above, in §2 and in §2.1; those entries are kept as history. Arm 1 keeps `full_path` as its single main specification; `mo_concat_gdp` (better arm-1 holdout, fit only) is mentioned briefly in the text. The estimator selection (`35_`) is unchanged; it still compares the single-outcome candidates only. Output labels in `40_` still call arm-2 `full_path` "headline" (change pending).
  - *Later on 2026-11-15 (user: "I would prefer descriptive names"; scope "Output text only"):* `40_` no longer writes "headline" into any table, figure, caption or catalogue note. Arm 1: "Full outcome path"; arm 2: "Full outcome path (separate fits)" next to "Concatenated", "Averaged", "Combined"; notes refer to "the full outcome path's placebo range" etc. Internal ids (`full_path`, `mo_concat`), function and script names (`load_headline()`, `run_headline.R`) and the CSV column `within_headline_placebo_range` are unchanged. Both vintages rerun: every table value identical, only label cells and notes changed; 7 (StaLa) / 8 (Revision 2005) figures changed in their legends or labels only.
- **Added 2026-11-16 (user decisions; §4, "Lean project"):** the project is reduced to what the thesis reports. Removed: the IMF screen (`15_`), `44_`, the designs `mo_concat_gdp`, `mo_concat_noaut`, `mo_concat_1970` and `mo_avg_1970`, the output catalogue of `40_`, and unused options of the registry and the robustness script; `01_`, `13_` and `16_` rewritten shorter. Every remaining specification and panel is unchanged.

| Step | Script | Status |
|---|---|---|
| Setup, specifications | `00_setup.R`, `01_specifications.R` | done |
| Data loaders | `10_data_treated.R`, `11_data_donors.R`, `12_data_covariates.R` | done (functions only) |
| Prepared panels | `13_build_panel.R` | done |
| Seam diagnosis | `14_seam_diagnosis.R` | done. *2026-10-07: also the concept drift between new fixed assets and GFCF in index and rate terms (`seam_concept_drift.csv`; new columns in `seam_price_check.csv`) and the appendix figure `Figures/concept_drift_index_rate` (§2.0, rate reporting). Since later on 2026-10-07 the drift's share of the effect is reported with its sign* *2026-10-29: the refit of the arm-2 total with West10's GFCF repeated on the log index (scratch evidence, not a pipeline step; §2.0, "Direction of the Neue Anlagen–GFCF drift")* |
| Donor exclusion rules | `15_shock_countries.R`, `16_trade_exposure.R` | done *2026-11-16 (user decision, lean project): `15_` archived to `Archive/lean_2026-11-16/` with its prepared files; `16_` shortened (same output values)* |
| Investment covariates (data) | `18_prepare_bond_yields.R`, `19_prepare_ameco_macro.R` | done: long-term interest rates (2026-10-04) and AMECO real GDP growth / unemployment (2026-10-05) prepared; in the panels since 2026-10-05 as `real_long_rate`, `real_gdp_growth` (predictors of the covariate set "investment") and `unemployment_rate` (balance only); §2, §6. *Later on 2026-10-05: real GDP from OECD SNA93 (donors) and StaLa West10 (derived; `10_`, `12_`) instead of AMECO; new panel column `real_gdp_index`* *2026-10-06 (user decision): `19_prepare_ameco_macro.R` and `Data/Prepared/ameco_macro_annual_1970_1988.csv` removed (unused since 2026-10-05); `18_` does not depend on them (rerun, output byte-identical)* |
| Classic SCM | `20_est_synth.R` | done: every design is one `Synth::synth()` call (2026-10-02): direct full-path weights via `custom.v`, the `blocks` candidates with an optimx `"All"` V search; superseded designs still buildable *(no longer: `adh_cv` and `outcome_only` and the cross-validation code were removed on 2026-11-11, §4 "Third step")*. *2026-10-12 (user decision, supervisor's advice): the one-stage V search runs from several starting values (`multistart_synth()`, placebos `multistart_placebos()`; §2.0)* |
| Multiple outcomes | `21_est_mult_outcomes.R` | done: `mo_concat`, `mo_avg`, `mo_tian` (Tian et al.'s code, §3), fit only, in `run_robustness.R`; no placebos or inference yet. *2026-10-05 (user decisions):* weights now from `augsynth::augsynth_multiout()` (Sun et al.'s package, §3); new arm-2 variants `mo_combined`, `mo_concat_1970`, `mo_avg_1970`, `mo_concat_noaut`, `mo_tian`; arm-1 `mo_concat`/`mo_avg` superseded; `mo_tian` matches the investment series over the whole pre-period. Validated against Tian et al.'s solver; `run_robustness.R` not yet rerun (§10) *Status 2026-10-25: placebo inference (`run_headline.R`, `30_`) for the six arm-2 runs `mo_concat`, `mo_avg`, `mo_combined` (each also `_plus_gdp`) since 2026-10-08, and for `mo_concat_1970`, `mo_avg_1970` since 2026-10-25 (§4, "Hand-in fixes"); the other MO variants stay fit-only (§10)* *2026-11-10 (user decision): `mo_tian`, `mo_tian_1970` and the Tian outcomes removed (§4, "Simplification for the hand-in run", "Second round")* |
| Penalized SC, SDID | `22_`, `23_` | not started. *Closed 2026-10-21 (user: "I will not add further estimators"): not implemented; the registry entries `psc`/`sdid` keep status `todo` and are never built (§10)* *2026-11-10 (user decision): the `sdid` entry and `synthdid` are removed; `psc` stays as a never-built entry* *2026-11-11 (user decision): the `psc` entry is removed as well.* |
| Inference: ADH permutation | `30_inference.R` | default: the selected estimator of each arm (`selected`, 2026-10-01); p-value from `Synth::synth_mspe_test()` on `Synth::synth_placebos()` (Synth 1.2-0, 2026-10-02; named `mspe_test()` / `generate_placebos()` before commit `b3e2eaa`, 2026-10-04), recomputed from `paths.csv` as a check; `two_avg` outputs stem from the superseded design (§4; removed 2026-10-06, §2.0); conformal: separate scripts `39_` (Synth 1.2-0 band) and `41_` (CWZ, `scinference`), 2026-10-04. *2026-10-25: readable figure titles and axis labels; rerun for all 19 runs with placebo outputs (§4, "Hand-in fixes")* |
| Placebo engine check | `36_placebo_check.R` | own `fit_synth()` loop against the package's placebos (2026-10-02) *2026-10-14: rerun for `blocks3` with the multiple starts on both routes (§4)* *Archived 2026-11-08 (user decision; §4, "One V search for every fit"): moved to `Archive/v_search_checks_2026-11-08/` with its outputs; no longer part of the pipeline.* |
| Prediction band of Synth 1.2-0 (`synth_inference`, conformal option) | `39_conformal_band.R` | done 2026-10-04 (§4): 90% band for arm 1 `blocks3` and `full_path`, arm 2 `full_path`, with an in-time diagnostic; not the CWZ procedure (user decision to report it for discussion) *2026-10-13: rerun; `blocks3` now with the multiple starts, default targets include `gfcf_total:blocks3` (§4)* *Archived 2026-11-10 (user decision; §4, "Simplification for the hand-in run"): this band is not the CWZ procedure; script and outputs moved to `Archive/simplification_2026-11-10/`.* |
| Holdout of the arm-2 multiple-outcome runs | `42_mo_holdout.R` | done 2026-10-05 (§4; user request): every arm-2 MO run and the headline fitted to 1983, RMSPE over 1984–1988 (the selection's holdout); `mo_tian` not possible *(`mo_tian` removed 2026-11-10)* *2026-11-12: ranks only among runs on the volume index (§4, "Arm-1 multiple outcomes without trade openness")* |
| Multiple-outcome balance and diagnostics | `45_mo_diagnostics.R` | done 2026-10-08 (§4; user request): balance tables and Sun et al.'s low-rank diagnostics of every MO run, written to `Output/diagnostics/mo/` (until then printed by `21_` only) |
| Arm-2 branches with the total's weights (Born et al. 2019) | `43_common_weights.R` | done 2026-10-06 (user decision; design §2.3, results §4): not a registry variant, no inference *Archived 2026-11-10 (user decision: "delete 43"): script, outputs and `fig_common_weights` moved to `Archive/simplification_2026-11-10/`* |
| Holdout of `spill_trade` against the headline | `44_spill_trade_holdout.R` | done 2026-10-06 (user request; §4): the selection's holdout (fit to 1983, RMSPE over 1984–1988) for the headline and `spill_trade` on the same candidate *Archived 2026-11-16 (user decision, lean project): moved to `Archive/lean_2026-11-16/R/` with its outputs; the arm-2 `spill_trade` holdout is now a run of `42_`* |
| Conformal inference of Chernozhukov, Wüthrich and Zhu (2021) with `scinference` | `41_conformal_cwz.R` | done 2026-10-04 (§4; user decision): `full_path`, both arms, 90%; joint moving-block test, per-year intervals by test inversion, in-time diagnostic, comparison with the Synth 1.2-0 band of the same fits; package solver option `lsei_type = 2` (its default fails, §9 pitfall 13); not applicable to `blocks3`. Numbered 41 because `40_` is reserved for the thesis outputs *2026-11-10 (user decision): the comparison with the Synth 1.2-0 band is removed; the default target is `selected`, the headline of both arms (§4, "Simplification for the hand-in run").* |
| Donor-order sensitivity (one-stage V designs) | `38_donor_order_check.R` | done 2026-10-02 for arm-1 `blocks3` (§4): main fit and package placebo test under 10 random donor orders (seed `spec$seed`); robustness report, headline unchanged (user decision). *2026-10-07: saved orders store their inputs and are recomputed when these changed (§4)* *2026-10-17: all 10 orders rerun with the multiple starts; `blocks3` is the arm-1 complement since 2026-10-12 (§4)* *Archived 2026-11-08 (user decision; §4, "One V search for every fit"): moved to `Archive/v_search_checks_2026-11-08/` with its outputs; no longer part of the pipeline.* |
| Optimality check of the main fit (MSCMT) | `37_mscmt_check.R` | done 2026-10-02 for arm-1 `blocks3` (§4); `MSCMT::improveSynth()` plus the exact inner W; main fit only (user decision) *2026-10-12: rerun on the multiple-start `blocks3` fit; no better V (§4)* *Archived 2026-11-08 (user decision; §4, "One V search for every fit"): moved to `Archive/v_search_checks_2026-11-08/` with its outputs; no longer part of the pipeline.* |
| Falsification, spillovers | `run_headline.R`, `run_robustness.R` | covered there; `31_`/`32_` not created (user decision 2026-09-30, §4) |
| Optimizer check (arm 1: headline and `two_avg`) | `Archive/33_optimizer_check.R` | done (§2.5) for the superseded design; **retired 2026-10-02** (user decision): obsolete since every fit uses optimx "All", and incompatible with the new `optimizer` (would pass `optimxmethod` twice); moved to `SCM_Main/Archive/`, outputs in `Output/diagnostics/optimizer/` kept |
| Pre-treatment holdout | `34_holdout_check.R` | done (§2.5); superseded by the estimator selection (2026-10-01), not rerun. *Archived locally 2026-10-06 (user decision) with its outputs and the `33_` optimizer outputs: `Archive/holdout_optimizer_diagnostics_2026-10-06/` (gitignored)* |
| Estimator selection (Kaul et al. 2022, §6) | `35_estimator_selection.R [rate]` | done 2026-10-01 (§2.0). *Rate mode 2026-10-06 (user decisions): the same selection for the rate outcome, outputs in `Output/selection/rate/` (§2.0, "Rate selection")*. *2026-10-12 (user decision): ties go to direct weights, so arm 1 selects `full_path`; every tied V-search candidate gets the genoud check (§2.0)* *2026-11-08 (user decision; §4, "One V search for every fit"): genoud is part of every one-stage V search, so the genoud check, the reliability step and `search_check.csv` are removed; the tie rule is unchanged.* *2026-11-10 (user decisions; §4, "Simplification for the hand-in run"): the rate mode is removed, the rate is estimated on the selected design; the selection's runner-up is the arm-1 complement (01_ `complement_variant()`).* |
| Full-treatment runs, step by step | `run_headline.R [variants]` | default `selected`: the selected estimator of each arm (§2.0); fits, ADH Tables 1–2, in-time/in-space placebos, leave-one-out. Rerun 2026-10-02 with plain `synth()` calls and package placebos for arm 1 `blocks3` (headline), `full_path` (both arms; arm-2 headline; id `baseline` until 2026-10-04, outputs regenerated under the new id and identical), `spill_trade`, `rate`. Outputs of `two_avg` stem from the superseded design (removed 2026-10-06, §2.0). *2026-10-06: `spill_trade` and `rate` built on the selected candidate (arm 1 `blocks3`, arm 2 `full_path`) and rerun (§2.0, §4)* *2026-10-12 to 2026-10-14 (user decision): `selected` is `full_path` in both arms; `blocks3`, `spill_trade_on_blocks3`, `rate_on_blocks3`, `rate_on_blocks2` and `rate_on_blocks1` run with the multiple starts (§2.0, §4)* |
| Robustness table (fit-only variants and all main fits) | `run_robustness.R [<arm>:<candidate>]` | rerun 2026-10-02 with the plain `synth()` calls; variants still deltas of the full path and the placebo range still read from `full_path` (to be moved to the selected estimator, later step, 2026-10-01); Japan rule applied automatically. *2026-10-06 (user decisions): the robustness variants are deltas of the selected candidate (`robustness_base()`: arm 1 `blocks3`, arm 2 `full_path`) and compared with its placebo range; any other candidate via `<arm>:<candidate>` (own output folder); candidates excluded as unreliable (arm-2 `blocks1`) reported with their optimx and genoud fits; rerun (§4)* *2026-10-13/14: default base `full_path` in both arms; variants on `blocks3` in `Output/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/` (§4)* *2026-10-28: targeted mode `only=<variant>` (§4, "Backdating (`48_`)").* *2026-10-29: `gfcf_total:blocks3 only=mo_concat_1970,mo_avg_1970` brought the 3-block folder's `checks` column in line with the default table (§4, "Hand-in fixes")* *2026-11-10 (user decision): the rows of the selection's candidates are read from `Output/selection/selection_fits.rds` when the specification is identical, instead of being refitted; arm-2 `blocks1` on the branches is still fitted here (§4, "Second round")* |
| Outputs (figures, tables for the thesis) | `40_` | not started. *2026-10-25 (user decision): it must also show the in-time placebos, which run_headline.R computes (`paths.csv`, run `in_time`) but no figure or table shows yet* *Done 2026-10-26 (user request): `R/40_outputs.R` writes 19 figures and 14 tables to `Output/thesis/` from saved outputs only (§4, "Thesis outputs (`40_`)"): the ADH 2010/2015 set for both headlines, in-time placebos included, plus the extensions and the simple conformal table; ggplot2 only; preview `Output/thesis/catalogue.pdf`. Placement in the main text or appendix is decided while writing (user).* *Later on 2026-10-26: multiple-outcome figures, weights and the low-rank diagnostic added; 28 figures, 15 tables.* *2026-10-27: trends merged into the path figures, outcome rows in the balance tables, `blocks3` set, MO in-time placebos; 34 figures, 17 tables (§4).* *2026-10-28: the backdating figures (`48_`) replace the in-time placebo figures; 35 figures, 22 tables (§4, "Backdating (`48_`)").* |
| Backdated fits (in-time placebo and holdout in one figure) | `48_backdate.R` | done 2026-10-28 (user decisions; §4, "Backdating (`48_`)"): placebo date 1984 for both start years (the selection holdout's cutoff), arm-1 `full_path` and `blocks3`, arm-2 `full_path` and the eight MO designs; checked against the robustness table's `backdate` rows; outputs in `Output/diagnostics/backdate/` |
| Vintage check of the treated series | `49_vintage_check.R` | done 2026-11-04 (user request; §4, "Vintage check (`49_`)"): the `full_path` headlines of both arms refitted with West10 from VGRdL Revision 2005 (chain-linked new fixed assets; arm 1 GFCF moved to that path), with package placebos, the selection holdout and leave-one-out; the OECD's own German series (SNA93, STAN) against both vintages; checked against the saved runs; outputs in `Output/diagnostics/vintage/` *Archived 2026-11-10 (user decision): superseded by the full Revision-2005 run; script and outputs moved to `Archive/simplification_2026-11-10/`.* |
| Full run on VGRdL Revision 2005 (additional) | every step from `15_` to `40_` with `SCM_TREATED_VINTAGE=rev2005` | done 2026-11-05 (user request; §1, "Treated vintage"; §4, "Full Revision-2005 run"): post-period 1989–2006, same run set and checks as the default run, outputs in `Output/vintage_rev2005/`, panels and shock list in `Data/Prepared/vintage_rev2005/`; default outputs unchanged. *2026-11-06 (user: "Yes, switch it"): arm 1 on Revision 2005's total new fixed assets; rerun from `15_` to `40_`; default outputs again unchanged (§4, "Revision-2005 run with pure new fixed assets")* |
| The whole pipeline in one command | `run_all.R [stala\|rev2005]` | done 2026-11-10 (user decision; §4, "Simplification for the hand-in run"): every step in order for one vintage or for both (StaLa first), stops at the first failure, step times in `Output/run_all_times.csv` and `Output/vintage_rev2005/run_all_times.csv` |

**Run order since 2026-11-10 (one command; §4, "Simplification for the hand-in run"):** `Rscript SCM_Main/run_all.R` runs both vintages, StaLa first; `run_all.R stala` or `run_all.R rev2005` runs one. Per vintage: `15` → `16`, `18` (StaLa call only) → `13` → `35` → `run_headline.R` and `30_` for `selected spill_trade rate complement` and the eight arm-2 multiple-outcome designs → `14` (StaLa only) → `41` → `42` → `44` → `45` → `run_robustness.R` → `46` → `48` → `40`. No longer part of the run: the rate's own selection and `selected_rate`, every `<variant>_on_<candidate>` run, `run_robustness.R gfcf_total:blocks3`, `39_`, `49_`, and since later on 2026-11-10 `43_`. The paragraph below is the order used until 2026-11-09. *Correction 2026-11-15: `46_` was retired in commit `6fad8ab` and `run_all.R` no longer runs it; after `run_robustness.R` the order is `48` → `40` (§7).* *Correction 2026-11-16 (§4, "Lean project"): `15_` and `44_` are archived; per vintage the order is `16`, `18` (StaLa call only) → `13` → `35` → `run_headline.R` and `30_` for `selected spill_trade rate complement` and the six arm-2 multiple-outcome designs → `14` (StaLa only) → `41` → `42` → `45` → `run_robustness.R` → `48` → `40`.* *Correction 2026-11-16 (§4, "Third simplification"): `18_` is archived; the order starts with `16` → `13`.* *Correction 2026-11-16 (§4, "Fourth simplification"): `42_` is merged into `48_` and archived; after `41` the order is `45` → `run_robustness.R` → `48` → `40`.*

Run order from the repository root: `15` → `16` → `18` → `13` (then `14`, `20`, `21`; `34` archived 2026-10-06) → `35_estimator_selection.R` → `run_headline.R` (selected estimator) and `run_headline.R spill_trade rate` → `30_inference.R` (the same targets) → since 2026-10-06 `35_estimator_selection.R rate` → `run_headline.R selected_rate` → `30_inference.R selected_rate` → `39_conformal_band.R` (`36_`–`38_` archived 2026-11-08) → `41_conformal_cwz.R` → `42_mo_holdout.R` (after `35_`; 2026-10-05) → `43_common_weights.R`, `44_spill_trade_holdout.R` (2026-10-06) → `run_robustness.R` (on the selected candidates since 2026-10-06, §2.0) → `46_arm2_comparison_tables.R` → `48_backdate.R` (since 2026-10-28) → `49_vintage_check.R` (since 2026-11-04; after `48_`, whose holdout rows it reproduces) → `40_outputs.R` (thesis figures and tables, last; since 2026-10-26). *Until 2026-10-06 `19` ran after `18`; removed (user decision). After a change of specification, data or tolerance, rerun from `35_` on: `spill_trade`, `rate` and the robustness variants follow the selected candidate, and `run_robustness.R` stops if its fits no longer match `Output/selection/search_check.csv` or the base candidate's placebo files.*
Until 2026-10-01: `run_headline.R baseline two_avg spill_trade rate` → `30` → `run_robustness.R`.
`01_specifications.R` reads the outputs of `15` and `16`.
**Treated vintage (2026-11-04; §1, "Treated vintage"):** every script uses the StaLa delivery unless the environment variable `SCM_TREATED_VINTAGE` is `rev2005` (VGRdL Revision 2005, post-period 1989–2006). Runs with `rev2005` read their own panels and shock list in `Data/Prepared/vintage_rev2005/` and write to `Output/vintage_rev2005/` (same structure), never over the default results. Order as above from `15` on, without `14_` and `49_` (StaLa only), `16` and `18` (shared inputs); e.g. in PowerShell `$env:SCM_TREATED_VINTAGE = "rev2005"; Rscript SCM_Main/R/15_shock_countries.R`, then `13_`, `35_`, ..., `40_`, and finally `Remove-Item Env:SCM_TREATED_VINTAGE`. With both variables set, outputs go to `Output/vintage_rev2005/covariates_adh/`. *Run 2026-11-04/05: the order used, with independent steps in parallel, and the run times are in §4, "Full Revision-2005 run".*
**Covariate set (2026-10-05):** every script uses the set "investment" (ADH's set plus the real long-term interest rate and real GDP growth, §2) unless the environment variable `SCM_COVARIATES` is `adh` (ADH's original set). Runs with `adh` write to `Output/covariates_adh/` (same structure, including `selection/` and `summary/`), never over the default results; e.g. in PowerShell `$env:SCM_COVARIATES = "adh"; Rscript SCM_Main/R/35_estimator_selection.R`, then `Remove-Item Env:SCM_COVARIATES`. *Retired 2026-11-10 (user decision): the switch is removed, every run uses the set "investment"; `Output/covariates_adh/` (selection of 2026-10-25, old V search) moved to `Archive/simplification_2026-11-10/`.* *The set "adh" itself was removed from the code on 2026-11-11 (§4, "Fourth step").*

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
| Outcome scaling | **log index** 100 × ln(I / 100), I = index with own 1976–1978 mean = 100 (since 2026-10-24; until then the index I in levels) | the same |
| Headline design | `full_path`: full outcome path, direct weights (tie with `blocks3` in the holdout, broken in favour of the design without a V search; since 2026-10-12, §2.0). Complement, run fully: `blocks3` (three five-year outcome averages plus covariates, V by the best of several starts). *Until 2026-10-12: `blocks3` headline, `full_path` robustness* | `full_path`: full outcome path, direct weights (holdout winner over one block plus covariates; §2.0) |

- **First treated year 1989** (supervisor's decision, 2026-09-29): the Wall fell
  in November 1989; the pre-period and every predictor window end in 1988.
  ADH (2015) treat 1990 as the intervention year; `timing_1990` keeps that date.
- **Normalization base 1976–1978** for both arms: a common, multi-year anchor
  inside every fit window, including the in-time placebos' and the 1985
  holdout's (§2.5).
- **Gaps are in index points** (each unit's 1976–1978 mean = 100), not in euros
  or in percent of GDP. Relative gaps are gap / synthetic in percent. Every
  table and figure states which one it shows.
  *Superseded 2026-10-24 (user decision; switch to the log index, see "Log
  index" below):* gaps of the volume index are in **log points** of
  L = 100 × ln(I / 100); relative gaps are 100 × (exp(gap / 100) − 1), the same
  quantity as gap / synthetic computed on the back-transformed indices. The
  nominal rate stays in percentage points of GDP. Every table and figure
  states its unit (`gap_unit()`).
- **Log index (since 2026-10-24; user decision, following Born et al. 2019):**
  every volume-index outcome (and `real_gdp_index`, `total_gfcf`) enters as
  L = 100 × ln(I / 100), where I is the unchanged index with each unit's
  arithmetic 1976–1978 mean = 100. Born et al. divide real GDP by its 1995
  mean and take logs in their SCM code (`SCM_Main.m`, l. 29). Consequences:
  the fit is judged in proportional (log-point) deviations; back-transformed,
  the synthetic control is a weighted geometric mean of the donors' indices;
  the implied model is multiplicative in the investment volumes. One setting,
  `index_scale` in `01_specifications.R`, selects the scale; `"level"` restores
  the index in levels after a rerun from `13_build_panel.R` (the level panels
  stay in `Data/Prepared/`; code and outputs of the last level run:
  `Archive/level_index_2026-10-24/`, with instructions). Column names are
  kept; the scale is in the panel id (`*_logindex_*`) and its metadata. The
  index-scale check `47_log_index_check.R` was moved to that archive folder
  (user request). Reasons and literature: project_context.md, 2026-10-21 and
  2026-10-24.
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
  that purpose (§2.3). *Done 2026-10-06: `R/43_common_weights.R` (§2.3, §4;
  on the log index since 2026-10-24, following Born et al. 2019).*
- **Treated vintage (since 2026-11-04; user request: "Implement the full
  revision-2005 run such that both arm 1 and arm 2 can be fully run on this
  revision", additional to the StaLa analysis, which stays the default and is
  not changed):** the environment variable `SCM_TREATED_VINTAGE=rev2005`
  (01_ `treated_vintage`) runs the whole pipeline on VGRdL Revision 2005.
  - *What switches:* every West10 series: real and nominal investment of both
    arms, nominal GDP (rate denominator, `gfcf_share`) and real GDP
    (`real_gdp_growth`, `real_gdp_index`), from 10_ `build_rev2005_series()` /
    `build_rev2005_real_gdp()` (workbooks r3b1, August-2006 calculation,
    1970–1991; r1b3 and r1b1, August 2010, 1991–2008). Donors (SNA93, STAN),
    ADH covariates, interest rates and trade shares are the default run's.
  - *Construction:* chain-linked volumes are not additive, so West10 is
    chained over the ten Länder with previous-year nominal weights to 1991 and
    follows the published "alte Bundesländer ohne Berlin" index from 1992;
    nominal West10 is the Land sum to 1991 and the published column from
    1992; the common year 1991 must agree. Arm 1 (GFCF): from 1991 the
    published GFCF (r1b3 tables 1 and 5); before 1991 Revision 2005 has no
    West10 GFCF, so new fixed assets times StaLa's GFCF / new-assets ratio
    (nominal: rescaled to Revision 2005's own 1991 ratio, so continuous at
    1991). Checks: each chaining reproduces the published former-territory
    (r3b1) and West10 (r1b3) indices within 1e-3 pp; Land sums and the common
    year within 0.05 million EUR.
    - *Changed 2026-11-05 (user: "Yes, switch it", scope "everything pure"):*
      arm 1's West10 series is Revision 2005's **total new fixed assets**
      itself, real and nominal, 1970–2006 (r3b1 15.1/16.1, r1b3 2.1/6.1, the
      series of arm 2's total), with no StaLa input. The arm-1 construction
      described above (published GFCF from 1991, StaLa's GFCF / new-assets
      ratio before) is superseded for this run; its helpers stay in `10_`,
      unused. The arm id stays `gfcf_total` (folders, panel ids), labels say
      "new fixed assets" for West10 and GFCF for the donors (01_
      `arm1_treated_concept`; 40_ `a1_text()`). The same series is the
      numerator of arm 1's rate and of West10's `gfcf_share` covariate in both
      arms (nominal new fixed assets / nominal GDP; the donors keep GFCF / GDP).
      Arm 2's multiple-outcome runs no longer report total GFCF in this run
      (01_ `multiout_reported_series`; it would duplicate the total). The
      default run is unchanged (verified: §4, "Revision-2005 run with pure new
      fixed assets").
  - *Post-period 1989–2006* (01_ `post_end_year`; the series run to 2008):
    Australia's STAN series end in 2006 and Italy's industry volumes in 2007,
    so arm 2 keeps its 8 donors only through 2006; and with 2007–2008 the
    shock-country rule (§5) flags 12 of the 16 ADH donors (crises of
    2007–2008), against Japan alone through 2006. Every table and label of the
    run states 1989–2006 (01_ `post_period_label()`, `mean_gap_column()`;
    40_ `period_text()`). *Addition 2026-11-05 (verified from the raw files;
    `../SOURCES.md` §3.3):* arm 1's SNA93 donors have data to 2008 (AUS) and
    2010 (all others), so for arm 1 only the shock-country rule stops at 2006;
    arm 2: AUS ends in 2006, ITA's volumes (`GFCK`) in 2007 in at least one
    branch, NLD in 2008. A descriptive arm-1 extension to 2008 with the same
    weights is possible but not done (§10; declined by the user on 2026-11-05).
  - *Separation:* own panels (ids ending in `_rev2005`) and shock list in
    `Data/Prepared/vintage_rev2005/`, outputs in `Output/vintage_rev2005/`;
    the default run's input manifests do not list the Revision-2005 files
    (00_ `prepared_input_files()`). `14_` and `49_` (StaLa against Revision
    2005) refuse to run under the switch; `40_` leaves out the three
    StaLa-only items (seam figures, concept drift); `43_` takes the 1976–1978
    branch shares at current prices (chained branches do not add up).
    *Exception since 2026-11-08:* `40_`'s overview figure `fig_overview_a1`
    in the Revision-2005 run also reads the default run's arm-1
    `full_path` and `blocks3` (`Output/gfcf_total/`), read-only, checked
    against their own specification (40_ `stala_specification()`); nothing
    is written outside `Output/vintage_rev2005/` (§4, "Revision 2005 as the
    main run", "Overview figures").
  - Results: §4, "Full Revision-2005 run".

---

## 2. Specification plan

Principle: **one headline per arm, two design alternatives, and robustness
variants of the headline that change one dimension at a time.** There is no
full cross-product of all choices. Every variant is fixed before its results
are seen.

*Update 2026-11-15 (user decision: "Both co-equal"):* arm 2 has two co-equal
main specifications, `full_path` and `mo_concat` (status summary at the top,
"Added later on 2026-11-15"). Arm 1 keeps one, `full_path`.

### 2.0 Estimator selection (user decisions 2026-10-01)

**Naming (2026-10-04, user decision):** the full-path candidate's variant id `baseline` was renamed **`full_path`** (its form name), because "baseline" suggests the main model although it is the arm-1 robustness model and the arm-2 headline; `baseline_specification()` was renamed **`base_specification()`** (the base of all robustness deltas). Output folders moved from `Output/<arm>/baseline/` to `Output/<arm>/full_path/` (regenerated, results identical). Dated records below (first runs, checks, decisions before 2026-10-04) keep the old id `baseline`; in the section "Designs before 2026-10-01", `baseline` denotes the superseded headline design (full path with Synth's V search). In the thesis: "full outcome path SCM (direct weights)" and "block-average SCM (`blocks3`)"; "main specification" only for the reported model of each arm.

#### Main specification `full_path` in both arms; `blocks3` with multiple starts as the arm-1 complement (user decision 2026-10-12)

*Supersedes, for ties, the covariate-responsive tie-break of 2026-10-02/2026-10-05 ("Arm-1 headline: `blocks3`" below and the "Ties" bullet); those entries are kept as history.*

- **Supervisor's advice (Prof. Born, e-mail received 2026-10-12; user-reported; `../thesis_writing_notes.md` A4):** with a practically equal holdout fit, take (b) `full_path` as the main specification and show (a) `blocks3` in addition. For (a), try several starting values and select the best solution found by the pre-period MSPE. Document the instability briefly in the main text, details in the appendix. Discuss the weak validation fit as a limitation of the causal interpretation.
- **User decision (2026-10-12):** "The main specification needs to become b) … now (as long as there is still a break even between the specifications)". The entire analysis is run for (b), and (a) is run fully as well. (a)'s findings and problems go briefly into the main text, details into the appendix.
- **Tie-break (`35_` `pick_candidate()`):** within the 1% tie tolerance, a candidate with direct weights (no V search, W unique) is preferred, then the first listed. The holdout still decides first: a V-search candidate more than 1% better than `full_path` would be selected. The reliability step now checks every tied candidate with a V search, not only the pick. Otherwise a direct pick would leave the tied V-search candidates unchecked. `search_check.csv`: column `rmspe_optimx_all` renamed `rmspe_search` (the project's search, see below), new column `search`.
- **Multiple starts of the V search (`20_` `multistart_synth()`; `01_` `specification$v_multistart` = 8 starts × 2 rounds, log-sd 0.5 / 1):**
  - **Procedure:** Synth::synth() runs as before (optimx "All" from Synth's two starting values, equal weights and a regression-based V). Then the same optimx "All" search of Synth's own outer objective (`fn.V`: pre-period outcome MSPE of the W that solves the inner problem for V, same ipop settings) is restarted from 8 log-normal perturbations of the best V so far, V · exp(e) + 1e-4, e ~ N(0, sd²) per predictor, sd alternating 0.5 and 1. This is done in 2 rounds; round 2 perturbs the best V of round 1. The V with the smallest pre-period MSPE is kept and passed back to Synth::synth() as `custom.v`, so W and every downstream object are Synth's. Synth's own search is one of the starts, so the result is never worse than before.
  - **Same procedure for every fit:** every fit with a one-stage V search uses it: the selection candidates `blocks1`–`blocks3` (training and refit), `blocks3` and its variants, the rate selection's winners (`rate_on_blocks2`, arm-2 `rate_on_blocks1`), arm-2 `blocks1`, and every in-time placebo, leave-one-out run and in-space placebo. The in-space placebos run through `multistart_placebos()`, the package's `synth_placebos()` loop (its own donor swap and MSPE summary) with this search. Each fit draws its perturbations from the specification's seed, so every placebo unit gets the same perturbations of its own V. With 0 starts the loop reproduces `Synth::synth_placebos()` exactly (`identical()`, scratch smoke test 2026-10-12).
  - **Why perturbations of Synth's solution (scratch comparison 2026-10-12, arm-1 `blocks3` main fit; evidence `Archive/multistart_design_2026-10-12/`):**
    - Of 12 uniform random starts on the simplex, 12 sparse ones (Dirichlet 0.3) and 12 starts emphasizing one predictor (or the outcome blocks), none beat Synth's own two starts (pre-RMSPE 3.5417; best random 3.77, best emphasis 3.60).
    - Of 16 perturbations of Synth's V (sd 0.5 or 1), 4 did (best 3.5265).
    - On the 11 donor orders of `38_` (Synth's search alone: 3.5245–4.3264, mean post gap −1.71% to −5.58%), two rounds of 8 restarts brought 7 orders to 3.521–3.529 with nearly identical weights (GRC .40, CHE .29, ITA .25, BEL .06; gap −1.97% to −2.16%). 3 orders ended at a second local optimum (3.597; BEL .25, CHE .39, GRC .37; −4.70%) and 1 at 4.323 (−5.74%).
    - Larger perturbations (sd 1 / 2) moved only 1 of these 4 to the main optimum. Within "All", Rvmmin found the best point in 3 of 4 restarts and nlminb in 1.
    - So the restarts reduce the dependence on the starting point but do not remove it.
  - **Synth internals:** `Synth::synth()` takes no starting values, so `fn.V`, `collect.optimx`, `.swap_donor_into_treated`, `.period_indices` and `.mspe_summary` of the pinned Synth 1.2.0 are called directly. `synth_internal()` stops for another version.
  - **Failure handling (added during the runs; runs that never reach it are unaffected):**
    - *2026-10-12:* a restart whose search raises an error is skipped and recorded (`error` column).
    - *2026-10-14:* the final `Synth::synth(custom.v = …)` call with the best V must reproduce the search value (relative 1e-10). If it fails or does not, it is repeated with the searched point itself (`v_raw`, the exact V that `fn.V` evaluated, since the normalized V can differ in the last digits). If that also fails, Synth's own solution is kept and the failure is recorded. Until then a mismatch stopped the fit.
      - Trigger: a near-singular inner problem in kernlab's `ipop`, where the last-digit difference changed W (AUT placebo, donor order 1 of `38_`; Synth's own search for it is unaffected, 3.60027 as on 2026-10-07).
      - *Removed 2026-11-09 (user decision; §4, "One V search for every fit"): the check, the repeat with `v_raw` and the fallback are deleted; a winning restart's V goes to `Synth::synth()` once.*
  - **Runtime:** about 5 minutes per arm-1 `blocks3` fit instead of about 1 (16 restarts of about 15 s each).
  - **Outputs:** `run_headline.R` writes `v_multistart.csv` (one row per run and start, round 0 = Synth's own starts). `fit.csv` gains `v_search` and `rmspe_pre_synth_starts`. `38_` stores the pre-RMSPE of Synth's own starts and the placebos' mean post gaps.
- **Runs of (a):** `run_headline.R gfcf_total:blocks3 gfcf_total:spill_trade_on_blocks3 gfcf_total:rate_on_blocks3` (new target syntax `<arm>:<variant>_on_<candidate>`, `01_` `run_targets()`), `30_inference.R` with the same targets, `36_`–`39_` and `47_` on `gfcf_total:blocks3`, and `run_robustness.R gfcf_total:blocks3` (variants on `blocks3`). The results of Synth's single search until 2026-10-12 are in Git (commit `b71b22c`) and copied to `Archive/blocks3_single_start_2026-10-12/`.
- **Results:** see "Rerun after the switch to `full_path` and the multiple starts (2026-10-12)" in §4.

The headline estimator of each arm is chosen by a pre-treatment holdout, the
"second-order" SCM estimator of Kaul, Klößner, Pfeifer and Schieler (2022,
§6): every candidate is fitted on the early pre-treatment years, predicts
1984–1988, and the one with the smallest RMSPE there is refitted on the whole
pre-period (`35_estimator_selection.R`). Complete specifications are compared,
so no V is carried from one fit to another.

| Candidate | Arm | Outcome predictors (training → refit) | Covariates | W / V |
|---|---|---|---|---|
| `full_path` | 1, 2 | every pre-period year | balance table only | **direct**: W minimizes the pre-period outcome MSPE (no V search; `v_selection = "direct"`; `Synth::synth()` with `custom.v` = outcome-row variances, 0 on covariates) |
| `blocks1` | 1, 2 | 1979–1983 → 1984–1988 | the covariate set (since 2026-10-05 "investment": ADH set + `gfcf_share` + `real_long_rate` + `real_gdp_growth`; until then ADH set + `gfcf_share`) | V by the one-stage outcome fit over the whole fit window; optimx `"All"` search |
| `blocks2` | 1 | + 1974–1978 → + 1979–1983 | same | same |
| `blocks3` | 1 | + 1970–1973 → + 1974–1978 | same | same |

- **Training:** first treated year moved to 1984, so every window ends in
  1983 (fit 1970–1983 / 1976–1983; covariates over 1976–1983 / 1978–1983,
  schooling 1975/1980). Outcome blocks are counted back from the last fit year
  in five-year steps (`outcome_block_windows()`); candidate *k* uses the *k*
  most recent ones. **Validation:** 1984–1988, smallest RMSPE wins. Ties
  (within a relative 1e-4, `selection_tie_tolerance`) go to a candidate whose
  donor weights can respond to the covariates, then to the first listed
  (user decision 2026-10-02; see "Arm-1 headline" below). *Since 2026-10-05
  (user decision): the tie tolerance is **1%** (relative to the smallest
  validation RMSPE). A difference that small over five validation years is
  not evidence, so the economic tie-break should decide. The old 1e-4 was a
  solver-precision tolerance; it stays in use, as `fit_equivalence_tolerance`,
  for the MSCMT optimality check (`37_`), whose 2026-10-02 rule is unchanged.*
  *Later on 2026-10-05 (user decision): `fit_equivalence_tolerance` is also 1%, for the MSCMT rule (`37_`) and the reliability step below: a better optimum is material only if it improves the pre-RMSPE by more than 1%. Effect: no selection changes (arm-2 `blocks1` is 11.7% off, so it stays excluded; arm-1 `blocks3` 0%). In the MSCMT check of `blocks3` the inner flag (exact W −0.018%) is now FALSE.*
  *2026-10-12 (user decision, supervisor's advice): ties go to a candidate with direct weights (no V search), no longer to a covariate-responsive one; see "Main specification `full_path` in both arms" at the top of §2.0.*
  *Reliability step (later on 2026-10-05, user decisions): covariates win
  ties, but a deliberate exception applies for large numerical instability.*
  - **Rule:** if genoud fits the selected candidate's refit of the selection outcome better than optimx "All" by more than `fit_equivalence_tolerance` (relative 1e-4, the threshold of the 37_ rule; **1% since later on 2026-10-05**, user decision), Synth does not compute that candidate reliably. It is excluded from the headline and reported as a robustness check, and the rule is applied again to the remaining candidates (`35_` `pick_candidate()`; columns `excluded_unreliable`, `reliability_note`).
    - *Fix 2026-10-07 (external code review; user: "implement all three fixes"):* the check now distinguishes "direct weights, nothing to check" from "genoud failed". Until then both gave `genoud_better_pct` = NA, and NA ended the loop, so a failed genoud run accepted the pick. Now a failed run of a V-search pick stops `35_` with "the reliability step is unresolved". No earlier run was affected: every V-search row of `search_check.csv` (index and rate) has an empty `note`. `selection.csv`'s `runner_up` / `rmspe_validation_runner_up` now come from the candidates that are neither selected nor excluded (empty if none). Until then arm-2 `blocks1` was listed both as runner-up and as `excluded_unreliable`; arm 2 now has no runner-up.
    - *Revised later on 2026-10-07 (user: "A failed genoud check should not prevent an estimator from being chosen"; supersedes the stop above):* a failed genoud run of a V-search pick no longer stops `35_`. The pick stands, as before the fix. What is new is that the failure is visible: `reliability_note` reads "not verified: genoud error: …" and R issues a warning. Until then the error appeared only in the `note` column of `search_check.csv`.
  - **Effect:** arm-2 `blocks1` (genoud 11.7% better on the total) becomes a robustness check, and arm 2 keeps **`full_path`**. Arm 1 keeps **`blocks3`**; its genoud fit equals optimx, to be confirmed by the MSCMT check. **Refit:** the selected candidate on 1970–1988 /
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
  (`34_holdout_check.R`, archived 2026-10-06), so this is selection evidence,
  not an untouched test;
  the winner's validation RMSPE is the minimum over candidates and does not
  assess it independently; a winner can still predict poorly.
- **Rerun with the covariate set "investment" (2026-10-05; `Output/selection/`; user decision to add the real long-term rate and real GDP growth and make the result the headline).** Validation RMSPE 1984–1988 (training RMSPE; refit pre-RMSPE; refit mean post gap): arm 1 `full_path` 14.3439 (1.848; 3.330; −4.23%), `blocks1` 26.640 (3.528; 4.768; −5.48%), `blocks2` 28.016 (3.642; 3.597; −4.71%), `blocks3` 14.3425 (1.848; 3.608; −2.34%); arm 2 `full_path` 11.775 (0.761; 3.185; −3.32%), `blocks1` 12.021 (0.795; 3.754; −13.30%). **Selected as before:** arm 1 `blocks3` (tie with `full_path` within 1e-4, tie rule), arm 2 `full_path` (its weights ignore covariates). Regression test: with `SCM_COVARIATES=adh` (`Output/covariates_adh/selection/`) every selection output is byte-identical to the previous run, the balance table only gains the untargeted rows.
  - **V search (critical):** in the arm-1 `blocks3` refit the searched V gives the new covariates no weight (`real_long_rate` 0, `real_gdp_growth` 0.0006) but moves weight from trade (0.348 → 0.068) to the outcome blocks; donor weights GRC 0.389, CHE 0.306, ITA 0.150, FRA 0.110, BEL 0.043 (ADH set: GRC 0.414, CHE 0.285, ITA 0.235, BEL 0.062, FRA 0.004). The new model nests the old (zero weight on the new rows reproduces it), yet its searched pre-RMSPE 3.6085 is worse than the old 3.5411, which the same model attains at the ADH V with zeros on the new covariates (scratch check 2026-10-05). genoud: 3.7698 (`search_check.csv`; ADH set 5.3071). MSCMT's global V search (scratch, `37_` functions): pre-RMSPE 3.5222, both new covariates exactly 0, mean post gap −2.16% (Synth −2.34%, ADH set −1.77%). So the data-driven V gives the two covariates no weight in arm 1, and the change of the arm-1 fit is a V-search artefact, not information from the covariates. Decision pending (user).
  - **Balance on the new characteristics (refit, 1981–1988 / 1983–1988):** arm 1 `blocks3` real long-term rate West10 5.02 vs synthetic 0.90, real GDP growth 1.78 vs 1.35, unemployment (untargeted) 6.25 vs 5.46; arm 2 `full_path` 5.47 vs 5.45, 2.35 vs 2.66, 6.75 vs 8.27.
  - **Not yet rerun under the new set:** `run_headline.R`, `30_`, `36_`–`41_`, `run_robustness.R`. The files in `Output/<arm>/<variant>/` are still those of the ADH set (stale relative to `Output/selection/`) until the decision. *Done later on 2026-10-05: all rerun under the current data (§4, "Rerun under the current data").*
- **Rerun with real GDP from SNA93/StaLa (later on 2026-10-05; `Output/selection/` overwritten; previous outputs backed up in the session scratchpad and described in the bullet above).** The same covariate set "investment", but `real_gdp_growth` now comes from OECD SNA93 (donors) and StaLa West10 instead of AMECO (§2 covariates).
  - **Validation RMSPE 1984–1988** (refit pre-RMSPE; refit mean post gap):
    - arm 1 `full_path` 14.3439 (3.330; −4.23%; unchanged: direct weights ignore covariates);
    - arm 1 `blocks1` 19.744 (4.377; −6.34%);
    - arm 1 `blocks2` 28.057 (3.597; −4.70%);
    - arm 1 `blocks3` 14.3423 (3.542; −1.71%);
    - arm 2 `full_path` 11.775 (unchanged);
    - arm 2 `blocks1` 11.874 (3.676; −11.36%).
  - **Selected as before:** arm 1 `blocks3`, arm 2 `full_path`. Arm 1 is now an outright win rather than a tie: `full_path` lies 1.14e-4 (relative) above `blocks3`, just outside the tie tolerance of 1e-4. The two remain practically indistinguishable.
  - **Arm-1 `blocks3` refit:** pre-RMSPE 3.5417, weights GRC 0.415, CHE 0.283, ITA 0.239, BEL 0.061, FRA 0.001. V: trade 0.205, outcome blocks 0.404 / 0.322 / 0.048, gdp 0.013, `real_gdp_growth` 0.0001, `real_long_rate` 0.00002. genoud equals optimx (`search_check.csv`).
  - **Assessment:** the refit is back at the ADH-set solution (3.5411; weights GRC 0.414, CHE 0.285, ITA 0.235, BEL 0.062). The AMECO-based search had stopped at the inferior 3.6085, so the V-search artefact of the bullet above no longer occurs with these data. The new covariates still get essentially no weight.
  - **Balance:** West10 real GDP growth 1981–1988 is 1.69 (StaLa), against 1.34 synthetic.

  The downstream reruns listed above are still pending.
- **Rerun with the 1% tie tolerance (later on 2026-10-05; user decision; `Output/selection/` overwritten, previous outputs backed up in the session scratchpad).**
  - **Fits:** all candidates' fits, weights, paths and balance are identical to the bullet above; only the decision changed.
  - **Arm 1:** `blocks3`, tied with `full_path` (14.3423 vs 14.3439), covariate-responsive tie-break.
  - **Arm 2: `blocks1` replaces `full_path`.** Tied at 11.874 vs 11.775 (+0.84%), so the tie-break picks `blocks1`: refit pre-RMSPE 3.676, weights AUT 0.749, ITA 0.089, USA 0.060, BEL 0.059, NOR 0.043, total mean post gap −11.36%.
  - **Search check (critical; `search_check.csv`):** genoud finds far better V for the arm-2 `blocks1` refit than optimx "All":

    | Outcome | optimx | genoud | genoud better | weight shift |
    |---|---|---|---|---|
    | total | 3.676 | 3.291 | 11.7% | 0.63 |
    | services | 4.692 | 3.139 | 49.5% | 0.90 |
    | producing industry | 3.328 | 3.299 | 0.9% | 0.02 |
    | agriculture | 3.773 | 3.773 | 0% | 0.00 |

    Arm-1 `blocks3`: genoud = optimx.
  - **Consequence:** the selected arm-2 headline is not reliably computed by Synth's V search. The training fits behind the tie may be affected as well. Under the logic of the 2026-10-02 MSCMT rule for arm 1 (a materially better optimum means Synth does not compute the candidate reliably, so `full_path` becomes the headline), `full_path` would remain the arm-2 headline.
  - **Status:** decision pending (user). `run_headline.R` and `30_` (default "selected") would now use `blocks1` for arm 2.
  - *Resolved later on 2026-10-05 (user decisions):* reliability step added (rule text above, under "Ties"). Rerun of `35_` (exit 0): fits and search checks are identical to this bullet.
    - **Arm 1:** `blocks3` (tie; covariate-responsive).
    - **Arm 2:** `full_path`; `blocks1` excluded as unreliable ("genoud refit of new_assets_total 11.7% better"), reported as robustness.
    - **`selection.csv`:** new column `excluded_unreliable`. `selection_balance.csv` has no untargeted rows (unemployment dropped).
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
#### Rate selection (user decisions 2026-10-06)

The variant `rate` (nominal investment / nominal GDP; the investment covariate
`gfcf_share` dropped) gets its own estimator selection. A full rate pipeline
was decided against; only the basic results are produced: pre-treatment fit,
effect, holdout and permutation p-values.
- **Procedure:** `35_estimator_selection.R rate` runs the same holdout (fit to
  1983, RMSPE over 1984–1988, ties within 1%, covariate-responsive tie-break,
  genoud reliability step) on `rate` built on each candidate
  (`variant_specification(arm, "rate", base = )`). Arm 2 selects on the total
  rate.
- **Candidates** (`selection_candidates_rate`): the index candidates plus
  arm-2 `blocks2` (user decision). For the index it is excluded only because
  its second training block equals the normalization base; the rate is not
  normalized. In the registry arm-2 `blocks2` has status `rate_only`, so no
  index run builds it.
- **Outputs:** `Output/selection/rate/` (same files as the index selection);
  the index selection in `Output/selection/` is unchanged.
- **Runs of the rate's winners:** `run_headline.R selected_rate` and
  `30_inference.R selected_rate`. Where the rate's winner differs from the
  index headline, the run is `rate_on_<candidate>` in
  `Output/<arm>/rate_on_<candidate>/`. The existing `rate` runs on the index
  headlines stay (user decision), so both are reported.
- **Not produced for the rate (user decision):** robustness variants, the
  1970 STAN run, `donors_stan76`, common weights, multiple outcomes, the
  optimizer, donor-order and conformal checks.
- **Caveats for arm 2 (rates are matched in levels, the index was not; to be
  reported, user decision):**
  - West10's agriculture rate (mean 0.57% of GDP) lies below every donor's in
    5 of 8 training years, outside the donors' convex hull, so it cannot be
    matched.
  - West10's Neue Anlagen exceed its GFCF by 0.23–0.49 pp of GDP over
    1976–1988, rising over time, while the donors' series are GFCF. That is of
    the order of the arm-2 rate fit (total pre-RMSPE 0.40 pp). The index
    normalization absorbed the level difference, not the trend.
    *Added 2026-10-07 (both West10 series run to 2002):* the gap widens after
    1989, from a mean of 0.32 pp (1976–1988) to 0.51 pp (1989–2002), reaching
    0.71 pp in 2002. Since the donors report GFCF, about 0.2 pp of the
    post-1989 arm-2 rate gap is concept drift, roughly a third of the own
    winner's total effect (−0.62 pp).
    *Refined 2026-10-07 (refit; "Direction of the Neue Anlagen–GFCF drift"
    below):* the drift raises the gap. With West10's GFCF the own winner gives
    −0.82 pp instead of −0.62, and the rate on the index estimator +0.81
    instead of +1.02.
  - Arm 1 is clean: West10's GFCF rate lies inside the donors' range in every
    year, and treated and donors share the concept.
  - Checks: scratch `rate_feasibility.R`
    (`Archive/scratch_evidence_2026-10-05_06/`). A scratch dry run selected arm 1 `blocks2`
    and arm 2 `blocks1`, both reliable under genoud (`rate_selection_dryrun.R`).
- **Results (2026-10-07; `Output/selection/rate/`, `Output/<arm>/rate_on_<candidate>/`; all runs exit 0):**
  - **Holdout** (validation RMSPE 1984–1988, pp of GDP):
    - arm 1: `full_path` 1.996, `blocks1` 2.214, **`blocks2` 1.933 (selected)**, `blocks3` 1.996. The margin of 3.3% is not a tie under 1%.
    - arm 2 (total): `full_path` 0.487, **`blocks1` 0.312 (selected)**, `blocks2` 1.197.
    - Genoud reliability check: identical in arm 1 and within 0.002% on all four arm-2 series, so neither winner is excluded. For the index, arm-2 `blocks1` was excluded.
  - **The rate's winners** (pre-RMSPE; mean post gap 1989–2002, pp of GDP and % of synthetic; permutation rank / p):

    | Arm, series | Rate on its own winner | Rate on the index headline (`rate`) |
    |---|---|---|
    | Arm 1 GFCF | `blocks2`: 0.926; −1.12 pp (−5.4%); 6/17, 0.353 | `blocks3`: 0.843; −0.74 pp (−3.6%); 8/17, 0.471 |
    | Arm 2 total | `blocks1`: 0.669; −0.62 pp (−2.9%); 4/9, 0.444 | `full_path`: 0.402; +1.02 pp (+5.4%); 2/9, 0.222 |
    | Agriculture | 0.084; 0.00 pp (+1.3%); 9/9, 1.000 | 0.084; 0.00 pp (+1.3%); 9/9, 1.000 |
    | Producing industry | 0.287; +0.01 pp (+0.0%); 1/9, 0.111 | 0.141; −0.70 pp (−14.0%); 1/9, 0.111 |
    | Services | 0.510; +0.61 pp (+4.1%); 6/9, 0.667 | 0.499; +0.68 pp (+4.6%); 5/9, 0.556 |

  - **Weights of the rate's winners:**
    - arm 1: NLD .59, FRA .17, USA .13, AUT .11;
    - arm-2 total: AUT .42, USA .41, NLD .17;
    - agriculture: BEL .71, USA .29;
    - producing industry: NLD .43, USA .31, NOR .15, AUT .12;
    - services: ITA .56, AUT .39.
  - **Reading:**
    - **Arm 1:** negative under both estimators (−3.6% / −5.4%), not significant.
    - **Arm 2:** the total's sign depends on the estimator (+5.4% / −2.9%).
    - **Producing industry:** rank 1 of 9 under both. On `blocks1` its gap averages about 0 but swings: +0.6 to +1.0 pp in 1989–1992, −0.4 to −0.85 pp in 1993–1998. The rank rests on the size of the post-period deviations, not on a mean shift.
    - **Agriculture:** both runs reach the same corner fit, because West10 lies outside the donors' range (caveat above).
  - **Runtime:** the rate selection's wall time (9.7 h) includes a suspended computer; the scratch dry run with identical results took 13.6 min. `run_headline.R selected_rate` took 41 min.
- **Reporting (user decision 2026-10-07):**
  - **Arm 1:** the rate result reported is the own winner (`rate_on_blocks2`: −1.12 pp, −5.4%, p 0.353), with a brief mention of the rate on the index estimator (`rate` on `blocks3`: −0.74 pp, −3.6%, p 0.471).
    - *Numbers superseded 2026-10-14 (multiple starts; §4, "Rerun after the switch to `full_path` and the multiple starts"):* own winner `rate_on_blocks2` −0.69 pp (−3.40%), rank 9 of 17, p 0.529; rate on the index estimator, now `full_path`, −0.74 pp (−3.59%), p 0.471. The reporting decision itself is unchanged.
  - **Arm 2:** not interpreted as a finding. The thesis shows why:
    1. **The Neue Anlagen–GFCF difference is worse for the rate than for the index** (scratch `na_gfcf_drift.R`; since 2026-10-07 reproducible in `14_seam_diagnosis.R`, `Output/diagnostics/seam/seam_concept_drift.csv`; West10, StaLa). The "shift after 1989" is the difference between the mean over 1989–2002 and the mean over 1976–1988, neither a per-year rate nor an endpoint change. Path of the rate difference: 0.31 pp (1983), 0.49 (1988), 0.56 (1989), 0.35 (1991), 0.71 (2002).
       - The index normalization removes the pre-1989 level difference. In the rate it is 0.32 pp of GDP (1.5% of the rate) and must be matched in levels, so it affects which donors get weight.
       - The widening after 1989 is similar in relative terms: index +0.95 index points (0.7% of the level), rate +0.19 pp (0.9%). Against the arm-2 total effect it is larger for the rate: about a fifth of the index effect (−5.08 points), about a third of the rate's own-winner effect (−0.62 pp).
         - *Refined 2026-10-07 (refit; "Direction of the Neue Anlagen–GFCF drift" below):* these shares are unsigned approximations. Refitted with West10's GFCF, the estimates are lower by 1.11 index points (index: −6.19 instead of −5.08) and by 0.19 pp (rate own winner: −0.82 instead of −0.62). The drift moves the negative estimates toward zero.
           - *Log index (2026-10-29 rerun; "Direction of the Neue Anlagen–GFCF drift" below):* 0.77 log points (−4.17 instead of −3.40); the rate rows are unchanged.
       - **Appendix figure (user plan 2026-10-07):** `Output/diagnostics/seam/Figures/concept_drift_index_rate.{pdf,png}` (`14_seam_diagnosis.R`, `draw_concept_drift()`). Two panels side by side, West10 1970–2002: GFCF and new fixed assets as real indices (1976–1978 = 100) and as rates (% of nominal GDP), with the mean differences before and after 1989 in the subtitles. The two index lines nearly coincide; the rate lines show the level gap and its widening. The thesis puts the figure in the appendix and refers to it in the text.
    2. **Agriculture lies outside the donors' convex hull:** West10's rate is below every donor's in 5 of 8 training years.
    3. **The arm-2 rate estimates are unstable:** total +5.4% (`full_path`) vs −2.9% (`blocks1`); producing industry −14.0% vs about 0.
  - *Correction (2026-10-07) of an assistant statement in chat (2026-10-06), not of this README:* the drift was described as "about 1% of the level" that "hardly matters" in the index. It is 0.7% of the level there, about a fifth of the index effect, so not negligible. The rate's disadvantage lies in the level matching and the larger share of the effect, as stated above.

#### Direction of the Neue Anlagen–GFCF drift for the arm-2 total (refit, 2026-10-07)

*User request 2026-10-07: precise enough to argue that the arm-2 estimates are conservative with respect to the concept difference. Evidence (scratch, nothing in the project written): `Archive/scratch_evidence_2026-10-05_06/2026-10-07_review_fixes/concept_drift_refit.{R,log,csv}`. Refines the two approximate, unsigned statements above ("about a fifth of the index effect", "about a third of the own winner's effect").*

- **Definition (verified; StaLa text part `Data/Raw/VGRdL/StaLa BaWu/Investitionen/TextteilR1B3_BS2004.xlsx`, sheet „Definitionen“, text box):**
  - GFCF (Bruttoanlageinvestitionen) is the acquisition of new fixed assets plus the balance of purchases and sales of used fixed assets.
  - Hence new fixed assets − GFCF = sales − purchases of used fixed assets, i.e. West10's **net sales of used fixed assets**. The positive and widening difference means that West10's investing sectors sold, on balance, more used fixed assets to buyers outside them after 1989.
  - The same text explains why investment by branch is published only as new fixed assets: used-asset transactions between branches cannot be traced. So the arm-2 branches have no GFCF counterpart.
- **Refit (verified):** each arm-2 total run was refitted with West10's GFCF as the treated series, i.e. in the donors' concept.
  - The GFCF series is StaLa, from the arm-1 panels: real 1995 prices, own 1976–1978 = 100 for the index; % of nominal GDP for the rate. Both rate panels use identical West10 GDP.
  - Donors, years, specification, covariates and estimator are unchanged. The three base fits reproduce the saved `fit.csv` exactly.

  | Run (unit) | Pre-RMSPE: Neue Anlagen / GFCF | Mean post gap 1989–2002: Neue Anlagen / GFCF | % of synthetic | Neue Anlagen − GFCF | Years with the GFCF gap below the NA gap | Weight shift (L1/2) |
  |---|---|---|---|---|---|---|
  | Index headline `full_path` (index points) | 3.185 / 3.474 | −5.080 / −6.187 | −3.32 / −4.10 | **+1.107** | 13 of 14 | 0.026 |
  | Rate on the index estimator `rate` (pp of GDP) | 0.402 / 0.405 | +1.024 / +0.807 | +5.43 / +4.39 | +0.217 | 14 of 14 | 0.062 |
  | Rate own winner `rate_on_blocks1` (pp; genoud identical) | 0.669 / 0.677 | −0.623 / −0.815 | −2.90 / −3.86 | +0.192 | 12 of 14 | 0.071 |

  - *Note 2026-10-14 (multiple starts, §2.0):* the arm-2 rate selection now picks `full_path` (tie with `blocks2`), so "rate own winner" means the row "rate on the index estimator" above. The `rate_on_blocks1` row stays valid for that run: its West10 fits are unchanged under the restarts (pre-RMSPE 0.669, −0.62 pp). `14_` (rerun, exit 0) now sets the own-winner drift share against `rate` (+1.02 pp, share +0.18).
- **Rerun on the log index (2026-10-29; user to-do of 2026-10-26, "the concept-drift refit to log-scale numbers should definitely be done") [verified].** The table above is on the level index (index points), the scale before 2026-10-24. Evidence: `Archive/scratch_evidence_2026-10-29_drift_refit_log/concept_drift_refit.{R,log,csv}` and `concept_drift_refit_session.txt` (gitignored, like the 2026-10-07 copy). The script is the 2026-10-07 one with three changes: the log-index panels (`*_logindex_1976-1978.rds`), percent gaps from 01_ `relative_gap_percent()` (100 × (exp(gap/100) − 1) on the log scale), and no hard-coded library path. Run: `Rscript SCM_Main/Archive/scratch_evidence_2026-10-29_drift_refit_log/concept_drift_refit.R` from the repository root (exit 0). The three base fits reproduce the saved `fit.csv` exactly; the one-stage `rate_on_blocks1` fit uses the current multiple starts. Both rate panels again carry identical West10 GDP (1976–2002).

  | Run (unit) | Pre-RMSPE: Neue Anlagen / GFCF | Mean post gap 1989–2002: Neue Anlagen / GFCF | % of synthetic | Neue Anlagen − GFCF | Years with the GFCF gap below the NA gap | Weight shift (L1/2) |
  |---|---|---|---|---|---|---|
  | Index headline `full_path` (log points) | 2.908 / 3.176 | −3.401 / −4.173 | −3.18 / −3.90 | **+0.772** | 13 of 14 | 0.021 |
  | Rate on the index estimator `rate` (pp of GDP) | 0.402 / 0.405 | +1.024 / +0.807 | +5.43 / +4.38 | +0.217 | 14 of 14 | 0.062 |
  | Rate own winner `rate_on_blocks1` (pp; multiple starts; genoud 0.6691, −0.623 / −0.815) | 0.669 / 0.677 | −0.623 / −0.815 | −2.90 / −3.86 | +0.192 | 12 of 14 | 0.071 |

  - **Index headline weights:** Neue Anlagen BEL 0.260, ITA 0.632, NOR 0.108; GFCF AUT 0.003, BEL 0.275, ITA 0.611, NOR 0.110.
  - **Decomposition on the log index:** post means d = 0.953, synthetic difference 0.181, so 0.953 − 0.181 = 0.772; pre means d = 0.301, synthetic difference 0.324. The shift of the mean, 0.953 − 0.301 = 0.652, is the basis of `14_`'s signed share −0.19 (0.652 / −3.40); the refit gives the actual change, 0.77.
  - **West10's log difference d (Neue Anlagen − GFCF, log points; prepared panels):** 0.08 (1976), 0.22 (1983), 1.10 (1988), 1.29 (1989), 0.09 (1991), 2.00 (2002).
  - **The rate rows are unchanged** against 2026-10-07 (the rate was never on the index scale); the own winner's numbers differ in the fourth decimal because of the multiple starts.
  - **Conclusion unchanged:** measuring West10 by new fixed assets instead of the donors' GFCF moves the negative arm-2 total toward zero; on the log index by 0.77 log points, i.e. by 23% of the headline's −3.40 (the GFCF-matched estimate is −4.17). The statements below that quote 1.11 index points, 22% or −6.19 are the level-index values; the log-index values are the ones to cite.
- **Decomposition (index; identity of the refit):** gap(Neue Anlagen) − gap(GFCF) = d − (synthetic(Neue Anlagen) − synthetic(GFCF)), where d is West10's Neue Anlagen index minus its GFCF index.
  - **Post means:** 1.275 − 0.168 = 1.107. **Pre means:** d = 0.324, synthetic difference = 0.363.
  - The earlier "shift of the mean" (0.95 = 1.275 − 0.324) assumed that the synthetic control absorbs the pre-1989 level difference after 1989 as well. In the refit it absorbs only 0.17 after 1989, so the estimate changes by 1.11, not 0.95.
  - `seam_concept_drift.csv` reports `shift_share_of_effect` = |shift / gap|, without a sign.
    - *Changed later on 2026-10-07 (user: "14_seam_diagnosis.R should report drift shares with sign"):* the column is now `shift / gap` with its sign. Negative means the drift and the effect have opposite signs, i.e. the drift pulls the estimate toward zero. Rerun of `14_` (exit 0): index headline −0.19, rate own winner −0.30, rate on the index estimator +0.18; all other seam CSVs unchanged. The share still rests on the shift of the mean (0.95 index points); the refit above gives the actual change in the estimate (1.11).
- **Verified statement:** for the arm-2 total, measuring West10 by new fixed assets instead of the donors' GFCF raises the estimated mean post gap in all three runs:
  - by 1.11 index points in the index headline (−5.08 instead of −6.19; −3.3% instead of −4.1% of the synthetic control); *log index (2026-10-29): by 0.77 log points (−3.40 instead of −4.17; −3.2% instead of −3.9%);*
  - by 0.19 pp of GDP in the rate own winner;
  - by 0.22 pp in the rate on the index estimator.

  So the concept difference moves the negative estimates toward zero; it does not produce them.
- **What "conservative" can mean (assessment, with its conditions):**
  - **Against the concept-matched comparison** (West10 GFCF vs donor GFCF), the index headline is conservative without further condition: it is 1.1 index points (22%) less negative. *Log index (2026-10-29): 0.77 log points (23% of the headline's −3.40) less negative; the level-index 22% is likewise relative to the headline (1.11 / 5.08).*
  - **For the arm-2 estimand, the effect on new fixed assets,** the answer depends on why West10's net sales of used assets widened. The cause cannot be identified (§6: "statistical or used-asset transactions around reunification cannot be told"):
    - (a) *Widening unrelated to reunification* (it would have happened anyway): the donors' GFCF does not contain it, so the GFCF-matched estimate is the consistent one, and the new-assets headline understates the decline by about 1.1 index points.
    - (b) *Widening caused by reunification* (e.g. net sales of used fixed assets to buyers outside West10's investing sectors, which after 1990 include the new Länder): it is an effect on GFCF, not on new investment. The new-assets headline is then not biased by it, and the GFCF figure overstates the decline in new investment.
    - *Mixed:* the headline is biased toward zero by between 0 and about 1.1 points, provided that reunification did not push West10's net used-asset sales below their path without reunification. The widening began before 1989 (index difference 0.23 in 1983, 1.26 in 1988; rate 0.31 → 0.49 pp), which speaks against a falling counterfactual path. *Log index (2026-10-29): between 0 and about 0.77 log points; log difference 0.22 in 1983, 1.10 in 1988. Cases (a) and (b) read the same with 0.77 in place of 1.1.*
    - **In none of these cases does the concept difference exaggerate the estimated decline,** given the maintained assumption below.
  - **Maintained assumption (cannot be checked):** the donors' GFCF moves as their new fixed assets would. Only a rise in the donors' own net purchases of used fixed assets after 1989, i.e. GFCF growing faster than new fixed assets, would bias the arm-2 estimate downward and work against the conservative reading. The donors report only GFCF.
- **Scope and limits:**
  - Arm-2 total only. The branches have no GFCF series (definition above), so they cannot be checked against the matched concept.
  - Point estimates only: placebo ranks and p-values of the GFCF version were not computed.
  - The estimator is held fixed; no separate holdout selection was run on the GFCF series.
  - The GFCF version fits the pre-period slightly worse (index pre-RMSPE 3.47 vs 3.19; *log index 3.18 vs 2.91*).
  - "Conservative" refers to the concept difference only. Other issues work in the opposite direction, e.g. the post-1991 vintage revision: in the newer vintage West10 sits higher in 2001–2002, which would make the arm-2 gap less negative (§6).
  - The arm-2 rate stays uninterpreted (user decision 2026-10-07). For the rate on the index estimator (+1.02 pp), the drift inflates a positive gap.
  - The refit is a scratch check, not a pipeline output. Moving it into a diagnostic script would need a decision. *Rerun on the log index on 2026-10-29 in the same way (scratch, archived; see the rerun above).*

#### Arm-1 headline: `blocks3` (user decision 2026-10-02)

*Superseded 2026-10-12 (user decision following the supervisor's advice; "Main specification `full_path` in both arms" at the top of §2.0): ties now go to the design without a V search, so `full_path` is the arm-1 main specification and `blocks3` the complement. The reasoning below is kept as history; its covariate argument remains the reason to report `blocks3` at all.*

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
  before 2026-10-01 where they refer to these designs. *2026-11-11 (user
  decision): `adh_cv` and `outcome_only` are removed from the registry, with
  the cross-validation code; they are no longer buildable (§4, "Third step").*
  *Removed 2026-10-06 (user decision):* `two_avg` was deleted, because the
  estimator selection, whose `blocks` candidates are its systematic successor,
  made it unnecessary. Deleted: its registry entry, design form and window
  function in `01_specifications.R`; `Output/gfcf_total/two_avg/`,
  `Output/new_assets_branch/two_avg/`; the two `optimizer_gaps_two_avg`
  figures. All are recoverable from Git history (last in commit `a0e2a4c`).
  Every other specification is unchanged (checked). The dated `two_avg`
  entries in this README remain as history.
- **Not yet adapted:** the robustness variants are still deltas of the
  full-path base specification (`full_path`, direct weights); moving
  them to the selected estimator is a later step.
  *Done 2026-10-06 (user decision):* the robustness variants (`no_shock`,
  `donors_stan76`, `timing_1990`, `backdate`, `spill_trade`, `rate`; registry
  `on_candidate`) are deltas of a selection candidate, by default the arm's
  selected one (`01_` `robustness_base()`, read from
  `Output/selection/selection.csv`): arm 1 `blocks3`, arm 2 `full_path`. They
  follow the selection automatically. Any other candidate, e.g. the tied
  `full_path` in arm 1, can be used: `variant_specification(arm, variant,
  base = "full_path")` (id `<variant>_on_full_path`, own output folder) or
  `Rscript SCM_Main/run_robustness.R gfcf_total:full_path` (outputs in
  `Output/summary/robustness_gfcf_total-full_path_new_assets_branch-full_path/`).
  `run_robustness.R` compares the variants with the base candidate's placebo
  range. On a 1976 start the third block of `blocks3` (1976–1978) equals the
  normalization base and is constant (100), so `outcome_block_windows()` now
  drops a block equal to the base (it cannot affect W); `donors_stan76` on
  `blocks3` therefore matches 1984–1988 and 1979–1983. No design that ran
  before changes: every specification on the `full_path` base is identical to
  the one before the change.
  *Not done (user decision 2026-10-06):* a genoud check of the arm-1
  robustness fits with a V search. The caveat on `timing_1990` (§4) stays as
  documented.
  *Also 2026-10-06 (user decision):* a candidate excluded by the reliability
  step (arm-2 `blocks1`) is reported in the robustness table with both fits,
  rows `blocks1` (optimx "All", the standard search) and `blocks1_genoud`;
  both must reproduce `Output/selection/search_check.csv`. **If any
  specification, data input or tolerance changes, rerun `35_` before
  `run_robustness.R`**, so that the exclusions and `search_check.csv` (and
  with them the genoud rows) are current.

**Designs before 2026-10-01** (user decisions 2026-09-29; superseded by §2.0). All use the classic `Synth` estimator
with the ADH donor pool of the arm and the covariates below:

| Variant id | Form | Outcome predictors | V | Role |
|---|---|---|---|---|
| `baseline` | `full_path` | every pre-period year of the outcome | Synth's numerical search on the pre-treatment outcome fit (one stage; ADH 2015, fn. 17) | **headline** |
| `two_avg` | `two_avg` | outcome means 1976–1984 and 1985–1988 | same one-stage search | Alternative 2 (sensitivity), full treatment (§2.1) |
| `adh_cv` | `averaged` | one outcome mean over the stage's window | ADH (2015) cross-validation: training 1971–1980 / 1976–1982, V chosen on the validation window 1981–1988 / 1983–1988 and passed to the main stage (`custom.v`) | Alternative 1, as close to ADH as the data allow; **fit only** (status `reference`, no placebos) *Registry entry removed 2026-11-11 (user decision).* |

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
- **Investment covariates (user decision 2026-10-05; covariate set
  "investment", the default):** ADH chose predictors of GDP growth; for an
  investment outcome the two core determinants missing from that set are
  added: the **real long-term interest rate** (`real_long_rate` = nominal
  long-term government-bond rate − ADH CPI inflation `infrate`, same year; ex
  post; cost of capital) and **real GDP growth** (`real_gdp_growth`, AMECO
  total real GDP, percent; accelerator). Both are special predictors averaged
  over the stage's covariate window clipped to the years every unit has
  (`covariate_available_years`: rate 1973–1988, growth 1970–1988); the main
  fits (1981–1988 / 1983–1988) and the selection training (1976–1983 /
  1978–1983) are not clipped, the arm-1 in-time placebo uses 1973–1979 for the
  rate (Greece has no rate before 1973) and `timing_1990` stops at 1988. V is
  chosen as before, so a design can give them zero weight; under `full_path`
  they enter the balance table only. **Untargeted characteristics:** the
  unemployment rate (AMECO, not a predictor, user decision) is reported in
  every balance table with `role = "untargeted"` (under the "adh" set also the
  two investment covariates), over the same window. Reasoning, literature and
  pre-1989 diagnostics: `../thesis_writing_notes.md` A4, "Covariate choice for
  an investment outcome".
  *Source change, later on 2026-10-05 (user decision):* real GDP no longer comes from AMECO, which was downloaded for the bond yields.
  - **Donors:** OECD SNA93 Table 1 `B1_GE`/`V` (constant prices, national base year), the same table, base year and vintage as the arm-1 donor outcome `P51`/`V`.
  - **West10:** StaLa real GDP, derived per Land as nominal GDP × real ÷ nominal GDP per resident and summed over the ten Länder without Berlin-West (`10_` `build_stala_real_gdp()`). This is the treated outcome's vintage (ESVG 1995, status 2001) and territory, as for `gfcf_share`.
  - **Why not AMECO:** its pre-1995 growth rates are mechanical backcasts from older vintages (AMECO metadata), and its West Germany series equals the old SNA93 "Germany" series including West Berlin.
  - **Coverage:** SNA93 starts in 1970, so growth is available from 1971 (`covariate_available_years`); no window uses 1970.
  - **Size of the change:** West10's window means move by up to 0.14 pp, about a tenth of the donors' SD.
  - **New column:** `real_gdp_index` (1976–1978 = 100) in the volume-index panels, for `mo_concat_gdp` (§2.2).
  - *Also later on 2026-10-05 (user decision):* the AMECO unemployment rate is **dropped**: no longer an untargeted balance row, no longer in the panels. `untargeted_characteristics` is empty; under "adh" the two investment covariates are still reported as untargeted. AMECO remains in use only for the long-term interest rates of West Germany and Greece (`ILN`, §6).
  
  ADH's original set stays available
  (`SCM_COVARIATES=adh`, above). *Switch retired 2026-11-10; the set "adh"
  and the untargeted characteristics removed from the code 2026-11-11 (§4,
  "Fourth step").*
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
| `baseline` | 1, 2 | headline: full outcome path plus covariates; V by Synth's one-stage search on the pre-treatment outcome fit. *Superseded: since 2026-10-01 the estimator selection's candidates replace this row (§2.0). Renamed `full_path` on 2026-10-04 and fitted with direct weights; `full_path` is the main specification of both arms since 2026-10-12, with `blocks3` as the arm-1 complement (full checks).* |
| `two_avg` | 1, 2 | Alternative 2: two outcome averages (1976–1984, 1985–1988) plus covariates; V by the same search. *Removed 2026-10-06 (user decision; §2.0).* |
| `adh_cv` | 1, 2 | Alternative 1: ADH (2015) cross-validation, one outcome average; fit only. *Status `superseded` since 2026-10-01; not built and not in the robustness table.* *Removed from the registry 2026-11-11 (user decision).* |
| `no_shock` | 1, 2 | donors in `shock_countries` excluded (§5). Currently JPN in arm 1; no STAN-8 donor qualifies, so in arm 2 the variant equals the baseline. **Conditional** (user decision 2026-09-30): run only if a reported arm-1 West10 fit gives JPN a weight above 0.001 (the leave-one-out tolerance); see the Japan rule below. *Removed 2026-11-15 (user decision): the variant and the automatic Japan rule are gone; the shock-donor weight is reported only (§4, "Simplifications of 2026-11-15").* |
| `donors_stan76` | 1 | GFCF against the STAN-8 donors from 1976: bridge between the arms (same concept, other donors). *Since 2026-10-06 on `blocks3` (§2.0): two blocks, 1984–1988 and 1979–1983 (the third, 1976–1978, is the normalization base and dropped)* |
| `timing_1990` | 1, 2 | ADH timing: first treated year 1990, pre-period to 1989 |
| `backdate` | 1, 2 | treatment date moved back (Abadie 2021): to **1983** when the pre-period starts in 1970 (arm 1), to **1986** when it starts in 1976 (arm 2 and `donors_stan76`); six / three pseudo-post years before 1989. *Since 2026-10-28 (user decision): **1985** for both start years (fit 1970–1984: 15 years, as before ADH's 2015 in-time placebo; arm 2: 1976–1984); the robustness rows refreshed with `run_robustness.R only=backdate`; the same backdated fits, carried through 2002, are the combined in-time-placebo/backdating figures (`48_backdate.R`, `40_`; §4, "Backdating (`48_`)"). *Later on 2026-10-28 (user decision): **1984**, the selection holdout's cutoff (fit 1970–1983 / 1976–1983).* |
| `rate` | 1, 2 | nominal investment / nominal GDP. The West10 GDP comes from the same StaLa vintage; branches use **total GDP**. The investment covariate `gfcf_share` is dropped (in arm 1 it equals the outcome). Donors: SNA93 `P51/C` over `B1_GE/C`; arm 2 uses STAN nominal branch GFCF over SNA93 GDP. Short entry in the main text; **full treatment** (user decisions 2026-09-30): the whole headline is rerun on the rate outcome (fit, ADH Tables 1–2, in-space placebos with the permutation test, in-time placebo, leave-one-out). *2026-10-06: also its own estimator selection (§2.0, "Rate selection"); the existing runs on the index headlines stay.* |
| `spill_trade` | 1, 2 | donors whose merchandise trade with West Germany is ≥ 10% of donor GDP (mean 1984–1988) excluded (§5). Arm 1 drops AUT, BEL, CHE, NLD; arm 2 drops AUT, BEL, NLD. The single spillover check ("no spillovers"; user decision 2026-09-30); **full treatment**. |
| `mo_concat`, `mo_avg` | 2 | multiple-outcome SCM (Tian, Lee and Panchenko 2026; Sun, Ben-Michael and Feller 2025), `21_est_mult_outcomes.R`: one set of de-meaned weights fitted on the three branches jointly (concatenated or averaged objective); the total is reported with these weights but not fitted (it is the sum of the branches). Fit only (§3). *Since 2026-10-05 the weights come from `augsynth_multiout()` (§3).* *Full checks since 2026-10-08 (scope below).* |
| `mo_combined` | 2 | Sun et al.'s (2025, §4.5) combined-weights sensitivity of `mo_concat`/`mo_avg` (user decision 2026-10-05): `augsynth` `combine_method = "avg_concat"`, nu = q_avg / q_cat at the concatenated weights (Sun et al.'s heuristic; 0.757 on 2026-10-05). Fit only. Stays in the main section (user decision 2026-10-05). *Since 2026-10-08 (user decision: the heuristic follows Sun et al. 2025):* Sun's printed objective nu·q_avg + (1−nu)·q_cat with nu = sqrt(q_avg/q_cat) = 0.870, solved with the package (package nu 0.920; §3). *Full checks since 2026-10-08 (scope below).* |
| `mo_concat_plus_gdp`, `mo_avg_plus_gdp`, `mo_combined_plus_gdp` | 2 | (2026-10-08, user decisions) as `mo_concat`/`mo_avg`/`mo_combined` plus **total real GDP as an index** (`real_gdp_index`, 1976–1978 = 100; SNA93 `B1_GE`/`V` donors, StaLa West10) as a **matched** series: GDP enters the weights over 1976–1988, its post-1988 path is not reported. No trade. New variants beside the branch-only ones; no inclusion rule fixed; no ADH test. Fit only. Results §4. *Later on 2026-10-08 (user decision): full checks (placebos, permutation test, in-time placebo, leave-one-out), §4.* |
| `mo_concat_spill`, `mo_avg_spill`, `mo_combined_spill`, `mo_concat_plus_gdp_spill`, `mo_avg_plus_gdp_spill`, `mo_combined_plus_gdp_spill` | 2 | (2026-10-08, user request) the six arm-2 MO estimators without the trade-exposed donors (`spill_trade` rule, §5: AUT, BEL, NLD; 5 donors left). Appendix, fit only. **Limited decisive power** (user): the rule removes the donors that carry most of the MO weight (0.47–0.88) and leaves a very small pool. Results §4. |
| `mo_concat_1970`, `mo_avg_1970` | 2 | as `mo_concat`/`mo_avg` over **1970–1988** with the **STAN-7** donors (STAN-8 without AUT, which has no STAN branch data 1970–1975; user decision 2026-10-05: a longer pre-period at the cost of Austria). Own panel `new_assets_branch_index_1976-1978_from1970` (§7). Fit only. *Full checks since 2026-10-25 (§4, "Hand-in fixes"); panel `new_assets_branch_logindex_1976-1978_from1970` since the log index (2026-10-24).* |
| `mo_concat_noaut` | 2 | reference (bridge): `mo_concat` without AUT over 1976–1988, separating the effect of dropping AUT from that of the six added years in `mo_concat_1970`. Fit only. |
| `mo_tian` | 2 | the three branches plus Tian et al.'s nine outcomes (as in arm 1, §2.2), concatenated, levels; branches over 1976–1988, Tian's outcomes over 1985–1988 (user decision 2026-10-05). Fit only. *Open (user, 2026-10-05): whether to run it also on the 7-donor 1970–1988 design; not decided.* *(2026-10-06: implemented as `mo_tian_1970`.)* *2026-10-08 (user decision): moved to the appendix (registry `section`); whether it is reported at all is open.* |
| `mo_tian_1970` | 2 | `mo_tian` on the Austria-free 1970 design of `mo_concat_1970` (user decision 2026-10-06): the three branches over 1970–1988 with the STAN-7 donors plus Tian et al.'s nine outcomes over 1985–1988, concatenated, levels. Appendix, fit only; cannot be held out. First fit: weights NLD .75, USA .25; pre-RMSPE total 7.32 (branches 8.0–11.1); mean post gap about −20% for every series, as `mo_tian` (NLD .69, USA .25, AUT .06). Adds a few seconds per run. |

**Scope of the checks (user decisions 2026-09-30).** Inference is carried out
for the main estimates, not for every robustness variant (ADH 2010, 2015;
Abadie 2021):
- **Full treatment** (fit, ADH Tables 1–2, in-space placebos with the
  permutation test of `30_inference.R`, in-time placebo (arm 1: 1980; arm 2:
  1983), leave-one-out): the headline, `two_avg`, `spill_trade` and `rate`
  (registry `checks = "full"`), run by `run_headline.R` with the variant ids
  as arguments; the permutation test by `30_inference.R`. *Since 2026-10-06
  `spill_trade` and `rate` are built on the selected candidate (arm 1
  `blocks3`, arm 2 `full_path`; §2.0).*
- **Fit only:** the other robustness variants (`donors_stan76`,
  `timing_1990`, `backdate`, `outcome_only`, `mo_concat`, `mo_avg`, `mo_tian`,
  since 2026-10-05 also `mo_combined`, `mo_concat_1970`, `mo_avg_1970`,
  `mo_concat_noaut`, `mo_concat_gdp`, since 2026-10-06 `mo_tian_1970`, and `no_shock` if triggered),
  reported in one robustness table with pre-RMSPE, attainable pre-RMSPE, mean
  post gap, weights and path, and compared with the headline's gap and the
  range of the headline's placebo gaps (`run_robustness.R`, which also holds
  the main fits of the fully treated variants). `adh_cv` is fitted only.
  *2026-10-08 (user request: leave-one-out and basic inference):* the three
  arm-2 MO estimators `mo_concat`, `mo_avg` and `mo_combined` get the full
  checks (registry `checks = "full"`; `run_headline.R` with
  `run_multiout_full()`, `30_inference.R`; results §4). The arm-1 entries of
  `mo_concat`/`mo_avg` stay superseded. The other MO variants stay fit only.
  *Status 2026-10-29 (`Output/<arm>/<variant>/inference/permutation_test.csv`,
  19 runs):* full checks for `full_path` (both arms), arm-1 `blocks3`,
  `spill_trade` and `rate` (both arms, on `full_path`), `spill_trade_on_blocks3`,
  `rate_on_blocks3`, the rate's own winners `rate_on_blocks2` (arm 1) and
  `rate_on_blocks1` (arm 2), and the arm-2 MO estimators `mo_concat`,
  `mo_avg`, `mo_combined` (each also `_plus_gdp`), `mo_concat_1970`,
  `mo_avg_1970`. Fit only: `donors_stan76`, `timing_1990`, `backdate`,
  `mo_concat_noaut`, arm-1 `mo_concat_gdp`, `mo_tian`, `mo_tian_1970`, the
  six `_spill` MO variants, and `no_shock` if triggered (it is not).
- **Base candidate of the robustness variants (since 2026-10-06; user
  decision; §2.0).** By default every robustness variant is built on the
  arm's selected candidate (arm 1 `blocks3`, arm 2 `full_path`) and compared
  with that candidate's placebo range:

  ```
  Rscript SCM_Main/run_robustness.R
  ```

  writes `Output/summary/`. To build them on another selection candidate,
  e.g. the tied `full_path` in arm 1, name it as `<arm>:<candidate>` (one
  argument per arm; an arm not named keeps its selected candidate):

  ```
  Rscript SCM_Main/run_robustness.R gfcf_total:full_path
  ```

  - The variants of that arm get the id `<variant>_on_<candidate>`
    (e.g. `timing_1990_on_full_path`).
  - The comparison uses that candidate's placebo range from
    `Output/<arm>/<candidate>/inference/permutation_ratios.csv`, which must
    exist and belong to the candidate's current fit. Run `run_headline.R
    <candidate>` and `30_inference.R <candidate>` first if needed; this
    exists for `full_path` and `blocks3`, not for `blocks1`/`blocks2`.
  - The outputs go to
    `Output/summary/robustness_<arm>-<candidate>_<arm>-<candidate>/`, e.g.
    `robustness_gfcf_total-full_path_new_assets_branch-full_path/`, so the
    headline table in `Output/summary/` is not overwritten.
  - `spill_trade` and `rate` on a non-selected candidate are fitted here
    only. `run_headline.R` and `30_inference.R` always build them on the
    selected candidate, so `<variant>_on_<candidate>` has no full run (the
    script notes the missing `fit.csv`).
  - In R: `variant_specification(arm, variant, base = "<candidate>")` or
    `arm_specifications(arm, base = "<candidate>")`.
  - *Status 2026-10-06:* argument handling and the specifications tested; a
    full table on a non-selected base has not been run yet. *Run on
    2026-10-13/14 as `gfcf_total:blocks3` (§4); refreshed in targeted mode on
    2026-10-28 (`backdate`) and 2026-10-29 (`checks` metadata of the two 1970
    MO variants).*
- `psc` and `sdid` are registered with status `todo` until their estimators
  (`22_`, `23_`) exist; they are not built before that. *Closed 2026-10-21
  (user): neither estimator will be implemented.* *Removed from the registry:
  `sdid` on 2026-11-10, `psc` on 2026-11-11 (user decisions).* `mo_concat` and
  `mo_avg` are `ready` since 2026-09-30 (`21_est_mult_outcomes.R`); in arm 1
  they are `superseded` since 2026-10-05 (§2.2).

*Superseded 2026-11-15 (user decision): the automatic rule below was removed from `run_robustness.R`; every fit still reports `shock_donor_weight` (§4, "Simplifications of 2026-11-15").*

**Japan rule** (user decision 2026-09-30). ADH's shock-country rule (§5)
excludes JPN in arm 1. As long as no reported arm-1 West10 fit gives JPN a
weight above 0.001, the thesis names Japan's banking crisis (1997–2001, output
loss 45%) and states that JPN receives no weight, so excluding it would not
change the estimate; `no_shock` is not run. If any reported fit (headline,
`spill_trade`, `rate` or a fit-only variant) gives JPN a weight above 0.001,
that fit is also reported with JPN excluded. Headline arm 1 (2026-09-30): JPN
weight 2.6e-8. Synth's weights are never exactly zero, hence the threshold.
*Since 2026-10-21 (user decision):* the threshold is 1% (`inference$relevant_weight`, the one rule for a "relevant" donor: leave-one-out runs and this rule; until then 0.001, `loo_weight_tolerance`). In the current robustness tables no shock-country weight lies between 0.001 and 0.01, so the rule's outcome is unchanged (not triggered).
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
*Update 2026-10-06 (user decision: the leave-one-out without Austria is to be
highlighted in the thesis; current headlines, `Output/<arm>/<headline>/paths.csv`,
run `leave_one_out`, excluded AUT):*
- arm 1 `blocks3`: AUT weight 2.2e-5, so no leave-one-out run, and dropping
  AUT cannot change the estimate;
- arm-2 total: AUT weight 0.029; without AUT pre-RMSPE 3.19 (unchanged),
  mean post gap −4.62 index points / −2.99% (headline −5.08 / −3.32%);
- arm-2 agriculture: AUT weight 0.474; without AUT pre-RMSPE 4.81 (3.76),
  mean post gap −14.27 / −16.08% (headline −15.99 / −17.59%);
- arm-2 producing industry and services: AUT weight ≤ 4e-7, no run.
The Austria-free multiple-outcome bridge `mo_concat_noaut` complements this.
`spill_trade` excludes AUT as well. Inclusive SCM for Austria stays an outlook
(§2.4).
*Update 2026-10-29 (current headlines `full_path`, both arms, log index;
`Output/<arm>/full_path/weights.csv` and `paths.csv`; the numbers above are
from the level index with `blocks3` as the arm-1 headline):*
- arm 1: AUT weight 5.6e-8, no leave-one-out run;
- arm-2 total: AUT weight 0.0004, below the 1% rule, so no leave-one-out run;
- arm-2 agriculture: AUT weight 0.448; without AUT pre-RMSPE 5.10 (headline
  4.03), mean post gap −19.58 log points / −16.98% (headline −20.81 /
  −17.86%);
- arm-2 producing industry and services: AUT weight ≤ 4e-8, no run.
*2026-10-05 (user decision):* the arm-2 multiple-outcome variants
`mo_concat_1970`/`mo_avg_1970` drop AUT for a data reason, not as a spillover
rule: AUT has no STAN branch data in 1970–1975, and dropping it allows a
1970–1988 pre-period. AUT is also trade-exposed under the `spill_trade` rule,
so the variant is also a spillover check. `mo_concat_noaut` separates the two
changes.

### 2.2 Appendix

| Variant id | Arm | Content |
|---|---|---|
| `psc` | 1 (2) | penalized SC (Abadie and L'Hour 2021) against non-unique weights, using the authors' code (§3). Full-path form only; V = identity on predictors standardized by their SD across all units; λ by leave-one-out over the donors (§9, pitfall 11). *Not implemented (user, 2026-10-21: no further estimators).* *Removed from the registry 2026-11-11 (user decision); never implemented.* |
| `mo_concat`, `mo_avg` | 1 | the GFCF path plus ADH annual **GDP per capita (`gdp`), inflation (`infrate`) and trade openness (`trade`)** over the fit years 1970–1988, `21_est_mult_outcomes.R` (§3); the auxiliary series are fitted only, never reported as effects. **Superseded 2026-10-05** (user decision; status `superseded`, still buildable): not requested; GDP and inflation share little of GFCF's factor structure (held-out ratios 7.5 and 5.1, 2026-09-30); `mo_avg` averaged GFCF with inflation. Arm 1 keeps `mo_tian`. *Correction, later on 2026-10-05:* the factor-structure reason holds for inflation only. *2026-11-15 (user decision): the superseded arm-1 registry entries were removed; `mo_concat`/`mo_avg` are arm-2 only (§4, "Simplifications of 2026-11-15").*
  - **Inflation:** weights fitted on it alone fit GFCF no better than the donor mean (0.56 against 0.58 SD).
  - **GDP:** its ratio of 7.5 comes from a near-perfect own fit (0.016 SD) of ADH's nominal current-PPP series, about 95% a common trend after de-meaning; its held-out fit is good (0.117 SD). As a real volume index (AMECO real growth cumulated, 1976–1978 = 100), GDP's ratio is 2.4, similar to GFCF's 2.2, and it predicts GFCF well (0.37 against 0.58).
  - A GFCF + real GDP (+ trade) design is not implemented (open). *Implemented later on 2026-10-05 as `mo_concat_gdp`.*
  - Details: `../thesis_writing_notes.md` A5, "Choosing related outcomes". |
| `mo_concat_gdp` | 1 | (2026-10-05, user decision) GFCF plus **real GDP** (`real_gdp_index`; SNA93 donors, StaLa West10) and **trade openness** (ADH), concatenated, de-meaned, 1970–1988. Related outcomes chosen by the shared-factor rule: inflation excluded; ADH's nominal GDP replaced by a real index measured like the outcome; no averaged version, because averaging trade with GFCF fails Sun et al.'s same-direction assumption (`../thesis_writing_notes.md` A5, "Choosing related outcomes"). Replaces the superseded arm-1 `mo_concat`/`mo_avg`. Fit only; holdout in `42_`. *Correction 2026-10-29 (re-check of §10's "To re-check" item against Sun et al. 2025, pp. 13 and 17, and `Output/diagnostics/mo/mo_series_pairs.csv`): the stated reason does not hold. Sun et al. have no same-direction requirement. Their Assumption 4 (iii) asks that the averaged time-outcome factors keep enough variation; it fails in the edge case of components moving "in exactly opposite directions", which they rule out by economic reasoning or inspection, and they allow flipping an outcome's sign after standardizing (p. 17). Over 1970–1988 the common components of GFCF and trade correlate +0.58 (real GDP +0.93; real GDP and trade +0.80), and their country-specific components −0.30 (GFCF–real GDP +0.64). Neither is near exact cancellation, so Assumption 4 does not rule out an averaged arm-1 design. The absence of an averaged arm-1 variant is therefore not required by the method; adding one has not been decided (none exists). The same correction was made for GDP on 2026-10-08 (§10).* *2026-11-12 (user decision "Switch to GDP only"): trade openness dropped; the design now matches GFCF and real GDP only, concatenated (§4, "Arm-1 multiple outcomes without trade openness").* |
| `mo_tian` | 1 | the analogue of Tian et al.'s German exercise (user decision 2026-09-30): the GFCF index plus **Tian et al.'s nine outcomes** (private social expenditure, energy supply per GDP, electricity generation and triadic patents per capita, real GDP growth, CPI inflation, trade openness, tax revenue, GDP per capita; built as in `Germany.R`), matched **in levels over 1985–1988**, the pre-treatment years of their OECD extract; concatenated objective. Tian's data replace ADH's where both have a variable: CPI inflation instead of `infrate`; GDP per capita and trade openness are ADH's values in both (Tian's `repgermany`). Private social expenditure is matched in 1985 and 1988 only (NOR missing 1986–1987), with weight 1/#years (Tian et al. Online Appendix B.3.2). 1970–1984 are not matched; the pre-RMSPE over 1970–1988 therefore includes an out-of-window check. No in-time placebo or backdating (the data start in 1985). Prepared data: `Data/Prepared/tian_outcomes_1985-1988.csv`. *Update 2026-10-05 (user decision: the longest possible window):* each series is matched in the pre-treatment years in which every unit has it, so **GFCF over 1970–1988** and Tian's outcomes over 1985–1988; the 1985–1988 restriction of GFCF is dropped. The same design is added for arm 2 (§2.1). With Tian's equal weight per series, GFCF still carries one tenth of the objective: its pre-RMSPE is 4.47 (1970–1984), 15.81 (1985–1988) and 8.27 overall, against 4.90 / 13.84 / 7.70 before. |
| `sdid` | 1, 2 | synthetic DiD (`synthdid`). **Only if time and space allow.** Report the time weights λ. *Not implemented (user, 2026-10-21: no further estimators).* |
| `outcome_only` | 1, 2 | reference: full outcome path without covariates; outcome-only benchmark for the headline's fit and weights. *Status `superseded` since 2026-10-01: the full path with direct weights is itself outcome-only.* *Removed from the registry 2026-11-11 (user decision); the headline `full_path` is itself outcome-only and is unaffected.* |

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
  *2026-11-11 (user decision): the code option behind it
  (`normalization_base = "pre_period"`) was removed as well (§4, "Fourth step").*

### 2.3 Priorities and potential changes (not decided)

- **Fixed commitments:** the headline of both arms with its full set of checks
  (in-space and in-time placebos, leave-one-out, `backdate`), the two
  alternatives, and the multiple-outcome variants `mo_concat`/`mo_avg`
  (promised to the supervisor). Added 2026-09-30 (user decisions): full
  treatment of `two_avg`, `spill_trade` and `rate` (§2.1). *Status
  2026-10-29: met with the current designs (the two alternatives replaced by
  the estimator selection, `two_avg` removed; `backdate` now also plotted by
  `48_`/`40_`); full-check scope in §2.1.*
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
     *Why fixed 1976–1978 shares capture structural change (user question,
     2026-10-06):* the shares weight indices with the same 1976–1978 base,
     not growth rates. With L_b,t branch b's level at 1995 prices, L̄_b its
     1976–1978 mean, I_b,t = 100 L_b,t / L̄_b and s_b = L̄_b / L̄_total:
     s_b × I_b,t = 100 L_b,t / L̄_total, i.e. branch b's current level
     relative to the base-period total, and the sum is the total index. Each
     branch's effective weight in year t, s_b I_b,t / Σ s I, is its actual
     year-t share. Example, West10 2002: producing industry 0.240 × 111.5 =
     26.7, services 0.729 × 152.3 = 111.1, agriculture 0.031 × 66.4 = 2.1;
     sum 139.9 = the total index; effective shares 0.191 / 0.794 / 0.015 =
     the actual 2002 shares (1976–1978: 0.24 / 0.73 / 0.03). For the
     synthetic, the effective shares follow the counterfactual branch paths
     (producing industry 0.25–0.28 through 2002). Year-specific shares
     applied directly to the indices are wrong arithmetic (West10 2002: 143.2
     instead of 139.9). The correct year-specific version, chain-linking with
     previous-year shares, gives the same total for West10. For the synthetic
     it would need West10's actual post-1989 shares, which are themselves
     outcomes of the treatment: the fall of producing industry's share from
     0.25 to 0.19 is part of what is estimated. Fixed weights would be a
     problem on growth rates or logs, or on non-additive (chain-linked)
     volumes; StaLa's 1995-price data are additive.
     *Difference from Born et al. (checked in `SCM_Unmatched_Components.m`,
     2026-10-06):* fixed hard-coded shares (0.65 C + 0.16 I + 0.26 X − 0.26 M
     + 0.19 G; base year not stated in the code) on log deviations from 1995,
     a log-linear approximation that does not adapt to structural change.
     They aggregate the unshifted synthetics and shift the total by its mean
     pre-period gap. With additive levels this equals shifting each branch
     first, as here;
     *Update 2026-10-24 (user decision: "do it in the same way as Born did";
     their code and paper §3.1, fn. 17–18 re-checked):* with the switch to the
     log index, `43_` follows Born et al. exactly: fixed shares (still
     West10's 1976–1978 shares) applied to the log branch synthetics, the
     unshifted synthetics summed and the sum shifted as a whole by its mean
     1976–1988 gap against West10's total. This is a log-linear approximation;
     the branch contributions s_b × gap_b no longer add up exactly to the
     components-based gap, and the summary reports the difference
     (`aggregation_residual`: West10's total log index minus its
     share-weighted log branches, de-meaned over 1976–1988, averaged over
     1989–2002). On the level scale the code gives the earlier results
     (verified 2026-10-24). The argument above for fixed shares on indices
     applies to the level scale only;
  5. no inference; the ±1 SD band of the pre-treatment gap, as in Born et al.
  Not in the registry yet. *Implemented 2026-10-06 (user decision: "a
  simplistic script") as `R/43_common_weights.R`, still outside the registry;
  results in §4.*
- **Potential reduction if time runs short** (proposal only; updated
  2026-09-30 for the removed variants): core `baseline`, `two_avg`, `adh_cv`,
  `spill_trade`, `rate`, `backdate`; secondary `timing_1990`,
  `donors_stan76`; appendix `psc`, `sdid`; `no_shock` only if its trigger
  holds (§2.1). *Lapsed 2026-10-29: every variant that is still registered as
  ready has been run; `psc` and `sdid` were dropped on 2026-10-21.*

### 2.4 Outlook / not planned

- Inclusive SCM (Di Stefano and Mellace; working paper) for the spillover on Austria, if time allows. *Closed 2026-10-21 (user): not implemented; at most an outlook sentence.*
- A re-estimation on VGRdL Revision-2005 data, **only after establishing that
  GFCF and new fixed assets are very well comparable**: Revision 2005 has West10
  new assets for 1970–2008 but West10 GFCF only from 1991, so the pre-period
  would have to use new assets. Not decided. Local data for the comparability check:
  - StaLa West10 GFCF against new assets, 1970–2002;
  - VGRdL r1b3 West10 GFCF (table 1) against new assets (2.1/6.1), 1991–2008;
  - Destatis Fachserie 18 Reihe 1.5 GFCF, tables 3.9/3.10, against r3b1 new assets, former territory, 1970–1991 (same vintage and territory).

  *Update 2026-11-04:* the headline refit on Revision 2005 now exists as the vintage check `49_` (§4), with arm 1 on StaLa GFCF moved to the Revision-2005 volume path. The nominal GFCF / new-assets ratio of the two vintages agrees within 0.14 log points in 1992–2002 (0.45 in 1991; `Output/diagnostics/vintage/vintage_checks.csv`), which bears on the condition above. A full pipeline run on Revision 2005 is open (user; §10).
- Additional investment-specific covariates: none beyond `gfcf_share`. *Superseded 2026-10-05:* the real long-term interest rate and real GDP growth were added (covariate set "investment", §2).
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
- **Pre-treatment holdout** (`34_holdout_check.R`; archived 2026-10-06 in
  `Archive/holdout_optimizer_diagnostics_2026-10-06/`): fitted to 1984 and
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
  to be discussed with the supervisor first).** *Removed 2026-10-06 (user decision): `two_avg` was deleted, code and outputs, because the estimator selection made it unnecessary.* The supervisor question below has lapsed. The best-found comparison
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
| Conformal inference | `augsynth`, `summary(..., inf_type = "conformal")` *(not used; closed 2026-10-25/26, §4)* | Chernozhukov, Wüthrich and Zhu (2021, JASA); Ben-Michael, Feller and Rothstein (2021, JASA) | yes (0.2.0) |
| Conformal inference, CWZ procedure for the full-path design (`41_conformal_cwz.R`, 2026-10-04) | `scinference` by Kaspar Wüthrich (CWZ co-author), GitHub `kwuthrich/scinference`, commit `567c688` (0.0.0.9000, no CRAN release); options `estimation_method = "sc"`, `lsei_type = 2` (§9, pitfall 13) | Chernozhukov, Wüthrich and Zhu (2021, JASA); the package (GitHub) | yes (added 2026-10-04, with `limSolve` 2.0.3 and `CVXR` 1.9.2 from Posit Package Manager) |
| Multiple outcomes, **since 2026-10-05** | `augsynth::augsynth_multiout(progfunc = "None", scm = TRUE)` (Sun et al.'s package; GitHub `ebenmichael/augsynth` 0.2.0, commit `7e70072`), `combine_method` `"concat"`, `"avg"` or `"avg_concat"` (combined weights). Units are passed in a fixed sort order and the package's data matrix is checked (§9, pitfall 3). Paths as in Tian et al.'s `Germany.R`. | Sun, Ben-Michael and Feller (2025, REStat) and the package; Tian, Lee and Panchenko (2026, Econometrics Journal) for the concatenated estimator and the German application | yes |
| Multiple outcomes, *until 2026-10-05* | authors' code of Tian, Lee and Panchenko (2026), `Germany.R` (replication package doi:10.5281/zenodo.18931234; local copy `Archive/External/Tian et al 2026 replication set Germany/`): `fn_W()` copied verbatim, solver `quadprog` 1.5-8 (CRAN). Averaged objective of Sun et al. with the same solver. Cross-checked against `augsynth::augsynth_multiout` (§9, pitfall 3). | Tian, Lee and Panchenko (2026, Econometrics Journal); Sun, Ben-Michael and Feller (2025, REStat); Turlach and Weingessel (`quadprog`) | `quadprog` yes (added 2026-09-30) |
| Penalized SC | authors' code, <https://github.com/jeremylhour/pensynth> (MIT licence, © 2024 Jérémy L'Hour; scripts, not a package). Local clone: `Data/External/Abadie and L'Hour replication set/pensynth/` (SOURCES.md §4.4). Copy the paper-specific functions and keep the licence notice. Solver `LowRankQP` 1.0.6 (CRAN). | Abadie and L'Hour (2021, JASA) plus the repository; Ormerod and Wand (`LowRankQP`) | copied code; `LowRankQP` yes (used for the attainable full-path optimum). *Penalized SC not implemented (user, 2026-10-21).* |
| SDID | `synthdid` *(not implemented; user, 2026-10-21)* | Arkhangelsky et al. (2021, AER) | yes |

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
most 0.012. *(Superseded on 2026-10-05; see the next paragraph.)*

**Multiple outcomes (2026-10-05, user decision: use Sun et al.'s package).**
Following the package rule above, `21_est_mult_outcomes.R` now takes the
weights from `augsynth::augsynth_multiout(progfunc = "None", scm = TRUE)`.
Sun et al. (§4.1) show that their concatenated weights are Tian et al.'s
estimator (eq. 2.6), so the package covers both papers. Scaling is the
package's: concat divides each series by sqrt(#years) × its SD over the
donors; avg divides each series by that SD and averages per year. Tian's code
used the SD over all units, which moves weights by at most 0.012 (arm 1
`mo_avg`; arm 2 `mo_concat` 0.008).
- **Pitfalls handled:** units get keys that sort in the run's order, and the
  package's data matrix is checked against the input, because the package fits
  sorted units but labels the weights in data order. The package needs a
  post-treatment year, so one placeholder year of zeros is passed: its weights
  depend on the pre-treatment years only, and its predictions are not used.
- **Synthetic paths:** computed as in `Germany.R` (t(Y0) W, plus each unit's
  mean if de-meaned).
- **Combined weights** (`mo_combined`): `combine_method = "avg_concat"` with
  Sun et al.'s heuristic nu = q_avg / q_cat at the concatenated weights. The
  package mixes the squared imbalances while the paper mixes the unsquared
  ones; both trace the same frontier, but nu is on a different scale.
- **Source-check clarification (2026-10-07):** the attribution of the numeric
  ratio above to Sun's printed heuristic is unresolved. Their p. 18 prints
  `sqrt(q_avg/q_cat)` (q denotes RMS imbalance); `sun_nu()` uses `q_avg/q_cat`.
  Together with squared versus unsquared losses and the paper's inconsistent
  prose on the weighting convention, this needs reconciliation before claiming
  exact replication. The code is unchanged. The brief overview comparison,
  conditional theoretical claims and current holdout evidence are recorded in
  [thesis writing notes, A5](../thesis_writing_notes.md), "Sun/Tian overview:
  corrections and implications" (2026-10-07). No headline or reporting decision
  follows automatically from this literature check.
- **Combined weights as printed (2026-10-08, user decision: "The heuristic
  should follow that of the sun et al 2025 paper"; no nu frontier).** This
  supersedes the "Combined weights" bullet and resolves the source-check
  clarification above; both are kept for the record.
  - **Objective:** Sun et al. p. 18, argmin nu·q_avg + (1−nu)·q_cat with the
    RMS imbalances of p. 11 and nu = sqrt(q_avg/q_cat) at the concatenated
    weights. Nu weights the averaged objective, as the formula and the sentence
    "nu = 0 corresponds to the concatenated objective" state. The preceding
    sentence of the paper states the reverse.
  - **Solution:** the package solves only the squared objective
    nu_pkg·q_avg² + (1−nu_pkg)·q_cat². Both problems are convex, and their
    first-order conditions coincide when nu_pkg = nu·q_cat / (nu·q_cat +
    (1−nu)·q_avg) at the solution. `combined_weights()` finds nu_pkg by
    `uniroot()`, so the weights still come from `augsynth`.
  - **Values:** nu 0.870, package nu 0.920 (training to 1983: 0.786 / 0.909);
    weights AUT .597, USA .195, BEL .162, NOR .030, ESP .016. Mean post gap
    of the total: −14.8% of the synthetic (before: −12.9%).
  - **Check (scratch; archived in `Archive/scratch_evidence_2026-10-05_06/2026-10-08_multiple_outcomes/check_combined.{R,log}`):** an independent solution of the same objective
    (majorize-minimize with Tian et al.'s `fn_W()`/quadprog) agrees within
    2e-7 (training fit 3e-8). The objective equals the best of a 0.001 grid
    over the package's nu.
- **Provenance of the package (checked 2026-10-08, user question).** The
  package does not cite either paper; the link is documented from the other
  side:
  - Sun et al. (2025), title-page acknowledgement: "See augsynth for the
    associated R library", hyperlinked to `github.com/ebenmichael/augsynth`.
    Ben-Michael is a co-author of Sun et al. and the package's maintainer.
  - The package's history of `R/multi_outcomes.R`: "Added option to average
    multiple outcomes together" (c163b76, 2022-04-18) and "Added joint
    averaging and concatenating for multiple outcomes" (c3dc7e1, 2024-02-02),
    both by Ben-Michael (GitHub API, retrieved 2026-10-08).
  - Tian et al. (2026) implement their estimator with their own `fn_W()`;
    their replication package bundles augsynth only for the augmented-SCM
    comparison. Sun et al. (p. 11) state that their concatenated objective
    coincides with Tian et al.'s estimator.
  - **Numerical check (scratch, 2026-10-08; archived as `proof_tian_sun.{R,log}` in the same folder):**
    - Sun's printed q_cat and q_avg, written out and solved with `fn_W()`,
      reproduce the package's weights within 2e-7 (arm-2 branches, de-meaned).
    - On Tian et al.'s own German data (1989, nine outcomes), their code
      reproduces their Table 2. The package's weights differ from theirs by at
      most 0.0099, because Tian divides each outcome by its SD over all units
      and the package by its SD over the donors. With the donors' SD, `fn_W()`
      reproduces the package within 1.5e-7.
    - Tian's eq. (2.6) itself is unstandardized; the standardization belongs
      to their application.
- **Adding outcomes: the trade-off (documented 2026-10-08, user request; Sun
  et al. 2025, Theorem 1 p. 14, eq. 5 p. 9, Assumptions 2a/2b pp. 7–8).**
  - **Gain:** each added outcome lowers the overfitting term of the bias
    bound (∝ 1/√(T0·K), concatenated and averaged weights); for averaged
    weights also the noise term of the imbalance (∝ 1/√K).
  - **Cost:** the bound is proportional to r/ξ with r = rank(L) = r0 +
    Σ_k (r_k − r0). Every factor an added outcome does not share raises r, and
    may lower ξ.
  - **Low-rank assumption:** oracle weights balancing all outcomes exist only
    if r < N − 1 (Assumption 2a, Proposition 1): r ≤ 7 in arm 2 (N = 9) and
    r ≤ 15 in arm 1 (N = 17). Each outcome-specific factor makes a failure
    more likely; once it fails, the bound does not apply.
  - **No trade-off** if the added outcome loads only on shared factors (r_k =
    r0). The gain also assumes errors independent across outcomes (fn. 4).
  - **Which side an outcome falls on** is assessed with Sun et al.'s
    diagnostics (`45_`; §4).
  - Notes A5, "What the papers say about adding outcomes", has the wording.
- **Checks (2026-10-05):**
  - With every objective written out and solved by the `fn_W()` copied from
    `Germany.R`, the package's weights agree within 6e-6 for all 10 variant
    fits, including the staggered `mo_tian` windows and the combined weights.
  - The old objective reproduces the earlier weights exactly.
  - Reversed donor input and in-space placebos keep the labels.
  - The combined weights lie between concat and avg in both imbalances.
- **Earlier check retained:** `fn_W()` reproduces Tian et al.'s Table 2
  (2026-09-30).
- **Archived check:** the script and log are in
  `Archive/MO_package_validation_2026-10-05/` (a code check, not an
  econometric evaluation; pre-treatment evidence on the designs: `42_`, §4).

---

## 4. Inference, falsification and spillovers

**Inference** (`R/30_inference.R`; every variant with `checks = "full"`):
- ADH permutation over all units (ADH 2010 §3.3; ADH 2015 Figure 5, `rep_updated.r`). Every donor in turn is treated, with the other donors and West10 as its pool. The test statistic is the post/pre MSPE ratio (reported as its square root, the RMSPE ratio, which ranks identically); p = rank / N, rank 1 = largest ratio, ties counted against West10, over **all** units. The smallest attainable p is 1/N: 1/17 in arm 1, 1/9 in arm 2.
- **Interpretation (2026-10-05):** `rank / N` is the treated unit's fraction in an in-space placebo benchmark. An exact randomization p-value requires the reassignment distribution to reflect a credible assignment mechanism under the sharp null (and no interference); the uniform ranking presumes eligible units are exchangeable for this purpose. No such mechanism has been established for reunification. Abadie (2021, §3.5, pp. 403–405) explicitly raises this difficulty for the German case. Report the statistic, rank, denominator and donor set, and qualify p-value/significance language accordingly; see `thesis_writing_notes.md` A5. This is an interpretation note, not a change to the calculation.
- **Package route (2026-10-02):** the placebos are run by `Synth::synth_placebos()` (Synth 1.2-0; `generate_placebos()` until commit `b3e2eaa`, 2026-10-04) in `run_headline.R` with the main fit's `synth()` arguments (each donor swapped into the treated slot, West10 into its column) and saved as `placebos_<outcome>.rds`; `run_headline.R` stops if a refit fails. *Correction 2026-11-16 (§4, "Fourth simplification"): the objects are no longer saved; `30_` computes the same p-value as rank / units.* `30_inference.R` refits nothing: its p-value is `Synth::synth_mspe_test()`'s, and it recomputes ratios, rank and p from `paths.csv` and stops if they differ. `36_placebo_check.R` refits every placebo with the project's own `fit_synth()` loop (donor pool in ascending id order) and compares (`placebo_engine_check.csv`, `placebo_engine_test.csv`). Cross-validated designs (`adh_cv`) have no package route (the training V would be transferred from West10 to every placebo).
- **Synth pinned to commit `b3e2eaa` (2026-10-04; user decision; was `7ad2c8f`):** the newest 1.2-0 commit renames the placebo functions (`generate_placebos()` -> `synth_placebos()`, `mspe_test()` -> `synth_mspe_test()`; calls renamed in `run_headline.R`, `30_inference.R`, `38_donor_order_check.R`; `00_setup.R` now requires `synth_placebos()`) and fixes `dataprep()` labels/ordering and `predictors.op` for the controls (no effect here: ascending ids, operator "mean"). `synth_inference()` is unchanged; the conformal-rank and post-period fixes listed in its NEWS predate `7ad2c8f`. Validation: before the switch, the arm-1 `blocks3` fit, the five `full_path` fits, their prediction bands and the arm-2 placebo tests were bit-identical under both commits (scratch library); after the switch, `run_headline.R` + `30_inference.R` for `spill_trade` and `rate` (both arms) and `41_conformal_cwz.R` rewrote identical outputs (CSV and rds byte- or object-identical; `permutation_test.csv` differs only in the label `Synth::synth_mspe_test`; PDFs differ by their embedded date), and donor order 1 of `38_` recomputed through `synth_placebos()` equals the saved object. **Pending:** `run_headline.R`/`30_`/`39_` for `blocks3` and `full_path` recomputed the same numbers but wrote nothing, because three PDFs in their `inference/Figures/` were open in another program; rerun once they are closed. *Completed the same day:* rerun after the PDFs were closed; 54 files byte-identical (placebo rds, paths, weights, band CSVs), the 3 `permutation_test.csv` identical up to the renamed label, PDFs differ only by date, `specification.rds` only by the day's new `cwz_*` fields and wording. `36_placebo_check.R` not rerun (its inputs, the placebo rds, are unchanged).
- **Two solutions (until 2026-10-02):** Synth's default fit (the estimate) and, for full-path designs, the attainable optimum (`synthetic_optimum`, `gap_optimum` in `paths.csv`, from `extra$outcome_path_optimum`). Dropped with the package route: no current design has a V search over the full path, and the package placebos have no optimum.
- Spaghetti plots are shown twice: with all units, and filtered to pre-period **MSPE** ≤ 5× the treated unit's (ADH 2010). The filter is used **only** for the plots, never for p-values.
  - *2026-10-31 (user decision):* the thesis figures `fig_placebo_gaps_*` of `40_` no longer use this filter; their second panel shows every unit's gap divided by its own pre-period RMSPE (see "Thesis outputs", change of 2026-10-31). `30_`'s diagnostic figures (`inference/Figures/placebo_gaps_*`) and the `in_plot_filter` column of `permutation_ratios.csv` are unchanged.
- Headline result (2026-09-30), identical ranks under both solutions: arm 1 GFCF rank 10 of 17 (p = 0.588); arm 2 total 8 of 9 (0.889), agriculture 1 of 9 (0.111), producing industry 1 of 9 (0.111), services 8 of 9 (0.889). With 9 units, 0.111 is the smallest p-value arm 2 can produce.
- Fully treated variants (2026-09-30; code outputs, not yet interpreted; rank of West10, p = rank / N; Synth default, with the attainable optimum where it differs):
  - `two_avg` (default only): arm 1 11 of 17 (0.647); arm 2 total 7/9 (0.778), agriculture 1/9 (0.111), producing industry 1/9 (0.111), services 8/9 (0.889);
  - `spill_trade` (13 units in arm 1, 6 in arm 2; smallest p 1/13 and 1/6): arm 1 11 of 13 (0.846); arm 2 total 5/6 (0.833), agriculture 1/6 (0.167; optimum 2/6, 0.333), producing industry 1/6 (0.167), services 5/6 (0.833). Arm-2 total: the default search stops far above the optimum (pre-RMSPE 5.60 vs 4.67; mean post gap −13.1% vs +1.0%);
  - `rate` (gaps in percentage points of GDP): arm 1 10 of 17 (0.588; optimum 8/17, 0.471); arm 2 total 2/9 (0.222), agriculture 9/9 (1.000), producing industry 1/9 (0.111), services 4/9 (0.444; optimum 5/9, 0.556).
- **Package route, results (2026-10-02; `36_placebo_check.R`):** headline unchanged: arm 1 `blocks3` rank 11 of 17 (p = 0.647), arm 2 `baseline` total 8/9 (0.889), agriculture 1/9 (0.111), producing industry 1/9 (0.111), services 8/9 (0.889); `baseline` arm 1 10/17 (0.588); `spill_trade` and `rate` now at the exact direct optimum (e.g. arm-2 `spill_trade` total 5/6, mean post gap +1.0%). Under direct weights (a convex problem) package and own-loop placebos agree to 3e-11. Under `blocks3` (numerical V search) 10 of 16 placebo fits differ between the two routes, which differ only in the donor column order (pre-RMSPE up to 8% apart, e.g. NLD 5.547 package vs 5.139 own, AUT 3.028 vs 3.279): the V search does not reach a unique optimum in these runs. West10's rank and p-value are identical under both routes.
- **MSCMT check of the `blocks3` main fit (2026-10-02; `37_mscmt_check.R`, MSCMT 1.4.4; Becker and Klößner 2018; Abadie 2021, fn. 7):** Synth's (V, W) pre-RMSPE 3.5411, mean post gap −1.77%; exact inner W for Synth's V (WNNLS) 3.5386 (−0.07%), −1.74%, weight shift 0.004 (Synth's ipop W is not exactly optimal for its V; the inner problem is nearly flat); MSCMT's global V search (DEoptC) finds no better V: 3.5974 (+1.7%), −4.70%, weight shift 0.29. **Decision (user, 2026-10-02): `blocks3` stays the arm-1 headline with Synth's results**; the deviations are too small to matter. The decision rule proposed by the assistant before the run (switch to `baseline` if MSCMT's pre-RMSPE is more than 1e-4 lower) was judged too strict and not applied; it was literally triggered by the inner precision only (−0.07%), not by the V search. **To report in the thesis:** MSCMT produced very comparable results: solving the inner problem exactly for Synth's V changes the pre-RMSPE by −0.07% and the mean post gap from −1.77% to −1.74%, and MSCMT's global V search found no V with a better fit (its best solution, pre-RMSPE 3.597, lies elsewhere: mean post gap −4.70%; to be stated as a local alternative with a worse fit, not as a comparable result).
- **Rerun under the current data (2026-10-05, after the user decisions of that day).** Covariate set "investment" with real GDP from SNA93/StaLa, no unemployment row; headlines arm 1 `blocks3`, arm 2 `full_path` (§2.0). `run_headline.R` and `30_inference.R` for `selected`, `full_path`, `spill_trade`, `rate`; `36_`, `37_` (all exit 0). Results (pre-RMSPE; mean post gap; permutation rank / p):
  - **Arm 1 `blocks3`:** 3.542; −1.71%; 12 of 17 / 0.706. Was 3.541; −1.77%; 11 of 17 / 0.647 under the ADH set on 2026-10-02.
  - **Unchanged (direct weights; covariates only in the balance table):** arm 1 `full_path` 3.330; −4.23%; 10/17 / 0.588. Arm 2 `full_path`: total 8/9 (0.889), agriculture 1/9 (0.111), producing industry 1/9 (0.111), services 8/9 (0.889). `spill_trade` and `rate` as before.
  - **`36_` placebo engine:** package and own loop give identical ranks and p-values for every run. Direct designs agree to about 1e-11. The `blocks3` placebo gaps differ by up to 5.3 index points (V search; rank unchanged).
  - **`37_` MSCMT check (arm-1 `blocks3`):**
    - MSCMT's global V search finds no better V: 3.5974 (+1.6%; its solution puts zero V on the new covariates).
    - The exact inner W for Synth's V gives 3.5410, i.e. −0.018% (`inner_below_tolerance` TRUE), with mean post gap −1.706% against −1.714% and a weight shift of 0.0015.
    - *Rerun after the threshold became 1% (later on 2026-10-05): numbers identical; `inner_below_tolerance` FALSE and `outer_below_tolerance` FALSE, so no flag is raised.*
    - This is the same pattern, smaller, as the case judged immaterial on 2026-10-02 (inner −0.07%). **Confirmed: `blocks3` stays the arm-1 headline with Synth's results** (user decision 2026-10-05: "blocks3 stays the headline. You may confirm with the MSCMT check").
  - **`38_` donor-order check (arm-1 `blocks3`; 10 orders plus canonical; 102 min).** The 10 cached orders of 2026-10-02 (ADH set) were moved to `Archive/donor_order_blocks3_ADH_set_2026-10-02/` first, because the script reuses cached orders without checking the data.
    - **Ranges:** pre-RMSPE 3.5245–4.3264; mean post gap −5.58% to −1.71%; rank 11–12 of 17 (p 0.647–0.706).
    - **Order 7** fits slightly better than the canonical order (3.5245 vs 3.5417; weight shift 0.016; gap −2.16%), so the V search still depends somewhat on donor order.
    - **The canonical post gap (−1.71%) is the least negative of all orders.**
    - **ADH set, 2026-10-02:** pre 3.530–5.379, gaps −0.21% to −5.36%, ranks 10–16; the rank dispersion is much smaller now.
  - **`39_` Synth 1.2-0 band (90%):** arm-1 `blocks3` q 7.81, 6 of 14 post years outside (in-time 5 of 9). `full_path` is unchanged: arm 1 9 of 14, arm 2 total 6 of 14.
  - **`41_` CWZ (`full_path`, outcome-only):** unchanged. Arm 1 joint moving-block p 0.152, 2 years rejected, median interval width 36.6. Arm 2 total 0.074, 2 years, 71.7.
  - **`run_robustness.R` (exit 0; `Output/summary/` rewritten; 63 rows):** for the first time with all MO variants (`mo_concat_gdp`, `mo_combined`, the 1970 designs, `mo_concat_noaut`, `mo_tian` in both arms) and the arm-2 robustness check `blocks1`. The Japan rule is not triggered. The placebo range is still that of `full_path`'s placebos in both arms; the script header says it is not yet adapted to the selection (§2.0). *Adapted 2026-10-06: see the next bullet.*
- **Robustness variants on the selected candidate (2026-10-06; user decisions; §2.0).** `run_headline.R spill_trade rate` (23 min), `30_inference.R spill_trade rate`, `run_robustness.R` (16 min; 67 rows; all exit 0). Pre-RMSPE; mean post gap (% of synthetic); permutation rank / p:
  - **Arm 1, now on `blocks3` (before on `full_path`):** `spill_trade` 5.353; −0.58%; 11 of 13 / 0.846 (was 5.321; −2.20%; same rank). `rate` 0.843; −3.59%; 8 of 17 / 0.471 (identical to 4 digits: the V search reaches the full-path weights). Fit only: `donors_stan76` 3.708; −10.04% (was 3.632; −6.97%); `timing_1990` 4.445; −3.90% (was 3.296; −3.87%); `backdate` 1.902; −14.73% (unchanged to 3 digits).
  - **Arm-1 placebo range** now that of `blocks3`'s placebos: −39.2 to 48.1 index points (`full_path`'s: −39.5 to 45.5). Every index-scale arm-1 row stays inside it.
  - **Arm 2 (on `full_path`, as before):** every number unchanged; `spill_trade` and `rate` outputs reproduced (only run records and `specification.rds`, which now carries `base`, changed).
  - **Arm-2 `blocks1`, both fits** (optimx "All" / genoud; pre-RMSPE; mean post gap): total 3.676 / 3.290; −11.36% / −7.28%. Agriculture 3.773 / 3.773; −17.74% both. Producing industry 3.328 / 3.299; −22.67% / −22.31%. Services 4.692 / 3.139; −8.76% / +1.00%. Both reproduce `search_check.csv`. The headline `full_path`: total −3.32%, services +2.63%. Producing industry lies below the headline's placebo range under both fits (−35.8 / −35.2 vs minimum −29.9).
  - **Caveat:** `timing_1990` on `blocks3` fits clearly worse than on `full_path` (4.445 vs 3.296). Either the block predictors cannot reach the full-path weights in that window or the V search stops early; the genoud check of the reliability step was run only for the selected candidate, not for the robustness variants (not checked).
- **Holdout of `spill_trade` (2026-10-06; `R/44_spill_trade_holdout.R`; user request).** The selection's holdout (fit to 1983, RMSPE over 1984–1988), for the headline and `spill_trade` on the same candidate (arm 1 `blocks3`, arm 2 `full_path`); the headline reproduces `selection_table.csv`. Validation RMSPE (index points):
  - **Arm 1:** headline 14.34; `spill_trade` 19.18 (+33.7%; 12 donors, training weights GBR .53, AUS .27, ITA .10, GRC .08).
  - **Arm 2 total:** headline 11.78; `spill_trade` 15.65 (+32.9%; 5 donors). Branches pooled 12.97 vs 19.32 (+49.0%): `spill_trade` predicts agriculture (8.32 vs 10.87) and producing industry (3.21 vs 8.63) better, services much worse (32.26 vs 17.66).
  - **Reading against the user's criterion of 2026-09-30** ("better holdout performance, or similar holdout performance with more confidence in the design"): `spill_trade` predicts the held-out years worse in both arms, by about a third, so neither condition is met under any tolerance discussed so far (the selection's 1% tie tolerance). What counts as "similar" was never fixed. The validation years were already used for the selection, and the post-1989 `spill_trade` results have been known since 2026-09-30, so this is comparative evidence, not a blind test.
- **Arm-2 branches with the total's weights (2026-10-06; `R/43_common_weights.R`; Born et al. 2019; design §2.3).** The headline's total W (`full_path`: ITA .57, BEL .28, NOR .12, AUT .03) applied to the branches, each shifted by its mean 1976–1988 gap; West10 shares 1976–1978 at 1995 prices: agriculture 0.031, producing industry 0.240, services 0.729 (the check that West10's total index equals the share-weighted branch indices holds to 1e-9). Pre-RMSPE after the shift; mean post gap 1989–2002 (% of synthetic); contribution to the total gap (index points); post years outside ±1 SD of the pre-period gap:
  - agriculture 10.95; −7.9%; −0.19; 2 of 14;
  - producing industry 4.82; −25.6%; −9.82; 14 of 14;
  - services 3.29; +2.5%; +2.21; 8 of 14;
  - components-based total 3.66; −5.2% (−7.80 index points); 11 of 14. Direct headline total: 3.19; −3.3% (−5.08); 12 of 14.
  - **Reading:** with the total's weights, the negative total gap comes from producing industry. Services contribute positively, as in the headline's own branch fits (producing industry −16.2%, services +2.6%). No inference (Born et al. show a band only). Outputs in `Output/new_assets_branch/common_weights/`. *Figure corrected 2026-10-06 (user remark):* as in Born et al.'s Figure 7 (`SCM_Unmatched_Components.m`, `jbfill` of the doppelganger ± `errstd`), each panel now shows West10 and the shifted synthetic as index levels, with the ±1 SD band wrapped around the synthetic. The total panel shows the direct (headline) synthetic with its band and the components-based synthetic as a further line. The first version plotted the gaps with a constant band around zero. CSV outputs unchanged. Born et al. also shift their direct GDP doppelganger by its mean pre-period gap; the headline total here is shown unshifted (its mean 1976–1988 gap is 0.34 index points).
  - **Aggregation alternatives (2026-10-06; user question; read-only scratch `aggregation_check.R`, `Archive/scratch_evidence_2026-10-05_06/`).** Mean post gap of the components-based total, % of synthetic:
    - current (1976–1978 shares on indices, equal to adding up levels): −5.19%;
    - chain-linked with West10's actual previous-year shares: −5.43%;
    - chain-linked with shares frozen at 1988: −5.31%;
    - Born-style (fixed shares on logs, shift after aggregation): −4.63%;
    - direct headline total: −3.32%.
    - The current aggregation is kept (why: §2.3, step 4). The result does not hinge on the aggregation.
    - *Superseded 2026-10-24 (user decision):* with the switch to the log index, the Born-style aggregation (fixed shares on logs, shift after aggregation) is used (§2.3, step 4, update of 2026-10-24); results under "Switch to the log index (2026-10-24)" below.
  - **Findings and decisions on the common-weights robustness (2026-10-06):**
    - **Role (user decision 2026-10-06, "I'll keep it as it is"):** the arm-2 analyses stay as they are. Standard SCM per outcome (total GFCF, total Neue Anlagen, each branch, every fit with its own weights) is the headline. The branches with the weights of total Neue Anlagen (`full_path`) are the Born-style robustness check. GFCF weights for all series were considered and not adopted.
    - **Why not GFCF weights (scratch `weight_sources.R`, `Archive/scratch_evidence_2026-10-05_06/`):**
      - The arm-1 headline weights put 0.70 on GRC and CHE, which have no STAN branch data. The feasible variant, `donors_stan76` (GFCF on STAN-8 from 1976: AUT .51, ITA .30, BEL .19), fits the branches worse.
      - Pre-RMSPE after the shift, own / total Neue Anlagen / GFCF / `mo_concat` weights: agriculture 3.75 / 10.95 / 8.08 / 4.85; producing industry 2.54 / 4.82 / 4.54 / 4.48; services 3.00 / 3.29 / 4.40 / 5.00.
      - GFCF weights make only the weight stage concept-consistent; the evaluated comparison is still West10 Neue Anlagen against donor GFCF. The principled common weights are the jointly fitted `mo_concat`.
    - **Weight sensitivity** (mean post gap, % of synthetic; own / total Neue Anlagen / GFCF / `mo_concat`):
      - producing industry −16.2 / −25.6 / −20.4 / −22.2;
      - services +2.2 / +2.5 / −8.4 / −12.0;
      - total −3.6 / −3.6 / −9.4 / −12.3.
      - The producing-industry decline is robust to the weights; the services sign, and with it the total, is not.
    - **"Shift":** each branch synthetic is moved up or down by the same amount in every year, its mean 1976–1988 gap. Agriculture −7.8, producing industry −1.1, services −0.2 index points. This is because the total's weights do not match the branches, so a pre-existing level difference would otherwise appear as a lasting post-1989 gap; trend differences are not removed. The components-based total is centred through its branches (about −0.6 in total).
      - The direct headline total is shown unshifted, so the figure matches the headline estimate. Born et al. also shift their direct doppelganger; here that would move it by 0.34 index points (post gap −5.42 instead of −5.08, −3.56% instead of −3.32%). Kept unshifted: no user objection to the assistant's recommendation.
    - **Interpretation (assistant's assessment):**
      - **Consistency:** the components-based total tracks the direct total in shape before and after 1989, so the headline total is not an artefact of branch composition.
      - **Offsetting branches:** the flat total (headline permutation p 0.889) hides them. Producing industry is about −21 in 1989–1990, −16 to −36 in 1991–1994 and −47 to −61 from 1995 (index points, shifted). Services are +10 to +14 in 1991–1994, then about 0. The components-based total is 0 to +4 in 1991–1994 and −8 to −24 from 1995.
      - **Caveats:**
        - the producing-industry gap already opens in 1988 (−13.3), and the total is −6.8 / −8.4 in 1988, before the treatment;
        - no inference (Born et al. show a band only);
        - Italy carries 0.57 of the weights;
        - the arm-2 concept mismatch;
        - relocation of industrial investment to the East cannot be separated from the 1993 recession or monetary tightening.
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
- Conformal inference via `augsynth` (not started; later, possibly for the headline and the multiple-outcome variants). It runs on the outcome-path SCM fit, not on the Synth object with V, so report the `augsynth` point estimate next to Synth. *Closed: no conformal inference for the MO estimators (user, 2026-10-25); for the separate fits the thesis reports the Synth 1.2-0 band (`39_`) and CWZ (`41_`) in a simple appendix table only (user, 2026-10-26; `40_` `tab_conformal`). The `augsynth` cross-check was not run.*

**Falsification** (in `run_headline.R` for every fully treated variant; `31_falsification.R` not created, user decision 2026-09-30):
- in-time placebos and leave-one-out (donors with weight > 0.001, full re-estimation; *since 2026-10-21 weight > 0.01, `inference$relevant_weight`, user decision; this dropped two runs: arm-2 `full_path` agriculture without ESP, weight 0.0015, and `rate_on_blocks1` services without USA, 0.0046; all other runs unchanged*);
- the in-time placebo (arm 1: 1980, fit 1970–1979; arm 2: 1983, fit 1976–1982) uses the same design and the same 1976–1978 base as the main run; the base lies inside its fit window, so no year after the placebo date enters any unit's scale. (Normalizing over the placebo's whole fit window, as the predecessor did over the whole pre-period, would make the mean placebo gap after the placebo date mechanically equal minus the mean gap before it; the predecessor's in-time results are therefore not falsification evidence.);
- ~~donor-order / V-stability audit (Klößner et al. 2018; `Synth` V is not unique).~~ Dropped 2026-09-30 (user decision): at the attainable optimum W is unique and V's non-uniqueness is documented and not interpreted (§2); `33_optimizer_check.R` shows where the search stops.
- **Donor-order sensitivity, reopened 2026-10-02 for the one-stage V designs** (user decision; `38_donor_order_check.R`): the 2026-09-30 argument holds for the full path (unique W), not for `blocks3`'s numerical V search, whose placebo fits depended on the donor column order (`36_placebo_check.R`). West10's main fit and the package placebo test are rerun under 10 random donor orders (columns of the canonical `dataprep()` permuted, pitfall 9); the range of pre-RMSPE, post gap, rank and p is reported (Abadie 2021, fn. 7). No switching rule. **Results (2026-10-02, `inference/donor_order_check.csv`, canonical + 10 orders):** the near-optimal fits (pre-RMSPE 3.530–3.552; orders 0, 4, 5, 9) give mean post gaps of −1.59% to −1.90% and rank 11 of 17 throughout; the best fit found (order 5, 3.5303) is 0.3% below the canonical 3.5411. In 6 of 10 orders the V search stops more than 1% above the best fit (3.597 twice, the solution MSCMT found, gap −4.70%; 3.69–3.77; 4.508; 5.379), with gaps from −0.21% to −5.36%. West10's rank is 10–16 of 17 in every run (p 0.588–0.941). Inference conclusion robust to donor order; single-run point estimates are not robust to optimizer failure.
  - *Cache fingerprint (2026-10-07; external code review; user: "implement all three fixes"):* each `order_<k>_<outcome>.rds` now stores an MD5 fingerprint (`38_` `order_fingerprint()`). A saved order is reused only if the fingerprint matches; otherwise it is recomputed ("no input fingerprint" / "inputs changed; recomputing").
    - **Fingerprint inputs:** the donor order; the canonical fit's dataprep matrices (`X0`, `X1`, `Z0`, `Z1`, `Y0plot`, `Y1plot`), donor names/ids and weights (rounded to 1e-10); the Synth arguments, seed and treatment year; the deparsed code of `order_result()`, `permute_donors()`, `synth_arguments()`, `rmspe()` and `with_seed()`; and the R, Synth and optimx versions.
    - **Why:** until then only the donor order was compared. The order depends only on the donor list and the seed, so after a change of data, covariates or settings stale orders were reused silently. On 2026-10-05 the old orders had to be moved to `Archive/` by hand for that reason (above).
    - **Determinism:** the fingerprints are identical in two separate R processes (scratch `fingerprint_determinism.R`, `Archive/scratch_evidence_2026-10-05_06/2026-10-07_review_fixes/`), so orders computed in parallel `--orders` runs are accepted by the summary run.
    - *Simplified later on 2026-10-07 (user: option b, "a key goal is to write understandable code"; supersedes the MD5 fingerprint above):*
      - Each order file now stores its inputs as plain R objects: the donor order, seed, dataprep matrices and Synth arguments. A saved order is reused only if `identical()` finds them unchanged; there is no hashing.
      - The code, R, Synth and optimx versions are no longer covered: renv pins the versions, and code changes are visible in git.
      - The change is 7 lines in place of the old 6-line donor-order check.
      - **Tested (scratch `inputs_roundtrip.R`):** the inputs read back `identical()` after `saveRDS()`/`readRDS()`, and a change of 1e-9 in one donor value is detected.

**Spillovers** (`spill_trade` in `run_headline.R`; `32_spillover.R` not created, user decision 2026-09-30):
- one exclusion run, `spill_trade` (§5), with full treatment; Austria through leave-one-out or the zero-weight statement (§2.1). `no_aut` and `spill_neighbours` were removed on 2026-09-30 (§2.2).
- The thesis text must argue the **direction of the bias**. With donor spillovers s_j, the estimated gap equals the true gap minus Σ w_j s_j:
  - demand / import pull, about 1990–92: s > 0, so the gap is too negative;
  - interest rates / ERM (Bundesbank tightening, ERM crisis 1992–93): s < 0, so the gap is too little negative (conservative);
  - German investment redirected to the East: s < 0.
- The sign is therefore ambiguous a priori and changes over time. Exclusion also changes fit and composition, so report pre-RMSPE and hull position.
- *Figures (2026-11-01, user request):* `fig_spill_a1`, `fig_spill_a2` in `Output/thesis/figures/` (`40_`, §7 "Thesis outputs"): West10, the `spill_trade` synthetic control and the headline's synthetic control. The diagnostic placebo and ratio figures of `30_` stay in `Output/<arm>/spill_trade/inference/Figures/`.

**Holdout of the arm-2 multiple-outcome runs (2026-10-05; `R/42_mo_holdout.R`; user request).**
- **Design:** the estimator selection's holdout (35_, Kaul et al. 2022 §6): every arm-2 multiple-outcome run and, as benchmark, the arm-2 headline (`full_path`, single outcome per series) are fitted to 1983 (1976–1983 or 1970–1983) and predict West10's 1984–1988 outcomes. Outputs in `Output/diagnostics/holdout_mo/`.
- **Exclusions and checks:** `mo_tian` cannot be held out (Tian's outcomes start in 1985). The headline's total reproduces the selection's validation RMSPE (11.775).
- **Caveats:** comparative evidence, not a test. The validation years were already used for the selection, there are only five of them, and differences of about one index point are small relative to the error level.
- **Results** (validation RMSPE in index points: total / branches pooled; training weights of the total):

  | Run | Validation RMSPE (total / branches pooled) | Training weights (total) |
  |---|---|---|
  | `mo_concat_noaut` | 10.19 / 12.12 | — |
  | `mo_concat` | 10.22 / 12.14 | ITA .39, NLD .24, BEL .19, USA .13, AUS .05 (no AUT) |
  | headline `full_path` | 11.78 / 12.97 | ITA .43, USA .33, BEL .21 |
  | `mo_combined` | 12.28 / 12.80 | — |
  | `mo_concat_1970` | 13.35 / 16.21 | — |
  | `mo_avg` | 14.48 / 14.26 | — |
  | `mo_avg_1970` | 16.33 / 18.19 | — |

  - Every run underpredicts the validation years. The mean gap of the total is −7.9% to −12.3% of the synthetic, against training RMSPEs of 0.8–3.1.
  - In this holdout, concatenated weights beat averaged ones, and the 1976 designs beat the 1970 designs.
  - In `mo_concat`, AUT enters only with the 1984–1988 years (training weight 0, refit 0.469); the weights move by 1.23 (sum of absolute differences) between training fit and refit.
  - *Update 2026-10-08 (combined weights as printed in Sun et al., §3):* `mo_combined` now has **14.11 / 13.78** (was 12.28 / 12.80), behind the headline on both criteria (rank 5 on the total, 4 on the branches). Training weights NLD .501, ITA .289, USA .139, AUS .072 (nu 0.786). Every other row is unchanged; only the ranks of `full_path` (branches 4 → 3) and `mo_concat_1970` (total 5 → 4) moved. Rerun `42_mo_holdout.R`, exit 0.
  - *Same date, `run_robustness.R` (exit 0):* only the four `mo_combined` rows differ from the committed table. Total: pre-RMSPE 4.07 (was 3.72), mean post gap −14.78% (was −12.88%). Agriculture −9.09% (−7.83%), producing industry −18.74% (−19.91%), services −16.27% (−13.58%). All four remain within the headline's placebo range. The other 67 rows are identical.
- **Arm 1 (added later on 2026-10-05; the script now covers both arms):** the headline `blocks3` reproduces the selection's 14.342.
  - `mo_concat_gdp` (GFCF + real GDP + trade): **9.63** for GFCF (training 2.26; mean validation gap −7.3% against −10.9% for the headline; refit pre-RMSPE 3.27).
  - Its weights move by 0.42 between training fit and refit, against 1.23 for `blocks3`.
  - Refit weights: GRC 0.330, CHE 0.208, NLD 0.197, ITA 0.179, BEL 0.087. Sun et al.'s held-out ratios: GFCF 1.54, real GDP 1.80, trade 1.26.
  - `mo_tian` cannot be held out.
  - Same caveats as for arm 2: one reused five-year window, so this is comparative evidence, not a test.
- **Arm-2 benchmark after the 1% tie rule (later on 2026-10-05):** the headline benchmark is now `blocks1`, which reproduces the selection's 11.874.
  - Total 11.87 (rank 3, behind `mo_concat_noaut` 10.19 and `mo_concat` 10.22); branches pooled 12.09 (rank 1); per branch: agriculture 10.87, producing industry 10.10, services 14.78.
  - Its weights move by 1.59 (total) and 1.84 (services) between training fit and refit, and its V search is unreliable (§2.0).
  - All multiple-outcome and arm-1 rows are unchanged.
- *After the reliability step (later on 2026-10-05):* `42_` rerun with the final headlines.
  - The arm-2 benchmark is `full_path` again, with the same numbers as in the first arm-2 table above (total 11.78, branches pooled 12.97).
  - Arm 1 is unchanged (`blocks3` 14.34, `mo_concat_gdp` 9.63).
  - The `blocks1` holdout numbers in the bullet above remain valid as robustness information.

**Balance and low-rank diagnostics of the multiple-outcome runs (2026-10-08; `R/45_mo_diagnostics.R`; user request).**
- **What it writes (`Output/diagnostics/mo/`):**
  - `mo_balance.csv`: the balance table of every MO variant, which `21_` previously only printed. One row per fitted series: matching years; treated, synthetic and donor means; SD over the donors; pre-RMSPE of the synthetic control and of the donor mean.
  - `mo_singular_values.csv` and `mo_held_out.csv`: Sun et al.'s low-rank diagnostics, for the concatenated variants only.
  - Run: exit 0, 17 s. The balance pre-RMSPEs equal the robustness table (e.g. `mo_combined` agriculture 4.588).
- **Spectral shares** (first one / two / three components of the standardized pre-treatment matrix):
  - arm 1 `mo_concat_gdp`: 69 / 83 / 88% (17 units);
  - arm 2 `mo_concat`: 48 / 66 / 82% (9 units); `mo_concat_1970` 51 / 64 / 77%; `mo_concat_noaut` 48 / 67 / 83%;
  - the Tian variants: 93–95% on the first component, because the levels of Tian's outcomes differ greatly across countries.
- **Held-out fit against uniform weights** (Sun et al.'s reading, Online Appendix Fig. E.1). Pre-RMSPE of each series in SDs over the donors, under the concatenated weights of the other series, divided by the unweighted donor mean's; squared = MSPE ratio:
  - **arm 1 `mo_concat_gdp`:** GFCF 0.33, real GDP 0.11, trade 0.33. The weights from the other two series predict each one far better than uniform weights, so the shared structure is supported.
  - **arm 2 `mo_concat`:** agriculture 2.20, producing industry 1.08, services 1.11. Weights fitted on two branches predict the third no better than the donor mean, so the cross-branch shared structure is weak. `mo_concat_1970`: 1.58 / 1.06 / 0.92; `mo_concat_noaut`: 2.84 / 1.70 / 1.61.
  - **Reading (assessment):** this conflicts in part with the 1984–1988 holdout, in which joint branch weights predict better than separate ones (12.14 vs 12.97 pooled). Pooling may help there through regularization rather than shared factors. Sun et al. describe the held-out check with combined weights (Fig. E.1: nu = 0.5); `multiout_diagnostics()` uses concatenated weights. *(Later on 2026-10-08: the combined-weights version was added; see the next bullet.)*
- **Shared structure of the arm-2 branches, examined again (later on 2026-10-08; user: "this is very important … must be documented precisely").** `45_` writes all numbers below (pre-treatment data only, 1976–1988, STAN-8; de-meaned, standardized by the SD over the donors).
  - **Sun et al.'s check exactly as they describe it** (combined weights with nu = 0.5 on the other series, MSPE relative to uniform weights, Online Appendix Fig. E.1): agriculture 2.14, producing industry 1.08, services 1.19 (concatenated: 2.20 / 1.08 / 1.11). The finding does not depend on the choice of weights.
  - **What the check measures.** In Sun et al.'s factor model (eq. 4–5) each series is driven by factors μ_tk (e.g. financing conditions or policy uncertainty) through unit-specific loadings φ_i. The weights must reproduce the treated unit's loadings. Two parts of a common factor's influence must be told apart:
    - The part that works through the **average loading** is the same in every country. Any weights summing to one balance it (Definition 1, eq. 3). It does not help choose donors, and uniform donor weights (after de-meaning, a difference-in-differences comparison) absorb it as well.
    - Pooled weights can do better than uniform weights only if *countries' loadings differ from the average*, and if those loadings are shared across the branches (Sun et al.'s r0).
  - **Split of each series along the factor model** (`mo_common_components.csv`, `mo_series_pairs.csv`). The **common component** is the cross-country mean per year: the factors weighted by the average loading. The **country-specific component** is each country's deviation from it: the factors weighted by its loading deviation, plus noise.
    - **Share of the common component in the variation:** agriculture 0.22, producing industry 0.38, services 0.43.
    - **Correlation of the common components across branches:** producing industry ~ services **0.89**; agriculture ~ producing industry −0.59, agriculture ~ services −0.40.
    - **Correlation of the country-specific components across branches:** producing industry ~ services 0.04, agriculture ~ producing industry 0.18, agriculture ~ services −0.17. Mean within-country correlation over the years: 0.13, 0.19, 0.01.
    - **For comparison, arm 1:** GFCF ~ real GDP: common components 0.93, country-specific components **0.64** (within-country 0.70).
  - **Statement (verified numbers; interpretation as labelled):**
    - Producing industry and services are driven by common factors: their average-loading components correlate 0.89. This is consistent with factors such as financing conditions or uncertainty affecting both.
    - The country-specific components, which the donor weights must reproduce, are almost uncorrelated across the branches.
    - *Interpretation:* on its own, this is consistent with three explanations:
      - countries' loadings on the common factors differ from branch to branch;
      - the factor paths differ by branch;
      - noise dominates the country-specific components.

      Sun et al.'s held-out check (above) addresses the shared loadings directly. Weights that balance the loadings through two branches do not fit the third better than uniform weights. In Sun et al.'s notation, r0 (shared loadings) appears small relative to the r_k, and Assumption 2a (rank < N − 1 = 8) leaves little room for branch-specific factors.
  - **Agriculture** is the exception at the common level as well: its common component moves against the other two branches (−0.59, −0.40) and against real GDP (−0.70). For averaging this approaches the edge case that Sun et al.'s Assumption 4 excludes (factor components moving in opposite directions). This is a possible reason why `mo_avg` predicts worst.
  - **Limits:** 9 units and 13 years. Sun et al. (p. 9, fn. 2) stress that the power of such diagnostics "is necessarily limited". With noisy series, uniform weights average the noise over 8 donors, a demanding benchmark. In the 1970 design (STAN-7, 1970–1988), producing industry ~ services country-specific components correlate 0.28.
  - *Wording corrected later on 2026-10-08 (user: "I think I never mentioned shocks. This should be about factors instead"):* the first version of this bullet called the common component a "common shock" and wrote `mo_common_shocks.csv`. The numbers are unchanged.
  - **Pairwise transfer and candidate sets (scratch, archived: `Archive/scratch_evidence_2026-10-05_06/2026-10-08_multiple_outcomes/shared_structure.{R,log}`):** weights fitted on one series alone, MSPE of another relative to uniform weights.
    - Services is predicted better than uniform by weights from the total (0.16), real GDP (0.52) and producing industry (0.90).
    - Producing industry and agriculture are predicted better than uniform by no other series. The exception is agriculture from the real long-term rate (0.61), which has no evident economic reason.
    - The country-specific components of real GDP correlate with services (0.54; within-country 0.66), not with producing industry (0.16) or agriculture (−0.11).
    - Held out of {branches + real GDP}: agriculture 1.80, producing industry 1.07, services 0.91, real GDP 0.34. With the nominal long-term rate added: 1.00 / 1.12 / 0.98, real GDP 0.21, rate 0.27.

**Full treatment of the arm-2 multiple-outcome estimators (2026-10-08; user request: leave-one-out, including leaving out Austria in the 1976 design, and basic inference).**
- **Implementation:** `run_headline.R` (`run_multiout_full()`) runs, for `mo_concat`, `mo_avg` and `mo_combined`:
  - the main fit;
  - the in-time placebo (first treated year 1983);
  - in-space placebos: every donor treated in turn, West10 among its donors, weights refitted on the same series and matching years;
  - leave-one-out for every donor with weight > 0.001.

  `30_inference.R` computes the headline's statistic (post/pre MSPE ratio, p = rank / 9) from `paths.csv`. There is no package placebo object, and Sun et al. (§4.4) note that the permutation "can be applied directly" with multiple outcomes. Their conformal alternative relies on "many control units". Tian et al. (Online Appendix B.3.3) use a one-sided variant; the two-sided statistic is kept so the runs compare with the headline.
- **Runs:** `Rscript SCM_Main/run_headline.R new_assets_branch:mo_concat new_assets_branch:mo_avg mo_combined` (exit 0, 44 s), then `R/30_inference.R` with the same targets (exit 0). The paths reproduce `fit.csv` (30_ check), and the main fits equal the robustness table.
- **Permutation test** (mean post gap in % of the synthetic; West10's rank of 9; p; smallest attainable p = 0.111):

  | Outcome | `full_path` (headline) | `mo_concat` | `mo_avg` | `mo_combined` |
  |---|---|---|---|---|
  | total | −3.3%; 8; 0.889 | −12.3%; 2; 0.222 | −20.1%; 4; 0.444 | −14.8%; 2; 0.222 |
  | agriculture | −17.6%; 1; 0.111 | −8.4%; 4; 0.444 | −8.8%; 4; 0.444 | −9.1%; 4; 0.444 |
  | producing industry | −16.2%; 1; 0.111 | −22.2%; 1; 0.111 | −17.5%; 1; 0.111 | −18.7%; 1; 0.111 |
  | services | +2.6%; 8; 0.889 | −12.0%; 6; 0.667 | −22.8%; 6; 0.667 | −16.3%; 6; 0.667 |

  Producing industry ranks first under every estimator. The total does not reach the smallest attainable p under any of them.
- **Leave-one-out, `mo_concat`** (mean post gap, % of synthetic; main / without each donor with positive weight):
  - total −12.3 / AUT −11.1, BEL −12.0, ITA −12.2, NLD −11.8, NOR −14.3, USA −11.5;
  - agriculture −8.4 / AUT **−2.8**, BEL −14.4, ITA −8.2, NLD −6.6, NOR −11.7, USA −14.1;
  - producing industry −22.2 / AUT −26.8, BEL **−11.9**, ITA −22.1, NLD −22.8, NOR −23.3, USA −16.3;
  - services −11.9 / AUT −8.2, BEL −13.7, ITA −12.0, NLD −11.2, NOR −14.2, USA −12.3.
  - **Leaving out Austria (1976 design)** reproduces the bridge variant `mo_concat_noaut` exactly (largest gap difference 0). The total is stable without any single donor (−11.1% to −14.3%). The branches depend on single donors: agriculture on AUT, producing industry on BEL.
- **In-time placebo** (treatment moved to 1983; mean gap 1983–1988, % of synthetic; total / agriculture / producing industry / services):
  - `full_path` −6.4 / −6.8 / −2.6 / −14.3;
  - `mo_concat` −6.4 / −4.3 / −3.8 / −9.3;
  - `mo_avg` −8.0 / +1.8 / −2.5 / −11.9;
  - `mo_combined` −7.8 / −0.9 / −3.3 / −11.4.

  Every estimator underpredicts 1983–1988, the known pre-1989 prediction failure.

**Total GFCF as a reported, unfitted outcome of the arm-2 MO runs (2026-10-08; user decision: "total GFCF along with total Neue Anlagen should both be displayed as reported but unfitted outcomes in a balancing table").**
- **Definition:** `total_gfcf` compares West10's StaLa real GFCF (the concept the donors report) with the donors' STAN total GFCF, which is also the donor series of `new_assets_total`. It is a concept-matched counterpart of the Neue Anlagen total. Like the total, it is reported with the branch weights and never fitted.
- **Implementation:**
  - `13_` writes the panel column (data preparation).
  - `01_` `multiout_reported_series` adds it to every arm-2 MO variant's outcomes.
  - `fit_multiout()` lists both totals in the balance table with `fitted_as` "reported, not fitted". The table appears as `balance.csv` of the full-treatment runs and as `Output/diagnostics/mo/mo_balance.csv`.
  - The robustness table, holdout, paths and permutation tests now carry it as an outcome.
- **Runs (all exit 0):**
  - `13_build_panel.R`: only the two arm-2 volume-index panels changed, by the new column; checks in SOURCES.md.
  - `run_headline.R` and `30_inference.R` for `mo_concat`, `mo_avg`, `mo_combined`;
  - `45_mo_diagnostics.R`, `42_mo_holdout.R`, `run_robustness.R`.

  The fitted outcomes' results are unchanged.
- **Balance, `mo_concat`** (1976–1988 means, index points; treated / synthetic / donor mean; pre-RMSPE, de-meaned):
  - Neue Anlagen total: 105.73 / 103.39 / 107.00; 3.78;
  - total GFCF: 105.41 / 103.39 / 107.00; 4.04.

  The synthetic and donor values coincide because the donor series are the same.
- **Results** (mean post gap, % of synthetic; West10's rank of 9, p):

  | Estimator | Neue Anlagen total | Total GFCF |
  |---|---|---|
  | `mo_concat` | −12.27%; 2, 0.222 | −12.89%; 2, 0.222 |
  | `mo_avg` | −20.06%; 4, 0.444 | −20.63%; 4, 0.444 |
  | `mo_combined` | −14.78%; 2, 0.222 | −15.39%; 2, 0.222 |

  For the de-meaned estimators the GFCF gap equals the Neue Anlagen gap minus (d_t − mean over 1976–1988 of d), where d is West10's Neue Anlagen minus GFCF index. On average after 1988 that is −0.95 index points (the shift of the mean, §2.0): −21.08 vs −20.12 points for `mo_concat`. The concept difference moves the multiple-outcome total by about 0.6 percentage points, toward a larger decline.
- **Holdout 1984–1988** (validation RMSPE): total GFCF 11.03 / 15.28 / 14.91 against the Neue Anlagen total 10.22 / 14.48 / 14.11 (`mo_concat` / `mo_avg` / `mo_combined`).

**Arm-2 MO runs with total real GDP as a matched series (2026-10-08; user decisions: matched only, total real GDP as an index, no trade, new variants, no inclusion rule, no ADH test).**
- **Variants:** `mo_concat_plus_gdp`, `mo_avg_plus_gdp`, `mo_combined_plus_gdp` (§2.1). They fit the branches plus `real_gdp_index` (1976–1978 = 100) over 1976–1988; GDP's post-1988 path is not reported. Fit only (no placebos yet).
- **Runs (all exit 0):** `45_mo_diagnostics.R`, `42_mo_holdout.R`, `run_robustness.R`. The robustness table gains 15 rows for the new variants; all other rows are unchanged.
- **Sun et al.'s diagnostics** (`mo_concat_plus_gdp`; MSPE relative to uniform weights, concatenated / combined ν = 0.5):
  - held-out: agriculture 1.80 / 1.60, producing industry 1.06 / 1.11, services 0.91 / 0.97, real GDP 0.34 / 0.39 (branches only: 2.20 / 1.08 / 1.11);
  - first one / two / three singular components: 57 / 71 / 84% (branches only: 48 / 66 / 82%).
- **Results** (pre-RMSPE in index points; mean post gap 1989–2002 in % of synthetic; holdout = validation RMSPE 1984–1988, training to 1983):

  | Run | Pre-RMSPE total / agr / prod / serv | Mean post gap total / agr / prod / serv | Holdout total / agr / prod / serv |
  |---|---|---|---|
  | `full_path` (separate fits) | 3.19 / 3.76 / 2.54 / 3.05 | −3.3 / −17.6 / −16.2 / +2.6 | 11.78 / 10.87 / 8.63 / 17.66 |
  | `mo_concat` | 3.78 / 4.85 / 4.48 / 5.00 | −12.3 / −8.4 / −22.2 / −11.9 | 10.22 / 13.33 / 9.97 / 12.83 |
  | `mo_avg` | 6.42 / 6.42 / 6.27 / 10.98 | −20.1 / −8.8 / −17.4 / −22.8 | 14.48 / 11.58 / 13.07 / 17.48 |
  | `mo_combined` | 4.07 / 4.59 / 5.23 / 6.64 | −14.8 / −9.1 / −18.7 / −16.3 | 14.11 / 11.33 / 11.98 / 17.26 |
  | `mo_concat_plus_gdp` | 3.97 / 4.65 / 4.54 / 5.27 | −13.8 / −11.5 / −22.8 / −13.7 | 10.91 / 12.78 / 10.66 / 13.47 |
  | `mo_avg_plus_gdp` | 3.99 / 4.74 / 6.16 / 6.80 | −14.9 / −10.7 / −16.2 / −17.1 | 14.05 / 8.29 / 10.02 / 18.01 |
  | `mo_combined_plus_gdp` | 3.72 / 4.83 / 5.39 / 5.71 | −13.9 / −10.2 / −19.1 / −15.2 | 13.79 / 9.73 / 11.01 / 17.23 |

  - **Pooled branch holdout:** 12.97 (separate fits); 12.14 / 14.26 / 13.78 (branches only: concat / avg / combined); 12.36 / 12.82 / 13.07 (with GDP).
  - **Real GDP's own pre-RMSPE:** 1.38 / 1.73 / 1.50.
  - **Total GFCF** (reported, not fitted), with GDP: −14.4 / −15.5 / −14.6%.
  - **Weights, with GDP:**
    - concat: AUT .51, BEL .26, USA .12, NLD .10;
    - avg: AUT .72, USA .17, BEL .12;
    - combined (ν 0.831): AUT .68, BEL .19, USA .12.
- **Reading (assessment, not a decision):**
  - Adding GDP mainly changes the averaged and combined estimators: their pre-fit and holdout improve, and their total estimates move to about −14 to −15%. The concatenated estimator changes little (holdout slightly worse: 10.91 vs 10.22).
  - With GDP the three MO estimators agree closely on the total (−13.8 to −14.9%), against −12.3 to −20.1% without it.
  - GDP raises Austria's weight (to .51–.72), so leave-one-out and `spill_trade` matter more.
  - The validation window was used before (comparative evidence only).
- *Full treatment of the GDP variants (later on 2026-10-08, user decision):* `run_headline.R mo_concat_plus_gdp mo_avg_plus_gdp mo_combined_plus_gdp` and `30_` (exit 0).
  - **Permutation test** (rank of 9; p): total 2 (0.222) under all three.
    - Producing industry: 1 (0.111) concat; 2 (0.222) avg and combined.
    - Agriculture: 4, 5, 5. Services: 5, 6, 5.
  - **Leave-one-out** (mean gap of the total, % of synthetic; range):
    - concat with GDP −12.2 to −14.2;
    - avg with GDP −11.8 (without USA) to −25.1 (without AUT);
    - combined with GDP −12.2 to −21.2 (without AUT).

    For comparison: branch-only concat −11.1 to −14.3; avg −12.0 to −21.3; combined −12.2 to −18.0; separate fits −3.0 to −12.5 (without ITA). Dropping Austria makes the averaged and combined declines larger, not smaller.

**MO estimators without the trade-exposed donors (2026-10-08; user request; limited decisive power).**
- **Variants and runs:** `mo_*_spill` (§2.1): AUT, BEL, NLD excluded, 5 donors. Fit only; `42_`, `45_`, `run_robustness.R` (exit 0).
- **Results** (pre-RMSPE total; mean post gap total / agr / prod / serv, % of synthetic; holdout total / pooled branches):
  - separate fits (`spill_trade`): 4.67; +1.0 / −7.8 / −16.2 / +8.9; 15.65 / 19.32;
  - concat: 5.63; −6.3 / +0.5 / −14.0 / −5.5; 15.32 / 13.61;
  - avg: 9.09; −21.6 / −1.9 / −19.4 / −23.9; 17.70 / 16.46;
  - combined: 7.60; −16.0 / +0.9 / −16.7 / −17.5; 17.05 / 15.71;
  - concat + GDP: 5.67; −8.5 / −1.3 / −15.5 / −8.0; 15.98 / 14.39;
  - avg + GDP: 9.74; −25.1 / −5.1 / −21.8 / −27.6; 18.55 / 18.07;
  - combined + GDP: 8.31; −21.0 / −1.3 / −19.6 / −23.1; 17.77 / 16.98.
- **Reading (user's framing):** the check removes the donors that carry most of the weight and leaves five donors; fit and holdout deteriorate everywhere. It has very limited power to confirm or reject the main estimates. Producing industry stays at −14% to −22% under every estimator; the totals spread further (+1% to −25%).

**Appendix tables of the arm-2 estimator comparison (2026-10-08; user request; `R/46_arm2_comparison_tables.R`).**
- **What it does:** rebuilds from saved outputs, without estimating, six tables as `.csv` and `.tex` in `Output/tables/arm2_estimator_comparison/`: `pre_fit`, `effects`, `holdout`, `inference`, `leave_one_out`, `spill_trade`. LaTeX labels `tab:arm2-*`.
- **Rows:** separate fits; MO on the branches (concat / avg / combined); MO + real GDP. The `spill_trade` table has the same rows without AUT, BEL, NLD.
- **Inputs:** the robustness table, `42_`/`44_` holdout outputs, and each run's `paths.csv` and `inference/permutation_test.csv`.
- **Checks:** every value must exist; the pooled holdout must equal `42_`'s summary; the main gaps in `paths.csv` must equal the robustness table.
- **LaTeX:** plain `tabular` with `\hline`, because the thesis template loads no `booktabs`; not compiled here (no TeX installation).
- **Run** after `run_robustness.R`, `42_`, `44_`, `run_headline.R` and `30_` for the seven compared runs: `Rscript SCM_Main/R/46_arm2_comparison_tables.R` (exit 0, 2026-10-08).
- The numbers equal those in the bullets above. Conclusions and wording: notes A5, "Arm-2 estimator comparison".

**Index-scale check of the headlines (2026-10-09; user request: "a small check"; `R/47_log_index_check.R`).**
*2026-10-24: the log index is now the main scale (user decision), and this check was retired: the script was moved to `Archive/level_index_2026-10-24/R/` (it works on the level-index code only); its outputs stay in `Output/diagnostics/log_index/` as the record of the level-versus-log comparison of 2026-10-09.*
- **Design:** the selected estimators (arm 1 `blocks3`, arm 2 `full_path`) and, as a scale-only reference, arm-1 `full_path` are refitted on a log index, L = 100 · ln(index / 100).
  - Only the outcome column, and with it every outcome predictor, is transformed in memory. Panels, donors, years, covariates and Synth settings are unchanged.
  - The weights do not depend on the constant or scale of the log.
  - The index refit must reproduce each run's `fit.csv` (it does).
  - Comparison in index points: log paths are converted back with 100 · exp(L / 100).
- **Output:** `Output/diagnostics/log_index/log_index_check.{csv,tex}` (label `tab:log-index`). Run: exit 0, about 2 minutes.
- **Results** (pre-RMSPE index / log, index points; mean gap 1989–2002 in % of synthetic, index / log; weight shift):

  | Arm | Estimator | Outcome | Pre-RMSPE | Mean gap | Weight shift |
  |---|---|---|---|---|---|
  | 1 | `blocks3` | GFCF | 3.54 / 3.41 | −1.7 / −4.6 | 0.33 |
  | 2 | `full_path` | total | 3.19 / 3.20 | −3.3 / −3.2 | 0.06 |
  | 2 | `full_path` | agriculture | 3.76 / 3.58 | −17.6 / −17.9 | 0.07 |
  | 2 | `full_path` | producing industry | 2.54 / 2.53 | −16.2 / −16.2 | 0.02 |
  | 2 | `full_path` | services | 3.05 / 3.05 | +2.6 / +2.4 | 0.05 |
  | 1 | `full_path` (reference) | GFCF | 3.33 / 3.14 | −4.2 / −4.4 | 0.07 |

- **Reading (verified numbers; interpretation labelled):**
  - **Scale effect:** where only the scale changes (direct weights, both arms), the log index moves the gaps by at most 0.3 points and the weights by at most 0.07. Pre-fit is equal or slightly better on logs.
  - **Arm 1 `blocks3`:** −1.7% → −4.6%, weight shift 0.33 (GRC .42, CHE .28, ITA .24 → CHE .45, GRC .32, BEL .23).
    - *Interpretation:* its V search can stop at different local solutions. The donor-order check (§4) found gaps of −0.8% to −5.4% across local solutions, and the log result lies inside that range.
    - A genoud refit on the log index failed numerically (singular system in Synth's solver; archived `Archive/Scratch_Scripts/log_index_arm1.{R,log}`), so the difference cannot be split into scale and search.
    - The log fit's index-point pre-RMSPE (3.41) is below the index fit's (3.54).
  - **Scope:** headlines only. The MO estimators (de-meaned, where the concurrent session's scale concerns arose) can be checked with the same script, e.g. `Rscript SCM_Main/R/47_log_index_check.R new_assets_branch:mo_concat`; not run.
    - *Correction 2026-10-21 (static code review; verified in the code):* they cannot. The script logs only the outcome column, while MO designs also report `total_gfcf` and, in the GDP variants, match `real_gdp_index` from other columns, which would stay in levels but be converted back as if logged. `47_` now stops for any design other than Synth. A log check of the MO estimators would need each series transformed deliberately; not implemented.
  - *Rerun 2026-10-13 (defaults changed with the main specification: both `full_path` headlines and the arm-1 complement `blocks3`, now with multiple starts):* `full_path` rows unchanged. `blocks3` index 3.52 / log 3.40 index points; −2.1% / −4.4%; weight shift 0.33. The log fit lands in the other local optimum (CHE .45, GRC .32, BEL .22) despite the restarts, so for `blocks3` scale and search remain entangled. Exit 0.

**Rerun after the switch to `full_path` and the multiple starts (2026-10-12/13; user decision; §2.0, "Main specification `full_path` in both arms").** All runs from the repository root, logs in the session scratchpad; exit 0 unless stated.
- **Estimator selection (`35_`, index and `rate`):**
  - **Index, arm 1:** `full_path` selected (tie with `blocks3`, 14.3439 vs 14.3429; direct weights preferred). `blocks3` refit with restarts 3.5230 (Synth's starts alone 3.5417), mean post gap −2.12%, weights GRC .402, CHE .283, ITA .252, BEL .063. genoud 3.5417 (the restarts are 0.53% better). `blocks1` refit 4.261 (was 4.377), `blocks2` 3.597 (unchanged).
  - **Nested candidates:** `blocks2` nests `blocks1`, yet its training fit is still worse with restarts (3.349 vs 2.512; before 3.358 vs 2.512).
  - **Index, arm 2:** `full_path` as before. `blocks1`'s training fit improves slightly (0.7950 vs 0.7967), its validation RMSPE rises to 12.022 (was 11.874; +2.1% over `full_path`), so it is no longer tied and is neither checked nor excluded. Its refit stays at 3.676, against genoud's 3.290 of 2026-10-07: the restarts do not reach genoud's optimum there. `run_robustness.R` therefore no longer reports a `blocks1_genoud` row (it does so only for excluded candidates).
  - **Rate:** arm 1 `blocks2` still selected (1.933 vs 1.996), refit 0.890 (was 0.926; genoud 0.926), weights NLD .56, FRA .33, GRC .10. Full run (`run_headline.R selected_rate`, `30_`; 2026-10-14): mean post gap −0.69 pp (−3.40%), rank 9 of 17, p 0.529 (was −1.12 pp, −5.4%, rank 6, p 0.353). Restart gains: main fit 3.9%, placebos FRA 3.7%, BEL 3.2%, ITA 2.9%, NZL 1.8%, AUT 1.4%, AUS 1.1%, GRC 1.0%; no restart failed. Arm 2: `blocks1`'s training fit improves (0.616), its validation RMSPE worsens to 1.063 (was 0.312). `blocks2` reaches `full_path`'s training weights (tie 0.48718 vs 0.48722), so **`full_path` is the arm-2 rate winner**, the same estimator as the index (genoud for `blocks2` within 0.01%). `selected_rate` therefore runs plain `rate` in arm 2 (total +5.43%, rank 2 of 9, p 0.222; unchanged). `rate_on_blocks1` is no longer a pipeline target; it was rerun explicitly (`run_headline.R new_assets_branch:rate_on_blocks1`) so that its folder holds the current estimator.
- **Main specification (`run_headline.R selected spill_trade rate`, `30_`):** both `full_path` fits, their placebos and paths are byte-identical to the previous runs; `fit.csv` only gains the columns `v_search` and `rmspe_pre_synth_starts`. Arm 1 3.330, −4.23%, rank 10 of 17 (p 0.588). Arm-1 `spill_trade` and `rate` are now built on `full_path`: 5.321, −2.20%, 11 of 13 (0.846); 0.844 pp, −3.59%, 8 of 17 (0.471). Arm 2 unchanged.
- **Complement (a) `blocks3` with restarts (`run_headline.R gfcf_total:blocks3 …`, `30_`, `37_`, `39_`):**
  - main fit 3.523, −3.80 index points (−2.12%), rank 12 of 17 (p 0.706; Synth's search alone 3.542, −1.71%, 12 of 17). Placebo gaps range −39.2 to +48.1 (`full_path` −39.5 to +45.5).
  - Gains of the restarts over Synth's own starts (`v_multistart.csv`): placebo FRA 15.1%, USA 3.6%, NLD 2.0%, NZL 1.0%; leave-one-out without GRC 9.9%, BEL 5.7%, ITA 4.6%; West10 0.53%; every other fit < 0.5%. Placebo gaps that moved: USA +21.1 → +25.1, NLD +16.3 → +13.6, NZL −8.9 → −11.2, FRA −19.4 → −16.6 index points. West10's rank is unchanged.
  - Leave-one-out (donors with weight > 0.001: BEL, CHE, GRC, ITA; FRA's weight is now 0.0001): mean post gap −2.6 (BEL), −1.8 (CHE), −18.5 (GRC), −7.3 (ITA) index points.
  - MSCMT (`37_`): no better V (3.597, the second local optimum, −4.70%); exact inner W −0.014%; no flag.
  - Synth 1.2-0 band: q 7.77, 6 of 14 post years outside (in-time 5 of 9).
  - `spill_trade_on_blocks3`: 5.329 (Synth's starts 5.353), −1.51%, 11 of 13 (p 0.846). `rate_on_blocks3`: 0.843 pp, −3.59%, 8 of 17, the same as on `full_path`: in the main fit 15 of 16 restarts end within 1e-6 of Synth's own loss and one higher (scratch trace `debug_rate.R`, 2026-10-13), so the restarts change nothing.
- **Donor-order check of `blocks3` with restarts (`38_`, 2026-10-13 to 2026-10-17; all 10 orders; summary files `donor_order_check.csv`, `donor_order_weights.csv`, `donor_order_placebos.csv` rewritten, exit 0):**
  - Main optimum (pre-RMSPE 3.522–3.529, gap −1.92% to −2.25%): canonical and orders 1, 3, 4, 7, 9, 10.
  - Second local optimum (3.597, −4.70%; the one MSCMT finds): orders 5, 6, 8.
  - Poor optimum: order 2 (4.321, −5.77%).
  - West10's rank is 11–12 of 17 in every order.
  - Every order's fit improves over Synth's own search, but the gap range does not narrow (−1.9% to −5.8%; Synth alone −1.7% to −5.6%). Two optima 2% apart in fit imply −2.1% vs −4.7%.
  - Placebos with more than 1% pre-RMSPE spread across orders: 3 (AUT 25%, NZL 7.9%, PRT 2.1%), against 7 with Synth's search alone. AUT's spread comes from order 1, whose AUT placebo keeps Synth's own solution (3.600) through the final-fit fallback, while the other orders reach 2.87.
  - Runtime about 140 minutes per order (93 when fewer processes ran in parallel; order 1 297 minutes, including the fallback).
- **Placebo engine check of `blocks3` (`36_`, 2026-10-14; both routes with restarts):**
  - The package's donor swap and the project's own donor order agree within 0.1% pre-RMSPE for 15 of 17 units; with Synth's search alone, 13 of 17.
  - Where they differ, the difference is larger than before: NZL 11.715 (package) vs 10.999 (own), −6.1%, gaps up to 42.3 index points apart; PRT −2.0%. With Synth's search alone the maximum was 0.39% and 5.3 points.
  - West10's rank and p-value are identical under both routes (12 of 17, 0.706).
  - So the restarts reduce the column-order dependence but do not remove it. Where it remains, it concerns poorly fitting placebos (NZL pre-RMSPE about 11), whose ratios do not decide the rank.
- **Robustness tables:**
  - **Default, on `full_path` in both arms** (`run_robustness.R`; `Output/summary/`, 120 rows): 109 rows unchanged. The 4 `blocks1_genoud` rows are gone, because arm-2 `blocks1` is no longer excluded (it is not tied).
    - Arm-1 variants now on `full_path`: `donors_stan76` 3.632, −6.97%; `timing_1990` 3.296, −3.87%; `backdate` 1.902, −14.73%; `spill_trade` 5.321, −2.20%; `rate` 0.844 pp, −3.59%.
    - Arm-1 candidates: `blocks1` 4.261, −7.05% (was 4.377, −6.34%); `blocks3` 3.523, −2.12%.
    - Arm-2 `blocks1` with restarts: producing industry 3.164 (was 3.328), −21.55% (was −22.67%), still below the headline's placebo range. Total and services unchanged (3.676, 4.692).
    - Arm-1 placebo range now `full_path`'s (−39.5 to +45.5); every arm-1 index row inside. Japan rule not triggered.
  - **On `blocks3`** (`run_robustness.R gfcf_total:blocks3`; `Output/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/`; 2026-10-14):
    - `donors_stan76_on_blocks3` 3.632, −6.97% (Synth's search alone 3.708, −10.04%), now the same fit as on `full_path`;
    - `timing_1990_on_blocks3` 4.445, −3.90% (unchanged; the restarts find nothing better, so the caveat of 2026-10-06 stays: clearly worse than on `full_path`, 3.296);
    - `backdate_on_blocks3` 1.902, −14.73%; `spill_trade_on_blocks3` 5.329, −1.51%; `rate_on_blocks3` 0.844 pp, −3.59%;
    - every index row lies inside `blocks3`'s placebo range (−39.2 to +48.1). Japan rule not triggered.
- **Not rerun, because their inputs did not change (checked 2026-10-21):**
  - `41_` (CWZ) fits only `full_path`, whose fits are byte-identical.
  - `43_` uses arm 2's selected `full_path`, which is unchanged.
  - `45_` covers only the multiple-outcome runs.
  - Data preparation (`10_`–`18_`) is unaffected; no data, covariate, donor, period or tolerance changed.
  - All 32 run logs of 2026-10-12 to 2026-10-17 end with exit 0. The failed or interrupted attempts were rerun.
- **Run notes:**
  - The `blocks3`, `spill_trade_on_blocks3` and the first `rate_on_blocks3` runs ran with the code before the restarts were wrapped in `tryCatch()` (2026-10-12; a failing restart is now skipped). They completed, so no restart failed, and their numbers equal the current code's; only their `v_multistart.csv` lacks the column `error`. `rate_on_blocks3` was rerun with the current code.
  - Donor orders 1–2 of `38_` failed under the old code (an AUT placebo restart raised the error) and were rerun.
    - *Correction 2026-10-15/17 (diagnosed by a scratch reproduction, `debug_order1.R` / `check_aut_fix.R`):* the failure did not come from a restart. It came from the final fit's consistency check (Synth's loss for the best V must equal the search value), which raised an error for the AUT placebo of order 1. With the fallback of 2026-10-14 that placebo keeps Synth's own solution (3.60027). Order 2 succeeded on rerun. The 2026-10-12 tryCatch around the restarts is a precaution. No failed restart appears in any saved trace (`v_multistart.csv` with an `error` column: `rate_on_blocks1`, `rate_on_blocks2`, `rate_on_blocks3`, all 0).
  - The "Error in solve.default(AP, …): system is computationally singular" lines in the logs are messages that optimx prints from its own `try()`; they are not failures.
  - `47_` and `run_robustness.R` stopped once (correctly, before writing) because they ran before the new `blocks3` fit existed; rerun afterwards.

**Fixes after the static code review (2026-10-21; user: "Implement the changes in your proposal").** An external static review of the active code (recorded in `../project_context.md`, 2026-10-21) was verified against the code. These fixes were made; none changes a reported result.
- **`47_`:** stops for any design other than Synth. Multiple-outcome designs also carry series in other columns (`total_gfcf`, `real_gdp_index`) that the script would leave in levels but convert back as if logged. It no longer loads `21_`, and its weight helper is renamed `weight_list()`, so it no longer shadows `35_`'s `top_weights()`.
- **`38_`:** collects every outcome and writes each summary table once. Until then a design with several outcomes kept only the last outcome's summary. The files now have one row per outcome and order.
- **`01_` `run_targets()`:** the base of `<arm>:<variant>_on_<candidate>` is validated only by `variant_specification()`, against the candidates of the variant's outcome measure. The earlier check against the index candidates rejected `new_assets_branch:rate_on_blocks2`.
- **`00_` `input_manifest()`:** also fingerprints the prepared files (§8).
- **Not changed (decided):**
  - the `38_` cache still ignores code and package versions (user decision 2026-10-07);
  - the multiple-outcome weights are still refitted per reported outcome (identical results, only time);
  - `01_` is not slimmed.
- **Verification (all exit 0; evidence in `Archive/code_review_2026-10-21/`):**
  - the four files parse;
  - `new_assets_branch:rate_on_blocks2` is accepted, an invalid base is still rejected;
  - the manifest lists the 11 prepared files;
  - `47_` rejects `mo_concat`;
  - `47_` with its defaults reproduces `log_index_check.{csv,tex}` byte for byte;
  - `38_ gfcf_total:blocks3` reused all ten cached orders and wrote byte-identical summary tables;
  - only `input_manifest.csv` (+11 rows) and `session_info.txt` changed in those two folders.
- **Training-fit reliability (review finding 1; scratch check `nested_warmstart_check.R`):** the reliability step checks the refit, not the training fits that decide the ranking. Arm-1 `blocks2` trains worse than the nested `blocks1` (3.349 vs 2.512), a search failure.

  | `blocks2` training fit computed as… | training RMSPE | validation RMSPE |
  |---|---|---|
  | in the selection (Synth + restarts) | 3.349 | 27.62 |
  | warm start from `blocks1`'s V, zero on the extra block | 2.512 | 19.74 |
  | warm start refined with optimx "All" and 2 × 8 restarts | 2.512 | 19.74 |
  | Synth's genoud | 2.512 | 19.74 |

  Correctly computed, `blocks2` equals `blocks1` (2.512 / 19.74 with restarts and with genoud). It stays far above the tie threshold (14.343 × 1.01 = 14.49), so the selection is unchanged and the pipeline was not changed. `blocks2`'s row in `selection_table.csv` stems from the failed search. The tie of `full_path` and `blocks3` cannot be affected: `blocks3`'s training fit equals the full-path optimum (1.848), which no candidate can beat in training.


**Switch to the log index (2026-10-24/25; user decision; design §1 "Log index", §2.3 step 4).**
- **Implementation:** `01_` `index_scale = "log"` (one setting; `"level"` restores the index in levels), `00_` `log_index()` / `index_from_log()`, `13_` `scale_index()` on `investment_index`, `real_gdp_index` and `total_gfcf`, new panels `*_logindex_1976-1978*.rds` (SOURCES.md), `relative_gap_percent()` at every relative-gap site (`20_`, `21_`, `30_`, `35_`, `37_`, `38_`, `42_`, `43_`, `46_`), unit labels via `gap_unit()` / `index_unit()` (also `run_robustness.R`'s placebo-range rows and the `46_` captions), concept drift on both index scales (`14_`), Born-style aggregation in `43_`. `47_log_index_check.R` moved to `Archive/level_index_2026-10-24/` with a snapshot of the level code, outputs and panels.
- **Verification before the reruns:** with `index_scale = "level"` the changed code reproduces the stored `full_path` fits and relative gaps of both arms exactly and the common-weights results to 1e-13 (scratch, session scratchpad). The log panels equal 100 × ln(level panel / 100) exactly; keys, units, years and all other columns are identical; the rate panels' data are unchanged.
- **Runs (all exit 0; 2026-10-24 to 2026-10-25, with pauses while the computer slept):** `13_`; `35_` (and with `SCM_COVARIATES=adh`); `run_headline.R selected spill_trade`, `gfcf_total:blocks3`, `gfcf_total:spill_trade_on_blocks3`, the six arm-2 multiple-outcome runs; `30_` for all of them; `36_` (selected, `gfcf_total:blocks3`); `37_`, `39_`, `41_`, `42_`, `43_`, `44_`, `45_`, `14_`; `run_robustness.R` (default and `gfcf_total:blocks3`); `46_`; `38_` for `gfcf_total:blocks3` (10 orders in 5 parallel processes). Not rerun because their inputs are unchanged: the rate runs (`rate`, `rate_on_*`, `selected_rate`, the rate selection; their panels' data are identical and the index selection, which `rate` builds on, is unchanged).
- **Selection unchanged:** arm 1 `full_path` (tie with `blocks3`, validation 11.595 log points for both; genoud failed numerically for `blocks3`, as on 2026-10-09, so the reliability step could not exclude it); arm 2 `full_path` (runner-up `blocks1`). The ADH covariate set selects the same. **Holdout fit 1984–1988 on a common scale** (log fits back-transformed to index points): arm 1 14.34 → 13.53 (−5.7%), arm 2 total 11.78 → 11.18 (−5.1%); every candidate predicts the held-out years better than on the level scale (blocks1 −2.1%, blocks2 −30% because its level fit sat at a poor local optimum).
- **Headlines (mean gap 1989–2002, % of synthetic; level → log; permutation rank / p):**
  - Arm 1 `full_path`: −4.23 → −4.39%; rank 10 → 7 of 17, p 0.588 → 0.412. Weights GRC .31, CHE .29, ITA .21, NLD .19 (level GRC .36, CHE .24, ITA .23, NLD .17). Pre-RMSPE 3.03 log points (3.14 index points after back-transformation; level 3.33).
  - Arm 1 `blocks3` (complement): −2.12 → −4.40%; rank 12 → 10 (p 0.706 → 0.588). Weights CHE .45, GRC .32, BEL .22, NOR .01, near the second local optimum of the level scale (2026-10-17). MSCMT: no better V (3.3120 vs 3.3107), no flag. Placebo engine check: package rank 10 (p 0.588), own route rank 11 (p 0.647); on the level scale both routes gave 12. Synth 1.2-0 band: q 6.47, 8 of 14 post years outside (level 6 of 14). `blocks1`/`blocks2` refits now reach about the same fit (3.31; −4.40% / −4.37%), so the arm-1 designs agree at about −4.4%.
  - Arm 2 `full_path`: total −3.32 → −3.18% (rank 8 → 6 of 9); agriculture −17.59 → −17.86% (rank 1, p 0.111); producing industry −16.23 → −16.23% (rank 1, p 0.111); services +2.63 → +2.39% (rank 8 → 6).
  - `spill_trade`: arm 1 −2.20 → −3.65%; arm 2 total +0.99 → −0.24%. `spill_trade_on_blocks3`: −1.51 → −0.63% (rank 11 of 13 both).
  - Multiple-outcome estimators (arm 2): totals less negative (`mo_concat` −12.27 → −10.68%, `mo_avg` −20.06 → −15.30%, `mo_combined` −14.78 → −12.31%; with GDP −12.73 to −17.09%), services less negative (e.g. `mo_concat` −11.95 → −8.33%); producing industry unchanged at −17 to −23% (rank 1 in every run). The 2026-10-08 reading (robust producing-industry decline; estimator-dependent total and services sign) still holds, with a smaller disagreement.
- **Robustness table (120 rows):** Japan rule not triggered. Rows outside the headline's placebo range: 13 of 98 (level 21 of 98); 10 flags changed, 9 of them from outside to inside (mostly multiple-outcome services rows), one from inside to outside (`mo_combined_plus_gdp` producing industry). Headline placebo ranges (log points): arm 1 −33.0 to 25.6.
- **Conformal inference:** Synth 1.2-0 band (90%): arm 1 `full_path` 9 of 14 post years outside (unchanged), arm-2 total 5 of 14 (level 6). CWZ joint moving-block p: arm 1 0.152 → 0.242; arm-2 total 0.074 → 0.037 (the smallest attainable value, 1/27); median per-year interval width arm 1 36.6 → 24.3, arm-2 total 71.7 → 49.0 (log points vs index points). No interval reaches the grid limits.
- **Common weights (Born et al. exactly; `43_`):** components-based total −3.77% (level, additive aggregation: −5.19%; the 2026-10-06 Born-style scratch on the level index: −4.63%); direct headline total −3.18%. Contributions to the components gap (log points): producing industry −6.75, services +2.11, agriculture −0.25; sum −4.89 against the components gap −4.01, i.e. `aggregation_residual` +0.88 log points (about a fifth of the gap: the log-linear aggregation of West10's own branches drifts away from its total as the branch shares change).
- **Concept drift (`14_`):** shift of the mean new-assets-minus-GFCF difference after 1989: +0.65 log points; share of the arm-2 total effect −0.19 (level −0.19).
- **Donor-order check of `blocks3` (`38_`; 10 orders in 5 parallel processes, about 150 min per order; summary rewritten 2026-10-25, exit 0):** pre-RMSPE 3.3107–3.3120 in every order, mean post gap −4.39% to −4.62%, weight shift against the canonical order at most 0.008, West10's rank 10–11 of 17 (p 0.588–0.647). On the level scale the orders spread over 3.52–4.32 and −1.9% to −5.8% (two local optima, 2026-10-17): on the log scale the order dependence of the V search has practically disappeared.

**Hand-in fixes and placebo inference for the 1970 design (2026-10-25; user request: "fix 1., 2., and 4. now please. Issue number 3 should be fixed when we build script 40 in the next step").**

- **(4) Placebo inference for `mo_concat_1970` and `mo_avg_1970`.** Both are main-section variants and were fit-only until now. They now have `checks = "full"` (`01_`) and were run with `run_headline.R` and `30_` (exit 0).
  - Design: STAN-7 donors (AUT has no STAN data for 1970–1975), pre-period 1970–1988, 8 units, so the smallest attainable p is 1/8 = 0.125.
  - Their main fits equal the existing robustness-table rows exactly (difference 0).
  - Results (log index; mean gap 1989–2002 in % of synthetic; rank of 8, p):

    | Series | `mo_concat_1970` | `mo_avg_1970` |
    |---|---|---|
    | Total new fixed assets (not fitted) | −17.74%, 2 (0.250) | −21.33%, 2 (0.250) |
    | Agriculture | −21.62%, 3 (0.375) | −21.17%, 3 (0.375) |
    | Producing industry | −24.71%, 1 (0.125) | −23.39%, 1 (0.125) |
    | Services | −15.80%, 3 (0.375) | −21.04%, 2 (0.250) |
    | Total GFCF (reported, not fitted) | −18.32%, 2 (0.250) | −21.87%, 2 (0.250) |

  - Leave-one-out (donors above the 1% weight rule; `mo_concat_1970` 5 runs, `mo_avg_1970` 3):
    - producing industry −32.97% to −23.05% and −34.06% to −22.55%;
    - total −20.10% to −16.35% and −21.39% to −17.40%;
    - agriculture −24.97% to −8.57% and −25.58% to −6.64% (smallest without NLD).
  - Weights are dominated by NLD (0.58 and 0.67).
  - Producing industry again ranks first, now at the 1/8 floor.
- **(2) Readable placebo figures (`30_`).**
  - Titles are built from the specification (line 1: arm and series; line 2: estimator, design, donors, pre-period) instead of code ids. The axis reads "Gap (log points)" and the ratio axis "Ratio of post- to pre-treatment RMSPE". The design line of the ratio chart wraps at "; " where it is too wide. Figure sizes are 6 × 5.5 and 11 × 5.2 in.
  - Rerun for all 19 runs with placebo outputs (exit 0). Their `permutation_test.csv` and `permutation_ratios.csv` are byte-identical to the previous files, except four files of the rate runs (`gfcf_total/rate`, `rate_on_blocks3`, `new_assets_branch/rate_on_blocks1`). There, `mean_post_gap_pct_of_synthetic` differs by at most 1e-13: those files were last written before the log-index refactor changed the order of operations in `relative_gap_percent()`.
- **(1) Table note (`46_`).** The shared note of the six arm-2 tables now states the log scale ("real volume indices (1976–1978 = 100) in logs, 100 ln(index/100), gaps in log points", following `index_scale`). "Direct weights in levels" now reads "direct weights, not de-meaned", because on the log scale "levels" read as the level index. Rerun exit 0: every CSV is byte-identical, and in each `.tex` file only the note line changed.
- **`run_robustness.R` rerun (default; exit 0; 2026-10-25 19:37 to 2026-10-26 03:48 wall time, mostly the multiple-start V searches of the `blocks` candidates).**
  - `check_against_full_run()` passed for the two 1970 variants, which are now `full`.
  - `robustness_paths.csv` and `robustness_weights.csv` are byte-identical.
  - `robustness_table.csv` differs only in the `checks` column of the ten rows of `mo_concat_1970` and `mo_avg_1970` (`fit_only` → `full`).
  - The `blocks3` robustness folder (`Output/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/`) was not rerun. Its `checks` column still says `fit_only` for these rows, which is metadata only.
    - *Fixed 2026-10-29 (user request):* `Rscript SCM_Main/run_robustness.R gfcf_total:blocks3 only=mo_concat_1970,mo_avg_1970` (exit 0; `check_against_full_run()` passed for both variants). Against copies taken beforehand, the ten rows differ only in `checks` (`fit_only` → `full`) and now equal the default table's rows; every other row of `robustness_table.csv` and all of `robustness_weights.csv` and `robustness_paths.csv` are byte-identical. `session_info.txt` was rewritten as the run record.
- **Not changed:** the in-time placebo paths (`run = "in_time"` in `paths.csv`) are still not shown in any figure or table. This is to be done in `40_` (user decision). No selection or holdout script was rerun, so the 1984–1988 holdout fit is unchanged. *Done 2026-10-26: see "Thesis outputs (`40_`)" below.*

### Thesis outputs (`40_`) (2026-10-26)

*User request:* "build 40_outputs.R with the full ADH 2010/2015 set for both headlines plus the extensions and the simple conformal table; we decide placement while writing", with the deviations agreed on 2026-10-26 (no regression weights, no sparse synthetic controls). Plots "with ggplot2 ... no other packages ... minimalistic, with a sparse use of color", one style for every figure.

- **Script:** `R/40_outputs.R`. It reads saved outputs only and estimates nothing. Run it last, after `46_`: `Rscript SCM_Main/R/40_outputs.R` (about 20 seconds). It writes `Output/thesis/` (with `SCM_COVARIATES=adh`, `Output/covariates_adh/thesis/`).
- **Contents (19 figures, 14 tables; ids in `catalogue.csv`):**
  - ADH set for both headlines (`_a1` arm 1, `_a2` arm 2): `fig_trends` (West10 and the unweighted donor mean, ADH 2015 Fig. 1, as in ADH's `rep_updated.r`), `fig_path`, `fig_gap`, `fig_placebo_gaps` (all units and pre-MSPE ≤ 5 × West10's, ADH 2010 Figs. 4 and 6), `fig_ratios` (ADH 2015 Fig. 5), `fig_in_time` (ADH 2015 Fig. 4), `fig_loo` (ADH 2015 Fig. 6); `tab_weights` (both arms in one table), `tab_balance_a1`, `tab_balance_a2`.
  - Extensions: `tab_selection`; `tab_arm2_estimators` (headline and the three branch-only MO estimators) and `tab_arm2_estimators_all` (also `_plus_gdp` and the 1970 design); `tab_arm2_fit`, `tab_arm2_loo`, `tab_arm2_spill` (the `46_` tables restyled, in log points, with the 1970 design added); `tab_robustness_a1`, `tab_robustness_a2`, `tab_robustness_all` (complete `longtabs` with caption and note); `tab_conformal` (user decision 2026-10-26: appendix only, `full_path` of both arms); `tab_blocks3`; `fig_rate_a1` (rate on its own selection, 2 blocks); `fig_concept_drift` (log index and rate, from the treated series of the estimations); `fig_seam_overlay`, `fig_seam_shifts`; `fig_common_weights`.
- **Style:** ggplot2 only (4.0.3, already in `renv.lock` as an import of augsynth; now declared in `00_setup.R` `optional_packages` and `_dependencies.R`). Figures are 14.5 cm wide, the template's text width, so they are included at natural size. They use a Times-like serif at 8–9 pt (the Bonn thesis guidelines of 2026-07-23 set 10 pt captions and 9 pt notes and no rules for graphs). Colours: black and greys; one muted accent (`#9B3D2E`) marks synthetic controls only. True minus signs on axes. PDF via `cairo_pdf` (fonts embedded, checked with `pdffonts`) and PNG at 300 dpi. The treatment line is dotted at 1988.5, as in `30_`.
- **Tables:** bodies of the template's tabularray `booktabs` environment (`Thesis/thesis_preamble.tex`), so rules and width follow the template; caption and `tablenotes` go into `main.tex`. Suggested captions and notes are in `catalogue.csv`. Mean gaps are given over 1989–2002 in log points everywhere (rate: percentage points of GDP). Note: `46_`'s header still says the template loads no booktabs; it now does (tabularray with the booktabs library).
- **Checks in the script (all pass):** weights convex and reproducing the synthetic path from the donors' own series (1e-6); gap = treated − synthetic; `fit.csv` and `robustness_table.csv` reproduced; permutation ratios, ranks and p-values recomputed with `30_`'s functions; leave-one-out donors = donors with weight > 1%; in-time years and periods; the concept-drift series reproduce `seam_concept_drift.csv`; the common-weights direct total equals the arm-2 headline; the arm-2 holdout equals `46_`'s `holdout.csv`.
- **Preview:** `catalogue.tex` loads the thesis preamble and shows every item with its suggested caption, note and proposed place. Compile it from `Output/thesis/` with `latexmk -pdf catalogue.tex`. `catalogue.pdf` (37 pages) was compiled on 2026-10-26: no errors, no overfull boxes. Including an item in `Thesis/main.tex`: `\includegraphics{../SCM_Main/Output/thesis/figures/fig_path_a1.pdf}`, `\input{../SCM_Main/Output/thesis/tables/tab_weights.tex}`.
- **Reproducibility:** two consecutive runs gave byte-identical tables, catalogue and PNGs (the PDFs differ only in their creation time).
- **Observed in the outputs (no new estimation):** arm-1 leave-one-out spans −20.21 (without Greece) to −3.92 (without the Netherlands) against the headline's −4.88, consistent with the Greece dependence recorded in §2.0. The in-time placebos show the pre-1989 divergence recorded in the context file on 2026-10-26.
- **Multiple-outcome additions (later on 2026-10-26; user: "Implement 1. to 4. please. The tiny negative values should simply be viewed as 0 (~ rounding errors)"):** now 28 figures and 15 tables.
  1. `fig_arm2_estimators_gaps`: gaps of the headline and the three branch-only MO designs, by series (main-text candidate). `fig_arm2_estimators_gaps_all`: all eight designs, one column per group (branches; + real GDP; 1970–1988 without AUT), headline repeated in each column.
  2. The ADH set without trends for `mo_concat` (`fig_path_a2_mo`, `fig_gap_a2_mo`, `fig_placebo_gaps_a2_mo`, `fig_ratios_a2_mo`, `fig_in_time_a2_mo`, `fig_loo_a2_mo`). It was chosen for the best arm-2 holdout (total 8.74 vs 9.68 for the headline; branches pooled 11.27 vs 11.51) and as Sun et al.'s and Tian et al.'s main form.
  3. `tab_weights_mo`: weights of the eight MO designs, estimators as rows and donors as columns.
  4. `fig_mo_singular_values`: Sun et al.'s (2025, §4.5) low-rank diagnostic from `45_` for the three concatenated designs. For the two branch-only designs it is recomputed from the saved paths and matches to 1e-6 (real GDP is not in `paths.csv`).
  - **Checks:** all eight MO runs are loaded with the same checks as the headlines, with two adaptations. (a) The synthetic path is checked in its de-meaned form, Y0 w plus the pre-period mean gap. (b) Weights must be identical across series. Solver weights of order −1e-9 are set to zero (user decision); a weight below −1e-6 stops the script. Figures show the four arm-2 series; total GFCF stays in the tables.
  - **Validation:** all checks pass; two runs gave byte-identical tables, catalogue and PNGs; `catalogue.pdf` (47 pages) compiled without errors, overfull boxes or undefined references; fonts embedded.
- **Changes of 2026-10-27 (user requests 1–4):** now 34 figures and 17 tables.
  1. *Trends merged into the path figures:* `fig_path_a1`/`_a2` show West10, synthetic West10 and the unweighted donor mean (ADH 2015 Figs. 1 and 2 in one figure). `fig_trends_*` is no longer written; the four old files were deleted on 2026-10-28 (user confirmation). Alternative designs (`_a2_mo`, `_a1_blocks3`) show the headline's synthetic control as a thin grey reference line instead.
  2. *Balance tables with the fitted outcome:* the covariate block is followed by an outcome block. Arm 1: means of the log GFCF index over 1970–1974, 1975–1979, 1980–1984, 1985–1988, and the pre-treatment RMSPE against West10. Arm 2: the RMSPE of each series. The ADH territory sentence was removed from the notes (user).
     - *Verified by an independent recomputation from the prepared panel:* the covariate values are exact. The population-weighted donor average is closer to West10 than synthetic West10 on 6 of 8 covariates, because the full-path weights are chosen on the outcome path alone (Kaul et al. 2022).
     - The outcome fit is the reverse: pre-treatment RMSPE 3.03 log points for synthetic West10 against 11.83 for the population-weighted donor average (8.05 unweighted, the grey line of `fig_path_a1`). The donor average grows from −10.3 (1970–1974) to 26.2 (1985–1988) against West10's 2.7 and 7.7.
  3. *3-block design (`blocks3`) in the appendix:* the ADH set `fig_*_a1_blocks3`, `tab_weights_a1_blocks3` (next to the headline) and `tab_balance_a1_blocks3` (with the V weights: GDP per capita 0.169, trade 0.012, outcome block 1984–1988 0.818, the rest below 0.001). Loaded with the same checks as the headline.
  4. *In-time placebos ("backdating") of the MO designs:* `fig_in_time_mo` (West10 and synthetic, series × the three branch-only designs) and `fig_in_time_mo_gaps_all` (gaps of all eight designs; placebo date 1983, 1980 for the 1970 designs). `blocks3`: `fig_in_time_a1_blocks3`.
     - *Two exercises exist.* (a) The in-time placebo (ADH 2015 Fig. 4: fit to 1979/1982, placebo date 1980/1983, paths to 1988) is plotted for every run with full checks. (b) The backdated treatment date of Abadie (2021) (`backdate`: treatment 1983/1986, estimated through 2002) is a fit-only robustness variant for `full_path` (both arms) and `blocks3` (`backdate_on_blocks3`, `Output/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/`). It appears only as robustness-table rows; there is no MO backdate fit.
  - **Validation:** all checks pass; two runs byte-identical; `catalogue.pdf` 55 pages, 0 errors, 0 overfull boxes, 0 undefined references, fonts embedded.
- **Change of 2026-10-31 (user: "Yes, implement", after scratch comparisons of the Born et al. 2019 scaling):** the right panel (arm 2: right column) of `fig_placebo_gaps_a1`, `_a2`, `_a2_mo` and `_a1_blocks3` no longer shows the units with a pre-period MSPE ≤ 5 × West10's. It shows **all units, each gap divided by the unit's own pre-period RMSPE, without centring**; the left panel keeps the gaps in log points. Panels now have their own y scales and carry the units in their titles; the unit count is printed in the left panel.
  - *Why:* the 5× filter is relative to West10's fit and empties the panel where West10 fits best (arm-2 producing industry: 2 of 9 units); the threshold is arbitrary (ADH 2010 show 20×, 5× and 2×). Scaling keeps every unit and stops poorly fitted donors from dominating.
  - *Deviation from Born et al. (2019, Fig. 3):* they divide by the pre-period **standard deviation** of the gap and centre each gap on its mean in the last pre-treatment year (2015). Here the RMSPE is used without centring: the root mean square of each scaled line over 1989–2002 then equals the unit's post/pre RMSPE ratio, the permutation test's statistic; with annual data the centring would rest on the single year 1988. SD and RMSPE differ only for units with a pre-period mean gap (West10 arm 1: mean 0.22, SD 3.10, RMSPE 3.03; arm-2 producing industry AUS: mean 14.78, SD 13.90, RMSPE 19.92).
  - *Check added to `fig_placebo_gaps()`:* for every unit and series, the scaling RMSPE equals `rmspe_pre` and the post-period root mean square of the scaled line equals `post_pre_ratio` in the saved `permutation_ratios.csv` (106 unit-series: arm 1 17, arm 2 36, `mo_concat` 36, `blocks3` 17). The suggested notes in `catalogue.csv` describe the scaling. The unused constants `times` and `leq` were removed.
  - **Validation:** `Rscript SCM_Main/R/40_outputs.R` (35 figures, 22 tables), all checks pass. Only the four `fig_placebo_gaps_*` PNGs, `catalogue.csv`/`.tex` (four notes) and `session_info.txt` changed; no table changed; the other PDFs differ by their creation date only. A second run reproduced all 81 PNG, table and catalogue files byte for byte. `catalogue.pdf` recompiled (build files outside the repository): 61 pages, 0 errors, 0 overfull boxes, 0 undefined references, fonts embedded.
- **Change of 2026-11-01 (user: "Yes, add a figure", for the spillover check):** new `fig_spill_a1` and `fig_spill_a2` (proposed place: appendix). Each is `fig_path()` for `spill_trade` (trade-exposed donors excluded, §4 "Spillovers") with the headline's synthetic control as the thin grey reference line, as in the other alternative-design path figures. Now 37 figures, 22 tables.
  - `spill_trade` is loaded with `load_run()`, so it gets the same checks as the headlines (saved specification, weights reproducing the path, leave-one-out donors, permutation ratios recomputed). The new `spill_note()` writes the catalogue note. It takes the dropped donors from the saved runs and checks them against the specification's `excluded_donors` and its base (`full_path`). It also states the pre-RMSPE and mean gap of each series next to the headline's.
  - **Validation:** `Rscript SCM_Main/R/40_outputs.R`, exit 0, all checks pass. Compared with the outputs before the change, only `fig_spill_a1`/`_a2` (new), `catalogue.csv`/`.tex` (two new rows) and `session_info.txt` changed; every table and existing PNG is byte-identical, and the existing PDFs differ by their creation date only. Two complete runs gave byte-identical non-PDF files (84). Two other runs stopped with a cairo "error while writing to output stream" on an existing PDF (`fig_loo_a1_blocks3.pdf` once, a different figure once). The files were writable afterwards and a rerun passed, so this was most likely a transient file lock, not the code. `catalogue.pdf` recompiled (build files outside the repository): 63 pages, 0 errors, 0 overfull boxes, 0 undefined references, fonts embedded.
  - **Observed [verified; `Output/gfcf_total/{full_path,spill_trade}/paths.csv`]:** the arm-1 `spill_trade` synthetic control follows the headline's closely from about 1975. Its higher pre-RMSPE (5.42 vs 3.03) comes from 1970–1973 (RMSPE 11.21 vs 4.77); over 1974–1988 it fits slightly better (1.93 vs 2.36).

### Backdating (`48_`) (2026-10-28)

*User decisions:* one figure that combines the in-time placebo and the holdout replaces both the in-time placebo figures and the unplotted backdating. It shows West10, the synthetic control fitted up to the placebo date and carried through 2002, and, in light red, the same design's synthetic control fitted on the full pre-period. Grey lines mark the placebo date and 1989. The donor weights of the backdated fits are also reported. The placebo date is 1985 ("This allows for the same pre-treatment period as ADH allowed in their in-time placebo").

- **Date:** `backdate_years` in `01_specifications.R` is 1985 for both start years (until then 1983 / 1986). Fit 1970–1984 (arm 1, the 1970 MO designs) or 1976–1984 (arm 2).
- **Robustness rows:** `run_robustness.R` gained a targeted mode, `only=<variant>`. It refits only the named variants and replaces their rows (and any `_without_shock` / `_genoud` rows) in the existing outputs of the same folder, keeping every other row as read.
  - Run with `only=backdate` in `Output/summary/` and with `gfcf_total:blocks3 only=backdate` in the 3-block folder. Every non-backdate line of the three CSV files stayed byte-identical (checked against copies taken beforehand).
  - A first targeted run wrote the NA `base` column back as quoted empty strings; fixed in the script, rerun, then identical.
- **New `R/48_backdate.R`:** backdated fits (35_ `training_specification()` with the cutoff `backdate_year()`) for arm-1 `full_path` and `blocks3`, arm-2 `full_path` and the eight MO designs. Writes `Output/diagnostics/backdate/{backdate_fits,backdate_weights,backdate_paths}.csv` and a run record.
  - The specifications equal the registry's `backdate` variant (checked field by field for `full_path`, both arms, and `blocks3`).
  - The `full_path`/`blocks3` fits must reproduce the refreshed robustness rows: pre-RMSPE, mean gap 1989–2002 and weights.
- **`40_`:** `fig_in_time_*` replaced by `fig_backdate_{a1,a2,a2_mo,a1_blocks3}` and `fig_backdate_mo`, `_mo_gdp`, `_mo_1970` (series × design per MO group). New tables: `tab_weights_backdate_{a1,a2,mo}` and `tab_backdate`, `tab_backdate_mo` (fit, placebo-window gap, gap 1989–2002 of both fits, distance between the two synthetic controls).
  - `40_` stops if the robustness table's backdate rows do not use the current backdate year, or if 48_'s outputs do not match the loaded runs.
  - The in-time placebo runs (1980 / 1983) stay in `paths.csv`. They are still used by the conformal diagnostics (`39_`, `41_`) but are no longer plotted.
- **First results [verified] (log points; mean gaps West10 − synthetic):**
  - Arm 1 headline: pre-RMSPE 1.96 (1970–1984); gap 1985–1988 −10.65; 1989–2002 −15.99 against −4.88 for the full fit. Weights NLD 0.358, CHE 0.272, AUS 0.195, GRC 0.176 (full fit: GRC 0.310, CHE 0.288, ITA 0.213, NLD 0.190).
  - Arm 1 `blocks3`: 1989–2002 −22.94 (full −4.76).
  - Arm 2 headline, 1989–2002, backdated vs full: total −12.70 / −3.40, agriculture −25.45 / −20.81, producing industry −28.18 / −18.91, services −6.96 / +2.24.
  - Arm-2 placebo window 1985–1988: total −7.0, agriculture −13.1, producing industry −1.4, services −8.8. MO designs: similar placebo-window gaps, but distance to their own full fit after 1989 only 1.2–5.9 log points (agriculture 10.8–22.3).
  - **Validation:** 48_ exit 0 (all checks, incl. the robustness cross-check); `40_` 35 figures, 22 tables, two runs byte-identical; `catalogue.pdf` 61 pages, 0 errors, 0 overfull boxes, 0 undefined references, fonts embedded. The 12 obsolete `fig_in_time_*` files were deleted on 2026-10-28 (user confirmation).
  - Reading and open questions: `../thesis_writing_notes.md` A5, "Backdating figure".
- **Later on 2026-10-28 (user decisions): placebo date 1984; dashed-for-SC line rule.**
  - `backdate_years` is 1984. Fit 1970–1983 / 1976–1983: the training windows of the estimator selection's holdout, which the arm-1 backdated fit reproduces exactly (RMSPE 1.8009, 1984–1988 gap −10.98).
  - Targeted refresh in both robustness folders (non-backdate lines byte-identical); `48_` and `40_` rerun; `catalogue.pdf` 61 pages, clean.
  - Line rule in `40_`: synthetic-control paths dashed (incl. the full-fit SC of the backdating figures, the headline reference, leave-one-out); other lines solid; the gap-comparison figures keep line types per estimator.
  - Results at 1984 (placebo window 1984–1988 / 1989–2002 backdated vs full fit):
    - arm 1 −11.0 / −18.2 vs −4.9;
    - arm 2 total −9.5 / −16.0 vs −3.4, agriculture −12.1 / −24.3 vs −20.8, producing industry −5.4 / −33.2 vs −18.9, services −13.3 / −15.1 vs +2.2.
  - Greece's arm-1 weight is 0.137 when fitted to 1983 (0.310 to 1988).
  - Findings and assessment: `../thesis_writing_notes.md` A5, "Update 2026-10-28: placebo date moved to 1984; findings". The 12 obsolete `fig_in_time_*` files were deleted on 2026-10-28 (user confirmation).

### Reading of the producing-industry result (assessed 2026-10-30; documented 2026-10-31)

*User question: "Would you say that the effect of reunification on investment in the producing sector is a material causal result?" Read-only assessment of the saved outputs; no estimation or output changed.*

- **Assessment (assistant; not a user decision):** material, and the only result in SCM_Main that is robust in sign and in its standing among the series; causal only in a qualified form, not a precise or conventionally significant point estimate.
- **Supporting numbers [verified; log points, West10 − synthetic]:**
  - Headline 1989–2002 −18.9 (−16.2%); 1995–2002 −30.8 (−26.4%). The gap is positive in 1990–1991 and opens in 1993.
  - All 22 index-scale robustness rows are negative: −17.2 to −33.2 (−14.5% to −27.6%).
  - Without weights, West10 is the only one of nine units whose 1995–2002 mean is below its 1986–1988 mean (−6.1; donors +0.9 to +49.4).
- **Limits:**
  - p = 1/9 is the floor, and three branches are tested.
  - Rank 1 comes from West10's pre-fit; by gap size alone West10 ranks 4th of 9.
  - The size depends on the fit window.
  - The onset coincides with the 1992–93 ERM crisis. The synthetic control is 70% Italy, so donor devaluations may inflate the gap (historical facts to verify).
  - Reunification cannot be separated from the opening of Central and Eastern Europe.
- **Wording and details:** `../thesis_writing_notes.md` A5, "Is the producing-industry decline a material causal result?"; record in `../project_context.md`, entry of 2026-10-30.

### Vintage check (`49_`) (2026-11-04)

*User request: "Add the vintage check to the pipeline", after the read-only scratch check of 2026-11-03 (`../project_context.md`, entry of 2026-11-03), which this script replaces.*

- **Question:** whether the estimates depend on the vintage of the treated series. StaLa (the headline) and VGRdL Revision 2005 agree at current prices until 2000 (§6, "Post-1991 vintage divergence") but measure volumes differently: fixed 1995 prices against chain-linked volumes (previous-year prices), each with the price indices of its revision.
- **Script:** `R/49_vintage_check.R`, about 20 seconds. It reads the raw VGRdL, StaLa and OECD files and the saved `full_path` runs and writes `Output/diagnostics/vintage/`: `vintage_series`, `_fits`, `_weights`, `_paths`, `_ratios`, `_loo`, `_oecd_series`, `_oecd_comparison`, `_checks` (all `.csv`) and the run record. Run after `run_headline.R`, `30_inference.R` and `48_`.
- **Revision-2005 West10 series:** real new fixed assets, total and three branches. 1970–1991: the ten Länder of r3b1 16.k (volume index, 1991 = 100) chained with previous-year nominal weights (r3b1 15.k). From 1992: the growth of the published "alte Bundesländer ohne Berlin" index (r1b3 6.k). Arm 1: Revision 2005 has no West10 GFCF before 1991, so StaLa GFCF is moved to the Revision-2005 path of new fixed assets (× the Revision-2005 / StaLa ratio of real new fixed assets, 1991 = 1).
- **Design:** each arm's `full_path` headline on the current panel and on the same panel with only West10's outcome replaced (log index, own 1976–1978 mean); donors, covariates, windows and estimator unchanged. Per fit: package placebos with West10 among the placebo donors (rank of the post/pre RMSPE ratio), the selection holdout (35_ `training_specification()`: fit to 1983, RMSPE 1984–1988) and leave-one-out over the donors above 1% weight.
- **Checks (all pass; `vintage_checks.csv`):**
  - the chaining reproduces the published former-territory index (max 2.3e-5 pp) and West10 index (max 5e-11 pp);
  - the StaLa levels read from the raw files rebuild both panels' West10 log index exactly, and the substituted panel differs only in West10's outcome;
  - the StaLa refit reproduces `fit.csv`, `weights.csv`, `permutation_ratios.csv` (ratios and ranks), the leave-one-out runs of `paths.csv` and `backdate_fits.csv` within 5e-15 (relative);
  - two runs gave byte-identical outputs (apart from the run time in `session_info.txt`).
- **Results [verified] (log points; StaLa → Revision 2005):**

  | Series | Mean gap 1989–2002 | Rank | Pre-RMSPE | Holdout validation RMSPE |
  |---|---|---|---|---|
  | Arm 1, GFCF | −4.88 → −0.56 | 7 → 11 of 17 | 3.03 → 2.61 | 11.59 → 10.12 |
  | Arm 2, total | −3.40 → −0.38 | 6 → 8 of 9 | 2.91 → 2.55 | 9.68 → 8.71 |
  | Agriculture | −20.81 → −16.83 | 1 → 1 of 9 | 4.03 → 2.80 | 12.83 → 7.63 |
  | Producing industry | −18.91 → −16.45 | 1 → 1 of 9 | 2.37 → 2.24 | 6.50 → 4.55 |
  | Services | +2.24 → +5.91 | 6 → 6 of 9 | 2.81 → 2.67 | 13.79 → 13.91 |

  - 1989–2000, before the 2001 revision: arm 1 −2.54 → +0.96; arm-2 total −2.10 → +0.23; producing industry −16.46 → −14.46. 1995–2002: arm 1 −11.35 → −5.43; producing industry −30.77 → −28.10.
  - Leave-one-out range: arm 1 −20.21 to −3.92 → −13.65 to +0.31; arm-2 total −14.03 to −7.48 → −11.58 to +0.34; producing industry −29.47 to −18.09 → −28.25 to −17.08.
  - Arm-1 weights: GRC .310, CHE .288, ITA .213, NLD .190 → ITA .304, GRC .265, CHE .248, NLD .138, AUS .045.
  - **Pre-1989 holdout:** as good or better on Revision 2005 in every series except services (13.79 → 13.91).
- **OECD comparison [verified] (`vintage_oecd_comparison.csv`; growth differences in pp a year):**
  - STAN08BIS `DEU` (arm 2's source) is Revision 2005: its GFCF by branch equals Revision-2005 Germany new fixed assets in current prices (maximum relative difference 0) and in volume growth (0.00 pp, 1992–2002, all four series). StaLa Germany: −0.38 (total), −0.33 (producing industry), −0.40 (services), +0.62 (agriculture).
  - SNA93 `DEU` `P51`/`V` (arm 1's source; 1970–1990 are OECD estimates): Revision 2005 +0.03 (former territory, 1971–1990) and +0.16 (Germany, 1992–2002; new fixed assets against GFCF); StaLa −0.36 and −0.39.
  - West10 itself, Revision 2005 − StaLa: total +0.32 (1971–1988) and +0.63 (1992–2002; +0.36 to 2000); producing industry +0.53 / +0.18; services +0.28 / +0.78.
- **Reading [assistant assessment, not a user decision]:**
  - The OECD's own German entries are Revision 2005 (STAN exactly, SNA93 closely), so Revision 2005 is the German vintage that belongs to these databases; StaLa grows about 0.35–0.4 pp a year slower than those entries. The donors themselves are measured by their own national accounts as compiled by the OECD at the time. *(Reworded 2026-11-04 (continued): until then "The OECD data are on the Revision-2005 vintage, so Revision 2005 is the treated series measured like the donors", which could be read as if the donors used a German revision.)*
  - The fit absorbs the steady part of that difference, not its rise after 1989 (total, services).
  - Total investment: no robust average effect. The positive gap of 1990–1994 and a later negative gap appear on both vintages; the size of the later gap does not survive.
  - Producing industry: robust to the vintage (sign, order of magnitude, rank 1 of 9).
- **Open (user):** how the thesis reports this, and whether to run the full pipeline on Revision 2005 (§10). *2026-11-05: the full run is done, in addition to the StaLa analysis (next section); how the thesis reports the vintage stays open (§10).*

### Full Revision-2005 run (2026-11-04/05)

*User request (2026-11-04): "Implement the full revision-2005 run such that both arm 1 and arm 2 can be fully run on this revision", in addition to the StaLa analysis, which must not be changed or degraded, and "make use of the full period available in the revision 2005 data".*

*Superseded in part (2026-11-06):* this section describes the run of 2026-11-04/05, in which arm 1 used the GFCF construction (§1, "Treated vintage"). Its arm-1 results, and the arm-1 comparison with `49_`, belong to that construction. The current run uses total new fixed assets for arm 1 (next section). Its arm-2 results are unchanged, except that the multiple-outcome runs no longer report total GFCF.

- **What it is:** every step from `15_` to `40_` with `SCM_TREATED_VINTAGE=rev2005`. West10 comes from VGRdL Revision 2005 (§1, "Treated vintage"), the post-period is 1989–2006, and everything else is as in the default run. Outputs are in `Output/vintage_rev2005/` (same structure). The thesis preview is `Output/vintage_rev2005/thesis/catalogue.pdf`, compiled with `latexmk -pdf` (60 pages; 34 figures and 22 tables, without the three StaLa-only figures).
- **Run:** 2026-11-04 23:18 to 2026-11-05 11:46, every step exit 0; logs in the session's scratch folder, not kept.
  - Order: `15_` → `13_` → `35_` and `35_ rate` → `run_headline.R` and `30_` for `selected spill_trade rate`, `gfcf_total:blocks3`, `gfcf_total:spill_trade_on_blocks3`, `gfcf_total:rate_on_blocks2`, `gfcf_total:rate_on_blocks3`, `new_assets_branch:rate_on_blocks1` and the eight MO runs; `38_ gfcf_total:blocks3` (ten orders) → `36_` (both target sets), `37_`, `38_` summary, `39_`, `41_`, `42_` → `43_` → `44_` → `45_`, `run_robustness.R` (default and `gfcf_total:blocks3`) → `46_` → `48_` → `40_`.
  - Independent steps ran in parallel. Times: the selection about 2 h each; the `blocks` runs with placebos and the ten donor orders 5.5–7.3 h each, side by side; `36_` for `blocks3` 2.6 h.
  - The run set equals the default one; the StaLa-only `14_` and `49_` and the retired `47_` are not part of it.
  - The selection again picks `full_path` in both arms, for the index and for the rate. Arm 1's rate selection differs from the default (`full_path` instead of `blocks2`), so `fig_rate_a1` shows `rate`; `rate_on_blocks2` was run as well.
- **Fixes during the run:**
  - The first attempt (2026-11-04) stopped when `35_` wrote its run record: `00_` `prepared_input_files()` used `&&` on a vector, which fails only under the switch. Fixed, and all steps were rerun from `15_`.
  - `40_` stopped once at its multiple-outcome path check. A solver weight of −1.03e-8, set to zero for display, moved `mo_avg`'s path by about 1e-6. The check now uses the saved weights (§9, pitfall 15), and `40_` was rerun.
  - Before the run, `40_`'s catalogue got the preamble path and folder name from `thesis_rel`; the default text is unchanged.
- **Checks [verified]:**
  - *The default analysis is unchanged:*
    - All 817 files of `Output/` and `Data/Prepared/` that existed before the change are byte-identical (MD5), and no file was written outside `Output/vintage_rev2005/` and `Data/Prepared/vintage_rev2005/`.
    - The changed default steps were rerun in a scratch copy with the new code: `15_`, `13_`, `14_`, `30_`, `43_`, `46_`, `run_robustness.R only=backdate` (both bases), `48_`, `49_`, and `40_` (again after each fix). Their outputs are byte-identical, apart from run times, PDF dates (the inflated PDF streams are identical) and manifests (some raw files were not copied).
  - *Against `49_`* (same Revision-2005 series and pre-period):
    - weights identical (≤ 1e-15);
    - arm-2 paths identical through 2002;
    - arm 1 identical through 1991. From 1992 the treated series differs by up to 0.53 log points, because the run uses the published GFCF (table 5) instead of `49_`'s proxy.
  - *The pipeline's own checks* all pass: panel checks, `run_robustness.R` against the selection and placebo files, `48_` against the robustness table, and `40_`'s consistency checks.
    - The robustness table has the default's 120 rows and columns; its gap column is `mean_gap_1989_2006`.
    - The catalogue has no remaining "2002", "StaLa" or "1995 prices".
    - The caption claim "Every candidate over-predicts West10 in 1984–1988" holds (validation gaps −8.6 to −14.6).
- **Results [verified] (log points; StaLa 1989–2002 → Revision 2005 1989–2006):**

  | Series | Mean gap | Rank (p) | Pre-RMSPE | Mean gap 2003–2006 |
  |---|---|---|---|---|
  | Arm 1, `full_path` | −4.88 → −3.79 | 7 → 9 of 17 (0.41 → 0.53) | 3.03 → 2.61 | −16.21 |
  | Arm 1, `blocks3` | −4.76 → −1.06 | 10 → 10 of 17 (0.59) | 3.31 → 2.83 | −12.42 |
  | Arm 2, total | −3.40 → −2.30 | 6 → 7 of 9 (0.67 → 0.78) | 2.91 → 2.55 | −9.04 |
  | Agriculture | −20.81 → −20.00 | 1 → 1 of 9 (0.111) | 4.03 → 2.80 | −31.08 |
  | Producing industry | −18.91 → −21.60 | 1 → 1 of 9 (0.111) | 2.37 → 2.24 | −39.64 |
  | Services | +2.24 → +4.26 | 6 → 6 of 9 (0.67) | 2.81 → 2.67 | −1.53 |

  - Over the default window 1989–2002, Revision 2005 gives arm 1 −0.24 (`blocks3` +2.19), arm-2 total −0.38, agriculture −16.83, producing industry −16.45 and services +5.91 (arm 2 as in `49_`).
  - Arm 1 by year: positive 1990–1995 (up to +11.4 in 1992), negative from 1996, −13.1 in 2002 and −15.1 to −17.5 in 2003–2006. Leave-one-out (each donor above 1% dropped in turn): 2003–2006 −13.3 to −23.6; 1989–2006 −2.5 to −14.9.
  - Producing industry is rank 1 in every arm-2 index design on both vintages: the headline, `spill_trade` (1 of 6) and all eight multiple-outcome designs (gaps −20.8 to −28.1).
  - Other arm-1 runs, 1989–2006: `spill_trade` −2.35 (rank 10 of 13); `spill_trade_on_blocks3` +0.13; rate on its own selection (`full_path`) −1.00 pp (rank 7 of 17, p 0.41).
  - `blocks3`: pre-RMSPE 2.825 in all ten donor orders (p 0.53–0.59); MSCMT finds no better V (2.825 against 2.842).
- **Pre-1989 holdout [flag]:** better on Revision 2005 for every headline series except services (about unchanged). Selection holdout, validation RMSPE: arm 1 11.59 → 10.12; arm-2 total 9.68 → 8.71; agriculture 12.83 → 7.63; producing industry 6.50 → 4.55; services 13.79 → 13.91. Rate selection: arm 1 1.93 (default winner `blocks2`) → 1.89; arm-2 total 0.49 → 0.44. These are the holdouts of `49_` (same pre-period data).
- **Why 2006, not 2008** (the treated series run to 2008): arm 2's donors end earlier (AUS 2006; ITA volumes 2007). Arm 1's donor data reach 2008, but over 2007–2008 the shock-country rule flags 12 of the 16 donors (§5). A descriptive arm-1 extension to 2008 with the same weights is possible; it was not done (§10; the user decided on 2026-11-05 to keep 2006).
- **Reading [assistant assessment, not a user decision]:**
  - The added years 2003–2006 are years in which West10's investment stagnated while the synthetic control kept rising. The mean gaps over 1989–2006 are therefore more negative than over 1989–2002 on the same vintage. The arm-1 gap is positive early and negative late, with a mean near zero over 1989–2002.
  - These years lie 14–17 years after treatment. Other shocks accumulate (Germany's post-2000 stagnation, the euro, donors' booms before 2008), so they carry less causal weight than the early 1990s.
  - Producing industry is robust to the vintage and the window: rank 1 of 9, −16 to −22 log points.
  - Total investment: no robust average effect, as with `49_`.

### Revision-2005 run with pure new fixed assets (2026-11-05/06)

*User decision (2026-11-05): "Yes, switch it", with the scope "Everything pure (Recommended)". The user had asked for the pure new-fixed-assets series for Revision 2005 ("Didn't I tell you not to do that but to use the pure Neue Anlagen series for the 2005 revision instead?"); the run of 2026-11-04/05 had used the GFCF construction for arm 1 instead.*

- **What changed (Revision-2005 run only; §1, "Treated vintage"):**
  - Arm 1's West10 series is Revision 2005's total new fixed assets, real and nominal, the series of arm 2's total. It is also the numerator of arm 1's rate and of West10's `gfcf_share` covariate in both arms. Donors are unchanged (GFCF).
  - Arm 2's multiple-outcome runs no longer report total GFCF.
  - Code: `10_` (`build_rev2005_series()`), `01_` (`arm1_treated_concept`, labels, `outcome_definition`, `multiout_reported_series`), `13_`, `30_` (`figure_series()`), `40_` (`a1_text()`), `46_`. None of them changes a default output (verified below).
  - `40_`, 2026-11-06:
    - It labels robustness rows `<candidate>_genoud` (", genoud V search") and shows them in `tab_robustness_a1` and `tab_robustness_all`, with a note.
    - `tab_selection` marks a candidate excluded as unreliable "excluded", with a note.
    - `tab_blocks3` reports a failed genoud check with its numbers.
    - The `fig_ratios_a1_blocks3` caption takes the two placebo engines' ranks from `placebo_engine_test.csv`. The fixed text "11th instead of 10th" was wrong for this run; in the 2026-11-05 run it would have been 9th instead of 10th.
    - Four arm-1 figure captions now say "real new fixed assets": `fig_path_a1`, `fig_gap_a1`, `fig_spill_a1` and `fig_path_a1_blocks3`.
    - Each of these texts is unchanged in the default run.
- **Run:** 2026-11-05 20:05 to 2026-11-06 10:37 (catalogue), from `15_` to `40_` in the order of the previous section, with independent steps in parallel.
  - Phase 2 stopped at `run_headline.R selected spill_trade rate`: `conformal_band_gfcf_total.pdf` was open in Acrobat. The other phase-2 steps had finished. After the user closed it, the rest resumed at 07:47 with a wait for open files.
  - `40_` then stopped because it had no label for the new `blocks3_genoud` row (fixed above).
  - Its reruns were stopped several times by brief locks on freshly written figure files; no program was found holding them. `40_` was therefore run through a scratch wrapper. The wrapper sources the unchanged script and retries `save_figure()` and `write_table()` on a write error: 8 retries, all successful, and its outputs equal those of a plain run.
  - For the same reason the catalogue was compiled with `latexmk -pdf -outdir=<scratch>` and the PDF copied in: 59 pages, 34 figures, 22 tables, no undefined references.
  - Logs are in the session's scratch folder and not kept.
- **Checks [verified]:**
  - *Data:*
    - arm 1's West10 series equals arm 2's total: paths identical over 1976–2006, and the 1970 panel within 5e-14 over 1970–2006;
    - the rates are identical (31 years), and West10's `gfcf_share` equals its rate outcome over 1970–2006;
    - panel rows as before (arm 1: 714), 17 units, no duplicate keys, no `total_gfcf` column;
    - `outcome_definition`: "treated: total new fixed assets (Neue Anlagen); donors: GFCF".
    - In arm 2, West10's `gfcf_share` is 0.35–0.55 pp higher over 1976–1988 than under the GFCF construction. Arm-2 `blocks1`'s weights moved only in the 6th decimal, so the covariate enters but has almost no influence.
  - *Default unchanged:*
    - `git status` shows no change in `Output/` or `Data/Prepared/` outside the two `vintage_rev2005/` folders.
    - The default `40_` with the new code, run in a scratch copy, reproduces `Output/thesis/` byte for byte: 84 tables, PNGs and catalogue files identical; the 37 figure PDFs identical after inflating their streams and removing the creation dates.
  - *Pipeline checks:* all pass. `run_robustness.R` reproduces `search_check.csv`, including the new genoud row, and `40_`'s checks pass. The catalogue's arm-1 captions say new fixed assets, and no table reports total GFCF.
- **Estimator selection [verified]:** `35_` picks `full_path` in both arms, for the index and the rate, each time through the tie rule (within 1% of the best validation RMSPE; ties to direct weights; §2.0).
  - Arm-1 index: `full_path` 9.647 vs `blocks3` 9.647.
    - `blocks3` is in addition excluded as unreliable: the genoud refit has pre-RMSPE 2.752 against 3.115 for the project's V search (13.2% better; weight shift 0.41).
    - Next is `blocks2` at 14.25.
  - Arm-2 index: 8.708 vs `blocks1` 8.708.
  - Arm-1 rate: 1.755 vs `blocks2` 1.744 (0.6%).
  - Arm-2 rate: 0.4365 vs `blocks2` 0.4365.
- **Results, arm 1 [verified] (log points, mean gap 1989–2006; GFCF construction → total new fixed assets):**

  | Run | Mean gap | Rank (p) | Pre-RMSPE |
  |---|---|---|---|
  | `full_path` (headline) | −3.79 → −4.04 | 9 → 7 of 17 (0.53 → 0.41) | 2.61 → 2.48 |
  | `blocks3` (project's V search) | −1.06 → −4.72 | 10 → 9 of 17 (0.59 → 0.53) | 2.83 → 3.11 |
  | `blocks3_genoud` (fit only) | – → −0.71 | – | – → 2.75 |
  | `spill_trade` | −2.35 → −2.50 | 10 of 13 | 4.56 → 4.49 |
  | `spill_trade_on_blocks3` | +0.13 → +0.35 | 11 of 13 | 4.65 → 4.60 |
  | `rate` (pp of GDP) | −1.00 → −0.70 | 7 → 10 of 17 (0.41 → 0.59) | 0.86 → 0.77 |

  - `full_path` weights: ITA 0.290, GRC 0.253, CHE 0.247, NLD 0.147, AUS 0.063.
  - `full_path` by period: 1989–2002 −0.24 → −0.54, 2003–2006 −16.21 → −16.29.
  - `full_path` by year, 1989–2006: 0, 4.4, 8.8, 11.0, 6.3, 5.1, −0.3, −4.4, −6.6, −5.6, −4.7, −3.8, −5.2, −12.6, −15.1, −17.4, −17.1, −15.6.
  - `full_path` leave-one-out range: −13.92 to −2.20.
  - Robustness variants (1989–2006), all inside the headline's placebo range: `timing_1990` −3.67 → −4.04, `backdate` −18.25 → −17.83, `donors_stan76` −4.67 → −4.49, `blocks1` −7.64 → −0.68, `blocks2` −1.14 → −0.78, `mo_concat_gdp` −6.25 → −6.25, `mo_tian` −16.05 → −15.33.
  - Conformal (`39_`, `41_`), `full_path`:
    - Synth 1.2-0 band: 13 of 18 post years outside (before 12); in-time 4 of 9.
    - CWZ joint p 0.243, 7 years rejected, in-time 0; all unchanged.
- **The 3-block design [verified]:** its V search no longer finds a stable optimum. In the 2026-11-05 run it did:
  - genoud: 2.752 against 3.115, so the design is excluded from the selection (above);
  - MSCMT (`37_`): better V found, 2.906 against 3.115 (before: none, 2.825 against 2.842);
  - ten donor orders (`38_`): pre-RMSPE 2.751 to 3.115, gap −5.00 to −0.67, rank 7 to 10 of 17 (before: 2.825 in every order);
  - placebo engines (`36_`): both rank 9 of 17.
  - The better optima give small gaps. The genoud fit (ITA 0.39, CHE 0.30, GRC 0.27, BEL 0.04) gives −0.71, close to `blocks2` (2.752; −0.78) and `blocks1` (−0.68). The project's search ends at 3.115 with −4.72.
- **Arm 2 [verified]:** every result unchanged, including the selection, the headline, `spill_trade`, the rate, `rate_on_blocks1`, the eight multiple-outcome designs, the holdouts and the robustness rows. Only the multiple-outcome total-GFCF rows are gone.
- **Pre-1989 holdout [flag]:** arm 1 slightly better, not material:
  - selection holdout, validation RMSPE 10.12 → 9.65 (training 1.77 → 1.69; StaLa default 11.59);
  - `spill_trade` 14.15 → 13.89;
  - arm-1 `mo_concat_gdp` 5.54 → 4.99;
  - backdated fit at 1984: pre-RMSPE 1.77 → 1.69, mean placebo gap −9.61 → −9.18;
  - arm-1 rate `full_path` 1.89 → 1.76.
  - Arm 2 unchanged (index 8.71, rate 0.44).
- **Not cleaned up (user decision):** 32 files from the 2026-11-05 run remain in `Output/vintage_rev2005/`: the placebo and ratio figures of total GFCF (`permutation_ratios_total_gfcf.*`, `placebo_gaps_total_gfcf.*`) of the eight arm-2 multiple-outcome runs. The current run no longer writes them.
  - *Deleted 2026-11-06 (user: "Yes, delete them"):* these 32 files, and 8 untracked LaTeX by-products of a first in-place catalogue compile (`Output/vintage_rev2005/thesis/catalogue.aux`, `.bbl`, `.bcf`, `.blg`, `.fdb_latexmk`, `.fls`, `.out`, `.run.xml`). No `total_gfcf` file remains in `Output/vintage_rev2005/`.
- **Reading [assistant assessment, not a user decision]:**
  - The headline barely moves (−3.79 → −4.04; 2003–2006 about −16). By construction the two series differ by StaLa's GFCF / new-assets ratio before 1991 and by the balance of used fixed assets from 1991.
  - The 3-block complement is not a reliable check in this run. Its reported −4.72 comes from a local optimum, and the better optima give about −0.7.
  - The V-search designs (`blocks1`–`blocks3`) suggest a gap near −0.7 over 1989–2006, the direct-weight headline about −4. Their permutation p-values are 0.41 (`full_path`) and 0.53 (`blocks3`); the genoud fit has no placebo run.

### Revision 2005 as the main run; 1989–2002 window; `blocks3` at the best optimum (2026-11-07)

*User decisions of 2026-11-07, after a comparison of the two runs (`../project_context.md`, entries of 2026-11-07): Revision 2005 is the thesis's main run ("okay, do this"; "Use the full period until 2006 but implement such that I can also report the results until 2002"), and arm-1 `blocks3` in it is reported at the best optimum ("Yes, use the better one").*

- **Main run:** the thesis reports the Revision-2005 run (`Output/vintage_rev2005/`, catalogue `Output/vintage_rev2005/thesis/catalogue.pdf`) as its main results and the StaLa run (`Output/`) as the vintage robustness check, which also keeps West10's GFCF concept for arm 1. Nothing moves in the code: StaLa stays the default of `SCM_TREATED_VINTAGE`, and every run keeps its folder.
- **Reasons (assistant assessment, accepted by the user; details in the context file):** the larger measurement risk is the vintage. Revision 2005 is published and joins its two calculations at 1991/92 with an agreeing common year, whereas StaLa joins two at 1990/91, the treatment date, without one. The OECD's German entries are on Revision 2005 (STAN identical, SNA93 within 0.03–0.16 pp a year). Its pre-period fit and 1984–1988 holdout are better in every series except services. The concept mismatch it adds in arm 1 (new fixed assets against donor GFCF) is small and covered by the StaLa run.
- **Post-period and the 1989–2002 window:** estimation and the headline numbers stay on 1989–2006 (decision of 2026-11-05). 01_ `report_sub_end_year` (2002 in this run, NA in the default) adds a reporting window. 40_ writes `tab_windows` (headline results over 1989–2006, 1989–2002 and 2003–2006, each with its permutation p-value) and the 1989–2002 versions of the main result tables: `tab_arm2_estimators_1989_2002`, `tab_arm2_estimators_all_1989_2002`, `tab_robustness_a1_1989_2002`, `tab_robustness_a2_1989_2002` and `tab_robustness_all_1989_2002`. The donor weights depend on the fit years only, so the window results are recomputed from the saved paths (40_ header, item 5); nothing is re-estimated. 1989–2002 has the 14 post-treatment years of ADH's 1990–2003 and is the StaLa run's post-period.
- **`blocks3` at the best optimum:** the project's multiple-start search stops at a local optimum in this run (pre-RMSPE 3.1147, mean gap 1989–2006 −4.72). Donor order 7 of `38_` reaches 2.7508 (−0.665), as do orders 2 and 10 and genoud (2.7517, −0.711). Following the supervisor's rule of 2026-10-12 ("several starting values, the best solution by pre-period MSPE") over every search run, `blocks3` searches V with its donor columns in that order (01_ `design_donor_orders`; 20_ `fit_synth()`, `donor_search_order()`, `permute_donors()`).
  - Every fit of the design uses the order: the main fit, the in-time placebo, the in-space placebos (run_headline.R runs them on the dataprep object in that order, so each placebo donor's column takes West10, as Synth::synth_placebos() swaps it), leave-one-out, and the variants built on `blocks3` (each restricted to its own donors in the same relative order). 36_'s own placebo loop puts West10 in the same place.
  - Not used by the estimator selection (35_ `candidate_specification()` drops it, so the selection, its reliability step and `search_check.csv` are unchanged and `full_path` stays the headline) or by the genoud benchmark (20_ `genoud_specification()`).
  - `38_` still describes the ascending order and the same ten random orders. For a design with a fixed order it computes order 0 with its placebos (`order_00_<outcome>.rds`; `--orders=0`) and checks that the drawn order equal to the design's (order 7) reproduces the headline run.
  - `run_robustness.R` checks the `blocks3` row against its own full run and only the genoud row against `search_check.csv`.
  - The saved-specification guard compares `donor_order` too (01_ `saved_specification_fields`), so outputs of the earlier search cannot be read under the new specification.
  - The default StaLa run has no donor order: its canonical fit (3.310737) is already the best of its ten donor orders.
- **Validation before the rerun [verified]:** the new `fit_synth()` reproduces `38_`'s order 7 exactly (pre-RMSPE 2.750847736, mean gap −0.665492, weights within 4e-16; scratch test); the donor-order rule gives `spill_trade_on_blocks3` the relative order without the trade-exposed donors and puts West10 in a placebo donor's position; genoud and `full_path` keep the ascending order. The window route of 40_ reproduces the saved permutation tests of both headlines and the eight arm-2 multiple-outcome runs over the full post-period. The default `40_` with the new code, run in a scratch copy, reproduces `Output/thesis/`: 83 tables, PNGs and catalogue files byte-identical, the 38 figure PDFs identical in content (dates, stream lengths and cross-reference offsets aside).
- **Rerun (Revision-2005 run; 2026-11-07 22:59 to 2026-11-08 05:54) [verified]:** with `SCM_TREATED_VINTAGE=rev2005`, from the repository root: `run_headline.R` and `30_inference.R` for `gfcf_total:blocks3`, `gfcf_total:spill_trade_on_blocks3` and `gfcf_total:rate_on_blocks3`; `36_`, `37_`, `39_` for `gfcf_total:blocks3`; `38_ gfcf_total:blocks3 --orders=0`, then `38_ gfcf_total:blocks3`; `run_robustness.R` and `run_robustness.R gfcf_total:blocks3`; `48_backdate.R`; `40_outputs.R`; the catalogue compiled with `latexmk -pdf` in a scratch folder and copied to `Output/vintage_rev2005/thesis/` (68 pages). Every step exited 0.
  - **`blocks3`:** pre-RMSPE 2.750848 (before 3.114730), mean gap 1989–2006 −0.665 log points (before −4.716), ratio rank 10 of 17, p 0.588 (before 9, 0.529); weights ITA .389, CHE .296, GRC .273, BEL .042. `38_`: the drawn order 7 equals the design's order and reproduces `fit.csv`, `weights.csv` and `permutation_test.csv`; order 0 (ascending) gives 3.1147 and −4.72 (rank 9). `36_`: package and own placebo loop both rank 10 of 17, placebo pre-RMSPE within 2e-15 (before up to 9.2 % apart). `37_`: MSCMT 2.9063 against 2.7508, no better V (before: better). `39_`: band half-width q 5.65 (before 6.43), 9 of 18 post-treatment years outside (unchanged).
  - **Variants on `blocks3` (`Output/vintage_rev2005/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/`):** unchanged to 1e-4 except `timing_1990_on_blocks3`, whose fit got worse: pre-RMSPE 2.683 → 2.897, mean gap −0.83 → −0.80. The order chosen for the 1989 fit is not the best for this variant (the ascending search found the better optimum). Not changed: choosing the best order per variant would be a further design decision (open, user). `spill_trade_on_blocks3` 4.595, +0.35, rank 11 of 13, p 0.846; `rate_on_blocks3` 0.775, −0.70 pp, rank 10 of 17, p 0.588.
  - **Default robustness table (`Output/vintage_rev2005/summary/`):** 104 rows as before; only the `blocks3` row changed. The genoud row (2.7517, −0.71) reproduces `search_check.csv`. Japan rule not triggered in either table.
  - **1989–2002 window (`tab_windows`):** mean gap and p over 1989–2006 / 1989–2002, and the 2003–2006 mean gap: arm-1 headline −4.04 (0.412) / −0.54 (0.647) / −16.29; `blocks3` −0.67 (0.588) / +2.37 (0.765) / −11.29; rate −0.70 (0.588) / −0.48 (0.588) / −1.48; arm-2 total −2.30 (0.778) / −0.38 (0.889) / −9.04; agriculture −20.00 (0.111) / −16.83 (0.111) / −31.08; producing industry −21.60 (0.111) / −16.45 (0.111) / −39.64; services +4.26 (0.667) / +5.91 (0.667) / −1.53. Over 1989–2002 the backdated producing-industry fit (−29.2) and the concatenated multiple-outcome fit (−24.3) lie outside the headline's placebo range (`tab_robustness_a2_1989_2002`).
    - *Added 2026-11-15 (user: "Keep 2002, add mo_concat"):* `tab_windows` also reports the concatenated multiple-outcome design (`mo_concat`, group "Arm 2: multiple outcomes, concatenated"; its total is reported with the branch weights, not fitted). 1989–2006 (p) / 1989–2002 (p) / 2003–2006: total −8.58 (0.444) / −6.21 (0.556) / −16.88; agriculture −9.17 (0.444) / −5.42 (0.444) / −22.27; producing industry −27.37 (0.111) / −24.30 (0.111) / −38.14; services −4.62 (0.889) / −2.20 (0.889) / −13.09. The window route reproduces `mo_concat`'s saved `permutation_test.csv` over 1989–2006 (ranks equal, gaps within 4e-14). The short window stays 1989–2002 (14 post years, as ADH's 1990–2003). The existing rows are unchanged.
  - **Unchanged [verified, `git status`]:** `Output/vintage_rev2005/selection/` (selection, holdout, `search_check.csv`), so the pre-1989 holdout fit is unchanged; every StaLa output under `Output/` outside `vintage_rev2005/`.
  - **Overview figures (added 2026-11-08; user request: "a two-window plot that shows the trajectory (i.e. the main SCM plot) for all of the major specifications I use", West10 in black, the synthetic controls in shades of red, a dotted line at 1989, a legend) [verified]:** `40_` writes, in the Revision-2005 run only (`overview_items`), `fig_overview_a1` (arm 1: `full_path` and `blocks3` on both vintages; solid Revision 2005, dashed the earlier vintage, whose series end in 2002) and `fig_overview_a2` (arm 2, one panel per branch, since producing industry and services overlap: the separate fits and `mo_concat`, `mo_avg`, `mo_combined`; three panels confirmed by the user on 2026-11-08: "Keep three panels"). They lead the catalogue (proposed place: main text). Here colour separates West10 from the synthetic controls, so the line type marks the vintage instead of the synthetic controls (rule of 2026-10-28). The earlier vintage's runs are loaded with every check of `load_run()` against their own specification (`stala_specification()` sources 01_ into a separate environment with `SCM_TREATED_VINTAGE` unset); `load_run()` gained an optional `spec` argument. Checks: West10 is identical across the designs of each vintage and across the arm-2 designs per branch; the default `40_` with the new code, run in a scratch copy, reproduces `Output/thesis/` (83 tables, PNGs and catalogue files byte-identical, the 37 figure PDFs identical in content, no overview figure). Catalogue recompiled: 70 pages, 36 figures, 28 tables, no undefined references. Pre-treatment RMSPE (log points) in the notes: arm 1 `full_path` 2.48 (earlier vintage 3.03), `blocks3` 2.75 (3.31); arm 2 single-outcome 2.80 / 2.24 / 2.67, concatenated 4.73 / 3.14 / 3.49, averaged 9.38 / 4.19 / 7.66, combined 5.96 / 3.69 / 5.25 (agriculture, producing industry, services).
  - **Catalogue warnings:** three floats a few points too tall and duplicate caption anchors in the two multi-page robustness tables (`tab_robustness_all`, its 1989–2002 twin); no undefined references. In `tab_blocks3.csv` the row label "mean gap 1989–2002" is literal (`period_text()` rewrites the `.tex` and CSV column names only; also so before this change); the `.tex` reads 1989–2006.

### One V search for every fit (2026-11-08)

*User decisions of 2026-11-08: every one-stage V fit runs Synth's multiple-start search and, separately, Synth's genoud search, and keeps the lower pre-period MSPE ("every single run does the standard multiple-start search ... and genoud"); one set of 10 restarts around Synth's own V with a wide spread ("only one set of 10 perturbed restarts building on synth's own search ... wide enough spectrum"); MSCMT, the donor-order search, the genoud reliability check and the placebo routine check go, moved to an archive folder; placebos in parallel (6 workers); `Output/covariates_adh/` kept as a dated record. Plan and reasons: `../project_context.md`, 2026-11-08.*

- **The procedure (20_ `multistart_synth()`, 01_ `v_multistart = list(starts = 10, rounds = 1, log_sd = c(1, 2, 3), genoud = TRUE)`):**
  1. Synth's own search (equal-weight and regression starting values, optimx "All"), then 10 restarts of the same search from log-normal perturbations of Synth's V, sizes cycling log-sd 1, 2, 3 (supervisor's advice of 2026-10-12, one round instead of two rounds of 8 with log-sd 0.5 / 1).
  2. Separately, under its own seed: `Synth::synth(genoud = TRUE)`, Synth's two-step search (a global genetic search polished by optimx). A failure (e.g. a singular inner system) is recorded and the multiple starts decide.
  3. The lower loss is kept, for every one-stage fit: main fits, in-time and in-space placebos, leave-one-out, robustness variants and the estimator selection's candidates. Donor columns stay in ascending id order everywhere.
  - Trace: `v_multistart.csv` has one row per search (`search` "synth", "restart", "genoud"); `fit.csv` keeps `rmspe_pre_synth_starts`; the label is "optimx 'All', Synth's 2 starts + 10 perturbed restarts; separately genoud; best kept".
  - Spread chosen by a scratch test (2026-11-08, Revision-2005 `blocks3` main fit, ascending order; Synth's own search 3.1250): log-sd 0.5/1/2 kept 3.0688 (gap −2.62), log-sd 1/2/3 kept 2.7565 (gap −0.99), with two of ten restarts near the best known solution.
- **Parallel placebos:** `multistart_placebos()` runs the in-space placebos on parallel R processes (00_ `parallel_lapply()`, base R `parallel`; environment variable `SCM_WORKERS`, default 6, 1 = serial). Each placebo keeps its own seed, so the results equal a serial run.
- **Removed (code):** the genoud check and the reliability step of the selection (`search_check()`, columns `excluded_unreliable` / `reliability_note`, `search_check.csv`); the `_genoud` rows of the robustness tables; the fixed donor order of the Revision-2005 `blocks3` (01_ `design_donor_orders`, 20_ `permute_donors()` / `donor_search_order()`); `fit_equivalence_tolerance`; MSCMT from the packages (renv.lock also lost Rglpk, lpSolveAPI, Rdpack and rbibutils, which only MSCMT used). rgenoud is now a required package (00_), since every one-stage search uses it.
- **Archived (moved, not deleted) to `Archive/v_search_checks_2026-11-08/`, same relative paths:** `R/36_placebo_check.R`, `R/37_mscmt_check.R`, `R/38_donor_order_check.R` and their 68 output files (every `placebo_engine_{check,test}.csv`, `mscmt_*`, `donor_order_*` and the two `inference/donor_order/` caches, and every `search_check.csv`, including `Output/covariates_adh/selection/`).
- **Saved-specification guard:** the new derived field `v_search` (the search settings of one-stage designs, NULL otherwise) replaces `donor_order` in `saved_specification_fields`, so outputs of the old search cannot be read until rerun; full-path and multiple-outcome outputs are unaffected.
- **`Output/covariates_adh/` (user decision):** kept as a dated record of the old search (selection of 2026-10-25); not rerun. Its `search_check.csv` is archived.
- **Checks before the reruns [verified, session scratch `vsearch_tests/`]:** all edited scripts parse; no active script references a removed name. Reproduction on the `blocks3` main fits: Revision 2005, Synth's own starts 3.124980 and genoud 2.751667 (both as saved: donor order 0 and the archived `search_check.csv`), genoud kept, mean gap 1989–2006 −0.711; StaLa, Synth's own starts 3.312018 and genoud fails with the same singular-system error as saved, so the multiple starts decide (3.312015, mean gap −4.985). Serial and parallel placebos give identical results: arm-2 rate design on `blocks1` with four donors, 2 restarts plus genoud, `SCM_WORKERS=1` against 2 workers, gaps identical (maximum difference 0) and identical search traces including genoud (4.1 against 2.7 minutes). A first parallel attempt failed because the arguments reached the workers unevaluated; `multistart_placebos()` now evaluates them first.
- **Reruns 2026-11-08/09 (both vintages, all exit 0):** `35_` and `35_ rate`; `run_headline.R` and `30_` for `gfcf_total:blocks3`, `gfcf_total:spill_trade_on_blocks3`, `gfcf_total:rate_on_blocks3`, `gfcf_total:rate_on_blocks2`, `new_assets_branch:rate_on_blocks1`; `39_ gfcf_total:blocks3`; `run_robustness.R` and `run_robustness.R gfcf_total:blocks3`; `48_`. Placebos on 3 workers per vintage, both vintages at once. Runtime per vintage: selection about 55 minutes per mode; the five runs about 8.5 hours (plus 1.5 hours of standby on 2026-11-08); robustness 0.9 and 1.5 hours; `39_` 15–20 minutes; `48_` about 10 minutes. Comparisons below are against the committed outputs (git HEAD); for Revision 2005 these predate the donor-order-7 run of 2026-11-07/08.
  - **Selection [verified, `Output/selection/` and `Output/vintage_rev2005/selection/`, each with `rate/`]:** no selected candidate changed (index and rate, both arms, both vintages), and the selected candidates' validation RMSPEs are unchanged. StaLa arm 2: `blocks1`'s validation RMSPE fell from 10.139 to 9.643, now 0.4% below `full_path` (9.680); `full_path` stays selected through the 1% tie rule. Revision 2005 arm 1: `blocks3`'s refit now reaches 2.7517 directly, so the old exclusion note is gone; `blocks3` ranks first in the holdout (9.6469 against 9.6473 for `full_path`, as before) and `full_path` is selected through the tie rule. Revision 2005 arm 2: `blocks1` 8.70806 → 8.70834, so `full_path` (8.70814) now ranks first; selected either way.
  - **One-stage runs [verified, `fit.csv`, `inference/permutation_test.csv`, `v_multistart.csv`]** (pre-RMSPE; mean post gap, log points or pp; West10's rank):

    | Run | StaLa (1989–2002), old → new | Revision 2005 (1989–2006), old → new |
    |---|---|---|
    | `blocks3` | 3.3107 → 3.3120; −4.76 → −4.98; 10 of 17 both | 3.1147 → 2.7517 (genoud); −4.72 → −0.71; 9 → 10 of 17 (donor order 7: 2.7508, −0.67, 10 of 17) |
    | `spill_trade_on_blocks3` | 5.5484 both; −0.96 → −0.99; 11 of 13 both | 4.5951 both; +0.35 both; 11 of 13 both |
    | `rate_on_blocks3` | 0.8435 both; −0.74 both; 8 of 17 both | 0.7746 both; −0.70 both; 10 of 17 both |
    | `rate_on_blocks2` | 0.8900 both; −0.69 both; 9 of 17 both | 0.8339 both; −0.83 both; 9 → 10 of 17 |
    | arm-2 `rate_on_blocks1`, total / agriculture / producing industry / services (pp of GDP; rank of 9) | 0.6690 / 0.0836 / 0.2869 / 0.5102 both; −0.62 / −0.00 / +0.01 / +0.61 both; 4 / 9 / 2 / 6 both | 0.5750 / 0.0991 / 0.2586 → 0.2590 / 0.4330; −0.72 / −0.01 / −0.068 → −0.065 / +0.64; 5 / 9 / 4 / 4 → 5 |

    The arm-2 rate run shows the values after its rerun of 2026-11-09 (below). In Revision 2005 its `services` rank moves from 4 to 5 of 9 because the Netherlands placebo now fits better (pre-RMSPE 0.444 → 0.426), so its post/pre ratio rises from 1.61 to 3.40, above West10's 2.28. Every reported main fit equals the best search in its trace. The StaLa `blocks3` fit is marginally worse than with the old 2 × 8 restarts (3.3120 against 3.3107).
  - **Robustness tables [verified, `Output/summary/` and `Output/vintage_rev2005/summary/`, each with `robustness_gfcf_total-blocks3_new_assets_branch-full_path/`]:** only V-search rows changed. Worse: StaLa arm-2 `services` on `blocks1` 2.856 → 4.336 (mean gap +0.93 → −9.53; below), StaLa `donors_stan76_on_blocks3` 3.344 → 3.403 (−7.19 → −10.60), Revision-2005 `timing_1990_on_blocks3` 2.683 → 2.707 (−0.83 → −0.32), Revision-2005 `blocks2` 2.7517 → 2.7524 (−0.78 → −0.53), StaLa arm-2 `producing_industry` on `blocks1` 2.809 → 2.816 (−25.13 → −25.59). Better: Revision-2005 `blocks3` 3.115 → 2.752 and arm-2 `agriculture` on `blocks1` 3.094 → 2.884 (−19.56 → −19.86). The `blocks3_genoud` rows are gone (removed with the genoud check). The backdate fits (`Output/diagnostics/backdate/`) change only in their `blocks3` rows.
  - **StaLa arm-2 `services` on `blocks1` (user decision 2026-11-09: "Accept and document"):** a scratch refit with the current code (session scratch `vsearch_tests/services_blocks1.R`, 3.9 minutes) ends at 4.3358 again: Synth's own search, all 10 restarts and genoud stop at about 4.34. The old design's smaller perturbations (log-sd 0.5 / 1, second round around the best V) had found 2.856. The row is a robustness check; the arm-2 headline (`full_path`) has no V search. The case shows that the V-search designs can end at different optima with different estimates.
- **Change 2026-11-09 (user decision: "Delete the safety check ... entirely"):** the final check of 2026-10-14 (Synth's refit with a winning restart's V had to reproduce the search value to relative 1e-10), its repeat with the unnormalized V and its fallback to Synth's own or genoud's fit are deleted (20_ `multistart_synth()`; `v_search_from()` no longer returns `v_raw`). A winning restart's V now goes to `Synth::synth()` once.
  - Why: the saved traces held three fallbacks. In two (StaLa arm-2 rate run, `services`, AUT and ESP placebos) the losses differed only in the 8th–9th digit, below the inner solver's precision, and the fallback kept a worse fit (ESP pre-RMSPE 0.829 instead of 0.763). In the third (Revision 2005, `agriculture`, AUT placebo) Synth's refit was 0.9% worse in loss than the search value (0.0098708 against 0.0097786); such a fit is now kept as Synth returns it, 0.004% above genoud's.
  - Fits that passed the check are unchanged. Rerun: `run_headline.R` and `30_` for `new_assets_branch:rate_on_blocks1` in both vintages, the only runs with a recorded fallback. The selection, robustness and backdate runs were not rerun (user decision); they save no search trace, so a fallback there cannot be ruled out.
  - **Rerun result [verified 2026-11-09; both vintages exit 0, 4 workers each, about 2 h 20 (StaLa) and 2 h 27 (Revision 2005); `v_multistart.csv`, `inference/permutation_ratios.csv`]:** main fits as in the table above; every main fit equals the minimum of its trace. StaLa AUT and ESP `services` placebos now keep the winning restart (pre-RMSPE 0.2863 and 0.7635; Synth's refit matches the search value to relative 2e-8). Revision-2005 AUT `agriculture` placebo: the winning restart's search value is 0.098887; Synth's refit with its V gives 0.099352 (0.47% higher), which is kept, 0.004% above genoud's 0.099348; West10's rank (9 of 9) does not depend on it. Every other placebo equals its trace minimum (relative difference at most 2e-8). Winners over all refits of the five one-stage runs: StaLa 134 fits, restart 117, genoud 14, Synth's own search 3, genoud failed in 7; Revision 2005 139 fits, restart 115, genoud 20, Synth's own search 4, genoud failed in 8.

### Simplification for the hand-in run (2026-11-10)

*User decisions of 2026-11-09/10 (`../project_context.md`, entries of those days): the code should run in roughly eight hours or less and be no more complex than needed; the hold-out selection picks the single-outcome headline of each arm, and everything computed "for the headline" follows that pick.*

- **Rules now in the code:**
  1. *One selection per arm* (`35_`, on the volume index). The headline is `selected_variants()`; today `full_path` in both arms and both vintages, each time through the 1% tie rule (validation RMSPE, full path against the best blocks design: arm 1 9.6473 / 9.6469 on Revision 2005 and 11.5948 / 11.5948 on StaLa; arm 2 8.7081 / 8.7083 and 9.6801 / 9.6426). Arm 2 selects once, on the total, between `full_path` and `blocks1`, and applies the result to the total and the three branches.
  2. *The rate follows the headline.* The variant `rate` is built on the selected design (`robustness_base()`), like every other robustness variant. The rate's own selection (`35_ rate`, `selected_rate`, arm-2 `blocks2`) is removed.
  3. *No variant on a design that was not selected.* `spill_trade` and `rate` get full checks on the headline of both arms; the six multiple-outcome designs keep their fit-only spillover versions (`mo_*_spill`). `<variant>_on_<candidate>` targets and `run_robustness.R <arm>:<candidate>` still work but are not run.
  4. *Complement = the selection's runner-up, arm 1 only* (01_ `complement_arms`, `complement_variant()`, target keyword `complement`): the best candidate that was not selected, `blocks3` in both vintages today. It gets its own full run (fit, placebos, in-time placebo, leave-one-out) and its backdated fit in `48_`, nothing else. `48_` and `46_` take the headline and the complement from the selection. `40_` keeps its literal design names (user: "Leave 40_ as it is") and stops if the headline is not `full_path` or the complement is not `blocks3`.
  5. *Conformal inference: CWZ only* (`41_`, default target `selected`). The Synth 1.2-0 band (`39_`) is removed (user: "get rid of the wrong synth conformal inference"); `tab_conformal` reports the permutation p-value, the CWZ joint p-value, the CWZ years rejected and the in-time CWZ years rejected ("--" where no single year can be rejected, arm 2 with 7 fit years).
  6. *New, fit only:* `mo_concat_rate`, the concatenated multiple-outcome SCM on the three branch rates (arm 2). Rows of the robustness table, `42_` and `45_`; no run folder, no placebo test.
  7. *Retired:* `49_vintage_check.R` (superseded by the full Revision-2005 run) and the switch `SCM_COVARIATES` with `Output/covariates_adh/`.
  8. *One command:* `run_all.R` (run order at the top of this file).
- **Archive:** `Archive/simplification_2026-11-10/` (README there) holds `R/39_conformal_band.R`, `R/49_vintage_check.R` and 258 output files under their old relative paths: the rate selection and the `rate_on_blocks*` runs (156), `spill_trade_on_blocks3` and the robustness table on the `blocks3` base (46), the band outputs (36), `diagnostics/vintage/` (11) and `covariates_adh/` (9). Nothing was deleted.
- **Full run [verified]:** `Rscript SCM_Main/run_all.R`, 2026-11-10 08:21 to 15:07, every step exit 0, 6 workers (`SCM_WORKERS` default), vintages one after the other. Times in `Output/run_all_times.csv` and `Output/vintage_rev2005/run_all_times.csv`:

  | Step | StaLa (min) | Revision 2005 (min) |
  |---|---|---|
  | `35_estimator_selection.R` | 55.1 | 62.2 |
  | `run_headline.R` (headline, `spill_trade`, `rate`, complement, eight multiple-outcome designs) | 72.5 | 91.0 |
  | `run_robustness.R` | 45.2 | 48.0 |
  | `48_backdate.R` | 7.4 | 11.0 |
  | `41_conformal_cwz.R` | 2.3 | 2.6 |
  | all other steps together | 4.1 | 3.9 |
  | **Total** | **186.6 (3 h 07)** | **218.7 (3 h 39)** |

  Both vintages: 6 h 45. Before the change the V-search steps alone took about 13 hours per vintage (§4, "One V search for every fit", with 3 workers per vintage and both vintages at once).
- **Results against the state before [verified; copy of `Output/` and `Data/Prepared/` taken before the change, session scratch]:** of the 1,248 files that remain, every result CSV is byte-identical except the intended changes below; `Data/Prepared/` is byte-identical; the selection, and with it the pre-1989 holdout fit, is unchanged.
  - *StaLa arm-1 rate:* `tab_robustness_a1`, `fig_rate_a1` and the catalogue now show `rate` on the full path (mean gap 1989–2002 −0.74 pp, rank 8 of 17, p 0.471) instead of `rate_on_blocks2` (−0.69 pp, rank 9, p 0.529). In the Revision-2005 run the rate was already on the full path; nothing changes there.
  - *Conformal:* `cwz_conformal.csv` and `cwz_summary.csv` without the `synth_band_*` columns; `tab_conformal` as described above.
  - *New rows* for `mo_concat_rate` in `summary/robustness_*.csv`, `tab_robustness_all*`, `diagnostics/holdout_mo/` and `diagnostics/mo/`. Mean post gap in pp of GDP, StaLa 1989–2002 / Revision 2005 1989–2006: total +0.14 / +0.02, agriculture +0.11 / +0.12, producing industry −0.40 / −0.42, services +0.43 / +0.31.
  - *Not result changes:* run records, figure PDFs (creation dates), and the `specification.rds` of the direct-weight and multiple-outcome runs, which were last written before the V-search settings of 2026-11-08 and now record the current `v_multistart` (unused by these designs).
- **Catalogues:** recompiled with `latexmk -pdf` in a scratch folder and copied in; no undefined references; the Revision-2005 catalogue has 6 overfull boxes (not examined further).
- **Open:** nothing computational. The 3-block complement's backdated fit has no robustness-table cross-check any more (its table is no longer produced).

#### Second round (later on 2026-11-10)

*User decisions of 2026-11-10 ("Yes remove the tian et al outcomes", "delete 43", "keep everything except sdid for now", "Change that such that the fits are not re-run but read from selection", "StaLa should still receive this full treatment as is").*

- **Tian et al. outcomes removed:** registry entries `mo_tian`, `mo_tian_1970` and `tian_outcome_variables` (01_); the Tian loaders of `12_`, the builder and loader of `13_`, the Tian branch of `21_` `series_matrix()`, the Tian exception of `42_`, the two labels of `40_`. `Data/Prepared/tian_outcomes_1985-1988.csv` moved to the archive (`SOURCES.md` §4.5 notes it). Multiple-outcome designs with ADH auxiliary outcomes (`mo_concat_gdp`, `_plus_gdp`) stay.
- **`43_common_weights.R` archived** with `Output/new_assets_branch/common_weights/` (both vintages) and `fig_common_weights` (both thesis folders); `40_` no longer draws the figure, `run_all.R` no longer runs the step.
- **Registry:** the `sdid` entry is removed, `estimators` is `synth`, `multiout`, `psc`; `synthdid` is no longer in `00_` `optional_packages` and `_dependencies.R` (`renv.lock` untouched, so `renv` reports "out-of-sync"; *lock updated 2026-11-11, §4 "Fourth step"*). `optional_input()` (used only for the Tian file) is removed from `00_`. Kept for now (user): `adh_cv`, `psc`, `outcome_only`, arm-1 `mo_concat`/`mo_avg`, all never run.
- **Robustness table reads the selection's fits:** `35_` writes `Output/selection/selection_fits.rds` (per arm and candidate: the full specification and a lean fit with weights, path, RMSPEs and the needed `extra` fields). `run_robustness.R` uses a saved fit when arm, candidate and outcome match and the saved specification is `identical()` to the one it would fit; otherwise it fits as before. Arm-2 `blocks1` on the three branches is not fitted by the selection and is still fitted here. Check beforehand: for every candidate the specification of `arm_specifications()` is identical to the selection's, and the robustness rows refitted earlier equalled the selection's fits exactly.
- **Rerun [verified, 2026-11-10 21:06–23:00, both vintages side by side, every step exit 0]:** `13_`, `35_`, `run_robustness.R`, `42_`, `45_`, `46_`, `48_`, `40_`. Times (min, StaLa / Revision 2005): `35_` 71.2 / 78.3 (both vintages at once, so slower than the 55/62 of the serial full run), `run_robustness.R` 16.9 / 18.4 (before 45.2 / 48.0), `48_` 8.9 / 12.8. Six candidate rows per vintage came "[from the selection]" (arm 1: `full_path`, `blocks1`–`blocks3`; arm 2 total: `full_path`, `blocks1`).
- **Results against commit `48b3480` [verified, all CSVs of `Output/` compared]:** the only differences are removed rows, all of them Tian or common-weights rows (StaLa / Revision 2005: robustness table 11 / 9, `holdout_mo` fits 11 / 9, `mo_held_out` 34 / 34, `mo_balance` 38 / 36, catalogue 1 / 1). No kept row changed. `Output/selection/` is byte-identical apart from the new `selection_fits.rds`, so the selection and the pre-1989 holdout fit are unchanged. The other differences are run records and figure PDFs (creation dates). 18 files moved to the archive.
- **Catalogues:** recompiled (StaLa 62 pages, Revision 2005 69 pages; no undefined references).
- **StaLa:** keeps the full treatment as before (user).

#### Third step (2026-11-11)

*User decision: "delete adh_cv, psc, and outcome only (I mean the old redundant outcome only runs; outcome only should still be the headline SCM when it is chosen by holdout)".*

- **Removed from `01_specifications.R`:** the registry entries `adh_cv` (superseded 2026-10-01), `psc` (status `todo`, never implemented) and `outcome_only` (superseded 2026-10-01), plus what only `psc` used: the empty `psc` slot of the base specification, the estimator name `"psc"` and the V option `"identity"`. Comments in `00_`, `20_`, `run_robustness.R` updated. `full_path` (direct weights, outcome-only) stays a selection candidate and the headline wherever the holdout picks it.
- **Kept, now unused:** the two-stage cross-validation machinery that only `adh_cv` used (form `averaged`, V option `cross_validation` in `01_`, `20_`, `run_headline.R`, and the `window_blocks` training windows). Removing it is a larger edit across three scripts; not done.
- **Checks [verified, both vintages]:** every script parses; every remaining specification (17 arm-1, 25 arm-2, including the selection candidates) is `identical()` to its state before the edit apart from the removed empty `psc` slot; `run_targets()` for the headline, `spill_trade`, `rate` and the complement is unchanged; the saved-specification guard passes for all 15 full runs. No estimation was rerun: no fitted specification changed.
- **Later on 2026-11-11: cross-validation code removed** (user: "Also delete the unused cross-validation code that only adh_cv used. Make sure you only delete code that is not needed for anything that is still relevant"). This supersedes the bullet "Kept, now unused" above.
  - `01_specifications.R`: the training window and first validation year in `window_blocks` (`covariate_years` and `in_time_year` stay); the training stage and the outcome average (`"average"`) in `synth_stages()`; form `averaged`, outcome predictor `"average"` and V option `"cross_validation"` from the allowed values and `form_deltas`; the cross-validation checks in `complete_specification()`, `normalization_base_problem()` and `check_stage_windows()`; the branch that gave a cross-validated design no in-time placebo. Also the leftover `"identity"` (penalized SC) in the `full_path` form check and in the V description of `synth_stages()`.
  - `20_est_synth.R`: the training-stage fit in `fit_synth()`, `predictor_key()` (it only compared training and main predictors), the `custom_v` argument of `synth_arguments()`, the training row of `extra$loss` and the fields `dataprep_training`, `synth_training` (read nowhere).
  - `run_headline.R`: the stop for cross-validated V in `run_placebos()`.
  - Kept: the guards in `in_time_specification()` and `13_` `build_panels()` for a specification without an in-time placebo (no design has none now; message and comment reworded), and the description of the old designs above (history).
  - **Checks [verified, both vintages]:** all scripts parse; the 42 specifications are again identical to their state before both edits (apart from the empty `psc` slot), including the Synth stages and in-time stages; the 80 derived specifications per vintage (in-time placebos and every specification moved to the 1984 cutoff of the selection, backdating and holdouts) are identical between the committed code (`fbcbf8a`) and the new code; run targets unchanged; the saved-specification guard passes for 15 full runs. Refits with the new `fit_synth()` (StaLa) reproduce the saved selection fits in `selection_fits.rds` exactly (`identical()` weights and paths): arm-1 `full_path` (pre-RMSPE 3.030100), arm-2 `full_path` (2.908133) and arm-1 `blocks1` with the full V search (3.310737, 14 min; one optimx method hit its gradient-evaluation limit, as in normal runs).
- **`17_adh_real_ppp_gdp.R` archived (2026-11-11; user: "Yes, archive it"):** moved to `Archive/simplification_2026-11-10/R/`. It only defined `read_adh_real_ppp_gdp()` (ADH's common-US-deflator real GDP per capita and a derived total, 1960–1988); no script sourced it and no result used it. `foreign` stays in `00_` (12_ reads the ADH `.dta`). The GDP variables in use are ADH `gdp` (current PPP per capita), `real_gdp_growth` and `real_gdp_index` (§6; context file, entry of 2026-11-11).
- **`Output/selection/selection_fits.rds` (both vintages):** the saved specifications still had the `psc` slot, so `run_robustness.R` would have refitted instead of reusing them. A scratch script removed that slot (fits untouched) and checked that all 6 entries per vintage are `identical()` to the current candidate specifications, i.e. what `35_` now writes.

#### Fourth step (2026-11-11)

*User decision: "clean up 1-3 and 5" (items of the consolidation list of the same day).*

- **Stale outputs archived:** `Output/vintage_rev2005/gfcf_total/mo_concat/` and `.../mo_avg/` (30 files of 2026-11-05; arm-1 multiple-outcome designs superseded since 2026-10-05; no StaLa counterpart, no reader) moved to `Archive/simplification_2026-11-10/Output/vintage_rev2005/gfcf_total/`.
- **`renv.lock`:** `renv::snapshot()` removed `synthdid` (GitHub) and its dependency `mvtnorm`, the only two packages `renv::status()` reported as recorded but unused; 60 lines removed, no other package record changed; renv is in sync again.
- **Unused functions removed** (static parse of every active script): `index_from_log()` (`00_`), `rev2005_gfcf_volume_post()` and `stala_gfcf_new_assets_ratio()` (`10_`, the Revision-2005 GFCF construction superseded on 2026-11-05). A second check finds no newly unused function.
- **Covariate set "adh" and the untargeted characteristics removed:** `covariate_base_sets`, `untargeted_characteristics` and the `untargeted` element of the Synth stages (`01_` `stage_covariates()`, `check_stage_windows()`), the balance-only rows in `20_` `fit_synth()`, and their checks in `13_`, `35_` and `run_headline.R`. The sets in use, "investment" and "investment_without_invest" (variant `rate`), are unchanged; the balance tables keep their `role` column ("predictor").
- **Checks [verified, both vintages]:** all scripts parse; the 42 specifications and the 80 derived specifications (in-time placebos, 1984 cutoff) are identical to before, apart from the removed empty `untargeted` lists (and the `psc` slot of the third step); run targets unchanged; the saved-specification guard passes for 15 full runs. `selection_fits.rds`: the empty `untargeted` lists removed from the saved specifications by a scratch script (fits untouched); all 6 entries per vintage identical to the current specifications. Refits of both `full_path` headlines (all five outcomes) equal the selection's fits exactly and reproduce the saved `weights.csv` and `balance.csv` to CSV precision (at most 5e-16 and 5e-11); every balance row has `role` "predictor". No estimation rerun; no result changed.
- **Later on 2026-11-11 (user: "remove only 7 for now"): normalization option `"pre_period"` removed.** It indexed each unit over its whole fit window; its only variant `norm_preperiod` was dropped on 2026-09-30. Removed from `01_` `normalization_years()`, the in-time placebo's base in `complete_specification()` and the exemption in `normalization_base_problem()`; comment in `13_`. A `normalization_base` that is not consecutive years inside the fit window now stops with the existing message. *Checks [verified, both vintages]:* all scripts parse; 42 specifications, 80 derived specifications and the run targets identical; guard passes for 15 full runs. Items 4 (arm-1 `mo_concat`/`mo_avg` entries) and 6 (level-index switch) stay for now (user).


### Arm-1 multiple outcomes without trade openness (2026-11-12)

*User decision of 2026-11-12 ("Switch to GDP only"), after the assessments of 2026-11-11 (`../project_context.md`, entries of that day).*

- **Change:** arm-1 `mo_concat_gdp` (appendix, fit only) matches GFCF and real GDP (`real_gdp_index`, log index 1976–1978 = 100) only, concatenated and de-meaned; trade openness (ADH `trade`) is dropped. Variant id unchanged; `01_` registry entry and comment, label in `40_` ("MO: GFCF + real GDP").
- **Why [assessment; scratch evidence of 2026-11-11, session scratch, nothing saved]:**
  - Factor structure: the country-specific components of GFCF and real GDP correlate +0.64 (year-to-year changes +0.74); those of GFCF and trade −0.30 (changes 0.00; West10 −0.46, USA +0.06). Trade passed Sun et al.'s held-out diagnostic only weakly.
  - The holdout gain with trade (1984–1988 RMSPE 7.54 / 4.99 against 11.41 / 9.09 without) came with small weight shifts (BEL 0.01 → 0.08) and was not reproduced by any economically related series tried (real long-term rate 12.78 / 10.20, investment share 12.18 / 10.00, AMECO real exports 12.82 / 11.36; industry share 5.97 / 5.75 only through a one-donor fit, BEL 1.00, pre-RMSPE 8.6). The holdout window is the one the estimator selection used, so it must not select auxiliary series.
  - Concatenation, not averaging: GFCF is the only target and GDP a helper series; averaging matches only the mean of the standardized series (holdout with GDP only: avg 12.62 / 12.35, combined 12.35 / 11.82, concat 11.41 / 9.09).
  - Trade openness as a guard against external-demand exposure is not needed: the synthetic controls are at least as open as West10 (balance, 1981–1988: West10 56.5%; `full_path` 62.9% StaLa / 58.5% Revision 2005), and the de-meaned multiple-outcome fit matches openness movements, not levels.
- **Rerun [verified, 2026-11-12, both vintages side by side, every step exit 0]:** `run_robustness.R` (25.9 / 28.1 min; six candidate rows per vintage from the selection), `42_`, `45_`, `40_`; catalogues recompiled (62 / 69 pages, no undefined references).
- **Results (StaLa / Revision 2005):** pre-RMSPE 3.005 / 2.454 (headline 3.030 / 2.484); mean gap −5.47 (1989–2002) / −4.84 (1989–2006), before −6.34 / −6.25 (headline −4.88 / −4.04), inside the headline's placebo range; weights GRC .307, CHE .274, NLD .206, ITA .200, BEL .013 / ITA .269, GRC .259, CHE .228, NLD .170, AUS .074; 1984–1988 holdout RMSPE of GFCF 11.41 / 9.09 (headline 11.59 / 9.65; rank 1 of the two arm-1 runs); held-out fit (Sun et al.) of GFCF under the GDP weights 0.325 / 0.268 SD against 0.581 / 0.460 for uniform weights; first singular value 78% of the stacked matrix.
- **Against the state before (snapshot of `Output/` taken before the rerun):** every changed CSV row is an arm-1 `mo_concat_gdp` row (robustness table, paths, weights, `tab_robustness_all*`, `holdout_mo/`, `diagnostics/mo/`; the trade rows of the diagnostics are gone). Everything else, including the selection and every other robustness row, is unchanged; other differences are run records and figure PDFs (dates).
- **Holdout ranks in `42_` fixed (2026-11-12; user: "Yes, fix it").** Since 2026-11-10 `mo_concat_rate` (nominal rate, pp of GDP) was ranked together with the log-point runs in `holdout_mo_summary.csv` (`rank_main`, `rank_branches_pooled`, arm 2) and came first (0.64). The ranks now cover the runs on the volume index only; a rate run keeps its RMSPE, gets no rank and a note. New column `outcome_measure` in the four `holdout_mo_*.csv` files. *Rerun [verified, both vintages, exit 0]:* `42_` and `46_`; every value identical apart from the rank and note columns; `46_` tables unchanged; no thesis table uses the ranks.

### Follow-ups to the code audit of 2026-11-12

*User request of 2026-11-12 ("Make the two small fixes", "change the multiple outcome runs such that they reuse the same weights while changing minimal code").*

- **Multiple-outcome weights fitted once per run.** The weights of `fit_multiout()` depend only on the fitted and auxiliary series, not on the reported outcome. `run_multiout_full()` (`run_headline.R`) refitted them for every reported outcome in every run (main fit, in-time placebo, each in-space placebo, each leave-one-out run). It now keeps each run's fit in a list (`fits`, keyed by run and unit) and passes it to the next outcome's call as `fit_multiout(reuse = )`, which takes over its weights (and Sun et al.'s nu) instead of fitting them again. `fit_multiout()` stops if `reuse` belongs to another run (variant, treated unit, donors, fitted series or fit years differ; new field `extra$fit_years`). Same estimator, same estimates, fewer `augsynth` calls. The other callers (`run_robustness.R`, `42_`, `45_`, `48_`) fit one outcome per call and are unchanged.
  - *Checks [verified, 2026-11-12]:* in memory (`mo_concat`, `mo_combined`, arm 2, StaLa), the fits with reused weights equal fresh fits exactly for every other outcome (`identical()` on path, weights, balance, nu), and `reuse` from the main fit is refused for an in-space placebo, the in-time placebo and a leave-one-out run. Rerun of the eight arm-2 multiple-outcome full runs (`run_headline.R`, the `run_all.R` list) in both vintages, exit 0, about 80 s per vintage: `fit.csv`, `weights.csv`, `balance.csv` and `paths.csv` are byte-identical to the outputs of 2026-11-10 in all 16 runs. Weight fits: 237 instead of 1,063 across both vintages. The rewritten run records differ only by date, by the archived Tian et al. files that are no longer in the input manifest, and by the `psc` slot that is no longer in the saved specification (removed 2026-11-10/11; every other field is identical). `30_inference.R` and `40_` read the identical `paths.csv` and were not rerun.
- **Tie-break message (`35_`).** In a tie without a candidate with direct weights, the `tie_break` text credited the preference for direct weights although the first listed candidate is taken (`pick_candidate()` was right). The text now names the rule actually applied; `selection_rule` in `selection.csv` adds "then of the first listed". The current selections (both vintages: `full_path`, a direct candidate, in both arms) give the same `tie_break` text; `35_` was not rerun, so `selection_rule` in the saved `selection.csv` keeps the old wording until the next full run.
- **`HANDIN.md`:** the arm-1 description now says that West10's series is GFCF in the StaLa run but total new fixed assets in the Revision-2005 run (`10_` `build_rev2005_series()`), so the arm-1 vintage comparison changes the concept as well as the vintage.
- **Not changed (assessed as not needed for hand-in):** the audit's suggested extra guards for partial reruns (predictor stages and optimizer settings in the saved-run check, a panel checksum in the selection cache of `run_robustness.R`); `run_all.R` rebuilds everything in order. The conformal figure's split set (Revision-2005 agriculture, 2004) is recorded in `../thesis_writing_notes.md` (A5, CWZ section); no thesis output uses that figure.
- **`41_` comment (user: "Yes, fix comment"):** the comment above the per-year test inversion said the code checks that every accepted set is one interval. It checks the outer bounds against the package's and counts the pieces (noted, not stopped; only the outer bounds are saved and drawn). Comment corrected; code unchanged; the file parses. No rerun needed.

### ±1 SD band of the pre-treatment gap in the path figures (2026-11-15)

*User decision of 2026-11-15, following the supervisor's suggestion to orient the inference on Born et al. (2019): "Das SD-Band sollte in alle Abbildungen eingetragen werden ... standardmäßig ... sd_band = TRUE aber auf sd_band = FALSE setzbar"; "Ich mache es möglichst ähnlich zu Born et al".*

- **What Born et al. (2019) do [verified, paper and replication code `External/Born et al 2019 .../BMSS_replication/SCM/`]:** the shaded band appears only in the figures of the actual series against the doppelganger (Fig. 2, `SCM_Main.m` l. 221 and 235–236; Fig. 7, `SCM_Unmatched_Components.m` l. 167 and 185–192): doppelganger ± one standard deviation of the pre-treatment gap, drawn in grey over the whole plotted window. Their gap, placebo and leave-one-out figures (Figs. 3, 4, 6) have no band. The paper calls the band "a measure of fit prior to the Brexit vote" (p. 2730). Fig. 2 uses `std(x, 1)` (divisor n), Fig. 7 `std(x)` (divisor n − 1).
- **Implementation:** `40_` `band_layer()` draws synthetic West10 ± the SD (divisor n, as in Fig. 2) of the main gap over the fit years (`spec$fit_years`), per series, in `grey80`, under the lines, over the whole plot window. It is used in `fig_path()` (`fig_path_a1`, `fig_path_a2`, `fig_path_a2_mo`, `fig_path_a1_blocks3`, `fig_spill_a1`, `fig_spill_a2`) and in the rate panel of `fig_rate_a1`; the catalogue notes of these figures say what the band is. Following Born et al., gap, placebo, ratio, backdating, leave-one-out and overview figures get no band. Switch: `sd_band <- TRUE` at the top of `run_all.R`, passed to `40_` as the environment variable `SCM_SD_BAND`; `SCM_SD_BAND=FALSE` (or `sd_band <- FALSE`) draws the figures as before. Running `40_` on its own draws the band.
- **Band half-widths, Revision 2005 [verified from `full_path/paths.csv`]:** arm 1 2.48 log points (1970–1988); arm 2 (1976–1988) total 2.55, agriculture 2.80, producing industry 2.24, services 2.64. With divisor n − 1 they would be about 3–4% wider.
- **Checks [verified, 2026-11-15]:** `40_` rerun in both vintages, exit 0 (StaLa 36 figures, 22 tables; Revision 2005 35 figures, 28 tables). Against a snapshot taken before, only the seven band figures (PNG and PDF) and `catalogue.{csv,tex}` changed; all other figures and every table are byte-identical (PDFs of unchanged figures differ only in their creation date and were restored). With `SCM_SD_BAND=FALSE` the StaLa run reproduces every PNG, table and catalogue file of the snapshot byte for byte. Both `catalogue.pdf` recompiled (latexmk, 0 errors).

### First trim of `40_` (2026-11-15)

*User decisions of 2026-11-15, on the review of `40_` as the single reporting channel: drop only what is definitely unnecessary, and decide between the remaining figures later. "I agree that the fig_gap_* plots that show only the gap can go where there are plots that show the same gap alongside placebo gaps"; "The fig_ratios should not go. I would like to include a figure in the appendix that shows the ratio comparison for the different single- and multiple-outcome models"; "the five *_1989_2002 duplicate tables can go". Leave-one-out figures, the spill path figures, the full 3-block set and the rest of the `mo_concat` set stay. So do all `tab_arm2_*` tables and, for now, every other item.*

- **Dropped:**
  - `fig_gap_a1`, `fig_gap_a2`, `fig_gap_a2_mo` and `fig_gap_a1_blocks3` (both vintages). Each design's `fig_placebo_gaps_*` shows the same gap in black. The mean gap that only the arm-1 and 3-block gap notes stated moved into the notes of their placebo figures.
  - The five tables repeated over 1989–2002 (Revision 2005: `tab_arm2_estimators[_all]`, `tab_robustness_a1`, `_a2` and `_all` with the suffix `_1989_2002`). `tab_windows` still reports the headline results over both windows.
  - Code removed with them: `fig_gap()`, `window_robust()`, `to_sub()`, the `window` arguments of `arm2_results()` and the `tab_robustness_*()` functions, and the second `catalogue_entries()` pass.
  - The window route check (`check_window_route()`) now covers the three runs `tab_windows` uses (`full_path` of both arms and `blocks3`).
  - Old files: `Archive/output_trim_2026-11-15/` (moved with `git mv`, README there).
- **New:** `fig_ratios_a2_estimators` (appendix), from `fig_ratios_estimators()`. It shows the post/pre RMSPE ratios of all 9 units and West10's rank for the headline and the three branch-only multiple-outcome designs (concatenated, averaged, combined), by series. The ratios are the saved ones of each run's permutation test, read and checked in `check_run()`; the figure checks West10's rank against `permutation_test.csv`. Nothing is estimated.
- **Small fixes:** the header no longer lists the common-weights check (`43_` archived); `tab_arm2_fit()` reads the holdout file without a leftover `unique(rbind())`; an orphan comment in `tab_robustness_all()` was removed.
- **Checks [verified, 2026-11-15]:**
  - `40_` rerun in both vintages, exit 0 with all built-in checks: StaLa 33 figures and 22 tables (before 36 and 22); Revision 2005 32 figures and 23 tables (before 35 and 28).
  - Against a snapshot taken before, every remaining PNG, table CSV and table `.tex` is byte-identical.
  - `catalogue.{csv,tex}` differ only by the removed entries, the new entry, the two placebo notes with the mean gap, and "ADH 2015 Fig. 3" added to the counterparts of `fig_placebo_gaps_a1` and `fig_placebo_gaps_a2`.
  - Both `catalogue.pdf` recompiled with latexmk: 0 errors, 0 undefined references. The 6 overfull boxes in the Revision-2005 balance-table headers were already there before.
  - No estimation ran, so the pre-1989 holdout fit is unchanged.

### `46_` retired (2026-11-15)

*User: "Now retire 46_ and move its holdout check".*

- **Why:** `46_arm2_comparison_tables.R` was a second writer of final tables next to `40_`. Its six arm-2 tables (plain tabular, effects in % of the synthetic control) overlap `40_`'s `tab_arm2_*` tables (log points, thesis style). `40_` used only its `holdout.csv`, as a cross-check.
- **Moved check:** `40_` `tab_arm2_fit()` now compares, for all nine arm-2 runs, the total holdout RMSPE and the RMSPE pooled over the branches (root mean of the squared branch RMSPEs from `holdout_mo_fits.csv`) with `42_`'s `holdout_mo_summary.csv` (`rmspe_validation_main`, `rmspe_validation_branches_pooled`, `main_outcome` = total). This is `46_`'s own check (pooled vs `42_` summary) without the intermediate copy. It now covers nine runs instead of seven.
  - Before the change, `46_`'s `holdout.csv` equalled the `42_` summary for its seven runs in both vintages (checked to 1e-9).
  - `46_`'s second check (main gaps in `paths.csv` vs the robustness table) is already covered: `40_` checks the mean gaps against `fit.csv` and `robustness_table.csv`.
- **Moved to `Archive/output_trim_2026-11-15/`** with `git mv`, nothing deleted: the script and `Output/tables/arm2_estimator_comparison/` of both vintages. The emptied `Output/tables/` folders are still there locally.
- **Removed from the run:** `run_all.R` no longer runs `46_`. Also updated: `HANDIN.md` (script table), the code-structure tree (§7) and the `01_` comment on the readers of saved runs.
- **Checks [verified, 2026-11-15]:**
  - `40_` rerun in both vintages, exit 0, all checks pass; StaLa 33 figures and 22 tables, Revision 2005 32 and 23.
  - Every PNG, table and catalogue file is byte-identical to commit `71762e1`. The figure PDFs differ only in their creation date and the resulting xref offsets (decompressed streams compared) and were restored from git.
  - `run_all.R` parses.
  - No estimation ran; the pre-1989 holdout fit is unchanged.


### Non-thesis figures removed from the pipeline (2026-11-15)

*User: "At the moment, a bunch of other scripts still generate figures and tables that are not thought for the thesis ... what is the point?", then "Yes, remove them".*

- **Why:** `14_`, `30_`, `35_` and `41_` still drew base-R quick-look figures from before `40_` existed: 452 tracked PNG/PDF files in both vintages, read by nothing. Some disagreed with the thesis versions: the `30_` placebo panels used ADH's 5x pre-MSPE filter, and the CWZ agriculture figure drew one line across a two-piece set. No `.tex` tables were written outside `40_` any more.
- **Change:**
  - Drawing code removed, about 390 lines: `30_` `draw_ratio_dotchart()`, `draw_placebo_gaps()`, `write_figure()` and the title helpers; `41_` `draw_cwz()`, so `41_` no longer sources `30_`; `35_` `draw_selection_gaps()`; `14_` `draw_seam_figure()`, `draw_seam_overview()`, `draw_concept_drift()`, `save_seam_figure()`.
  - The scripts write the same CSVs as before. `in_plot_filter` stays in `permutation_ratios.csv`, where `40_` checks it.
  - The 33 `Figures/` folders moved with `git mv` to `Archive/diagnostic_figures_2026-11-15/` (README there). Committed as `53a9c1a`.
- **Checks [verified, 2026-11-15]:**
  - Reruns all exited 0: `30_` for the twelve full runs of `run_all.R`, `41_` and `35_` in both vintages; `14_` for StaLa. The 73 result CSVs of `30_`, `41_` and `14_` are byte-identical to a snapshot taken before.
  - `35_`: `selection_table.csv`, `selection_paths.csv`, `selection_weights.csv`, `selection_balance.csv` and `selection_fits.rds` are byte-identical. `selection.csv` differs only in its rule text, which now ends "then of the first listed" (the wording in the code since 2026-11-12). Selected designs, runners-up and validation RMSPEs are unchanged.
  - `40_` in both vintages: every PNG, table and catalogue file is identical. The PDFs differ only by creation date and were restored.
  - Run records (`input_manifest.csv`) no longer list the Tian et al. inputs, which were removed on 2026-11-10.
  - The pre-1989 holdout fit is unchanged.

### Simplifications of 2026-11-15

*User decisions: "the duplicated backdated headline should be consolidated such that it is not done twice"; remove the automated `no_shock` switch and keep only the list of shock-affected donors ("agree"); remove the superseded arm-1 `mo_concat`/`mo_avg` ("remove"); keep `mo_concat_noaut` and `mo_concat_gdp`.*

- **Backdated headline fitted once:** `48_backdate.R` no longer refits the headline. It reads the headline's backdated fit from the `backdate` rows of `run_robustness.R` (`Output/summary/robustness_{table,weights,paths}.csv`; new `robustness_backdate_fit()`), after checking that the rows name the headline as their base and match its backdated specification (treatment date, fit years, donors). The complement and the eight MO designs are still fitted in `48_`, which has no other source for them. The old cross-check `check_against_robustness()` is removed, since both now use one fit. `run_robustness.R` must run before `48_` (as in `run_all.R`).
- **Shock-country screen reported only:** the registry entry `no_shock` (status `conditional`, never built) and the automatic Japan rule in `run_robustness.R` (refit without shock donors above 1% weight, `<variant>_without_shock` rows, `japan_rule_triggered` column) are removed. `15_shock_countries.R` still writes the list, and every robustness row still reports `shock_donor_weight`; the run prints the largest such weight (0.000 in both vintages). Status `conditional` dropped from `13_`'s panel check and the registry documentation.
- **Arm-1 `mo_concat`/`mo_avg` removed:** both entries are arm-2 only now; `multiout_delta()` no longer has the arm-1 default auxiliary series (ADH gdp, infrate, trade), so auxiliary series are only those named (the real GDP index). `run_all.R` and `run_headline.R` name `mo_concat`/`mo_avg` without the arm prefix.
- **Checks [verified, 2026-11-15]:**
  - All 32 built specifications per vintage are identical to those of the committed code (every field except the `note` of `mo_concat_gdp`, which was reworded); the `run_all.R` targets resolve to the same 15 full runs.
  - Reruns of `run_robustness.R`, `48_` and `40_` in both vintages exited 0 (`13_` not rerun: only a comment and a status list without members changed).
  - `robustness_{table,weights,paths}.csv`: every cell identical; only the `japan_rule_triggered` column is gone. `backdate_weights.csv`, `backdate_paths.csv`: identical; `backdate_fits.csv`: 6 (StaLa) and 10 (Revision 2005) cells differ by at most 1e-13 (the headline fit is now read back from CSV). Thesis tables: every `.tex` identical, `tab_backdate.csv` differs in the same last digits; PNGs and catalogues identical; the 65 regenerated PDFs differed only by creation date and were restored.
  - The pre-1989 holdout fit is unchanged.
  - Estimated effect: runtime of `48_` a few seconds shorter per vintage (the headline is a direct-weight fit); `run_robustness.R` unchanged (the Japan rule never triggered).
- **Conformal step slimmed (later on 2026-11-15; user: "do the table change ... Also drop our own second grid pass"):**
  - `41_conformal_cwz.R`: the second per-year pass over the whole grid of effects is removed. The per-year p-value of no effect is now one direct test per year (CWZ's pointwise test, null 0); the intervals remain the package's test inversion (CWZ Algorithm 1). Lost with the pass: the count of accepted sets in more than one piece (`cwz_accepted_pieces`, `years_not_one_interval`; Revision-2005 agriculture 2004 had two pieces, now reported by its outer bounds only).
  - `40_outputs.R` `tab_conformal`: the in-time column is dropped (arm 2 could not reject any year with 7 fit years); the table shows mean gap, permutation p, CWZ joint p and CWZ years rejected. The catalogue note is shortened accordingly. `41_` still runs the in-time fit (in `cwz_summary.csv`, not reported).
  - **Checks [verified]:** `41_` and `40_` rerun in both vintages, exit 0; `41_` from 2.3/2.6 to 1.0/1.1 minutes. Every value in `cwz_summary.csv`, `cwz_conformal.csv` and `tab_conformal.csv` is identical to a snapshot taken before; only the removed columns and the two-piece note differ. The 65 regenerated PDFs differed only by creation date and were restored.

### Non-essential checks removed (2026-11-15)

*User: "Remove all checks that are deemed redundant, low, or useful. (Essential checks should stay)", after an inventory of the checks.*

- **Rule:** a check stays if, without it, a wrong number, design, panel or table entry could pass silently; it goes if the error would surface anyway (an R error later on) or cannot occur in the current pipeline.
- **Removed (about 345 lines; 32 comment and code lines rewritten):**
  - Redundant (the same quantity computed twice in one run): the `Y0 %*% w` recheck in `20_` `fit_synth()`; `assert_unique_keys()` directly before `assert_panel_coverage()` in `12_` (real GDP) and `13_` (total GFCF); `30_` `check_against_fit()` and the comparison of `Synth::synth_mspe_test()` with the ratios from `paths.csv` (the p-value is still the package's); `40_` recomputed permutation ratios in `check_run()` and `check_window_route()`; the headline-holdout comparisons with `selection_table.csv` in `42_` and `44_`; `run_robustness.R` `check_against_full_run()`; the comparison of the package's CWZ intervals with a per-year re-inversion in `41_` (the pass itself was removed later, see above).
  - Low: the "source X before Y" guards of 16 scripts; `assert_outputs_writable()` (open-file probe) and its 12 calls; registry guards for options no entry uses (`variant_entry()` argument checks, `todo` status, reserved delta fields, unknown form, form/base misuse, `check_levels`, `identity_fields`); the optimum-RMSPE recheck and the path-length check in `fit_synth()`; "gap = treated − synthetic" in `40_`; the missing-file and missing-row guards of the `only=` refresh.
  - Useful: `check_packages()`; the estimator/outcome/donor argument guards of `fit_synth()` and `fit_multiout()` (the panel-id check stays); the label lookups `unit_name()`/`label_of()` in `40_`; the missing-file messages for the shock-country and trade-exposure lists; the repeated saved-specification check in `30_` `read_placebos()` (once per run folder in `read_run_paths()`).
- **Kept after re-checking (reclassified essential):** `40_` `check_run()`'s reproduction of the synthetic path from the saved weights (the only guard against mislabelled multiple-outcome weights in the tables); the placebo-range check of `run_robustness.R` (stale inference files); the content checks of the shock-country and trade-exposure lists; `40_` `one()`; "variant not defined for arm", "base must be a selection candidate", "unknown variant" and the base-candidate restriction in `01_`; the column check of the `only=` refresh. `40_` `read_run()` still calls `check_saved_specification()` for every file (consolidating it would add code at about ten call sites).
- **Checks [verified, 2026-11-15]:**
  - All 24 scripts parse. Reruns in both vintages exited 0: `13_` (panels), `14_` (StaLa), `30_` for the twelve full runs, `41_`, `42_`, `44_`, `45_`, `run_robustness.R only=timing_1990`, `48_`, `40_`. `35_` and `run_headline.R` were not rerun (only guard lines removed; their functions are sourced by the other steps).
  - Output hashes before and after: the prepared panels have identical data (only two metadata strings changed, the dated notes removed from the code by `405deaa`); `holdout_spill_trade_*.csv` gain the `outcome_measure` column the committed code already writes, all other values identical; `robustness_weights.csv` differs in one value per vintage by a dropped trailing zero (read and rewritten by the `only=` refresh); `input_manifest.csv` files follow the panel fingerprints. Every other result CSV, table and PNG is identical. The CWZ p-values printed by `41_` equal the committed ones; its outputs, `tab_conformal` and the catalogues were rewritten afterwards by the conformal change above.
  - The pre-1989 holdout fit is unchanged.
  - Estimated effect: under 10 seconds per vintage (the removed work is cheap); no output file added or removed.
- **Second pass (later on 2026-11-15; user: "That rule should also take into account whether a wrong number, design, panel, or table entry is plausible as an input ... If however, a step builds directly on output that is entirely dependent on some code in another script from the same project, it is probably okay to take this as true", then "Yes, remove them"):**
  - **Rule:** checks stay for raw and external data, external package behaviour (Synth, augsynth, scinference), settings and command-line targets typed by a person, stale saved outputs after partial reruns (`check_saved_specification()`, the placebo-range check of `run_robustness.R`, 48_'s check of the robustness `backdate` rows, the vintage check of the shock-country list), and the key and coverage checks after transformations. Checks of output produced entirely by project code go.
  - **Removed (231 lines; 63 added, mostly comments and the split of `check_panel()`):** `40_` `check_run()` (paths vs fit.csv, weight units and sum, path reproduction from the saved weights, leave-one-out donors, in-time years, MO weights equal across series, test vs ratios) and `one()` (its calls now use the value directly); `30_` content checks in `read_run_paths()` (outcomes, units, coverage, period labels, missing gaps) and `read_placebos()` (class, failed refits, donors); the panel-id checks in `fit_synth()`/`fit_multiout()` and the coverage asserts in `fit_synth()`; the grid re-check when a panel is loaded (`13_`: `load_panel()` now calls the new `check_panel_id()`, panel id and index scale; the full `check_panel()` still runs at build time for every specification); 48_'s checks that no backdated window reaches the backdate year and that West10's series and the donors equal the full run's; the content checks of the shock-country and trade-exposure lists (`01_`); `35_` `training_specification()`'s window rechecks (the windows come from `complete_specification()`, whose `check_stage_windows()` stays); `41_` period-order and donor-matrix checks.
  - Of this list, the reproduction of the synthetic path from the saved weights had been kept as essential in the first pass; it guards against a labelling bug in project code, and augsynth's unit order is checked in `21_`.
  - **Checks [verified, 2026-11-15]:** all 24 scripts parse. Reruns in both vintages exited 0 (`13_`, `14_` StaLa, `30_` for the twelve full runs, `41_`, `42_`, `44_`, `45_`, `run_robustness.R only=timing_1990`, `48_`, `40_`). Output hashes against a snapshot taken just before: every CSV, table, catalogue, RDS and PNG identical. One StaLa PNG (`fig_placebo_gaps_a1.png`, same lines, slightly different layout) differed after the first run and matched again after a rerun of `40_` (rendering, not code). The 65 regenerated PDFs differed only in their creation date (and the resulting cross-reference offsets) and were restored. The pre-1989 holdout fit is unchanged.
  - Estimated effect: a few seconds per vintage; no output file added, changed or removed.
  - Not itemized yet: about 40 further `check()` calls in `40_` (mostly cross-checks between saved outputs, e.g. robustness table vs fit.csv, concept drift vs 14_'s CSV) and a few elsewhere (`42_` training panel and validation years, `48_` backdated panel, `35_` validation years in the training path, `21_` `reuse`). *Itemized and handled in the third pass below.*
- **Third pass (later on 2026-11-15; user: "Yes, remove them", after the remaining checks were itemized):**
  - **Removed (161 lines; 20 added, comments):** in `40_`, 28 `check()` calls on own output or on files already guarded by `check_saved_specification()`: donor series complete (`donor_matrix()`); West10 equal across runs or designs (`fig_path()` reference, `fig_overview_a1/a2`); the placebo-gap rescaling against the saved ratios (`fig_placebo_gaps()`); one backdate year (`fig_backdate_designs()`, `tab_backdate_summary`, `backdate_note()`); `load_rate()` paths vs fit.csv; `fig_ratios_estimators()` ranks vs the test; the singular-value shares and their recomputation from the saved paths (`fig_mo_singular_values()` no longer takes the runs); `stala_specification()`'s vintage checks; the balance-table checks in `tab_balance()`; the arm-2 holdout against 42_'s summary (`tab_arm2_fit()`, which no longer reads `holdout_mo_summary.csv`); `tab_windows` rows; the two `tab_conformal` checks; the three `tab_blocks3` checks; `spill_note()`'s design check; the catalogue file check. Elsewhere: `35_` validation years in the training path; `42_` training panel and validation years; `48_` backdated panel and `one_value()`; `21_` missing values in `series_matrix()` (its `allow_missing` argument is gone), no matching year in `series_match_years()`, and the `reuse` check; the unknown-estimator fallback in `run_robustness.R` `fit_estimator()`.
  - **Kept in `40_` (19):** external package output (augsynth negative weights, Synth V weights); results the text assumes (selected design `full_path`, complement `blocks3`); hand-typed lists or notes against other scripts' outputs (seam series, singular-value designs, overview design groups, shorter window of the earlier vintage, MO run order, backdate rows present, schooling years); cross-script files without a specification check (backdate outputs vs the headline, concept drift vs 14_ incl. its years, robustness table vs the permutation test and fit.csv, the backdate year). Elsewhere `01_` `selected_variants()`'s candidate check and `21_`'s same-matching-years condition stay.
  - **Checks [verified, 2026-11-15]:** all 24 scripts parse; the same steps as in the second pass rerun in both vintages, exit 0; every CSV, table, catalogue, RDS and PNG identical to a snapshot taken before; the 65 regenerated figure PDFs differed only by creation date and were restored. The pre-1989 holdout fit is unchanged. Estimated effect: a few seconds per vintage; no output file added, changed or removed.


### Backdating figure of the 1970 multiple-outcome designs dropped (2026-11-16)

- **User decision:** "only delete fig_backdate_mo_1970 and its corresponding table for now". The other candidates discussed the same day (`fig_backdate_mo_gdp`, `fig_arm2_estimators_gaps_all`) stay.
- **Change in `R/40_outputs.R`:** `fig_backdate_mo_1970` is no longer written; `tab_backdate_mo` and `tab_weights_backdate_mo` cover only the six designs with a pre-period from 1976 (the 1970 designs had no table of their own, so their rows were removed); catalogue entry and the two table notes updated. The 1970 designs are still estimated, backdated by `48_` and reported in `tab_arm2_estimators_all`, `tab_arm2_fit`, `tab_weights_mo` and `fig_arm2_estimators_gaps_all`.
- **Old files:** `fig_backdate_mo_1970.{pdf,png}` of both runs moved with `git mv` to `Archive/output_trim_2026-11-16/` (README there); nothing deleted.
- **Checks [verified, 2026-11-16]:** `40_` in both vintages, exit 0 (StaLa 32 figures / 22 tables, Revision 2005 31 / 23). Against a snapshot taken before: every PNG identical; the two tables equal the old tables without the 1970 rows; only these tables, the catalogue and `session_info.txt` changed. The 63 regenerated figure PDFs differed only in their creation date (decompressed comparison) and were restored from git. `catalogue.pdf` recompiled: 0 errors; StaLa 58 pages, Revision 2005 57 pages with the 6 overfull boxes of `tab_balance_a2` as before. No estimation ran; the pre-1989 holdout fit is unchanged.

### Lean project (2026-11-16)

- **Goal (user):** the code was "still too comprehensive" compared with other bachelor theses; "The goal is to have a lean project!" The goal is recorded in the root `CLAUDE.md` ("Lean project"): code only for results the thesis reports.
- **User decisions (verbatim excerpts):** "for the multiple outcome designs, mo_concat_gdp, noaut, and _1970 can go"; "the IMF screen can go. Note that I'll simply cite the database and state I checked for shock affected countries, which found Japan to be the only donor afffected"; "I agree to shring 16:_ and drop 44_"; "I agree to the 13_ simplification"; "agree to proposed 01_ changes"; "yes, simplify the headers"; "agree to H" (drop the catalogue). The StaLa run stays for now; a reduced StaLa run is being assessed (root `project_context.md`).
- **Removed designs:** arm-1 `mo_concat_gdp` (arm 1 now has no multiple-outcome design), `mo_concat_noaut`, `mo_concat_1970`, `mo_avg_1970` (with `donor_pool_stan7` and the `_from1970` panels). Arm 2 keeps six multiple-outcome designs with full checks (`mo_concat`, `mo_avg`, `mo_combined` and their `_plus_gdp` versions), their six `_spill` versions and `mo_concat_rate` (fit only).
- **Removed scripts:** `15_shock_countries.R` (IMF screen; §5) and `44_spill_trade_holdout.R`. The arm-2 `spill_trade` holdout that `tab_arm2_spill` shows is now a run of `42_` (not ranked against the designs with all donors). `42_` covers arm 2 only.
- **`01_specifications.R` (1,513 → about 790 lines):** no registry fields `section`, `status` or `note`, no statuses other than "ready", one form per entry, no `anticipation_years`, no `<arm>:<variant>_on_<candidate>` targets, no numeric arm lookup, no level index scale (`index_scale` is "log", `index_unit` a constant), `backdate_year` a constant (1984), no validation of the project's own settings in `complete_specification()`. `specification_differences()` holds the comparison of a saved specification with the current one, used by `check_saved_specification()` and by `run_robustness.R` when it reads the selection's fits.
- **`13_build_panel.R` (573 → about 250 lines):** one panel per arm and outcome measure (panel ids unchanged), no `panel_scope()`, no `panel_info` attribute, a shorter `check_panel()`. **`16_trade_exposure.R` (193 → 68 lines):** same rule and shares; writes only `trade_exposure_wdeu.csv` (five columns).
- **Other scripts:** `run_robustness.R` without the shock-donor column, the `<arm>:<candidate>` base argument and `only=`; `20_` and `21_` without their print-only script modes; `40_` without the catalogue (`catalogue_entries()`, `write_catalogue_tex()`, `overview_entries()`, the note helpers): captions and notes are written in `Thesis/main.tex`. The last catalogues are kept in `Archive/lean_2026-11-16/Output/` for their suggested texts. Shorter headers throughout.
- **Archived (all with `git mv`, nothing deleted):** `Archive/lean_2026-11-16/` (README there).
- **Size:** the 22 active R files have 7,602 lines (5,422 code, 1,716 comment), down from 10,420 (6,952 code, 2,923 comment) in 24 files.
- **Validation [verified, 2026-11-16, R 4.4.3, project renv]:**
  - Every specification still in the registry, with its in-time placebo and its holdout training specification (84 per vintage), is identical to the one the previous code built, apart from the removed metadata fields.
  - `13_` (both vintages): the four panels per vintage contain the same data as before; only the `panel_info` attribute is gone.
  - `16_`: shares and the exposed set (BEL, NLD, AUT, CHE) are identical.
  - `run_headline.R` and `30_` for `selected spill_trade rate` and the six arm-2 multiple-outcome designs, then `run_robustness.R`, `41_`, `42_`, `45_`, `48_` and `14_` (StaLa): all exit 0. Every result file is byte-identical, or identical on all remaining rows, with the removed designs' rows and the columns `section`, `status`, `shock_donor_weight` and `note` gone. `specification.rds` of the rerun designs is rewritten without the removed fields. The arm-1 candidates are again read from `selection_fits.rds`.
  - `42_`'s `spill_trade` run reproduces the archived `44_` values exactly. The holdout ranks of the remaining designs move up because the removed designs no longer take part (Revision 2005: `mo_concat` total rank 2 → 1; `mo_concat_noaut` was 1).
  - `40_` (both vintages): StaLa 32 figures / 22 tables, Revision 2005 31 / 23, as before. Changed are only `fig_arm2_estimators_gaps_all` (two design groups), `fig_mo_singular_values` (two designs) and the tables `tab_arm2_estimators_all`, `tab_arm2_fit`, `tab_arm2_loo`, `tab_weights_mo` and `tab_robustness_all`, which lose the removed designs' rows. Every other PNG and table is identical; the regenerated PDFs of unchanged figures were restored from git (they differed only in creation date).
  - The header edits change comments only: the non-comment parse tokens of all 22 files are identical before and after.
  - Not run: `35_` (unchanged selection) and the full run of the complement `blocks3` (unchanged specification; its saved `specification.rds` keeps the old fields, which the guard does not compare). The pre-1989 holdout fit of every remaining design is unchanged.

### Seam diagnosis shortened; both vintages run in full (2026-11-16)

- **User decision:** a reduced StaLa run (selection, main fits and placebos only) was assessed and dropped, because it would have added code and saved only run time. Both vintages keep running as before. The StaLa run is the check that the thesis results do not depend on using new fixed assets instead of GFCF; its numbers are taken from the existing outputs. The seam diagnosis and the concept drift stay, but `14_` was shortened ("keep seam + drift, but it's still too long").
- **`14_seam_diagnosis.R` (504 → 225 lines):**
  - The Revision-2005 nominal series now come from 10_ `build_rev2005_series("nominal")`, which reads the same sheets with the same checks; the script's own VGRdL readers are removed.
  - Columns no table or figure uses are dropped from the outputs: `vgrdl_block`, `index_gap_points` and `growth_diff_pp` from `seam_series.csv`; the growth-rate ratio, its instability flag, the growth difference, the index-gap statistics, the maximum and the pre/post ordinary shifts from `seam_summary.csv`.
  - `seam_level_shift_1990_1991.csv` duplicated the summary and is archived (`Archive/lean_2026-11-16/`).
  - `seam_concept_drift.csv` keeps one row per scale (`log_index`, `rate`). The "index points" row of the removed level scale and the duplicate rate row are gone.
  - `seam_price_check()` is unchanged.
- **Validation [verified, 2026-11-16]:** `14_` exit 0. `seam_price_check.csv` byte-identical; `seam_series.csv`, `seam_summary.csv` and `seam_concept_drift.csv` identical on every kept column and row (the Revision-2005 levels from `10_` equal the old ones exactly). `40_` (StaLa) exit 0; the PNGs of `fig_seam_overlay`, `fig_seam_shifts` and `fig_concept_drift` are identical. No estimation ran.
- **Comparing the vintages in the text (assessment):**
  - Compare over 1989–2002 in both runs. StaLa ends in 2002; the Revision-2005 values over 1989–2002 are in `tab_windows`.
  - Arm 1 changes concept and vintage together (StaLa GFCF, Revision-2005 new fixed assets); the concept drift (StaLa new fixed assets minus GFCF, same vintage) helps attribute a divergence.
  - Arm 2 is new fixed assets in both runs, so there the comparison tests the vintage only. For the arm-2 total, the concept evidence is the concept drift and the StaLa multiple-outcome runs' `total_gfcf`.
  - Report each run's own holdout selection (`tab_selection`).

### Second simplification: `01_`, `10_`, `12_`, `20_` (2026-11-16)

- **User decision:** "All including 4d" on the proposal recorded in the root `project_context.md` (2026-11-16, "Second simplification proposal").
- **`01_specifications.R` (793 → 677 lines):** `outcome_definition()` keeps the fields other code reads (`measure`, `variable`, `scale`); the source and concept strings, the arm `label` and the registry `description` (read nowhere) are removed. Concepts and sources are documented here (§1–2) and in `SOURCES.md`.
- **`10_data_treated.R` (647 → 226 lines):** one block reader for both vintages (`read_block()`) and one sum check (`check_sum()`). The data checks stay: Länder against the published totals, West10 against the published aggregates, the 1991 overlap of the two Revision-2005 calculations, the chain-linked indices against the published ones, the StaLa branches against the total, and year coverage. Removed: the header, title and unit-cell checks of the fixed raw sheets; the metadata columns; the second real-GDP derivation route (per employed person); the duplicate StaLa catalogue. `build_stala_series()` returns `outcome, year, value, source_block, level_unit`, as `build_rev2005_series()` returns `outcome, year, value, level_unit`.
- **`12_data_covariates.R` (215 → 80 lines):** reads only the ADH variables in use (gdp, trade, infrate, industry, schooling, pop). `invest60/70/80` and `deflator_fred` are no longer read, so the panels lose three unused columns. The codebook table is removed; the source citations stay in the header.
- **`20_est_synth.R` (534 → 444 lines):** the exact-optimum diagnostic of the full-path fits (`outcome_path_optimum()`, LowRankQP) is removed. With it go `rmspe_pre_attainable` in `fit.csv` and in the robustness table, and `synthetic_optimum`/`gap_optimum` in `robustness_paths.csv`. Also removed: the checks of Synth's simplex and of `loss.v` against the computed pre-RMSPE, the unused `extra$loss`, and the wrapper `v_multistart_of()` (`spec$v_search` holds the same settings). The V-search comment is merged into a shorter one. The ascending-controls assertion and the weight-label check (pitfall 9) stay. LowRankQP is no longer listed in `00_setup.R` and `_dependencies.R`; `renv.lock` is unchanged.
- **Size:** the 22 active R files have 6,542 lines (7,323 before).
- **Validation [verified, 2026-11-16, both vintages]:**
  - All 84 specifications per vintage are identical to the previous ones apart from the removed metadata.
  - The loaders return identical series: StaLa real and nominal, Revision 2005 real and nominal, both real-GDP series, the ADH covariates on the kept columns, interest rates and real GDP.
  - `13_`: the eight panels lose `invest60/70/80`; every other column is identical.
  - Reruns of `run_headline.R` and `30_` (`selected spill_trade rate` and the six arm-2 multiple-outcome designs), `41_`, `42_`, `45_`, `run_robustness.R`, `48_` and `14_` (StaLa) all exit 0, and every result file is identical except:
    - `fit.csv` loses `rmspe_pre_attainable`;
    - the robustness table loses `rmspe_pre_attainable`;
    - `robustness_paths.csv` loses `synthetic_optimum` and `gap_optimum`;
    - `specification.rds` of the rerun designs no longer holds the removed fields.
  - `40_`: every figure and table is identical in both vintages.
  - Not rerun: `35_` and the `blocks3` complement run (unchanged results; its `fit.csv` keeps the old `rmspe_pre_attainable` column, which is NA for a V-search design).
  - Run times of this validation: `run_robustness.R` 24/26 min and `48_` 70/72 min (StaLa/Revision 2005), against 14/15 and 6/9 min earlier the same day with byte-identical outputs. The V-search code was not changed, so machine load is the likely cause (not checked).

### Third simplification: checks and unread outputs (2026-11-16)

- **User decision:** "All except 48_" on the inventory of the remaining checks and the third proposal recorded in the root `project_context.md` (2026-11-16). `48_` stays as it is.
- **Checks removed** (they tested the project's own constants or outputs, or repeated a check made elsewhere): the ascending-controls assertion in `20_` (the ids are sorted the line before; the weight-label check stays); the simplex check of the `augsynth` weights in `21_`; the donor-name check of the placebo loop; the SNA93 positivity check and the STAN metadata columns in `11_`; the outcome and total-GFCF missing checks in `13_` (`check_panel()` covers them); the year and key checks of `14_`; the grid checks of `41_`; the cross-checks between saved outputs in `40_` (concept drift, seam sets, design lists, weight sums, gaps against the robustness table, backdating rows). **Kept:** every data check of the loaders (sums against published totals, overlaps, coverage), `check_panel()`, the saved-specification guard, the failed-placebo stop, the negative-weight and full-path checks of `40_`, and the unit checks of the rate exports.
- **`18_prepare_bond_yields.R` archived:** `12_data_covariates.R` reads the OECD EO119 and AMECO exports directly (`read_long_term_rates()`, 80 → 98 lines) and stops on an unexpected unit. The prepared rates file is archived; `run_all.R` has one step less.
- **Outputs no script, table or figure reads, archived (28 files):** `selection_{balance,weights,paths}.csv` (35_ keeps `selection_table.csv`, `selection.csv` and `selection_fits.rds`), `holdout_mo_{weights,paths}.csv` (42_), `mo_{balance,common_components,series_pairs}.csv` (45_, now 38 lines: singular values and held-out fit only) and the six multiple-outcome `balance.csv` files (21_ no longer computes the balance). Columns removed: `west10_ratio_rank` from `fit.csv`; `pre_mspe_multiple_of_treated`, `in_plot_filter` and `units_in_plot_filter` from the permutation files (the plot filter and its registry field `plot_filter_pre_mspe_multiple` are gone; no figure used it).
- **`run_headline.R` (274 → 168 lines):** one loop for Synth and multiple-outcome designs; `run_placebos()` keeps only the failed-placebo stop.
- **`00_setup.R` (433 → 352 lines):** shorter input registry (`raw()` helper), no renv fallback block or package lists (`_dependencies.R` lists the packages for renv), no unused assertions.
- **Size:** the 21 active R files have 5,954 lines (6,542 in 22 files before).
- **Validation [verified, 2026-11-16, both vintages]:**
  - All 84 specifications per vintage are identical apart from the removed plot-filter field; the loaders return identical series, and the rates read from the raw exports equal the archived prepared file (320 unit-years).
  - Full rerun of `13_`, `35_`, `run_headline.R` (all `checks = "full"` designs, `blocks3` included), `30_`, `41_`, `42_`, `45_`, `run_robustness.R` and `14_` (StaLa): every step exits 0. Times StaLa/Revision 2005: `35_` 51/57 min, `run_headline.R` 68/86 min, `run_robustness.R` 13/16 min, the rest under 2 min.
  - Every result file is byte-identical except: `fit.csv` (26 files) loses `west10_ratio_rank` (and, in the `blocks3` file, the stale `rmspe_pre_attainable`); the permutation files (26) lose the plot-filter columns; `specification.rds` lacks the removed field. All remaining columns are identical. `selection_fits.rds` holds identical weights, paths, RMSPEs and statistics, and its specifications pass the saved-specification comparison.
  - `40_` (both vintages, SD band on): every PNG and table is identical; the regenerated PDFs were restored from git (creation date only).
  - The pre-1989 holdout fit of every design is unchanged.

### Fourth simplification: shared helpers, `42_` merged into `48_` (2026-11-16)

- **User decision:** the `/simplify` plan of 2026-11-16, revised after an external review (root `project_context.md`); of the optional output drops only "Merge 42_ into 48_". `seam_concept_drift.csv`, the CWZ in-time rows and intervals, and the `SCM_SD_BAND` switch (HANDIN.md) stay.
- **Label fix (Revision 2005):** the note of `tab_robustness_all.tex` said "Mean gap 1989–2002" (a `\t` in `40_`'s replacement pattern was read as a tab) and the `tab_blocks3.csv` row label said 1989–2002 for the 1989–2006 gap. `40_` now writes the run's post-period directly (`post_period_label()`); both say 1989–2006. The StaLa outputs are unchanged.
- **`42_mo_holdout.R` merged into `48_backdate.R` and archived:** the selection's holdout of the arm-2 designs is the backdated fit over 1984–1988 (`rmspe_placebo` in `backdate_fits.csv`; same specification, `training_specification()`, now in `01_`). `48_` also backdates `spill_trade` and the six `mo_*_spill` designs, takes every full fit from `summary/robustness_*.csv` (one read each, with the stale-run, donor-set and year-coverage checks for every design) and drops the unread columns `donors`, `weight_change` and `gap_full`. `40_` `tab_arm2_fit`/`tab_arm2_spill` read the holdout from there. `holdout_mo_fits.csv` and `holdout_mo_summary.csv` (both vintages) are archived; the holdout of `mo_concat_rate`, which only `holdout_mo_summary.csv` showed (unranked), is not carried over.
- **Permutation p-value:** `30_` computes rank / units for every estimator, which is `Synth::synth_mspe_test()`'s p-value (checked on all 32 saved placebo objects before the change). It now requires one complete path per unit and a finite ratio before ranking, and keeps the stop for fit-only designs. `run_headline.R` no longer saves `placebos_<outcome>.rds`; the 32 files are archived. `permutation_test.csv` loses the unread `statistic`, `gap_unit`, `p_value_smallest_attainable` and `post_years`.
- **Multiple-outcome weights in `run_robustness.R`** are fitted once per design and reused for its other outcomes (as in `run_headline.R`): the multiple-outcome solves fall from 64 to 13 (StaLa) and from 52 to 13 (Revision 2005).
- **Shared helpers:** `source_modules()`, `stack_rows()` and `growth_pct()` (`00_`), `fit_estimator()` (`21_`), `load_panel()`, `training_specification()`, `validation_years` and `vintage_dir()` (`01_`). Estimation scripts no longer source the data loaders `10_`–`13_`.
- **Removed:** in `00_` the Synth ≥ 1.2 check (20_ keeps the exact-version stop), `out_path()`/`prepared_path()`; in `01_` the unread fields `variant`, `run_type`, the stage's V text, `inference$placebo_statistic`/`conformal`, `in_time$panel_id`/`normalization_years`, `v_multistart$rounds`/`genoud` (always 1 and TRUE) and `multiout$fixedeff` (always TRUE); the twelve `mo_*` registry entries are generated by `mo_designs()`; in `20_` the rounds loop and duplicate comments; in `21_` the `fixedeff` branches and unread return fields; in `35_` the 14 unread columns of `selection_table.csv` and the unread columns of `selection.csv`; in `14_` derivable seam columns (`growth_factor_ratio`, `level_ratio_stala_vgrdl`, `stala_block`, the index-point drift); in `16_` the min/max trade shares; in `40_` the column checks of its own inputs (one saved-specification check per run instead of one per file), the shorter-window copies of every run (`window_test()` reuses the loaded paths), duplicate reads, dead code. `_dependencies.R` declares only the packages of the gitignored replication code (renv records Synth's and scinference's dependencies itself; `renv::status()` reports them as used).
- **Kept (external review):** `assert_writable_target()`, the `normalize_index()` length check, the panel-id check of `load_panel()`, the CWZ comparison of scinference's fit with the project's, the specification check of the StaLa runs read for `fig_overview_a1`, `45_`'s design filter.
- **Size:** the 20 active R files have 5,039 lines (5,954 in 21 files before).
- **Validation [verified, 2026-11-16]:**
  - New `48_` (both vintages, exit 0; 7.3 / 10.5 min): all existing rows of `backdate_*.csv` identical; the new holdout of every arm-2 design equals `42_`'s `rmspe_validation` within 1e-13.
  - New `30_` (both vintages, all twelve full runs): `permutation_ratios.csv` unchanged, `permutation_test.csv` identical on every remaining column.
  - In memory, without writing: the four panels of each vintage rebuilt identically; every specification differs from its saved `specification.rds` only in `v_search` (`blocks3`) and `multiout` (the six multiple-outcome designs), the removed fields; main fits of `full_path` (both arms) and three multiple-outcome designs, and the robustness fit of `mo_combined_spill` with reused weights, equal the saved outputs (differences ≤ 5e-14); the StaLa `blocks3` main fit with the single-loop V search picks the same search with the same losses (≤ 4.5e-14).
  - `40_` run on the saved outputs into a scratch folder (both vintages): every `.tex` table and every PNG identical to the project's; CSVs identical apart from `tab_arm2_loo.csv` (unread `gap_without_aut` dropped) and `tab_arm2_fit.csv` (holdout from `48_`, ≤ 1.1e-14).
  - **Full rerun [verified, 2026-11-16/17, `Rscript SCM_Main/run_all.R`, both vintages, every step exit 0]:** StaLa 152 min, Revision 2005 203 min (`35_` 47/72, `run_headline.R` 75/97, `run_robustness.R` 18/19, `48_` 9/12 min). Against git: every result file is identical on all remaining columns; changed only by removed columns are `fit.csv` (14), `permutation_test.csv` (26), `cwz_summary.csv` (4), `v_multistart.csv` (2), `selection.csv`/`selection_table.csv` (2 each), the seam CSVs and `trade_exposure_wdeu.csv`; `backdate_*.csv` gain the seven spill designs (existing rows identical). `robustness_*.csv`, `weights.csv`, `paths.csv`, `balance.csv`, `permutation_ratios.csv` and the panels are byte-identical (the reused multiple-outcome weights included); `selection_fits.rds` holds identical fits. Thesis outputs: all PNGs identical (one Revision-2005 PNG, `fig_mo_singular_values.png`, differed after the full run and matched after a rerun of `40_`: rendering); tables identical except the intended `tab_robustness_all.tex` note, `tab_blocks3.csv` label, `tab_selection.csv` and `tab_arm2_loo.csv` columns and `tab_arm2_fit.csv` (≤ 1.1e-14). Regenerated PDFs restored from git (creation date only). The pre-1989 holdout fit is unchanged.

---

## 5. Donor exclusion rules

*2026-11-16 (user decision, lean project): the IMF screen is no longer computed. `15_shock_countries.R` and its prepared files are archived (`Archive/lean_2026-11-16/`), and the robustness table has no `shock_donor_weight` column. The thesis cites the Laeven–Valencia database and states that Japan (1997 crisis, output loss 45.0%) is the only ADH donor affected in the post-period. The text below is kept as history.*

*2026-11-15 (user decision): the shock-country list of `15_` is reported only (each fit's `shock_donor_weight` in the robustness table); the `no_shock` variant and the automatic Japan rule were removed (§4, "Simplifications of 2026-11-15").*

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
- **Revision-2005 run (since 2026-11-04):** with `SCM_TREATED_VINTAGE=rev2005` the rule is applied over that run's post-period 1989–2006 and written to `Data/Prepared/vintage_rev2005/` (plus `shock_window.csv`, which 01_ `shock_donors()` checks). Result: Japan only, as for 1989–2002. Over 1989–2008 it would flag 12 of the 16 ADH donors (AUT, BEL, DNK, FRA, GRC, ITA, NLD, PRT, ESP 2008; GBR, USA 2007; JPN), one reason the run ends in 2006 (§1, "Treated vintage").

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
| VGRdL Revision 2005 | `Data/Raw/VGRdL/Revision 2005/` | seam diagnosis (`14_`); since 2026-11-04 also the vintage check (`49_`: real new fixed assets, r3b1 15.k/16.k and r1b3 2.k/6.k; GFCF table `1.` for a ratio check); since later on 2026-11-04 the treated series of the Revision-2005 run (`10_` `build_rev2005_series()`: also r1b3 table 5, r3b1 1.1/5.1, r1b1 1.1; §1, "Treated vintage"). *Since 2026-11-05 the run's arm 1 uses total new fixed assets, so r1b3 tables 1 and 5 are no longer read by it (§1, "Treated vintage").* |
| OECD SNA93 Table 1 | `Data/Raw/OECD/OECD SNA93.csv` | arm-1 donors; rate denominators; donors' `gfcf_share` covariate (`P51/C` over `B1_GE/C`); `DEU` `P51`/`V` for the OECD comparison of `49_` (since 2026-11-04) |
| OECD STAN08BIS | `Data/Raw/OECD/OECD,DF_STAN08BIS,...csv` | arm-2 donors; `DEU` for the OECD comparison of `49_` (since 2026-11-04) |
| ADH covariates | `Data/External/Abadie et al 2015/repgermany_updated.dta` | covariates `gdp`, `trade`, `infrate`, `industry`, `schooling` (`invest60/70/80` carried, not used; stored as shares for 1960s/70s and in percent for the 1980s); `pop` for the Table 2 donor mean; MO auxiliary outcomes (`gdp`, `infrate`, `trade` are complete for 1970–1989) |
| Tian et al. data | `Data/External/Tian et al 2026/Data_Germany/` | used only by `mo_tian` (2026-09-30): `R/12_data_covariates.R` (`tian_matching_variables()`) builds Tian et al.'s nine outcomes from `all.xlsx` and their `repgermany.csv` as in `Germany.R`; `R/13_build_panel.R` (`build_tian_outcomes()`) writes them for 1985–1988 to `Data/Prepared/tian_outcomes_1985-1988.csv`. Only 1985–1990 exist, so they cannot enter the 1970/1976 designs. Cite Tian, Lee and Panchenko (2026) and OECD (SOURCES.md §4.5). |
| CEPII TRADHIST v4 | `Data/Raw/CEPII/TRADHIST_v4.dta` | `spill_trade` rule (§5) |
| Long-term interest rates (OECD EO 119 `IRL`, AMECO `ILN`) | `Data/Raw/Bond Yields/` → `R/18_prepare_bond_yields.R` → `Data/Prepared/long_term_interest_rates_annual_1970_1988.csv` | covariate `real_long_rate` (since 2026-10-05; `SOURCES.md` §3.9). *2026-11-16: `18_` and the prepared file are archived; `12_data_covariates.R` reads the two exports directly (§4, "Third simplification").* |
| AMECO real GDP (`OVGD`) and unemployment (`ZUTN`) | `Data/Raw/Bond Yields/ameco0_csv/AMECO6.CSV`, `AMECO1.CSV` → `R/19_prepare_ameco_macro.R` → `Data/Prepared/ameco_macro_annual_1970_1988.csv` | covariate `real_gdp_growth`; untargeted `unemployment_rate` (since 2026-10-05; `SOURCES.md` §3.10). *Later on 2026-10-05: only `unemployment_rate` is used; the growth column stays in the file but is not read into the panels.* *Later still on 2026-10-05: `unemployment_rate` dropped as well (user decision); `19_` and its file are kept but no longer used by the pipeline.* *2026-10-06 (user decision): `19_` and the prepared file removed (recoverable from commit `fc4a322`); the raw AMECO files are untouched, and `AMECO13.CSV` (`ILN`) still feeds `18_`.* |
| Real GDP (since 2026-10-05) | donors: `Data/Raw/OECD/OECD SNA93.csv` (`B1_GE`/`V`, `11_` `read_sna93_donors()`); West10: StaLa `BIP/` files (`10_` `build_stala_real_gdp()`, derived) → `12_` `read_real_gdp()` → panels | covariate `real_gdp_growth` (from 1971); series `real_gdp_index` (`mo_concat_gdp`) |
| Arm-2 total GFCF (since 2026-10-08) | West10: StaLa real GFCF, the arm-1 treated series (`13_` `west10_real_gfcf()`); donors: STAN total GFCF, the levels of `new_assets_total` | column `total_gfcf` of the arm-2 volume-index panels (1976–1978 = 100): reported, not fitted, by the arm-2 MO runs (SOURCES.md, prepared panels) |
| Bundesbank, Fachserie 18 | `Data/Raw/Bundesbank/`, `Data/Raw/Destatis/` | descriptive chapter only |

### Candidate long-term interest-rate predictor (annual input prepared; not yet used in SCM)

The directly verified institutional-source combination for the ADH-16 donor pool
and treated West Germany is **OECD Economic Outlook 119 plus European Commission
AMECO**. These are candidate *annual nominal long-term interest rates* (OECD's
series is explicitly a government-bond rate), used as a proxy for financing
conditions, not firms' borrowing rates.
The selections below were checked in the publishers' explorers on 2026-10-02;
the OECD and AMECO releases can subsequently be revised.

| Explorer and exact dataset | Select in the explorer | Needed observations and definition |
|---|---|---|
| [OECD Data Explorer — Economic Outlook 119](https://data-explorer.oecd.org/vis?bp=true&df%5Bag%5D=OECD.ECO.MAD&df%5Bds%5D=dsDisseminateFinalDMZ&df%5Bid%5D=DSD_EO%40DF_EO&dq=CHE..A&lo=5&lom=LASTNPERIODS&ly%5Bcl%5D=TIME_PERIOD&ly%5Brw%5D=MEASURE%2CCOMBINED_UNIT_MEASURE&snb=3&to%5BTIME_PERIOD%5D=false&vw=tb); SDMX dataflow `OECD.ECO.MAD,DSD_EO@DF_EO,1.5` | **Measure** → **Monetary data** → **Long-term interest rate on government bonds** (`IRL`); **Frequency of observation & Time period** → **Annual**, Start **1980**, End **1988** (clear the default “Last 5 period(s)”); **Reference area** → AUS, AUT, BEL, DNK, FRA, ITA, JPN, NLD, NZL, NOR, PRT, ESP, CHE, GBR, USA. Apply the filters and download the selected data. | All 15 listed donors have 1980–1988 values (135/135 country-years). The explorer displays the unit as **Points** (annual nominal interest-rate levels, numerically percentage points). Greece and Germany have no 1980–1988 `IRL` observations in this release. [Exact SDMX CSV query](https://sdmx.oecd.org/public/rest/data/OECD.ECO.MAD,DSD_EO@DF_EO,1.5/.IRL.A?startPeriod=1980&endPeriod=1988&dimensionAtObservation=AllDimensions&format=csvfile) (all areas; filter to the 15 codes). This is **Economic Outlook**, not the `OECD.SDD.STES:DSD_KEI@DF_KEI(4.0)` / `IRLT` Key short-term economic indicators export. |
| [European Commission Economy and Finance Data Browser — AMECO → Monetary Variables → Interest rates](https://webgate.ec.europa.eu/ecfin/redisstat/databrowser/view/ameco_chapter13-02/default/table?lang=en&category=CHAPTER13); online data code `ameco_chapter13-02` | **AMECO item** → **[ILN] Nominal long-term interest rates**; **AMECO reference area** → **[D_W] West Germany** and **[GRC] Greece**; **Time period or range** → **1980–1988**. Keep **Frequency: Annual**, **AMECO transformation: Levels (and moving arithmetic mean for time periods)**, **AMECO unit: Original units (e.g. national currency, persons, etc.)**, and **AMECO reference: No reference**. Select the explicit **West Germany** entry, not **[DEU] Germany ("linked")**. | Both series have 1980–1988 values (18/18 country-years), in **percent**. In the [Spring 2026 AMECO download](https://economy-finance.ec.europa.eu/economic-research-and-databases/economic-databases/ameco-database/download-annual-data-set-macro-economic-database-ameco_en) (last update 2026-06-03), choose **Monetary Variables**; `ameco13.zip` contains `AMECO13.TXT`, with series codes `D_W.1.1.0.0.ILN` and `GRC.1.1.0.0.ILN`. |

The earlier 1980–1988 check found 153/153 treated-plus-donor observations in
those selected exports (recorded in `../project_context.md`, 2026-10-02 “direct
OECD Economic Outlook plus AMECO yields” audit). **Update 2026-10-04:** the
broader local Economic Outlook 119 export under `Data/Raw/Bond Yields/` has
`IRL` for all 15 OECD donors back to 1970; the extracted AMECO `AMECO13.CSV`
has `D_W` West Germany from 1970 and `GRC` Greece from 1973. To reproduce the
broader OECD extract in the explorer, change the table's Start selection to
**1970**; for AMECO select **1970–1988** and expect Greece to be missing in
1970–1972. `R/18_prepare_bond_yields.R` reads these local files and writes
`Data/Prepared/long_term_interest_rates_annual_1970_1988.csv`: 320 observed
unit-years, 17 units, no imputation or averaging. Both the earlier proposed
four-year rate windows and the usual 1976–1983 / 1981–1988 main-predictor
windows now have complete data. The 1972–1979 rate window of the existing
arm-1 in-time placebo still lacks Greece 1972. Source definitions, geography
and instrument comparability remain qualifications; see `../SOURCES.md` §3.9.
No estimation specification or existing SCM script has been changed.
*Update 2026-11-16 (§4, "Third simplification"): `18_` and the prepared file are archived; `12_data_covariates.R` `read_long_term_rates()` reads the same local exports and returns the same 320 unit-years.*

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

*Post-1991 vintage divergence: a limitation to mention briefly (user decision
2026-10-06; `Output/diagnostics/seam/seam_series.csv`).*
- **Nominal, the comparison to cite:** StaLa and Revision 2005 agree closely
  until 2000 (RMS index gap 1970–1989 0.10 points, 1970–1989 mean = 100). The
  2001 value was revised: StaLa lies 5.0 points below Revision 2005 in 2001
  and 2002 (total new fixed assets; mean gap 1990–2002 −0.9). By branch:
  services −8.1 / −6.9 points in 2001 / 2002, producing industry +4.0 / +1.0,
  agriculture about 0.
- **Real** (recorded 2026-09-26, no longer produced): −14.3 points in 2002,
  mean −7.0 over 1990–2002. This includes the volume method as well as the
  data revision: StaLa uses fixed 1995 prices, Revision 2005 chain-linked
  volumes (self-chained for West10). In ordinary years the real growth
  difference drifts by −0.44 pp a year, the nominal one by −0.06 pp.
- **Why nominal (decision 2026-09-27; §9 pitfall 10):** nominal values are
  additive current-price data in both vintages, so differences reflect data
  revisions only. A real comparison mixes in the change of volume method and
  needs a self-chained West10 index. The SCM outcome itself is real (1995
  prices), so the nominal check measures the data revision, not how the real
  outcome would look in the newer vintage.
- **Why new fixed assets only (verified 2026-10-06):** Revision 2005 has no
  full GFCF before 1991. `vgrdl_r3b1_bs2006.xlsx` (1970–1991) carries
  investment only as "Bruttoanlageinvestitionen – Neue Anlagen" (tables 15–16);
  GFCF appears only in `vgrdl_r1b3_bs2010_0.xlsx` (1991–2008). So no GFCF series
  in this vintage covers 1970–2002, and arm 1 is checked only through new fixed
  assets.
- **Relevance:** on the newer vintage West10 would sit higher in 2001–2002, so
  the arm-2 gap would be less negative in those two years. The nominal
  revision (−0.9 points on average over 1990–2002) is small against the arm-2
  headline gap (−5.1); the real difference including the method change
  (−7.0) is not.
- *Update 2026-11-04 (`49_`, §4 "Vintage check (`49_`)"; user: "I need to report
  the vintage issue differently"):* the real comparison is produced again,
  now with its effect on the estimates. On the Revision-2005 series the
  headline gaps are arm 1 −0.56 instead of −4.88 and arm-2 total −0.38 instead
  of −3.40 (1989–2000: −2.54 → +0.96 and −2.10 → +0.23), so the vintage moves
  the whole post-period mean, not only 2001–2002. Producing industry moves
  from −18.91 to −16.45. The OECD's own German data follow Revision 2005 (STAN
  identical; SNA93 within 0.03–0.16 pp a year); StaLa grows 0.36–0.39 pp a
  year slower. How to report it is open (user, §10).

**Aggregation of STAN donor volumes (explain briefly in the thesis).**
- STAN `GFCK` volumes are chain-linked and not additive, so producing industry (`1041` + `4500`) is not a plain sum. `R/11_data_donors.R` (`aggregate_volumes()`) follows the OECD STAN procedure (Horvát and Webb 2020, OECD STI Working Paper, https://doi.org/10.1787/ece98fd3-en, §5.2 step 7 and Annex 6): chained Laspeyres over previous-year prices by default, chained Fisher for USA, plain sum for ESP (fixed-base volumes, additive in the data).
- Check: the same method rebuilds the published STAN total `0199` from the four branches within 0.006% (0.13% for USA); a plain sum misses by up to 1.07%.
- Thesis wording (draft): "Sectoral donor investment volumes from OECD STAN are chain-linked and therefore not additive. Where a branch aggregate is not published (producing industry = industry including energy plus construction), it is aggregated following the OECD STAN procedure (Horvát and Webb 2020): components are converted to previous-year prices, summed and chain-linked (Laspeyres), with a Fisher chain for the United States and a plain sum for Spain, whose volumes are fixed-base, in line with national practice."

---

## 7. Code structure

Planned structure; scripts marked *(done)* exist, the others are placeholders.
*Status 2026-10-29:* the placeholders `22_est_psc.R` and `23_est_sdid.R` will
not be created (no further estimators, user 2026-10-21); every other script
listed exists. Added to the listing on 2026-10-29: `35_`, `48_`,
`_dependencies.R` and the current output folders.

```
SCM_Main/
├── README.md                 # this file
├── run_all.R                 # the whole pipeline in one command, per vintage or both, with step times (2026-11-10)
├── run_headline.R            # full-treatment variants step by step: fit, ADH Tables 1-2, placebos, LOO (done); MO variants via run_multiout_full() (2026-10-08); since 2026-11-16 one loop for both estimators (21_ fit_estimator()), multiple-outcome weights reused across outcomes, no placebo RDS
├── run_robustness.R          # main fit of every registered design -> robustness table; variants on the selected candidate (since 2026-10-06; shock-donor weight, `<arm>:<candidate>` and `only=` removed 2026-11-16); multiple-outcome weights fitted once per design (2026-11-16)
├── R/
│   ├── 00_setup.R            # paths, packages, seed, assert_*/write helpers (done); since 2026-11-16 paths, raw-input registry, seed, source_modules(), assertions, writers and shared helpers (stack_rows(), growth_pct()); no package checks
│   ├── 01_specifications.R   # base_specification(arm), variant registry (modifyList deltas) (done); since 2026-11-16 also load_panel(), training_specification(), validation_years and vintage_dir(); the mo_* entries from mo_designs()
│   ├── 10_data_treated.R     # StaLa loaders (done); since 2026-11-04 the Revision-2005 series and the vintage dispatcher build_treated_series()
│   ├── 11_data_donors.R      # SNA93, STAN loaders (done)
│   ├── 12_data_covariates.R  # ADH covariates / MO auxiliary outcomes (done); Tian et al.'s OECD outcomes removed 2026-11-10
│   ├── 13_build_panel.R      # build_panels() -> Data/Prepared/<panel_id>.rds (Revision-2005 run: Data/Prepared/vintage_rev2005/); load_panel(spec) (done; moved to 01_ 2026-11-16); build_tian_outcomes() removed 2026-11-10; one panel per arm and outcome measure, `panel_info` attribute and `_from1970` panels removed 2026-11-16
│   ├── 14_seam_diagnosis.R   # StaLa vs VGRdL Rev. 2005, nominal, total + 3 branches; StaLa price check (done); since 2026-11-16 reads Revision 2005 through 10_ build_rev2005_series(), fewer statistics (225 lines; 202 since the fourth simplification)
│   ├── (15_shock_countries.R) # IMF crises -> shock_countries (done); archived 2026-11-16 to Archive/lean_2026-11-16/R/
│   ├── 16_trade_exposure.R   # TRADHIST -> trade_exposure_wdeu (done)
│   ├── (17_adh_real_ppp_gdp.R) # ADH real PPP GDP helper (functions only; never used by the pipeline); archived 2026-11-11 to Archive/simplification_2026-11-10/R/
│   ├── (18_prepare_bond_yields.R) # OECD/AMECO long-term rates -> Data/Prepared (done); archived 2026-11-16, 12_ reads the rates directly
│   ├── (19_prepare_ameco_macro.R) # AMECO real GDP growth, unemployment -> Data/Prepared (done 2026-10-05; unused since later that day; removed 2026-10-06, user decision)
│   ├── 20_est_synth.R        # fit_synth(panel, specification, treated, donors, outcome) (done)
│   ├── 21_est_mult_outcomes.R # fit_multiout(...) -> augsynth::augsynth_multiout (since 2026-10-05; before: Tian et al.'s fn_W); mo_* variants; Sun et al. diagnostics (done); fit_estimator() dispatches to fit_synth() or fit_multiout() (2026-11-16)
│   ├── (22_est_psc.R)        # fit_psc(...)       -> authors' pensynth code (not created; closed 2026-10-21; registry entry removed 2026-11-11)
│   ├── (23_est_sdid.R)       # fit_sdid(...)      -> synthdid (not created; closed 2026-10-21; registry entry and package removed 2026-11-10)
│   ├── 30_inference.R        # ADH permutation from paths.csv, p = rank / units as Synth::synth_mspe_test() (since 2026-11-16 for every estimator; placebo objects no longer read)
│   ├── 35_estimator_selection.R # Kaul et al. holdout selection of the candidates -> Output/selection/ (done 2026-10-01; reliability (genoud) step removed 2026-11-08; rate mode removed 2026-11-10); since 2026-11-16 writes selection_table.csv, selection.csv and selection_fits.rds only
│   ├── (36_placebo_check.R)  # own fit_synth() placebo loop against Synth::synth_placebos() (check); archived 2026-11-08 to Archive/v_search_checks_2026-11-08/
│   ├── (37_mscmt_check.R)    # MSCMT::improveSynth() and exact inner W for the blocks main fit (check); archived 2026-11-08
│   ├── (38_donor_order_check.R) # main fit and package placebo test under random donor orders (robustness); archived 2026-11-08
│   ├── (39_conformal_band.R) # Synth 1.2-0 prediction band (synth_inference) with in-time diagnostic; archived 2026-11-10 to Archive/simplification_2026-11-10/
│   ├── 41_conformal_cwz.R    # CWZ conformal inference (scinference) for the headline (direct weights only), in-time diagnostic (comparison with the band removed 2026-11-10)
│   ├── (42_mo_holdout.R)     # arm-2 multiple-outcome runs and headline fitted to 1983, held out 1984-1988 (done 2026-10-05); merged into 48_ and archived 2026-11-16 to Archive/lean_2026-11-16/R/
│   ├── (43_common_weights.R) # arm-2 branches with the total's weights, Born et al. 2019 (done 2026-10-06); archived 2026-11-10 to Archive/simplification_2026-11-10/
│   ├── (44_spill_trade_holdout.R) # spill_trade and headline fitted to 1983, held out 1984-1988 (done 2026-10-06); archived 2026-11-16 to Archive/lean_2026-11-16/R/
│   ├── 45_mo_diagnostics.R   # Sun et al. low-rank diagnostics (singular values, held-out fit) to Output/diagnostics/mo/ (done 2026-10-08; balance tables and factor split removed 2026-11-16)
│   ├── (46_arm2_comparison_tables.R) # appendix tables of the arm-2 estimator comparison (.csv/.tex) to Output/tables/arm2_estimator_comparison/ (done 2026-10-08); retired 2026-11-15 to Archive/output_trim_2026-11-15/ with its outputs (40_'s tab_arm2_* replace it)
│   ├── (47_log_index_check.R) # headlines refitted on a log index, compared with the index (done 2026-10-09); moved to Archive/level_index_2026-10-24/R/ on 2026-10-24 (user request; level-index code only), outputs kept in Output/diagnostics/log_index/
│   ├── 48_backdate.R         # backdated fits (placebo date 1984) carried through the post-period, for the combined in-time/backdating figures (done 2026-10-28) -> Output/diagnostics/backdate/; since 2026-11-16 also the arm-2 holdout (42_ merged)
│   ├── (49_vintage_check.R)  # headlines refitted with West10 from VGRdL Revision 2005; OECD's German series against both vintages (done 2026-11-04); archived 2026-11-10 with Output/diagnostics/vintage/
│   ├── _dependencies.R       # library() declarations for renv's scan of the gitignored replication code (never sourced; since 2026-11-16 gtools and xtable only)
│   └── 40_outputs.R          # thesis figures and tables from saved outputs (ggplot2; done 2026-10-26) -> Output/thesis/; overview figures fig_overview_a1/_a2 in the Revision-2005 run (2026-11-08); catalogue.csv/.tex/.pdf removed 2026-11-16 (archived); shorter window by window_test() and the holdout from 48_ (fourth simplification, 2026-11-16)
├── Data/
│   ├── Raw/                  # as delivered, read-only
│   ├── External/             # third-party data, read-only
│   └── Prepared/             # derived panels
└── Output/
    ├── gfcf_total/<variant>/ # run_headline.R (full_path, blocks3, spill_trade, rate; two_avg removed 2026-10-06): fit.csv, weights.csv (ADH Table 1), balance.csv (ADH Table 2),
    │                         #   v.csv, paths.csv (main, in-time, in-space, LOO; default and optimum path),
    │                         #   specification.rds, run record; inference/ (30_: permutation tables; base-R figures until 2026-11-15, archived)
    ├── new_assets_branch/<variant>/  # the same, one block per outcome
    ├── diagnostics/          # seam diagnosis, holdout_mo (42_; archived 2026-11-16), holdout_spill_trade (44_); optimizer and holdout outputs archived 2026-10-06; mo (45_), log_index (47_, archived script), backdate (48_), vintage (49_) (holdout_spill_trade archived 2026-11-16)
    ├── selection/            # 35_: selection_table.csv, selection.csv (selected candidate and runner-up), selection_fits.rds (full-period fits of every candidate, read by run_robustness.R; 2026-11-10); search_check.csv archived 2026-11-08, rate/ archived 2026-11-10
    ├── (tables/)             # 46_: arm2_estimator_comparison/ (.csv/.tex); archived 2026-11-15 with 46_
    ├── (covariates_adh/)     # runs with SCM_COVARIATES=adh; switch retired and folder archived 2026-11-10
    ├── vintage_rev2005/      # the same structure for the Revision-2005 run (SCM_TREATED_VINTAGE=rev2005, since 2026-11-04)
    ├── summary/              # run_robustness.R: robustness_table.csv, robustness_weights.csv, robustness_paths.csv, run record; robustness_<arm>-<candidate>_.../ for a non-selected base (§2.1)
    └── thesis/               # 40_ (2026-10-26): figures/<id>.{pdf,png}, tables/<id>.{tex,csv}, catalogue.csv/.tex/.pdf, run record (catalogue archived 2026-11-16 to Archive/lean_2026-11-16/Output/)
```

Code folder and file names are English.

**Numbering scheme.** A script's number prefix gives its role, not its place in the run order:
- `00`–`01`: setup and the specification registry.
- `1x`: data. Loaders (`10`–`12`, functions only), panel building (`13`), the seam diagnosis (`14`) and the inputs of the donor exclusion rules and covariates (`15`, `16`, `18`).
- `2x`: estimators (`20`, `21`; functions only, sourced by `run_headline.R` and `run_robustness.R`).
- `3x`: inference and estimator selection (`30`, `35`).
- `4x`: thesis outputs and post-estimation checks. `40_outputs.R` was reserved for the thesis figures and tables before the checks `41`–`48` were added, so it has the lowest number of the block but runs last.

The run order follows the dependencies and is set in `run_all.R` (see "Current status" for the run order). For example, `13_` runs after `16_` because it reads its output. Gaps in the numbering belong to scripts that were archived, removed or never created (in parentheses in the listing above). Numbers are not reassigned, so that dated entries in this README and in the root `project_context.md` keep pointing to the right script.

**Design principles.**
1. **The specification is the single source of truth.** Each specification is a plain list. Variants are `modifyList(base_specification(arm), delta)`; `complete_specification()` derives every window from the choices. Each result folder holds its `specification.rds`.
2. **All estimators share one interface.** Every `fit_*()` takes `(panel, specification, treated, donors)` and returns the same object: `weights`, `path` (year, treated, synthetic), `gap`, `rmspe_pre`, `rmspe_post` and `extra`, so placebos and leave-one-out call the same code. `fit_synth()` also takes `outcome` (arm 2 has four outcomes, fitted separately).
3. **Preparation is separate from estimation.** Panels are built once into `Data/Prepared/`, and estimation only reads them. Raw inputs are checked only when a loader reads them (`input_file()`), so estimation runs from the committed panels without the raw data.
4. **Plain entry scripts, no framework.** `run_headline.R` runs the headline, and any variant with `checks = "full"` given as an argument, step by step (specification → panel → `dataprep()`/`synth()` → path, fit, ADH Tables 1–2 → in-time and in-space placebos, leave-one-out → results and run record). `run_robustness.R` fits every variant once for the robustness table, on the selected candidates by default or on the candidates named as `<arm>:<candidate>` (§2.1); `30_inference.R` tests. Figures get an equally short script. A caching runner (`run_variants()`, cache keys) was planned and dropped as unnecessary for this project (user decision 2026-09-30).
5. **Explicit seeds** where anything is stochastic, and a run record (input MD5s, `sessionInfo()`) next to every result.

**Prepared panels (`R/13_build_panel.R`).**
- A panel depends only on arm, outcome measure and normalization window, as `panel_id` encodes (e.g. `gfcf_total_index_1976-1978`, `gfcf_total_rate`). Each panel holds all outcomes and the full donor pool of its arm (ADH-16 / STAN-8), so donor exclusions, leave-one-out and outcome selection happen at estimation. Years 1965–2002; outcomes from 1970 (arm 1) / 1976 (arm 2). *Exception since 2026-10-05:* a specification that starts before its arm's first data year gets its own panel with its own donor pool, marked `_from<year>` (`panel_scope()`); at present `new_assets_branch_index_1976-1978_from1970` (West10 + STAN-7, outcomes 1970–2002) for `mo_concat_1970`/`mo_avg_1970`. Its 1976–2002 values equal the main arm-2 panel's.
- Long format, one row per outcome × unit × year. Volume-index panels: `level_real`, `investment_index`. Rate panels: `investment_nominal`, `gdp_nominal`, `investment_rate` = 100 × investment / total GDP (branches also over total GDP). Both carry `level_unit`, the ADH predictors, ADH `pop` (not a predictor; it weights the donor mean in the ADH Table 2 balance table, using the last pre-treatment year where ADH use 1990) and the investment covariate `gfcf_share` (100 × nominal GFCF / nominal GDP, the total economy; West10 from StaLa, donors from SNA93 `P51/C` over `B1_GE/C`; complete 1970–2002, NA before; equal to the arm-1 rate outcome). Since 2026-10-05 also `long_term_rate`, `real_long_rate` (= `long_term_rate` − `infrate`), `real_gdp_growth` and `unemployment_rate`, 1970–1988 only (NA otherwise; Greece's rates from 1973, unemployment from 1972); the old columns are unchanged (checked against the previous panels).
- Rate sources: West10 StaLa nominal investment over same-vintage StaLa nominal GDP; arm-1 donors SNA93 `P51/C` over `B1_GE/C`; arm-2 donors STAN nominal `GFCF` over SNA93 `B1_GE/C` (a guard checks STAN total GFCF against SNA93 `P51/C` to catch currency or unit mismatches).
- **ADH covariates are kept as published for all years.** The treated unit's values from 1989 on are in the panel but **must not be used** as predictors or reported as effects (§9, pitfalls 5 and 12). No predictor window reaches 1989 (`timing_1990`: 1990).
- `build_panels()` covers every ready, optional, conditional and reference specification and its in-time placebo, and checks each panel against every run using it. Under the fixed base all index variants of an arm, and their in-time placebos, share one panel (`*_index_1976-1978`); 4 panels in total since 2026-09-30: the two base panels and the two rate panels (the four `norm_preperiod` panels, 1970–1988 / 1976–1988 and their in-time panels 1970–1979 / 1976–1982, were deleted with the variant; 8 panels from 2026-09-29 to 2026-09-30). Since 2026-10-05, 5 panels: plus `new_assets_branch_index_1976-1978_from1970` (`mo_concat_1970`, `mo_avg_1970` and their in-time placebos). The rebuild left the four earlier panels and `tian_outcomes_1985-1988.csv` byte-identical (MD5). *Status 2026-10-29 (`Data/Prepared/`): 8 panels. The estimation reads the three log-index panels `gfcf_total_logindex_1976-1978`, `new_assets_branch_logindex_1976-1978` and `new_assets_branch_logindex_1976-1978_from1970` (since 2026-10-24) and the two rate panels; the three level-index panels (`*_index_*`) are kept for `index_scale = "level"` (§1, "Log index").*

---

## 8. Validation and milestones

Checks are inline `stopifnot`-style asserts, not separate audit reports:
- unique keys and the expected units and years after every import, join and reshape;
- no missing values in any estimation window;
- the Länder sums reconcile with the published StaLa aggregates;
- **control ids in ascending order before `Synth::dataprep()`** (known labelling quirk);
- `Y0 %*% w` equals the synthetic path;
- MD5 checksums of the raw inputs in an input manifest, plus `sessionInfo()`
  (`write_run_record()`): written next to the outputs of `run_headline.R`, `run_robustness.R`, `30_`, `33_` and `34_` (the last two archived)
  (`input_manifest.csv`, `session_info.txt`; inputs not present locally are
  listed with `present = FALSE`).
  *Since 2026-10-21 (static code review):* the manifest also fingerprints every file in `Data/Prepared/` (rows `prepared:<file>`; 11 files, 252 KB). The estimation reads these prepared panels, not the raw files, so runs on different prepared panels no longer share a manifest. Manifests written before that date list the raw and external inputs only.
- *Since 2026-11-01 (external code review; no result changed):*
  - **Saved runs must match the current specification.** The readers of saved runs (`30_` `read_run_paths()`/`read_placebos()`, `40_` `read_run()`, `46_` `run_file()`, `14_` concept drift) call `check_saved_specification()` (`01_`). It compares the run's `specification.rds` with the specification rebuilt from the current settings: variant, arm, estimator, V selection, multiple-outcome settings, outcome measure, panel id, treated unit, donors, fit/post/plot years, treatment year, normalization window and index scale must be identical, and the requested outcomes must be among the saved ones. Before, changing `index_scale` to `"level"` and running `30_`/`40_` without `run_headline.R` would have read the log-index gaps as index points (arm 1: −8.14% instead of −4.39%, per the review). Snapshots without `outcome_definition$scale` (the five rate runs of 2026-10-13 to 2026-10-24) count as level, as the rate always is. In `14_` a mismatching run counts as missing (share NA, with a message).
  - **`check_panel()` re-checks the panel grid on load:** unique outcome × unit × year keys and every unit-year over the years the specification uses (plot years and predictor windows), for every outcome of the panel; and, for the multiple-outcome runs, the auxiliary panel columns (`real_gdp_index`, ADH columns) over the fit years. `build_panel()` already asserted the grid before writing; the auxiliary check was described in `check_panel()`'s documentation but not implemented. Without it, `21_` `series_match_years()` would silently drop a fit year with a gap from a multiple-outcome fit (Tian et al.'s outcomes are exempt; they come from their own checked file).
  - Validated in memory (no output written): all 149 specifications the scripts load pass `load_panel()` (5 panels); all 19 saved runs pass the guard and `read_run_paths()`, and their permutation tests reproduce the saved `permutation_test.csv`; the full `40_` script body runs with its writers disabled; `46_` `build_tables()` and `14_` `seam_concept_drift()` reproduce their saved CSVs. Negative tests stop as intended (deleted or duplicated panel row, missing `real_gdp_index`, excluded donor, other fit years, `index_scale = "level"`).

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
*Status 2026-10-29 (the values above are from the level index and the
superseded V-search design; `33_` is retired):* the current `full_path` fits
use direct weights and reach the computed minimum to within 5e-6 log points
(`Output/<arm>/full_path/fit.csv`, `rmspe_pre` vs `rmspe_pre_attainable`):
arm 1 3.0301; arm-2 total 2.9081, agriculture 4.0330, producing industry
2.3681, services 2.8092. The numerical evidence for the V-search designs
now comes from the multiple-start traces, `36_`, `37_` and `38_` (§2.0, §4).

---

## 9. Implementation pitfalls (check when implementing)

1. `augsynth_multiout()` defaults to `progfunc = "Ridge"`, which is **augmented** SCM. Pure MO-SCM needs `progfunc = "None", scm = TRUE`.
2. `fixedeff`: the package default is FALSE; the paper uses de-meaned estimators, so set TRUE. Verify that this reproduces Sun et al. eq. (1).
3. Standardization: the paper divides by each outcome's pre-treatment SD. `augsynth` uses the SD across control units (`avg`) or 1/(√T_k·SD) (`concat`). Check whether the difference matters.
4. `avg` needs identical pre-periods for all outcomes, which is why the annual ADH series are used for the MO auxiliary outcomes.
   *Resolved 2026-09-30 for pitfalls 1–4 and 7:* the project does not use `augsynth_multiout()` but Tian et al.'s code (§3), de-meaned, one SD per series, and `multiout_diagnostics()` (singular values; held-out fit). The cross-check with `augsynth_multiout()` found a further pitfall: its weights are labelled in the order of the data's rows but fitted on units sorted alphabetically, so with the project's unit-id order the labels are wrong (weights off by up to 0.31); sort the units alphabetically before calling it. *2026-10-05: `21_` now uses `augsynth_multiout()` (§3).*
   - `multiout_weights()` handles the label problem by passing unit keys that sort in the run's order (`u001`, …) and checking the package's data matrix.
   - The package needs at least one post-treatment year (its ridge step centres the post-period matrix); a placeholder year is passed.
   - `concat` drops, per series, every pre-period with a missing value in any unit, so staggered windows work (`mo_tian`).
   - `avg` silently averages over whichever series exist in a year, so `21_` requires identical years for `avg` and `avg_concat`.
5. Post-1990 ADH values: the treated unit's values from 1990 on are affected by the treatment, and the ADH "West Germany" row mixes territories after 1990 (`pop` unified Germany from 1991; `gdp` West German, Berlin undocumented; `trade`, `infrate`, `industry`, `schooling` national series of undocumented territory). In MO runs they may enter the fit as post-period auxiliary values but must never be read as effects. The ADH file has post-1990 gaps: treated `trade` 1991–2002, treated `infrate` 2000–2002, treated `industry` 1990–2002; donor `trade` ends in 1998. `21_est_multiout.R` must handle these NAs explicitly. *(2026-09-30: `21_est_mult_outcomes.R` uses the auxiliary series only over the fit years, where they are complete, and stops on any missing value.)*
6. Sun et al. §4.5 recommend a combined-weights sensitivity. Check whether `combine_method = "avg_concat"` implements it. *(2026-09-30: not implemented in `21_`; open, §10.)* *(2026-10-05: it does. It minimizes nu·q_avg² + (1−nu)·q_cat², and `nu` has no default; the call fails without it. It also passes `nu` on to the unused ridge step, which warns; `21_` silences that warning only. Implemented as `mo_combined`, §3.)* *(2026-10-08: the paper mixes the unsquared imbalances, so `21_` now sets the package's nu where its optimum equals the paper's, `combined_weights()`, §3.)*
7. Sun et al. §4.5 low-rank diagnostics: singular values of the stacked, standardized pre-treatment matrix; held-out fit per outcome.
8. Conformal inference runs on the `augsynth` fit (outcome path, no V, no covariates). Its closest Synth counterpart is `outcome_only`; the headline also carries the covariates.
9. `Synth::dataprep()` mislabels X0/Y0 unless control ids are ascending. `fit_synth()` sorts and asserts this. *Update 2026-11-16 (§4, "Third simplification"): `fit_synth()` sorts the ids and checks that the weights are labelled by them; the separate assertion of the sorted order is removed.*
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
14. Since R 4.3, `&&` and `||` stop on an operand longer than one. A vector condition that short-circuits on one path (e.g. `length(x) && startsWith(...)` with `x` empty) passes there and fails only on the other path (00_ `prepared_input_files()`, found 2026-11-05 in the Revision-2005 run). Use `if (...)` with a scalar condition, then vector `&`.
15. `40_` `clean_weights()` sets augsynth's tiny negative weights to zero for display. Reproducing a path with the cleaned weights moves it by |w| times the donor's level: about 1e-6 for w = −1.03e-8 on the log index (Revision-2005 `mo_avg`), the check's tolerance. Since 2026-11-05 `check_run()` reproduces paths with the saved weights.

---

## 10. Open decisions and to-dos

- [x] **Simplification for the hand-in run (user decisions 2026-11-09/10; §4, "Simplification for the hand-in run"):** rate on the selected design only; no variants on a non-selected design; complement = the selection's runner-up; CWZ as the only conformal inference; `39_`, `49_` and `SCM_COVARIATES` retired; `mo_concat_rate` added (fit only); `run_all.R` added. Implemented and run in full on 2026-11-10 (6 h 45 for both vintages).
  - [ ] Thesis text affected (not edited; `.tex` files only on specific permission): the appendix sentence on the rate ("the rate's own selection" no longer exists; the rate uses the main design), the conformal paragraph (CWZ only), and any mention of the 3-block design as a fixed choice (it is the selection's runner-up).
  - Earlier items below that mention `selected_rate`, `rate_on_blocks*`, `spill_trade_on_blocks3`, the Synth 1.2-0 band or `49_` describe the state before 2026-11-10.

- [ ] **Treated-series vintage (2026-11-04; §4, "Vintage check (`49_`)"; user: "I need to report the vintage issue differently"):**
  - How the thesis reports the result: the total-investment gaps lie within the vintage difference, the producing-industry gap does not. The planned limitation wording (`../thesis_writing_notes.md` A3, proposal of 2026-10-06: "Results for the last post-treatment years should be read with this in mind") understates it.
  - Whether to run the full pipeline on Revision 2005, as an additional run or as the main series. Effort estimate and recommendation [assistant]: `../project_context.md`, entry of 2026-11-04. Open (user).
    - [x] *Done 2026-11-05 as an additional run (user: "Anything we do here should be additional"; §4, "Full Revision-2005 run").* Still open (user): which run the thesis reports as the main one, and how it presents the other.
    - [x] *Decided 2026-11-07 (user: "okay, do this"; "Use the full period until 2006 but implement such that I can also report the results until 2002"):* the Revision-2005 run is the main run, the StaLa run the vintage robustness check; post-period 1989–2006 with 1989–2002 tables next to it (§4, "Revision 2005 as the main run"). Thesis text (Data section, "Data Sources and Vintages" appendix) not changed: `.tex` files are edited only on specific permission.
  - [ ] Optional (assistant proposal, 2026-11-05): a descriptive arm-1 extension of the Revision-2005 gap to 2008 with the same weights, without inference (the shock-country rule flags 12 of 16 donors over 2007–2008; arm 2 cannot go past 2006). Open (user).
    - *Decided 2026-11-05 (user: "No, keep 2006"): not done; the Revision-2005 run ends in 2006 in both arms.*
  - [ ] *Added 2026-11-06 (§4, "Revision-2005 run with pure new fixed assets"):* the 3-block complement in the Revision-2005 run. The selection excludes it as unreliable (genoud 13% better), and its estimate depends on the optimizer: −4.72 with the project's V search, −0.71 with genoud. How the thesis reports it for this run is open (user).
    - *Decided 2026-11-07 (user: "Yes, use the better one"):* the thesis reports `blocks3` in this run at the better optimum, the supervisor's rule of 2026-10-12 ("several starting values, the best solution by pre-period MSPE") applied over every search run: donor order 7 of `38_` (pre-RMSPE 2.750848; ITA .389, CHE .296, GRC .273, BEL .042; mean gap 1989–2006 −0.665; permutation rank 10 of 17, p 0.588, its own placebos under the same order). The same solution is reached by orders 2 and 10 and by genoud (2.7517, −0.711); the project's multistart search stops at 3.1147 (−4.72), reported as the local optimum. In the StaLa run the rule changes nothing: the canonical fit (3.310737) is already the best of its ten donor orders. Not yet implemented: `Output/vintage_rev2005/thesis/` still shows the local optimum in `tab_blocks3`, `tab_weights_a1_blocks3`, `tab_balance_a1_blocks3` and the six `fig_*_a1_blocks3`; leave-one-out and backdated fits do not exist for the better optimum. Implementation open (user). Evidence: `Output/vintage_rev2005/gfcf_total/blocks3/inference/donor_order_{check,weights,placebos}.csv`; `../project_context.md`, 2026-11-07.
    - [x] *Done 2026-11-08 (§4, "Revision 2005 as the main run", "Rerun"):* implemented (01_ `design_donor_orders`) and rerun; the tables and figures listed above, the leave-one-out and the backdated fits now show the better optimum. Still open (user): `timing_1990_on_blocks3` fits worse under the inherited order (2.897 against 2.683 with the ascending search; mean gap −0.80 against −0.83), and whether variants should get their own best order.
  - [ ] *Added 2026-11-06:* 32 total-GFCF figures of the 2026-11-05 run remain in `Output/vintage_rev2005/` (same section). Delete only on the user's explicit confirmation. Open (user).
    - [x] *Done 2026-11-06 (user: "Yes, delete them"):* deleted, together with 8 LaTeX by-products (same section).

- [ ] **User decisions on the open problems (2026-10-21; details and wording in `../thesis_writing_notes.md` A8, "Decisions on the open problems (2026-10-21)"):**
  - Weak pre-treatment validation fit (selection holdout: arm 1 1.85 training vs 14.34 validation, arm 2 0.76 vs 11.78): the key causal limitation, raised in the thesis. Any new estimation that makes it materially worse or better must be flagged when reporting.
    - *Current values (log index since 2026-10-24; `Output/selection/selection_table.csv`, checked 2026-10-29):* arm 1 `full_path` 1.80 training vs 11.59 validation RMSPE (log points); arm-2 total 0.78 vs 9.68. The numbers above are on the level index (index points) and are kept as history. The backdated fit at 1984 (`48_`) reproduces the arm-1 holdout (mean 1984–1988 gap −10.98).
  - `blocks3` instability: largely resolved by `full_path` as the main specification. A brief main-text mention and an appendix remain (supervisor).
  - Arm-2 design limitations (concept gap, which the drift refit checks for the total only; 8 donors; Austria; estimator dependence of the total and of services): raised in the thesis.
  - [x] Public/private split: resolved. Brief mention when arm 2 is introduced; no further data search.
  - [x] Conformal reporting choice: still open; both methods stay computed. *[x] Decided 2026-10-26 (user): appendix only, a simple form for the main setups (`full_path`, both arms), with a clear statement that conformal inference is not well suited here (`../thesis_writing_notes.md` A5, CWZ section, addition of 2026-10-26).*
  - [x] Inference for the multiple-outcome estimators: the next code topic. *Decided 2026-10-25 (user): the permutation test is their only inference; see the next item.*
  - [x] Index points vs log scale: the next discussion. *[x] Decided 2026-10-24 (user, following Born et al. 2019): log index for every volume-index outcome; implemented and rerun (§1, "Log index").*
  - [x] Further estimators (penalized SC, SDID, ridge-augmented, generalized, inclusive SCM): not implemented (user: "I will not add further estimators").

- [x] **Concept-drift refit on the log index (to do; user, 2026-10-26).** The refit in §2.0 ("Direction of the Neue Anlagen–GFCF drift for the arm-2 total": −5.08 vs −6.19 index points, 13 of 14 years) is from the level index (2026-10-07 scratch run) and was not repeated after the switch to the log index. Rerun the arm-2 total refit (headline and rate rows) on the current panels before the "estimates are conservative" argument is cited; record the new numbers as dated additions. Only the `14_` drift share was recomputed on the log scale (−0.19).
  - [x] *Done 2026-10-29 (user: "yes please update this"):* rerun on the log index (§2.0, "Direction of the Neue Anlagen–GFCF drift", rerun block). Arm-2 total headline −3.40 (Neue Anlagen) vs −4.17 (GFCF) log points: the concept difference moves the estimate toward zero by 0.77 log points (23% of the headline), 13 of 14 post years. Rate rows unchanged (+0.22 pp, +0.19 pp). Evidence in `Archive/scratch_evidence_2026-10-29_drift_refit_log/`.

- [x] **Inference for the multiple-outcome estimators (user decisions 2026-10-25; reasons, current numbers and proposed wording in `../thesis_writing_notes.md` A5, "Inference for the multiple-outcome estimators: permutation test only"; evidence in `../project_context.md`, the two entries of 2026-10-25 on multiple-outcome inference):**
  - **Permutation test only.** The two-sided ADH permutation test that `30_inference.R` already runs (since 2026-10-08) is the only inference reported for the multiple-outcome estimators. It ranks the post/pre RMSPE ratio, and every placebo is refitted with the same multiple-outcome estimator via `fit_multiout()`.
    - Sun et al. (2025, §4.4, p. 16): it "can be applied directly when there are multiple outcomes".
    - Tian et al. (2026, p. 348, fn. 8; Online Appendix B.3.3, pp. 14–15) use ADH permutation inference.
    - With 8 donors the smallest attainable p is 1/9 ≈ 0.111. No code change.
  - **No aggregate test** (Tian et al., Online Appendix B.3.3, p. 15: the outcomes' mean post RMSPE over their mean pre RMSPE, ranked across units).
    - User: the heterogeneity across the branches is part of the finding. The test asks whether any branch responds, not which one.
    - *Assistant's additions:* the heterogeneity does not make the test invalid, because two-sided RMSPEs do not cancel. Its statistic weights each branch's ratio by the branch's pre-period RMSPE, so West10's agriculture gets 0.38–0.44 of the weight against a 1976–1978 investment share of 0.031.
  - **Tian et al.'s one-sided version is not used.** No direction of the effect was fixed in advance (the thesis's Historical Background describes opposing channels), and a one-sided test cannot go below 1/9 either (assistant's recommendation; the decision keeps the two-sided test).
  - **No conformal inference for the multiple-outcome estimators.** Reasons:
    - CWZ (2021) permute over time, and their approach "requires T0 to be large" (p. 1851). The test is exact only with exchangeable residuals (p. 1856). Otherwise its validity is approximate: under a consistent counterfactual estimator (Theorem 1, p. 1856), or under a stable estimator with stationary data (Theorem 2, p. 1857).
    - Their consistency result for SC (Lemma 1, p. 1858) rests on condition (SC) (p. 1854): the treated unit's shocks are uncorrelated with the donors' outcomes. Their §4 assumes T0 → ∞ and J → ∞ (p. 1858).
    - In a factor model with a fixed number of donors and imperfect pre-treatment fit, the SC weights do not recover the treated unit's factor loadings even as T0 → ∞ (Ferman and Pinto 2021, p. 1198). SC is asymptotically unbiased when both periods and controls are many (Ferman 2021, p. 1764).
    - Sun et al.'s multiple-outcome version (Online Appendix A, pp. 30–34) tests the joint null of no effect on all outcomes, and they state that its validity relies on "many control units" (§4.4, p. 16).
    - Arm 2 has 8 donors and 13 pre-treatment years, against 50 and 19 in CWZ's application and 54 and 8 in Sun et al.'s. Neither condition is met.
    - In addition, the multiple-outcome interval code of `augsynth` (commit `7e70072`, `compute_permute_test_stats_multiout()`) imposes a non-zero null on the last outcome only, so its intervals are unusable. P-values at the zero null are unaffected.
  - **Exception to the two-method conformal rule** (user decision 2026-10-06; item "Conformal inference" below): the rule does not apply to the multiple-outcome estimators, because no conformal inference is computed for them. Neither the Synth 1.2-0 band nor `scinference` accepts multiple-outcome weights.
  - **Unchanged:** the conformal reporting choice for the separate fits (`full_path`, item above) stays open. *Decided 2026-10-26 (item above).* *Assessment (assistant):* the same conditions apply to the existing single-outcome CWZ results of `41_`, most strongly in arm 2.
  - *Later on 2026-10-25 (user: "fix 1., 2., and 4. now please. Issue number 3 should be fixed when we build script 40 in the next step"):*
    - done: the `46_` table note states the log scale; the `30_` figures have readable titles and labels; the permutation test now also covers `mo_concat_1970` and `mo_avg_1970` (§4, "Hand-in fixes");
    - open: the in-time placebos go into `40_`. *Done 2026-10-26: `fig_in_time_a1`, `fig_in_time_a2` (§4, "Thesis outputs (`40_`)").* *Replaced 2026-10-28 by the backdating figures `fig_backdate_*` (`48_`; §4, "Backdating (`48_`)").*

- [ ] **Supervisor feedback of 2026-10-12 (Prof. Born; user-reported; details in `../thesis_writing_notes.md` A4, "Supervisor feedback on V instability and the main specification"):** with a practically equal holdout fit, `full_path` as the main specification and `blocks3` in addition; for `blocks3` several starting values, the best solution by pre-period MSPE; the instability briefly in the main text, details in an appendix; the weak validation fit as a limitation of the causal interpretation; focus on the economics. Adoption and implementation open (user): tie-break in `35_` (currently covariates win ties), reruns of the headline, inference, conformal and robustness steps for arm 1, and a multiple-start design applied equally to the `blocks3` main fit and its placebos.
  - [x] *Done 2026-10-12/13 (user decision: "The main specification needs to become b) … specification a) should also be run fully"; the multiple-start design was left to the assistant):* tie-break to direct weights, multiple starts for every one-stage V search, both specifications run fully (§2.0, top; results §4, "Rerun after the switch to `full_path` and the multiple starts"). Still open (user): the wording of the main-text paragraph and the appendix (proposal in `../thesis_writing_notes.md` A4).

- [x] *Closed 2026-10-21 (user: "I will not add further estimators"); kept as a record:* **Possible later estimator robustness checks (user, 2026-10-05):** consider ridge augmented SCM (Ben-Michael, Feller and Rothstein 2021) or generalized SCM (Xu 2017). This records an option, not a decision to implement or replace either headline. If taken up, compare pre-treatment fit, forward holdout prediction, and numerical/model stability against the current selected estimators on the same outcomes and donors (`Output/selection/selection_table.csv`, `search_check.csv`). Augmented SCM needs a fixed/direct-weight first stage to avoid the present nested `V` search; generalized SCM has no `V` but requires factor-model validation. The 1984–1988 holdout has been used in development, so any new comparison there is exploratory. See `../thesis_writing_notes.md`, A4, "Future estimator robustness checks". The user's separate 2026-10-05 preference excludes inclusive SCM from further consideration, superseding its older outlook entry below.

- [x] **ADH Table 1 regression weights** (user decision 2026-09-30): dropped. ADH's Table 1 compares the synthetic weights with the implicit weights of a regression; those are undefined for the full-path headline (more regressors than donors: 19 + 6 vs 16 in arm 1, 13 + 6 vs 8 in arm 2). Table 1 reports the synthetic weights only; `fit_synth()` no longer computes regression weights.

- [x] Covariate observation points under moved dates (§9, pitfall 9): shifted with the last pre-treatment year (2026-09-28; windows of the last 8 / 6 years since 2026-09-29).
- [x] Deleted the three prepared panels no longer produced after the 2026-09-29 rebuild (`gfcf_total_index_1970-1974.rds`, `gfcf_total_index_1970-1989.rds`, `new_assets_branch_index_1976-1989.rds`; user confirmation 2026-09-30).
- [ ] Thesis text: short paragraph on non-unique V and early optimizer stops, with `33_optimizer_check.R` as evidence (§2.5 footnote draft).
  - *Update 2026-10-29:* `33_` is retired (2026-10-02) and its outputs belong to the superseded design on the level index, so they are not the evidence to cite. Current evidence for the arm-1 complement `blocks3` (`Output/gfcf_total/blocks3/`): the multiple-start trace `v_multistart.csv`; `inference/donor_order_check.csv` (`38_`); `inference/mscmt_check.csv` (`37_`); `inference/placebo_engine_test.csv` (`36_`: rank 10 vs 11 of 17); and the genoud failure recorded in `Output/selection/selection_table.csv`. The main specification `full_path` has no V search (direct weights at the computed minimum, §8). Proposed wording: `../thesis_writing_notes.md` A4 (supervisor feedback of 2026-10-12).
- [x] Implement the arm-2 common-weights run (branches with the total's W, after Born et al. 2019; design fixed in §2.3). *Done 2026-10-06 (user decision: "a simplistic script"): `43_common_weights.R`, results §4.*
- [x] Rerun `33_optimizer_check.R` to write its run record (2026-09-30, user request): all result CSVs byte-identical to the previous run.
- [x] Synchronize `renv`: packages used by project code but not recorded (`boot`, `commonmark`, `digest`, `jsonlite`). Proposed: `.renvignore` for `External/` and `tmp/`, then `renv::snapshot(packages = c("boot", "commonmark", "digest", "jsonlite"), update = TRUE)`. Not yet run (permission). *Done 2026-10-06 (user: "sync renv"): by then `renv::status()` no longer flagged those four packages. It flagged only `gtools` and `xtable`, which are recorded but used only by the third-party replication code in `External/` (ADH `rep_updated.r`, Tian et al.), a folder renv skips because it is gitignored. They are now declared in `R/_dependencies.R`; `renv::status()` reports a consistent state, and `renv.lock` is unchanged (nothing installed, removed or upgraded).*
- [x] SDID only if time and space allow. *Closed 2026-10-21 (user): not implemented; no further estimators.*
- [x] Inclusive SCM as outlook or later extension. *Closed 2026-10-21 (user): not implemented; no further estimators.*
- [ ] Thesis text: briefly explain the aggregation of chain-linked STAN donor volumes in the data section; draft wording in §6.
- [ ] Thesis text: footnote on the ADH covariates' territory (§9, pitfall 12) and on the headline design (§2.5).
- [x] Registry (`01_specifications.R`) matched to the decisions of 2026-09-30: `no_aut`, `spill_neighbours`, `norm_preperiod` removed; `no_shock` conditional; `rate` in the main text; `checks = "full"` for `baseline`, `two_avg`, `spill_trade`, `rate`; the four unused `norm_preperiod` panels deleted (user confirmation).
- [x] Variant runs (2026-09-30): full treatment for `baseline`, `two_avg`, `spill_trade`, `rate` (`run_headline.R` with variant ids), permutation test for all four (`30_`), robustness table with every main fit (`run_robustness.R`).
- [x] Japan rule (§2.1): automated in `run_robustness.R`; triggered for `adh_cv` and `backdate` (arm 1), both also reported without JPN.
- [ ] Thesis text: Japan (crisis 1997–2001, zero weight) and Austria (zero weight or leave-one-out) sentences (§2.1); argument for the 1976–1978 base instead of whole-pre-period normalization (§2.5).
- [x] Conformal inference: later, possibly for both the headline and the multiple-outcome variants (user, 2026-09-30). *(Closed by the decisions of 2026-10-25/26 below.)* *2026-10-06 (user decision): the reporting choice stays undecided; any future conformal inference must compute both the Synth 1.2-0 band and the CWZ procedure with `scinference`.* *Later on 2026-10-06 (user decision, "doing both should be the safe way to go for now"): both are computed and reported side by side for now.* *2026-10-21 (user): unchanged. Computing both is fine for now, but the reporting choice still has to be resolved.*
  - 2026-10-04: implemented for discussion: the Synth 1.2-0 band (`39_`, `blocks3` and `full_path`) and the CWZ procedure with `scinference` (`41_`, `full_path` only; §4). Open: which result the thesis reports; the `augsynth` cross-check; CWZ for the multiple-outcome variants.
  - *2026-10-25 (user decisions):* no conformal inference for the multiple-outcome variants, and the two-method rule above does not apply to them (item "Inference for the multiple-outcome estimators" near the top of §10). The reporting choice for the separate fits stays open.
  - *2026-10-26 (user decision):* both methods shown in the appendix only, in a simple form for the `full_path` fits of both arms; the thesis states that conformal inference is not well suited to this application. The counterintuitive joint CWZ p-values (arm-2 services at the floor with a +2.2 gap, agriculture 0.96 with −20.8) were reproduced from `paths.csv` with the package's internals: the null refit on all years, 14 of them post-treatment, absorbs large gaps by re-weighting the donors. This is the method's behaviour with T1 ≥ T0, not a coding error (`../thesis_writing_notes.md` A5).
- [ ] Covariate set for the investment outcome (assessed 2026-10-05; reasoning, literature and pre-1989 balance diagnostics in `../thesis_writing_notes.md` A4, "Covariate choice for an investment outcome"). *Implemented 2026-10-05 (user decision; covariate set "investment", §2; selection rerun §2.0). Open: how to handle the V-search result (the new covariates get zero weight; the arm-1 refit lands on a worse local V than the nested ADH solution; §2.0); downstream reruns.* *2026-10-08 (user): zero covariate weights are acceptable and are reported in the balance table; the optimization questions stay open until the supervisor answers.* *Supervisor answer 2026-10-12, implemented 2026-10-12/14 (item "Supervisor feedback of 2026-10-12" above): `full_path` as the main specification, multiple starts for `blocks3`. The covariate set "investment" stays: `full_path`'s direct weights ignore it (balance table only); `blocks3` uses it in the V search.* Original proposal: one pre-specified augmented `blocks3` with the real long-term interest rate (prepared yields minus `infrate`) and real GDP growth (AMECO `OVGD`), compared with the current `blocks3` on pre-1989 evidence only (V weights, holdout RMSPE, balance, in-time placebo), then a rerun of the estimator selection; unemployment and the World Uncertainty Index only as untargeted balance diagnostics; dropping existing covariates afterwards. New sources go into `SOURCES.md` once used.
- [ ] Multiple outcomes (`21_est_mult_outcomes.R`, 2026-09-30): decide whether `mo_concat` (arm 2 in the main text) gets full treatment (placebos, leave-one-out, permutation test as in Tian et al. Online Appendix B.3.3; `fit_multiout()` already has the `fit_synth()` interface), whether to add Sun et al.'s combined-weights sensitivity, and whether `mo_avg` stays in arm 1, where it averages GFCF with inflation and trade openness.
  - *2026-10-05 (user decisions): done:*
    - `augsynth` estimator core;
    - combined weights (`mo_combined`);
    - arm-1 `mo_concat`/`mo_avg` superseded;
    - `mo_tian` over the longest windows, also in arm 2;
    - Austria-free 1970–1988 branch design (`mo_concat_1970`, `mo_avg_1970`, bridge `mo_concat_noaut`).
  - *Done later on 2026-10-05:* pre-treatment holdout of all arm-2 MO runs (`42_mo_holdout.R`, §4).
  - *User decisions, later on 2026-10-05:*
    - inference for the MO runs is deferred: first discuss how Sun et al. (conformal inference, their Online Appendix A) and Tian et al. (ADH permutation, Online Appendix B.3.3) conduct inference; *discussed and decided 2026-10-25: permutation test only (item near the top of §10);*
    - `mo_combined` stays in the main section;
    - no AMECO-GDP sensitivity check;
    - arm-2 `mo_tian` on the 7-donor 1970 design: undecided. *(Decided and implemented 2026-10-06 as `mo_tian_1970`, §2.1; stale entry corrected 2026-10-09 (user request).)*
  - *Open:*
    - full treatment / permutation inference for the arm-2 MO variants (the smallest attainable p-value is 1/9 with 8 donors, 1/8 with 7); *done 2026-10-08 (§4); 2026-10-25 (user): the permutation test is their only inference;*
    - rerun `run_robustness.R`, which needs the pending reruns under the covariate set "investment" first: its `check_against_full_run()` stops on the stale ADH-set `blocks3` fit.csv. `Output/summary/` still holds the 2026-09-30 MO rows. *Done 2026-10-05 (rerun under the current data, §4); again 2026-10-06 with the robustness variants on the selected candidate.*
- [x] `two_avg`, arm 2: stronger searches (optimx "All", genoud) as for arm 1, to be discussed with the supervisor first (user decision 2026-09-30); what it takes and the consequences until then: §2.5. *Closed 2026-10-06: `two_avg` removed (user decision; §2.0), so the question has lapsed.*
- [x] `spill_trade` holdout: `34_holdout_check.R` covers `baseline` and `two_avg` only; the user's criterion for giving `spill_trade` more weight rests on holdout performance (project_context.md, entry of 2026-09-30), so its holdout (at the default and the attainable optimum) is needed after the thresholds are fixed. *Done 2026-10-06 (user request) with `44_spill_trade_holdout.R`, the selection's holdout on the selected candidate (§4): `spill_trade` predicts 1984–1988 about a third worse than the headline in both arms. The "attainable optimum" route is obsolete: arm 2 now uses direct weights, and arm 1 `blocks3` has no attainable optimum.*
- [x] Open: operational thresholds for the user's `spill_trade` criterion (better holdout performance, or similar holdout performance with more confidence in the design; recorded 2026-09-30 before its results): what counts as similar held-out RMSPE, and which pre-treatment diagnostics count as more robust. Its post-1989 results (2026-09-30) must not enter the choice. *Decision 2026-10-06 (user):* `spill_trade` is not made the headline (its holdout is about a third worse) and stays a robustness check; the leave-one-out without Austria is to be highlighted instead (§2.1, Austria). *Clarification 2026-10-06:* this criterion is separate from the exclusion rule that defines `spill_trade` (donors with trade with West Germany ≥ 10% of their GDP, mean 1984–1988, `16_trade_exposure.R`). That rule is implemented and unchanged. With the holdout results (§4) neither condition holds unless "similar" were set at about 33% or more.
- [ ] *Recorded 2026-10-06 (user decisions):* MO inference discussion: not yet. Penalized SC, SDID and other estimators: not yet. Figures and tables (`40_`): later. Thesis text: later (user). Arm-2 `mo_tian` on the 7-donor 1970 design: undecided (explained in the context file, 2026-10-06). Suggested order of the remaining work (assistant's suggestion, not a decision): `../thesis_writing_notes.md` A8. *Status 2026-10-09 (stale entry corrected 2026-10-09 (user request)): arm-2 `mo_tian` on the 7-donor 1970 design was implemented on 2026-10-06 (`mo_tian_1970`); basic permutation inference for the arm-2 MO estimators was implemented on 2026-10-08 (§4). Thesis text, `40_` and further estimators remain open.* *Status 2026-10-29: `40_` done (2026-10-26/28); further estimators closed (2026-10-21); the thesis text remains.*
- [x] *Recorded 2026-10-08 (user decisions):* no nu frontier for the combined weights. The user names five estimators as enough: outcome-only standard SCM, standard SCM with outcome and covariate averages, and averaged, concatenated and combined multiple-outcome SCM. The combined weights follow Sun et al.'s printed heuristic (implemented, §3).
- [ ] *Recorded later on 2026-10-08 (user answers on the open-items list):*
  - **MO inference:** to be discussed next. *Decided 2026-10-25 (user): permutation test only; no aggregate test, no conformal inference (item near the top of §10).*
  - **Role of the MO estimators in arm 2:** the user is inclined to give them a prominent role. Open: whether the robustness designs (1970 start without AUT, …) are also run for them, and whether further outcomes are added (real GDP, government bond yields).
  - **Arm-2 `mo_tian`:** not in the main section; appendix or not at all (registry `section` set to "appendix"; done).
  - **MO balance and diagnostics to files:** done (`45_mo_diagnostics.R`, §4).
  - **Further estimators:** decided after the basic estimators (standard SCM and MO SCM) are finished.
  - **Covariates with zero V weight:** acceptable; reported in the balance table. The optimization questions stay open until the supervisor answers.
  - **Figures and tables (`40_`):** after the MO work. *Done 2026-10-26 (§4, "Thesis outputs (`40_`)").*
  - **Notes and archive:** notes A5 update and archiving of the scratch checks done (`Archive/scratch_evidence_2026-10-05_06/2026-10-08_multiple_outcomes/`).
  - **Commit:** not yet. *Committed since; latest `b8cc5d6` (2026-10-28, pushed).*
- [ ] *Recorded later on 2026-10-08 (user requests):*
  - **Leave-one-out, including leaving out Austria in the 1976 design, and basic inference for the arm-2 MO estimators:** done (`mo_concat`, `mo_avg`, `mo_combined`; §4, "Full treatment of the arm-2 multiple-outcome estimators").
  - **Weak shared structure across branches:** examined again and documented (§4; notes A5, "Multiple outcomes in arm 2").
  - **Corrections of the assistant's chat statements of 2026-10-08:**
    - "the papers don't say more is better": the bounds do fall in K for a fixed rank;
    - "averaging GDP with investment makes no sense": withdrawn (Sun et al.'s Assumption 4; notes A5).
  - **Open:**
    - whether to add real GDP (and/or a long-term rate) as an auxiliary series in arm 2, by a rule fixed before looking at post-1989 results (candidate-set diagnostics in the archived `shared_structure.log`); *decided later on 2026-10-08: real GDP as a matched series in the `_plus_gdp` variants, no inclusion rule for now (item below); no long-term-rate variant was added;*
    - whether to add Tian et al.'s one-sided test or their aggregate test across the branches; *decided 2026-10-25: neither is added (item near the top of §10);*
    - full checks for `mo_concat_1970`/`mo_avg_1970` and arm-1 `mo_concat_gdp` (not run). *2026-10-25 (user request): done for `mo_concat_1970` and `mo_avg_1970` (§4, "Hand-in fixes"); arm-1 `mo_concat_gdp` (appendix) stays fit-only.*
  - *Later on 2026-10-08:*
    - **Adding-outcomes trade-off:** documented (§3; notes A5).
    - **User:** "we should add GDP as an outcome", also as a test against ADH (2015), whose 2005 data vintage differs from the main vintage (user to check).
    - **Open (needs a definition decision before implementation):**
      - GDP only as a matched series before 1989 (data in the panels for 1970–1988), or also as a reported outcome after 1989. A reported outcome needs West10 real GDP for 1989–2002 (StaLa 1970–1990 files plus `TabellenteilR1B1_BS_2004.xlsx` sheet 3.1, 1995 prices, 1991–2004; 1990/91 seam as for investment) and donor SNA93 `B1_GE`/`V` after 1988 (completeness not yet checked). It also needs `13_` to stop blanking `real_gdp_index` after 1988.
      - Total GDP (the current `real_gdp_index`) or GDP per capita (ADH's concept).
      - Which arms.
      - *Status 2026-11-11 [verified from code]: settled in the implementation:* total real GDP (`real_gdp_index`, log index like the outcomes) is a matched series before 1989 only (the panels hold it for 1970–1988, NA afterwards; 13_), not a reported outcome after 1989; arm 1 in `mo_concat_gdp`, arm 2 in the three `_plus_gdp` designs. ADH's per-capita `gdp` stays a covariate only.
    - **Long-term rates (assessment, scratch `yields_factors.R`, not archived; *archived 2026-10-09 in `../Archive/Scratch_Scripts/` with its log*):**
      - Pre-1989 common components: nominal rates −0.37 / −0.06 / −0.35 (agriculture, producing industry, services), −0.03 with real GDP; real rates −0.77 / +0.65 / +0.63, +0.89 with real GDP.
      - Country-specific components with the branches: −0.05 to 0.19.
      - The opposite-direction condition matters for averaging only and can be met by a sign flip. The binding question is shared country-specific loadings, which the data do not show.
  - *Later on 2026-10-08 (user question, assessment only):* total GFCF as an arm-2 MO outcome.
    - **As a fitted series: not recommended.** The donors' arm-2 total is already STAN total GFCF, and before 1989 West10's GFCF and Neue Anlagen total correlate 0.9965 (de-meaned). Weights move by ≤ 0.02, and the holdout of the total worsens (10.2 → 10.9).
    - **As a reported outcome: recommended.** It gives the concept-matched total and puts the concept-drift check into the pipeline. Open, needs a decision. *Decided and implemented later on 2026-10-08 (user: "total GFCF along with total Neue Anlagen should both be displayed as reported but unfitted outcomes in a balancing table"): `total_gfcf`, §4.*
    - Context file, 2026-10-08.
  - *Later on 2026-10-08 (user decisions after the comparison):*
    1. Full treatment for the GDP variants: done.
    2. `spill_trade` on the MO estimators: done, documented as having very limited decisive power.
    3. The index-scale question comes next.
    4. *Principle:* having seen post-treatment estimates before a decision is acceptable; the decisive points are reasoning and pre-treatment evidence such as holdout errors.

    Appendix tables: `46_arm2_comparison_tables.R` (§4).
  - *Later on 2026-10-08 (user decisions on GDP):* matched only; new variants beside the branch-only ones; no inclusion rule for now; no trade; total real GDP as an index; no ADH test for now. Implemented: `mo_concat_plus_gdp`, `mo_avg_plus_gdp`, `mo_combined_plus_gdp` (§4). Open: full treatment for them; their role. *Full treatment done later on 2026-10-08 (item above); their place in the thesis is decided while writing (user, 2026-10-26).*
  - *2026-10-09:* index-scale check of the headlines done (`47_`, §4). Scale effect small for the direct-weight fits; arm-1 `blocks3` moves from −1.7% to −4.6%, consistent with its V-search fragility. Open (user): whether this settles the scale question, and whether to run the check for the MO estimators. *Settled 2026-10-24: switch to the log index for all estimators, the MO estimators included (§1); `47_` archived.*
  - **To re-check:** the arm-1 rationale that averaging trade with GFCF fails Sun et al.'s same-direction requirement (§2.2, `mo_concat_gdp` row). The common components of trade and GFCF correlate +0.55 (`mo_series_pairs.csv`), so the opposite-direction case of Assumption 4 does not obviously apply.
    - *Re-checked 2026-10-29 (user: "Fix these as well"):* the rationale does not hold and is corrected in the §2.2 `mo_concat_gdp` row. Sun et al.'s Assumption 4 (p. 13) is a signal condition on the averaged factors, failing only when components move "in exactly opposite directions"; outcomes may be sign-flipped after standardizing (p. 17). Current values (log index, `mo_series_pairs.csv` of 2026-10-25): common components GFCF–trade +0.58, GFCF–real GDP +0.93, real GDP–trade +0.80; country-specific components GFCF–trade −0.30. Whether to add an averaged arm-1 variant is open (user); none was added.
