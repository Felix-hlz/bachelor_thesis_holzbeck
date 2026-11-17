# Archive: lean project (2026-11-16)

Files retired when SCM_Main was reduced to what the thesis reports (user
decisions of 2026-11-16; `SCM_Main/README.md` §4, "Lean project"; root
`project_context.md`, change log 2026-11-16). Nothing here is read by the
pipeline. The files were moved with `git mv`; none was deleted.

| Path | What it was | Why retired |
|---|---|---|
| `R/15_shock_countries.R` | IMF systemic-banking-crisis screen of the donors (Laeven and Valencia 2026) | The thesis cites the database directly; Japan is the only ADH donor affected in the post-period |
| `Data/Prepared/shock_countries.csv`, `imf_crises_in_window.csv`, `vintage_rev2005/{shock_countries,imf_crises_in_window,shock_window}.csv` | Outputs of `15_` | As above |
| `R/44_spill_trade_holdout.R`, `Output/[vintage_rev2005/]diagnostics/holdout_spill_trade/` | Pre-treatment holdout of `spill_trade` against the headline | The arm-2 `spill_trade` holdout used in `tab_arm2_spill` is now a run of `42_mo_holdout.R` *(2026-11-16, later: of `48_backdate.R`; `42_` archived, see below)* |
| `R/42_mo_holdout.R`, `Output/[vintage_rev2005/]diagnostics/holdout_mo/holdout_mo_{fits,summary}.csv` and run records (2026-11-16, fourth simplification) | Holdout (fit to 1983, RMSPE over 1984–1988) of the arm-2 designs | Merged into `48_backdate.R`: `rmspe_placebo` in `backdate_fits.csv` (equal to `rmspe_validation` within 1e-13); the `mo_concat_rate` holdout and the summary ranks are not carried over |
| `Output/[vintage_rev2005/]<arm>/<variant>/placebos_<outcome>.rds` (32 files; 2026-11-16, fourth simplification) | `Synth::synth_placebos()` objects, read by `30_` for `Synth::synth_mspe_test()` | `30_` computes the same p-value as rank / units from `paths.csv` (identical for all 32 objects) |
| `Data/Prepared/trade_exposure_wdeu_yearly.csv` | Yearly trade shares of `16_` | `16_` now writes only the per-donor table; the shares are unchanged |
| `Data/Prepared/[vintage_rev2005/]new_assets_branch_*_from1970*.rds` | Panels of the 1970 multiple-outcome designs | `mo_concat_1970` and `mo_avg_1970` removed |
| `Data/Prepared/gfcf_total_index_1976-1978.rds`, `new_assets_branch_index_1976-1978.rds` | Level-scale index panels | The level scale is no longer an option; every run uses the log index |
| `Output/[vintage_rev2005/]new_assets_branch/{mo_concat_1970,mo_avg_1970}/` | Full runs of the 1970 multiple-outcome designs | Designs removed |
| `R/18_prepare_bond_yields.R`, `Data/Prepared/long_term_interest_rates_annual_1970_1988.csv` | Preparation of the long-term interest rates | `12_data_covariates.R` reads the OECD and AMECO exports directly (identical 320 unit-years) |
| `Output/[vintage_rev2005/]selection/selection_{balance,weights,paths}.csv` | Balance, weights and paths of every selection fit | Read by no script, table or figure |
| `Output/[vintage_rev2005/]diagnostics/holdout_mo/holdout_mo_{weights,paths}.csv` | Weights and paths of the holdout fits | Read by no script, table or figure |
| `Output/[vintage_rev2005/]diagnostics/mo/mo_{balance,common_components,series_pairs}.csv`, `Output/[vintage_rev2005]/new_assets_branch/mo_*/balance.csv` | Balance tables of the multiple-outcome designs and the explanatory factor split | Read by no script, table or figure |
| `Output/diagnostics/seam/seam_level_shift_1990_1991.csv` | Reporting table of `14_` (1990/91 growth rates and level shift per series) | Duplicated `seam_summary.csv`, which keeps these columns |
| `Output/[vintage_rev2005/]thesis/catalogue.{csv,tex,pdf}` | Preview catalogue of `40_` with suggested captions and notes for every item | Catalogue code removed; captions and notes are written in `Thesis/main.tex`. The suggested texts remain here for reference |

Removed from the code without a file to archive (the earlier code is in the
Git history before this change): the arm-1 design `mo_concat_gdp` and
`mo_concat_noaut` (fit-only rows of the robustness table), the registry
fields `section`, `status` and `note`, unused statuses, `anticipation_years`,
the `<arm>:<variant>_on_<candidate>` targets, `run_robustness.R`'s
`<arm>:<candidate>` and `only=` arguments, the level index scale, the script
modes of `20_` and `21_`, and the `panel_info` attribute of the panels.
