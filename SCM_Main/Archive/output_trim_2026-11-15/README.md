# Thesis outputs dropped on 2026-11-15

These are the last versions of thesis items that `R/40_outputs.R` no longer writes (user decision, 2026-11-15). The paths below this folder mirror `SCM_Main/`. The files were moved with `git mv`; nothing was deleted.

- `Output/thesis/figures/fig_gap_{a1,a2,a2_mo,a1_blocks3}.{pdf,png}` and the same files under `Output/vintage_rev2005/thesis/figures/`: the gap between West10 and its synthetic control alone (ADH 2015 Fig. 3). They were dropped because each design's placebo figure (`fig_placebo_gaps_*`) shows the same gap in black next to the placebo gaps. The mean gap that only the `fig_gap_a1` and `fig_gap_a1_blocks3` notes stated now appears in the notes of the placebo figures.
- `Output/vintage_rev2005/thesis/tables/{tab_arm2_estimators,tab_arm2_estimators_all,tab_robustness_a1,tab_robustness_a2,tab_robustness_all}_1989_2002.{csv,tex}`: copies of five result tables over the shorter window 1989–2002 (Revision-2005 run). `tab_windows` still reports the headline results over 1989–2006, 1989–2002 and 2003–2006.

Later the same day, 46_ was retired as well (user: "Now retire 46_ and move its holdout check"):

- `R/46_arm2_comparison_tables.R` and its outputs `Output/tables/arm2_estimator_comparison/` and `Output/vintage_rev2005/tables/arm2_estimator_comparison/`. These hold six arm-2 comparison tables (pre_fit, effects, holdout, inference, leave_one_out, spill_trade; `.csv` and plain-tabular `.tex`, effects in % of the synthetic control) plus their run records. `40_`'s `tab_arm2_*` tables replace them; they report in log points, in the thesis table style.
- Its holdout check moved to `40_` `tab_arm2_fit()`. It now compares each run's total and pooled branch holdout with `42_`'s `holdout_mo_summary.csv`, for all nine arm-2 runs, directly instead of through the copy in `holdout.csv`.

The code that wrote the gap figures and the window tables is in the git history of `R/40_outputs.R` before this change: `fig_gap()`, `window_robust()`, `to_sub()` and the `window` arguments of the table functions.
