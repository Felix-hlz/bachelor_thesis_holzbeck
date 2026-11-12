# Archive: simplification of 2026-11-10

Scripts and outputs taken out of the pipeline on 2026-11-10 (user decisions of
2026-11-09/10; `SCM_Main/README.md` §4, "Simplification"; `project_context.md`,
entries of 2026-11-09 and 2026-11-10). Everything was moved here with its
relative path under `SCM_Main/` unchanged. Nothing was deleted.

| Moved | Why |
|---|---|
| `Output/selection/rate/`, `Output/gfcf_total/rate_on_blocks2/`, `.../rate_on_blocks3/`, `Output/new_assets_branch/rate_on_blocks1/` (and the same under `Output/vintage_rev2005/`) | The rate no longer has an estimator selection of its own. It is estimated on the selected design only (`Output/<arm>/rate/`). |
| `Output/gfcf_total/spill_trade_on_blocks3/`, `Output/summary/robustness_gfcf_total-blocks3_new_assets_branch-full_path/` (both vintages) | No variant is run on a design the selection did not pick. The 3-block design keeps its own full run as the arm-1 complement. |
| `R/39_conformal_band.R`; `conformal_band.csv`, `conformal_summary.csv` and `Figures/conformal_band_*` of the `full_path` and `blocks3` runs (both vintages) | The Synth 1.2-0 prediction band is not the procedure of Chernozhukov, Wüthrich and Zhu (2021). Conformal inference is reported with `41_conformal_cwz.R` only. |
| `R/49_vintage_check.R`, `Output/diagnostics/vintage/` | Superseded by the full Revision-2005 run (`SCM_TREATED_VINTAGE=rev2005`). |
| `Output/covariates_adh/` | Record of the selection with ADH's original covariate set (2026-10-25, old V search). The switch `SCM_COVARIATES` was retired. |
| `R/43_common_weights.R`, `Output/new_assets_branch/common_weights/`, `Output/vintage_rev2005/new_assets_branch/common_weights/`, `fig_common_weights.{pdf,png}` of `Output/thesis/figures/` and `Output/vintage_rev2005/thesis/figures/` (moved later on 2026-11-10) | User decision "delete 43": the arm-2 branches with the total's weights (Born et al. 2019) are no longer reported. Moved, not deleted. |
| `Output/vintage_rev2005/gfcf_total/mo_concat/`, `.../mo_avg/` (moved 2026-11-11) | User decision "clean up 1-3 and 5": outputs of 2026-11-05 for the arm-1 multiple-outcome designs, superseded in arm 1 since 2026-10-05; no StaLa counterpart, no reader. Moved, not deleted. |
| `R/17_adh_real_ppp_gdp.R` (moved 2026-11-11) | User decision "Yes, archive it": helper for ADH's common-US-deflator real PPP GDP (functions only), never used by the pipeline; the 2026-11-08 in-memory sensitivity showed no material effect. Moved, not deleted. |
| `Data/Prepared/tian_outcomes_1985-1988.csv` (moved later on 2026-11-10) | The Tian et al. outcome variants (`mo_tian`, `mo_tian_1970`) were removed (user decision); no script reads the file any more. |

State of the outputs: the rate, spillover, robustness and conformal-band files are
those of the reruns of 2026-11-08/09 (one V search for every fit); the
`rate_on_blocks1` runs are those of 2026-11-09 evening.

The archived scripts do not run against the current code without changes:
`39_` and `49_` use `run_targets()` / `selected_variants()` as they were before
2026-11-10, and the `rate_on_*` outputs belong to specifications that the
registry no longer builds by default (`01_specifications.R`, `variant_specification(base = )`
still accepts a candidate by name).
