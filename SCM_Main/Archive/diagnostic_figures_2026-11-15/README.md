# Diagnostic figures retired on 2026-11-15

User decision of 2026-11-15 ("Yes, remove them"): all figures go through `R/40_outputs.R`, the single channel for thesis outputs. The pipeline scripts no longer draw base-R quick-look figures. They write their results as CSVs, which is all that `40_` reads.

This folder holds the last versions of those figures: 452 PNG/PDF files from both vintages, 33 `Figures/` folders. The paths below this folder mirror `SCM_Main/`. They were moved with `git mv`; nothing was deleted.

| Drawn by | Files | Thesis counterpart in `40_` |
|---|---|---|
| `R/30_inference.R` | `Output/<arm>/<run>/inference/Figures/permutation_ratios_<series>` and `placebo_gaps_<series>`, for every run and series. The right placebo panel uses ADH's filter of units with a pre-period MSPE of at most 5 times West10's. | `fig_ratios_*`, `fig_placebo_gaps_*` (right panel scaled by each unit's pre-period RMSPE), `fig_ratios_a2_estimators` |
| `R/41_conformal_cwz.R` | `Output/<arm>/full_path/inference/Figures/cwz_conformal_<series>`. Known issue: in the Revision-2005 run, the agriculture figure draws one line across a two-piece 2004 set (thesis notes, A5). | `tab_conformal` (table only) |
| `R/35_estimator_selection.R` | `Output/selection/Figures/selection_gaps` | `tab_selection` (table only) |
| `R/14_seam_diagnosis.R` (StaLa only) | `Output/diagnostics/seam/Figures/seam_<series>`, `seam_overview`, `concept_drift_index_rate` | `fig_seam_overlay`, `fig_seam_shifts`, `fig_concept_drift` |

The drawing code is in the git history of these scripts before this change. It includes `draw_ratio_dotchart()`, `draw_placebo_gaps()`, `write_figure()`, `draw_cwz()`, `draw_selection_gaps()`, `draw_seam_figure()`, `draw_seam_overview()`, `draw_concept_drift()` and `save_seam_figure()`.
