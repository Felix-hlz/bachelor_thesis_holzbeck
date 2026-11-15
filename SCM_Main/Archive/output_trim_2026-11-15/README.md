# Thesis outputs dropped on 2026-11-15

These are the last versions of thesis items that `R/40_outputs.R` no longer writes (user decision, 2026-11-15). The paths below this folder mirror `SCM_Main/`. The files were moved with `git mv`; nothing was deleted.

- `Output/thesis/figures/fig_gap_{a1,a2,a2_mo,a1_blocks3}.{pdf,png}` and the same files under `Output/vintage_rev2005/thesis/figures/`: the gap between West10 and its synthetic control alone (ADH 2015 Fig. 3). They were dropped because each design's placebo figure (`fig_placebo_gaps_*`) shows the same gap in black next to the placebo gaps. The mean gap that only the `fig_gap_a1` and `fig_gap_a1_blocks3` notes stated now appears in the notes of the placebo figures.
- `Output/vintage_rev2005/thesis/tables/{tab_arm2_estimators,tab_arm2_estimators_all,tab_robustness_a1,tab_robustness_a2,tab_robustness_all}_1989_2002.{csv,tex}`: copies of five result tables over the shorter window 1989–2002 (Revision-2005 run). `tab_windows` still reports the headline results over 1989–2006, 1989–2002 and 2003–2006.

The code that wrote them is in the git history of `R/40_outputs.R` before this change: `fig_gap()`, `window_robust()`, `to_sub()` and the `window` arguments of the table functions.
