# Reproducibility and specification audit of the exploratory investment scripts

Audit date: 2026-09-05  
Scope: [`Code/Archive/rep_investment_trial.R`](../Code/Archive/rep_investment_trial.R) and [`Code/Archive/rep_real_investment_trial.R`](../Code/Archive/rep_real_investment_trial.R)

> **Historical audit:** This document evaluates archived exploratory scripts and their legacy outputs. It records issues that informed the reproducible pipeline design, but it does not describe or validate the final thesis specification. The scripts remain in `Code/Archive/` for provenance and are not the active analysis pipeline. Links to legacy outputs resolve only when the locally retained, Git-ignored `Archive/` directory is available.

## Evidence conventions

This is a static, read-only audit. Neither R script was executed and no result was regenerated.

- **Verified from code:** directly observed in the current script text.
- **Verified from stored output:** directly observed in the locally stored CSV artifacts.
- **Project-documentation claim requiring workbook verification:** recorded in [`project_context.md`](../project_context.md), but the relevant workbook table titles, concepts, units, and metadata must still be checked directly before the claim is treated as a verified data fact.
- **Methodological assessment:** an evaluation of the implications of the verified code or documentation; it is not an empirical result.

## Executive assessment

The scripts are exploratory prototypes rather than frozen, reproducible thesis specifications. The most consequential findings are:

1. According to the project documentation, both scripts may splice historical VGRdL new-assets measures to later GFCF measures while labeling the combined outcome as GFCF. This must be confirmed directly against the workbook metadata before the outcome mismatch is treated as a verified data fact.
2. The stored real-investment outputs are demonstrably stale relative to the active script: they contain all 16 donors and extend through 2008, whereas the active code excludes Italy and Switzerland and ends in 2003.
3. Treatment timing, normalization, donor exclusions, and endpoints are embedded as mutable assignments rather than stored as named specifications.
4. The scripts do not record input identities, package versions, code hashes, or the specification associated with each output.

Priority meanings:

- **Critical:** can change the outcome, estimand, donor composition, reported result, or correspondence between code and output.
- **Important:** materially affects reproducibility, inference, or interpretation.
- **Optional:** improves maintainability or presentation but is not by itself outcome-determinative.

## A. Outcome construction

| ID | Priority | Exact location | Currently active setting | Conflict or evidence | Evidence status | Classification | Recommended resolution |
|---|---|---|---|---|---|---|---|
| A1 | Critical | [`rep_investment_trial.R`, lines 84–115](<../Code/Archive/rep_investment_trial.R#L84-L115>) | The historical numerator is read from sheet `15.1`; the post-1991 numerator is read from sheet `1.`. Both objects are named as GFCF. | [`project_context.md`, lines 124–142](../project_context.md#L124-L142) records historical `15.1` as nominal new assets and describes the later workbook as containing separate headline GFCF and new-assets series. It also warns against treating new assets and GFCF as interchangeable. | The sheet selections and object names are verified from code. The economic concepts assigned to those sheets are project-documentation claims requiring direct workbook verification. | Coding/specification bug and documentation error, conditional on workbook verification | Inspect the table titles, notes, units, and concepts in both workbooks. Construct one concept throughout: either new assets on both sides, clearly named as such, or GFCF on both sides. Do not label a hybrid series as GFCF. |
| A2 | Critical | [`rep_investment_trial.R`, lines 105–115](<../Code/Archive/rep_investment_trial.R#L105-L115>) | Every 1970–1990 investment-rate observation is multiplied by the ratio of the two 1991 rates. | The code comment calls this an approximately 0.45 percentage-point definition break. [`project_context.md`, lines 134–142](../project_context.md#L134-L142) reports a near match for like-for-like new assets but a material difference from headline GFCF, and says a one-year match does not establish full comparability. | The scalar bridge is verified from code. The interpretation of the workbook series and reported overlap requires direct workbook verification. | Unresolved methodological choice implemented as a coding shortcut | Choose a consistent concept first. If like-for-like vintages still differ, identify whether the difference is a level revision, classification change, or measurement break. Use a documented linking rule only after that audit; do not present a one-year ratio as concept harmonization. |
| A3 | Critical | [`rep_real_investment_trial.R`, lines 83–99](<../Code/Archive/rep_real_investment_trial.R#L83-L99>) and [`lines 129–159`](<../Code/Archive/rep_real_investment_trial.R#L129-L159>) | Historical state paths come from sheet `16.1`; post paths come from sheet `5.`; 1991 nominal anchors come from sheet `1.`. The combined outcome is called real GFCF. | [`project_context.md`, lines 124–142](../project_context.md#L124-L142) records `16.1` as price-adjusted historical new assets and identifies separate later new-assets and headline GFCF series. | The sheet selections and calculations are verified from code. The precise workbook concepts require direct verification of the workbook metadata. | Coding/specification bug and documentation error, conditional on workbook verification | Verify the labels, definitions, units, revisions, and price bases of all three tables. Use matching new-assets volume measures on both sides or obtain GFCF on both sides. Keep alternative candidate outcomes separate until the concept is selected. |
| A4 | Critical | [`rep_real_investment_trial.R`, lines 134–163](<../Code/Archive/rep_real_investment_trial.R#L134-L163>) | Historical state indices are multiplied by 1991 nominal post-series anchors; post indices are rebased to their 1991 values and multiplied by the same anchors. Equality at the splice is therefore imposed by construction. | The comment says the method makes the splice equal in 1991. [`project_context.md`, lines 236–240](../project_context.md#L236-L240) treats raw overlap, revision compatibility, and linking as matters requiring independent verification. | The constructed equality is verified from code. Whether the underlying unlinked series are comparable requires direct workbook verification. | Unresolved methodological choice with potentially misleading documentation | Report the raw, unlinked 1991 comparison first. Distinguish observed overlap from constructed continuity. If linking is retained, document the formula and test alternative weighting and linking methods. |
| A5 | Critical | [`rep_real_investment_trial.R`, lines 83–86](<../Code/Archive/rep_real_investment_trial.R#L83-L86>) and [`lines 147–167`](<../Code/Archive/rep_real_investment_trial.R#L147-L167>) | Ten Länder volume indices are combined using fixed 1991 nominal weights. The resulting level is named `real_investment_1991_eur`. | [`project_context.md`, line 142](../project_context.md#L142) and [`line 240`](../project_context.md#L240) state that chain-volume indices are not simply additive and that a defensible West10 construction remains unresolved. | The aggregation formula is verified from code. The validity of the construction is an unresolved methodological assessment. | Unresolved methodological choice and naming/documentation error | Unless official source documentation validates a stronger interpretation, call the result a constructed fixed-1991-weight volume index rather than an official real-euro GFCF level. Compare it with official aggregates or alternative weights where possible. |
| A6 | Important | [`rep_investment_trial.R`, lines 1–8](<../Code/Archive/rep_investment_trial.R#L1-L8>) | The script presents the investment rate as its outcome without identifying it as supplementary. | [`project_context.md`, lines 59–70](../project_context.md#L59-L70) makes investment itself the primary outcome and the rate supplementary. | Verified from code and project documentation. | Documentation error | Give the analysis a stable identifier such as `supplementary_nominal_investment_rate` and state the exact numerator concept in metadata, tables, and figures. |
| A7 | Important | [`rep_investment_trial.R`, lines 54–55](<../Code/Archive/rep_investment_trial.R#L54-L55>) and [`lines 211–220`](<../Code/Archive/rep_investment_trial.R#L211-L220>) | The outcome is `100 × investment / GDP`; the post-treatment gap is reported in percentage points. | [`project_context.md`, lines 66–70](../project_context.md#L66-L70) notes that the ratio can change because of investment, GDP, or both. | Verified from code and project documentation. | Unresolved interpretive choice and documentation gap | Always accompany the rate with numerator and denominator paths. Describe estimates as effects on the investment share, not automatically as effects on investment levels. |

## B. Donors, periods, treatment, and normalization

| ID | Priority | Exact location | Currently active setting | Conflict or evidence | Evidence status | Classification | Recommended resolution |
|---|---|---|---|---|---|---|---|
| B1 | Critical | [`rep_real_investment_trial.R`, lines 28–46](<../Code/Archive/rep_real_investment_trial.R#L28-L46>) | Four donor definitions appear sequentially. Only the final assignment is active: 14 donors, excluding Italy and Switzerland. | The comments describe three separate exclusion exercises, but the code does not run separate scenarios. [`project_context.md`, lines 204–208](../project_context.md#L204-L208) identifies the 16-country pool as the working benchmark. | Verified from code and project documentation. | Coding bug and configuration ambiguity | Define one immutable baseline vector and separate named sensitivity vectors, for example `baseline_16`, `exclude_italy`, `exclude_switzerland`, and `exclude_both`. Run and store each under a distinct specification ID. |
| B2 | Critical | Same donor block: [`rep_real_investment_trial.R`, lines 28–46](<../Code/Archive/rep_real_investment_trial.R#L28-L46>) | Italy and Switzerland are excluded without a substantive reason in the active configuration. | Stored legacy results give them large weights. [`project_context.md`, line 208](../project_context.md#L208) states that large fitted weights are not by themselves grounds for exclusion. | Code and stored weights are directly verified. The acceptability of exclusion is a methodological choice. | Unresolved methodological choice | Retain all ex-ante eligible original donors in the baseline unless substantive criteria justify exclusion. Treat weight-driven exclusions as clearly labeled sensitivity analyses. |
| B3 | Important | [`rep_investment_trial.R`, lines 57–62](<../Code/Archive/rep_investment_trial.R#L57-L62>) | The script calls its 16 countries the original Abadie et al. donor pool. | [`project_context.md`, line 206](../project_context.md#L206) says the exact replication specification should be verified before it is labeled exact. | Verified documentation conflict; historical attribution still requires source verification. | Documentation error and unresolved verification | Until checked against the replication archive and article, call it the 16-country working benchmark attributed to the original application. |
| B4 | Critical | [`rep_real_investment_trial.R`, lines 48–52](<../Code/Archive/rep_real_investment_trial.R#L48-L52>) | The active post-period is 1991–2003 and the plotted period is 1970–2003. | The script header says 1991–2008. Stored paths extend through 2008. [`project_context.md`, line 55](../project_context.md#L55) distinguishes the 2005 and 2008 horizons. | Active code, header, and stored endpoint are directly verified. | Documentation error, stale output, and unresolved methodological choice | Select and record a main endpoint. One defensible structure is a 2005 common horizon for comparison with the supervisor’s requested period plus a separately named 2008 total-investment extension. Never switch endpoints by editing an assignment in place. |
| B5 | Important | [`rep_investment_trial.R`, lines 124–126](<../Code/Archive/rep_investment_trial.R#L124-L126>) | The rate specification uses 1970–1989 as pre-treatment, 1991–2008 as post-treatment, and 1970–2008 for plots. | The supervisor’s sectoral request concerns approximately 1970–2005, while exploratory total-investment work used 2008. [`project_context.md`, line 55](../project_context.md#L55) says these are not interchangeable finalized choices. | Verified from code and project documentation. | Unresolved methodological choice | Store endpoints in named specifications and distinguish the substantive baseline, a common-sample endpoint, and longer-horizon extensions. |
| B6 | Critical | Rate script: [`lines 7–8`](<../Code/Archive/rep_investment_trial.R#L7-L8>), [`124–126`](<../Code/Archive/rep_investment_trial.R#L124-L126>), and [`227–238`](<../Code/Archive/rep_investment_trial.R#L227-L238>). Real script: [`lines 4–6`](<../Code/Archive/rep_real_investment_trial.R#L4-L6>), [`48–52`](<../Code/Archive/rep_real_investment_trial.R#L48-L52>), and [`280–291`](<../Code/Archive/rep_real_investment_trial.R#L280-L291>). | Both scripts optimize on 1970–1989, plot 1990, omit 1990 from pre- and post-RMSPE, summarize effects beginning in 1991, and draw the intervention marker at 1990.5. | [`project_context.md`, line 57](../project_context.md#L57) says the roles of 1989, 1990, and 1991 are unresolved and warns that the 1991 data join is not itself a reason to date treatment to 1991. | Verified from code and project documentation. | Unresolved methodological choice with incomplete documentation | Define separate fields for `last_pre_year`, `treatment_year`, `transition_years`, `first_effect_year`, and `plot_marker`. Report 1990 separately if it is a transition year and include anticipation/timing sensitivities. |
| B7 | Critical | [`rep_real_investment_trial.R`, lines 74–77](<../Code/Archive/rep_real_investment_trial.R#L74-L77>) and [`165–167`](<../Code/Archive/rep_real_investment_trial.R#L165-L167>) | Every unit is normalized to 1989 = 100; 1989 is also included among the outcome predictors. | [`project_context.md`, line 221](../project_context.md#L221) notes that this mechanically forces equality in a potentially sensitive year and records pre-treatment-average normalization as an alternative. | Verified from code and project documentation. Whether 1989 contains anticipation is unresolved. | Unresolved methodological choice | Prefer a prespecified multi-year pre-treatment normalization for the baseline. Retain 1989 indexing as a labeled sensitivity or presentation transformation. |
| B8 | Important | [`rep_real_investment_trial.R`, lines 55–77](<../Code/Archive/rep_real_investment_trial.R#L55-L77>) | National-currency constant-price GFCF is converted into within-country indices. | Indexing removes currency-unit scale differences but does not reconcile GFCF versus new assets, price methods, revisions, or geography. [`project_context.md`, line 221](../project_context.md#L221) makes this distinction explicitly. | The transformation is verified from code. The remaining comparability assessment is methodological. | Unresolved methodological choice and documentation limitation | State precisely what indexing solves. Audit concepts and price bases separately, and compare prespecified normalization approaches rather than treating indexing as full harmonization. |

## C. Paths, inputs, validation, and stored outputs

| ID | Priority | Exact location | Currently active setting | Conflict or evidence | Evidence status | Classification | Recommended resolution |
|---|---|---|---|---|---|---|---|
| C1 | Critical | [`rep_investment_trial.R`, lines 16–19](../Code/Archive/rep_investment_trial.R#L16-L19) and [`rep_real_investment_trial.R`, lines 14–16](../Code/Archive/rep_real_investment_trial.R#L14-L16) | `data_dir` points to a machine-specific OneDrive directory outside this repository. | Same-named inputs are now organized under the repository’s `Data/Raw/` directory. A run may consume different copies or fail on another machine. | Verified from code and repository inventory. | Coding and reproducibility bug | Resolve inputs from the repository root or an explicit configuration file. Print and save normalized input paths and hashes. Never silently fall back to another location. |
| C2 | Important | Same path blocks | `results_dir` is relative, and neither script establishes or validates the working directory. | Running from the repository root, `Code/Archive/`, RStudio, or another directory can write to different locations. | Verified from code. | Coding and reproducibility bug | Construct outputs relative to a detected repository root and abort if the root cannot be identified uniquely. |
| C3 | Important | [`rep_investment_trial.R`, lines 21–30](<../Code/Archive/rep_investment_trial.R#L21-L30>) and [`rep_real_investment_trial.R`, lines 18–26](<../Code/Archive/rep_real_investment_trial.R#L18-L26>) | Inputs are selected through `list.files()` regular expressions. The OECD expression is neither anchored nor fully escaped. | Duplicate downloads cause an error, while an unintended similarly named file can match. No revision, size, or hash is checked. | Verified from code. | Coding and reproducibility bug | Declare exact relative filenames and expected metadata. Record source revision, size, and SHA-256 in a run manifest. |
| C4 | Critical | Rate extraction: [`rep_investment_trial.R`, lines 68–95](<../Code/Archive/rep_investment_trial.R#L68-L95>). Real extraction: [`rep_real_investment_trial.R`, lines 87–99](<../Code/Archive/rep_real_investment_trial.R#L87-L99>) and [`129–133`](<../Code/Archive/rep_real_investment_trial.R#L129-L133>). | Workbook sheets, ranges, total columns, Berlin columns, and state columns are hard-coded by position. | The scripts do not verify table titles, units, price bases, territorial labels, or selected column names before extracting values. | Verified from code. The correctness of the selected workbook blocks requires direct workbook verification. | Coding and data-integrity bug | Validate titles, headers, units, geography, year bounds, and state names before reading values. Store extraction mappings and source metadata outside estimation code. |
| C5 | Important | [`rep_investment_trial.R`, lines 97–116](<../Code/Archive/rep_investment_trial.R#L97-L116>) and [`rep_real_investment_trial.R`, lines 118–173](<../Code/Archive/rep_real_investment_trial.R#L118-L173>) | Duplicate-year and final balanced-panel checks exist, but intermediate joins and transformations lack complete row-count, coverage, unit, and territorial checks. | [`AGENTS.md`](../AGENTS.md) requires validation after every import, filter, join, reshape, aggregation, and derivation. | Verified from code and repository instructions. | Coding and data-integrity gap | Add reusable assertions after every transformation for keys, row counts, years, countries, missingness, duplicates, join loss or multiplication, units, geography, and intended exclusions. |
| C6 | Critical | Active settings: [`rep_real_investment_trial.R`, lines 43–52](<../Code/Archive/rep_real_investment_trial.R#L43-L52>) and [`273–278`](<../Code/Archive/rep_real_investment_trial.R#L273-L278>). Stored artifacts: [`donor_weights.csv`](<../Archive/Investment Data/results_scm_real_investment/donor_weights.csv>), [`yearly_paths_and_gap.csv`](<../Archive/Investment Data/results_scm_real_investment/yearly_paths_and_gap.csv>), and [`fit_summary.csv`](<../Archive/Investment Data/results_scm_real_investment/fit_summary.csv>). | Active code uses 14 donors, ends in 2003, and writes `gap_end_index_points`. | Stored weights contain all 16 donors, including Italy and Switzerland; stored paths extend through 2008; stored summary contains `gap_2008_index_points`. The result files predate the current script modification. | Directly verified from current code, stored CSV contents, and file timestamps. | Stale output | Treat these as legacy 16-donor, 1991–2008 exploratory outputs. Do not associate them with the current script. Preserve future runs under immutable specification IDs with code/input hashes. |
| C7 | Critical | [`placebo_rmspe.csv`](<../Archive/Investment Data/results_scm_real_investment/placebo_rmspe.csv>) versus [`rep_real_investment_trial.R`, lines 188–198](<../Code/Archive/rep_real_investment_trial.R#L188-L198>) and [`298–316`](<../Code/Archive/rep_real_investment_trial.R#L298-L316>) | The active `unit_order` contains West Germany plus 14 donors, implying 15 placebo-unit rows. | The stored placebo file contains 17 unit rows: West Germany plus 16 donors. | Directly verified from code and stored output. | Stale output | Add automated checks that stored donor codes, row counts, years, and summary fields match the saved specification before results can be presented. |
| C8 | Important | Output calls at [`rep_investment_trial.R`, lines 223–239](<../Code/Archive/rep_investment_trial.R#L223-L239>) and [`265`](<../Code/Archive/rep_investment_trial.R#L265>) | The script would write to `results_scm_trial`. | No such result directory is currently present. [`project_context.md`, lines 194–202](../project_context.md#L194-L202) records earlier reported rate results but says their implementation remains to be audited. | Directory absence and code path are verified. Earlier numerical claims remain unverified. | Missing or unverifiable output provenance | Treat all reported rate results as unverified until a frozen specification is rerun. If legacy artifacts are recovered, retain them under a clearly identified legacy specification. |
| C9 | Important | Rate output block: [`rep_investment_trial.R`, lines 223–239](<../Code/Archive/rep_investment_trial.R#L223-L239>). Real output block: [`rep_real_investment_trial.R`, lines 276–292](<../Code/Archive/rep_real_investment_trial.R#L276-L292>). | Generic CSV and PDF filenames are written repeatedly into one generic result directory. | Different donors, endpoints, and normalizations can overwrite one another without leaving provenance. | Verified from code. | Coding and reproducibility bug | Use immutable directories such as `results/<spec_id>/<run_id>/`. Refuse silent replacement, or write to a temporary directory and promote only after validation. |
| C10 | Important | Both scripts; repository environment | Packages are loaded by name only. Outputs contain no session information, package versions, Git revision, specification, or input hashes. No `renv.lock` is present. | Project instructions require package-version recording and traceable transformations. | Directly verified from scripts and repository inventory. | Coding and reproducibility gap | After approval, initialize and lock `renv`. Save `sessionInfo()`, Git commit, code/config hashes, input hashes, and timestamps with every run. |

## D. Estimation, inference, and plotting

| ID | Priority | Exact location | Currently active setting | Conflict or evidence | Evidence status | Classification | Recommended resolution |
|---|---|---|---|---|---|---|---|
| D1 | Important | Rate model: [`rep_investment_trial.R`, lines 146–176](<../Code/Archive/rep_investment_trial.R#L146-L176>). Real model: [`rep_real_investment_trial.R`, lines 200–230](<../Code/Archive/rep_real_investment_trial.R#L200-L230>). | Every annual outcome from 1970–1989 is a predictor; no covariates or separate training/validation period are used. Raw annual errors are intended to receive equal importance through `custom.v`. | The scripts say they are simplified from Abadie, while the replication code uses training and main models plus covariates. The final predictor design has not been frozen. | Verified from code; appropriateness is an unresolved methodological choice. | Unresolved methodological choice | Name this explicitly as an outcome-path-only SCM. Predefine alternatives such as selected lags, pre-period averages, and justified covariates without describing the prototype as an exact replication. |
| D2 | Important | [`rep_investment_trial.R`, lines 151–153](<../Code/Archive/rep_investment_trial.R#L151-L153>) and [`245–263`](<../Code/Archive/rep_investment_trial.R#L245-L263>); [`rep_real_investment_trial.R`, lines 205–207](<../Code/Archive/rep_real_investment_trial.R#L205-L207>) and [`298–314`](<../Code/Archive/rep_real_investment_trial.R#L298-L314>) | For a donor-country placebo, every other unit is eligible as a control, including actually treated West Germany. | West Germany’s post-treatment outcomes can therefore enter a donor placebo’s synthetic post-treatment path. The intended placebo protocol is not documented. | Verified from code. The appropriate placebo donor rule is methodological. | Unresolved methodological choice with a potential inference bug | Freeze the protocol explicitly. A conservative default is to exclude West Germany from every donor-placebo donor pool while retaining West Germany’s statistic in the final rank denominator. |
| D3 | Important | [`rep_investment_trial.R`, lines 259–272](<../Code/Archive/rep_investment_trial.R#L259-L272>) and [`rep_real_investment_trial.R`, lines 312–323](<../Code/Archive/rep_real_investment_trial.R#L312-L323>) | Placebos with pre-RMSPE greater than five times West Germany’s are excluded. The p-value is the share of retained ratios at least as large as West Germany’s. | The threshold is not finalized. The scripts do not save the p-value together with its numerator, denominator, retained units, and specification. | Verified from code; threshold choice remains methodological. | Unresolved methodological choice and output bug | Save the threshold, retained units, numerator, denominator, rank, and p-value in a machine-readable inference summary. Report unfiltered and prespecified filtered results, with threshold sensitivity. |
| D4 | Important | Entirety of both exploratory scripts | Only the main SCM and in-space placebo loop are implemented. | [`project_context.md`, lines 210–219](../project_context.md#L210-L219) also requires leave-one-out and donor-pool sensitivity analyses. | Verified from code and project documentation. | Incomplete exploratory implementation | Implement leave-one-out and named donor-pool scenarios in a separate inference module after the baseline specification is frozen. |
| D5 | Critical | [`rep_real_investment_trial.R`, lines 437–448](<../Code/Archive/rep_real_investment_trial.R#L437-L448>) | Both plotting calls receive the same real-investment object, `main`. The second call labels it `Investment rate (%)`. | The underlying variable is `real_investment_index`; no rate-analysis object is supplied. | Directly verified from code. | Coding bug | Remove the second call or pass a genuine investment-rate result. Derive plot labels automatically from outcome metadata. |
| D6 | Optional | [`rep_real_investment_trial.R`, lines 327–448](<../Code/Archive/rep_real_investment_trial.R#L327-L448>) | `dev.new()` opens two unsaved interactive devices. `plot_scm_fit()` is defined but not used. | Headless runs may fail or omit these figures, and the figures are not connected to stored artifacts. | Verified from code. | Coding and output-generation bug | Generate every figure through pure plotting functions and write it to an explicit file. Avoid `dev.new()` in the reproducible pipeline. |
| D7 | Important | Both scripts’ fit and export blocks | The 1990 row appears in `yearly_paths_and_gap.csv`, but 1990 is excluded from both pre- and post-summary metrics. | The CSV contains no field identifying 1990 as a transition observation. | Verified from code and stored output structure. | Documentation and output error | Add a period-status column such as `pre`, `transition`, or `post`, and repeat timing definitions in the run manifest and captions. |
| D8 | Important | [`rep_investment_trial.R`, lines 169–176](<../Code/Archive/rep_investment_trial.R#L169-L176>) and [`rep_real_investment_trial.R`, lines 223–230](<../Code/Archive/rep_real_investment_trial.R#L223-L230>) | `custom.v = predictor_sd^2` is intended to reverse `Synth` row standardization and minimize raw annual MSPE. | The behavior depends on the installed `Synth` version, which is not locked. The code does not check for zero or non-finite predictor standard deviations. | Verified from code; exact package behavior should be verified against the locked version. | Coding and reproducibility risk | Encapsulate the weighting rule in a tested helper, assert positive finite standard deviations, verify the implied objective numerically, and lock the `Synth` version. |

## Staged refactoring plan

No empirical rerun should be treated as definitive until the outcome and core specification decisions are approved.

### Stage 0: Freeze named research specifications

Create a specification register with one entry per analysis. Each entry should record:

- outcome concept, price basis, and unit;
- German geography and aggregation method;
- source file, workbook sheet, revision, and coverage;
- donor source and ex-ante eligibility rules;
- normalization method;
- last pre-treatment year, treatment year, transition years, first effect year, and endpoint;
- predictor design;
- placebo donor rule, pre-fit filter, and rank denominator;
- role: baseline, supplementary analysis, or sensitivity analysis.

An initial structure could distinguish:

- a baseline using one consistent investment-volume concept and the 16 ex-ante eligible benchmark donors;
- a supplementary matching-concept nominal investment rate;
- prespecified endpoint, normalization, anticipation, donor-exclusion, and estimator sensitivities.

Italy or Switzerland should not be removed from the baseline solely because they receive large fitted weights.

### Stage 1: Separate immutable inputs from prepared data

Use dedicated preparation modules, conceptually:

```text
01_prepare_oecd.R
02_prepare_west_germany.R
03_validate_and_join_panel.R
```

These modules should read immutable source files, validate metadata and keys, produce a documented panel for one outcome concept, and write coverage and transformation records. They should preserve the raw 1991 overlap as an audit table and should never call `Synth`.

### Stage 2: Centralize configuration

Replace overwritten vectors and embedded years with one validated configuration per specification:

```text
spec_id
outcome_id
donor_pool_id
pre_years
transition_years
post_years
normalization_id
predictor_id
placebo_filter_id
```

The specification ID should determine output paths, table titles, and plot labels.

### Stage 3: Make estimation a pure operation

Create an estimation function that accepts a validated prepared panel and specification and returns an SCM result without reading or writing files:

```text
fit_scm(panel, specification)
```

It should return donor weights, predictor balance, actual and synthetic paths, gaps, pre/post fit statistics, and optimization diagnostics. Workbook extraction, plots, and CSV writing should not occur inside this layer.

### Stage 4: Isolate inference and sensitivity analysis

Separate functions should implement:

- in-space placebos;
- leave-one-out analysis;
- named donor-pool scenarios;
- timing and endpoint sensitivity;
- normalization sensitivity;
- any augmented SCM or synthetic difference-in-differences comparison.

The placebo implementation must explicitly document whether West Germany can enter donor-placebo donor pools and must save the exact rank denominator.

### Stage 5: Isolate output generation

A reporting module should consume saved model objects and metadata:

```text
render_tables()
render_figures()
write_run_manifest()
```

Labels should come from outcome metadata. Each immutable run directory should contain the specification, input and code hashes, package/session information, donor list, period definitions, fit and inference summaries, machine-readable paths and weights, and captions identifying the outcome and scenario.

### Stage 6: Add verification gates

Before a run is accepted:

1. Confirm prepared-panel keys, balance, years, donors, units, and missingness.
2. Confirm output years and donor rows match the specification.
3. Recalculate RMSPE and gap summaries from the saved paths.
4. Confirm figure labels match the outcome metadata.
5. Compare current code and configuration hashes with the run manifest.
6. Fail if an existing output directory has different provenance.
7. Visually inspect final figures after numerical validation.

## Current status

This audit does not establish a final investment outcome, donor pool, treatment protocol, endpoint, normalization rule, or inference design. It identifies where those choices are currently implicit or inconsistent. No code, data, result, `AGENTS.md`, or `project_context.md` file was modified as part of preparing the audit document.
