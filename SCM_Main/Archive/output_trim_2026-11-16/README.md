# Thesis outputs dropped on 2026-11-16

These are the last versions of thesis items that `R/40_outputs.R` no longer writes (user decision, 2026-11-16: "only delete fig_backdate_mo_1970 and its corresponding table for now"). The paths below this folder mirror `SCM_Main/`. The files were moved with `git mv`; nothing was deleted.

- `Output/thesis/figures/fig_backdate_mo_1970.{pdf,png}` and the same files under `Output/vintage_rev2005/thesis/figures/`: backdating of the two arm-2 multiple-outcome designs fitted over 1970–1988 with the 7 STAN donors other than Austria (`mo_concat_1970`, `mo_avg_1970`).
- The matching rows were removed from `tab_backdate_mo` (8 rows) and `tab_weights_backdate_mo` (4 rows) in both runs; both tables still exist for the six designs with a pre-period from 1976. The removed rows are in the git history of those tables.

The 1970 designs are still estimated and backdated (`48_backdate.R`) and still reported in `tab_arm2_estimators_all`, `tab_arm2_fit`, `tab_weights_mo` and `fig_arm2_estimators_gaps_all`.
