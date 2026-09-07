# Bachelor Thesis — Project Context

Last updated: 2026-09-07

## Purpose and evidence status

This is the living context document for a bachelor thesis on the effect of German reunification on investment in West Germany. It records the evolution of the project, the current research direction, the supervisor's request for a public/private investment split, and unresolved data and methodological questions. Future updates should extend this record while preserving the distinction between exploration, decisions, and verified findings.

This initial version synthesizes the user's project outline and the relevant parts of three referenced conversations. It is **not a fresh audit of the underlying datasets, code, publications, or empirical results**. In particular, earlier assistant claims that files were checked or that data are complete are recorded as reported findings, not independently verified facts.

Evidence labels used below:

- **Current direction:** explicitly stated in the user's latest project outline or current request.
- **User-reported:** stated by the user in the conversations, including supervisor feedback and correspondence received.
- **Reported finding:** an earlier assistant's description of data, sources, or results; requires verification against the underlying material before use as evidence in the thesis.
- **Proposed:** an option discussed, without a confirmed decision to adopt it.
- **Open / conflict:** an unresolved question or inconsistency between earlier discussions.

The latest explicit user instructions determine the current direction when they differ from earlier recommendations. An assistant recommendation in a previous conversation is not itself a research decision.

## 1. Research question and intended contribution

**Current direction:** What causal effect did German reunification have on investment in West Germany?

The starting point is the synthetic control analysis of German reunification and West German GDP by Abadie, Diamond, and Hainmueller. The intended extension replaces GDP with an investment outcome. The canonical Synthetic Control Method (SCM) remains the methodological starting point, with OECD countries as potential donors.

The economic motivation includes possible changes in West German investment associated with reunification, fiscal commitments to the East, and changes in private investment incentives or location. These are hypotheses. An aggregate West German investment gap alone would not establish that capital was transferred to East Germany or identify a crowding-out mechanism.

The thesis should demonstrate the ability to understand, apply, explain, and critically assess an empirical method. Earlier discussions considered a stronger emphasis on the robustness of the estimated investment effect when exploratory results appeared sensitive to specification choices. This is a possible framing of the contribution, not a confirmed replacement of the substantive research question. Obtaining statistical significance is not an established criterion for selecting the final specification.

## 2. Evolution of the project

The sequence below describes the substantive development across conversations rather than a complete dated chronology. The conversations overlap and sometimes revisit earlier positions.

| Stage | Development | Status and implication |
|---|---|---|
| Earlier topic exploration | The user considered other SCM applications, including 9/11, Northern Ireland, and California wildfires/insurance moratoria. | Background to topic selection. These are not parallel objectives of the current investment project. The title “9/11 und Risikoaufschläge” is historical; its later discussion concerns reunification and investment. |
| Initial reunification extension | Apply the Abadie et al. framework to West German investment rather than GDP. | Remains the core research direction. |
| Early operational outcome | Use an investment rate, with nominal investment divided by nominal GDP, partly because current-price German regional data appeared easier to combine. | Earlier working specification, now superseded as the primary outcome by the user's latest outline. |
| German data-definition refinement | Earlier file inspection reportedly identified the historical investment series as “Neue Anlagen” and recommended joining it to post-1991 new-assets data. | Important reported finding. It raised a distinction between the available German series and OECD GFCF. |
| Exploratory SCM trials | Trial analyses compared investment rates and indexed real investment, followed by donor exclusions, fit diagnostics, and discussions of normalization and time windows. | Exploratory evidence only; final results and a finalized analysis protocol are not established. |
| Supervisor feedback | The supervisor supported the investment idea and asked the user to seek data distinguishing public and private investment for approximately 1970–2005. | User-reported; a central expansion of the research agenda. See Section 4. |
| Expanded data search | Search for regional government-sector investment, a national-minus-East-and-Berlin construction, fiscal expenditure data, and industry-specific investment. | Several potential routes; no complete comparable sectoral panel has been established. |
| Institutional response | IT.NRW replied that the relevant investment results do not provide an institutional-sector split and that only new assets are broken down by economic activity. | User-provided correspondence; weakens earlier optimistic claims about readily obtainable regional government GFCF. Historical availability remains unresolved. |
| Current outcome priorities | Focus on investment itself, including a constant-price measure; consider new assets where appropriate; retain the investment rate only as a supplementary specification; investigate separate public/private outcomes. | Current direction from the latest user outline. The exact primary series still depends on definitional and data feasibility checks. |

## 3. Intended design and outcome hierarchy

### Treated territory and time period

The working geographical definition is a fixed West German territory: the ten old Länder excluding Berlin — Baden-Württemberg, Bavaria, Bremen, Hamburg, Hesse, Lower Saxony, North Rhine-Westphalia, Rhineland-Palatinate, Saarland, and Schleswig-Holstein.

Earlier discussions proposed constructing current-price historical aggregates as “Früheres Bundesgebiet” minus Berlin-West, and using “alte Bundesländer ohne Berlin” thereafter. This construction must be checked against each source's territorial metadata. The untreated and treated observations should not silently switch from West Germany to reunified Germany.

The target period for the supervisor's sectoral request is approximately **1970–2005**. Exploratory total-investment analyses also used **1970–2008**. These horizons are not interchangeable finalized choices.

**Open:** treatment timing and the treatment of 1989, 1990, and 1991 need an explicit protocol. Earlier discussions referred to 1970–1989 as the pre-period, 1990 as treatment or transition, and 1991–2008 as an evaluation period; plotting code sometimes placed the intervention marker at 1990.5. These conventions must be reconciled. Possible anticipation in 1989 also needs consideration. The 1991 data join is a measurement issue, not a reason by itself to define treatment in 1991.

### Current outcome priorities

| Outcome | Current role | Outstanding issue |
|---|---|---|
| Gross fixed capital formation (GFCF; Bruttoanlageinvestitionen) | Main substantive outcome concept. | A continuous fixed-territory West German series comparable to donors has not been established by this document. |
| Investment in constant prices / investment volume | Priority for studying investment itself rather than only an investment/GDP ratio. | Exact price adjustment, territorial aggregation, and cross-country scaling remain open. |
| New fixed assets (“Neue Anlagen”) | Possible alternative operational outcome, depending on the German data and international availability. | Must not be silently treated as identical to GFCF; comparable donor data are unresolved. |
| Investment rate | **Supplementary specification only**, according to the latest user outline. | Specify the numerator precisely and use matching nominal GDP and territory. A ratio can change because of its denominator. |
| Government and non-government / public and private investment | Important requested extension, conditional on comparable data. | Sector definitions, historical regional coverage, and donor comparability remain unresolved. |
| Fiscal or industry-specific investment measures | Possible complementary outcomes if an exact sectoral split cannot be obtained. | These would answer narrower questions and cannot automatically replace a public/private split. |

For a supplementary investment rate, the intended expression is `100 × nominal investment / nominal GDP`, with an explicit label identifying whether investment means GFCF or new assets. Earlier discussions of a nominal-investment numerator check and a real-investment comparison arose because a simultaneous GDP decline could conceal an investment decline in the ratio. These comparisons do not by themselves identify a causal mechanism.

“Total investment” has sometimes meant the level or index of investment rather than the investment rate. It should not be used ambiguously to mean gross capital formation including inventories. Exact national-accounts concepts must be named in code and outputs.

## 4. Supervisor's request: distinguish public and private investment

### What the supervisor requested

**User-reported:** In “9/11 und Risikoaufschläge”, the user stated that the supervisor considered the idea on reunification and investment good, but asked the user to try to find data distinguishing public from private investment for approximately **1970–2005**.

This is a substantive research request, not merely another generic robustness check. The project therefore expanded from estimating a total-investment effect to investigating whether different components behaved differently. The subsequent searches for government-sector VGR data, regional fiscal investment, industry breakdowns, and historical publications were responses to this request.

The record does **not** establish that the supervisor made a complete split a condition for continuing the thesis, approved a particular proxy, or accepted a final alternative design. Feasibility and any narrower substitute still need to be discussed with the supervisor.

### Interpretation and terminology

The intended distinction could help examine whether changes are concentrated in government investment or also occur outside government. Such patterns could be consistent with fiscal reallocation or changes in private investment, but would not alone prove either mechanism.

The following classifications must be kept separate:

- **General government versus non-government institutional sectors:** the S.13 distinction discussed for national accounts. Non-government investment is not automatically identical to private investment; publicly controlled corporations may fall outside general government.
- **Public versus private ownership:** the supervisor's wording may require clarification about the intended classification.
- **Economic activity:** industries such as public administration or producing industries classify activity, not ownership or institutional sector.
- **Public-budget investment expenditure:** fiscal-accounting measures have their own reporting scope and definitions.

### Routes discussed

| Route | Intended use | Status and limitation |
|---|---|---|
| Direct regional government and non-government VGR investment | Preferred route to a consistent split for fixed West Germany. | No complete usable 1970–2005 panel confirmed. Earlier claims about historical regional government data conflict with the later institutional reply. |
| National sectoral investment minus East Germany and Berlin | Recover West German sectoral investment after reunification. | Requires the corresponding regional **sectoral** series; total East German investment alone is insufficient. |
| New assets in public administration, defence, and social security | Narrow activity-specific outcome. | IT.NRW referred to WZ O under WZ 2008 and WZ L under WZ 2003. Neither represents all government investment. Historical coverage and classification continuity remain open. |
| New assets in producing industries | Possible business-oriented activity breakdown. | Earlier chats described suitable series as available. Availability and comparability require verification; this is not a private-investment measure. |
| Länder and municipal fiscal investment | Separate outcome related to public capital expenditure and possible fiscal mechanisms. | Potentially useful, but not an exhaustive VGR split; federal investment, social insurance, extra budgets, and consolidation require attention. |

For compatible current-price observations, the proposed regional accounting construction is:

```text
Government investment West10
  = government investment Germany
  - government investment East5
  - government investment Berlin

Non-government investment West10
  = total investment West10
  - government investment West10
```

These identities require matching investment concepts, territorial definitions, years, valuation, sector boundaries, and accounting vintages. If the total is new assets and the government component is GFCF, the proposed residual is not a valid non-government series. The same issue rules out deriving “private investment” by subtracting fiscal public expenditure or public-administration new assets from total VGR GFCF.

**Proposed method:** If a consistent additive decomposition becomes available, common donor weights could preserve an accounting decomposition of the synthetic total and its components. This requires compatible units and scaling; separately normalizing each component to 100 would generally remove that additivity. Common weights do not guarantee valid component counterfactuals, so component pre-treatment fit must be assessed. Separate component SCMs and a fixed-weight accounting decomposition are distinct designs.

## 5. Data sources and reported findings

### VGR of the Länder

The conversations reference these workbooks, sometimes with duplicate-download suffixes such as `(2)`:

| File | Reported content | Reported relevant sheets |
|---|---|---|
| `vgrdl_r3b1_bs2006.xlsx` | Historical backcast, discussed as Revision 2005 / ESA 1995, with observations from 1970. | `1.1` nominal GDP; `15.1` nominal new assets; `16.1` price-adjusted new assets. |
| `vgrdl_r1b3_bs2010_0.xlsx` | Later investment data, discussed for 1991–2008. | `2.1` nominal new assets; `6.1` price-adjusted new assets; a separate headline GFCF series. |
| `vgrdl_r1b1_bs2010_0.xlsx` | Later GDP data, discussed for 1991–2010. | `1.1` nominal GDP. |

**Reported finding, not reverified:** The historical workbook's notes reportedly identify the investment backcast as new assets and direct users to the later new-assets series for comparison. An earlier assistant reported the following 1991 overlap for West Germany excluding Berlin:

- Historical nominal new assets after subtracting Berlin-West: **303,189.678 million euros**.
- Later nominal new-assets series: **303,189.682 million euros**.
- Later headline GFCF instead: **297,083.909 million euros**.

These numbers are recorded as audit leads, not validated observations. Their reported near-match for new assets is encouraging for that single overlap, but does not establish full-series comparability or international comparability. The earlier claim that the German data were essentially “clean” should not be carried forward as a verified conclusion.

**Open:** Real series were described as chain-linked indices or growth measures. Such indices cannot simply be subtracted to remove Berlin or summed across Länder. A defensible fixed-territory volume construction and any linking procedure must be documented before the real outcome is finalized.

**Verified 2026-09-04 — investment by economic activity:** The two VGRdL investment workbooks contain current-price **new fixed assets** for three broad activity groups: agriculture, forestry and fishing; producing industries; and services. `vgrdl_r3b1_bs2006.xlsx`, sheets `15.2`–`15.4`, reports these groups for the western Länder and Berlin-West from 1970 through 1991. `vgrdl_r1b3_bs2010_0.xlsx`, sheets `2.2`–`2.4`, reports them for every Land and directly for “old Länder excluding Berlin” from 1991 through 2008. The checked 1991 West10 values agree across the two vintages to within EUR 0.001–0.002 million for each of the three groups. This verifies German-side availability and a numerically close transition at 1991, but it does not by itself establish classification continuity, international comparability, or a valid price-adjusted series.

### OECD National Accounts

The user downloaded an archived SNA93 extract with more countries than the original 16-country donor pool to allow robustness checks. The conversations identify the dataset as `DF_SNA_TABLE1_SNA93` and report these codes:

| Purpose | Transaction | Measure |
|---|---|---|
| Nominal GDP | `B1_GE` | `C` — current prices |
| Nominal GFCF | `P51` | `C` — current prices |
| Real GFCF | `P51` | `V` — constant prices, national base year |

The rationale discussed for SNA93 was proximity to the accounting framework of the historical ESA 1995 German data. This is a proposed harmonization strategy, not proof of equivalence. It does not resolve new assets versus GFCF, vintage differences within a framework, or territorial breaks.

Earlier assistants reported complete 1970–2008 GDP/GFCF coverage for the 16 trial donors. This should be checked in a reproducible coverage report. Claims that the donor side is fully solved are too broad, especially for new assets, sectoral outcomes, and fiscal measures.

**Verified 2026-09-04 — economic-activity coverage is insufficient for the intended SCM:** The local archived file `OECD SNA93.csv` has no economic-activity dimension. The local modern Table 1 expenditure file contains only total/not-applicable activity codes and therefore does not supply industry investment outcomes. A separate official OECD dataset does exist: `DSD_NAMAIN10@DF_TABLE8`, “Annual capital formation by economic activity,” which reports GFCF by ISIC Rev. 4 activity. A read-only API coverage check queried current-price national-currency GFCF (`P51G`, fixed assets `N11G`, price base `V`, no transformation) for the original 16 donor countries over 1970–2005. Only Denmark and the United States had complete observations for total activity and sections A–F over the entire period. Australia covered 1970–2005 but lacked section E; New Zealand covered 1971–2005 and lacked section E; France began in 1978; Japan in 1994 and lacked section E; Austria, Belgium, Greece, Italy, the Netherlands, Portugal and Spain began in 1995; the United Kingdom began in 1997; Switzerland lacked the corresponding activity detail; and Norway had no observations in the queried specification. Consequently, the current OECD activity dataset does not support three comparable activity-specific SCMs using the original donor pool and a 1970–1989 pre-treatment period.

This coverage finding is separate from the conceptual mismatch: the German activity tables report **new fixed assets**, whereas OECD Table 8 reports **GFCF**. The German broad groups would also need an explicit mapping to OECD ISIC categories. An archived historical source could still alter the availability assessment if located, but no accessible SNA93 activity dataflow was established in the current OECD API catalogue.

### Other sources and leads

- **Historical Destatis publications and GENESIS:** discussed for national government/non-government investment and historical East/West reporting. Table `81000-0025` was identified as a national sectoral-investment lead. Its relevant vintage, coverage, and compatibility are not verified here.
- **Public-finance statistics:** table `71141-0006`, “Investitionsausgaben der öffentlichen Haushalte”, was discussed for Länder, government groups, and investment types. The uploaded extract was described as starting in 1984. Historical coverage and breaks require checking.
- **Historical fiscal publications:** the user supplied a [1977 first-quarter issue of Fachserie 14, Reihe 2](https://www.statistischebibliothek.de/mir/servlets/MCRFileNodeServlet/DEHeft_derivate_00086919/FS-14-2-VJ-1977-01.pdf). Earlier discussion reported regional investment categories and leads to earlier publications. A continuous annual series has not been established. Quarterly cash statistics should not be joined mechanically to annual final accounts.
- **World Bank and IMF:** discussed as sources for national public/private or government investment. Earlier claims about actual historical availability require checking; indicator pages are not proof of non-missing observations. National German data alone do not resolve fixed West German geography after reunification.
- **Macrobond and LSEG/Refinitiv Datastream:** possible access routes to historical source data. The needed series was not confirmed inside either licensed database.
- **ifo investment database:** possible source named in the latest user outline. No specific usable series, access arrangement, or coverage is confirmed in this record.

For fiscal data, “Sachinvestitionen”, including construction and acquisition of tangible assets as defined by the source, was discussed as a potentially closer investment measure than broad expenditure categories that also include loans, equity purchases, or grants. It still cannot be assumed equivalent to VGR GFCF. Earlier discussions flagged possible reporting changes around 1974 and 1998; these remain source-verification tasks.

## 6. Institutional inquiries and responses

| Institution / channel | What is established in the record | Outstanding follow-up |
|---|---|---|
| AK VGRdL | The user reports an inquiry; drafts sought historical regional government-sector investment and consistent territorial/revision coverage. | Preserve the actual sent request and its scope when available. Draft text is not proof of exactly what was sent. |
| Statistical Office of Baden-Württemberg | The user explicitly said an inquiry had already been sent. It was discussed as the AK VGRdL coordinating contact. | No response from this office is present in the referenced material reviewed here. These contacts may overlap institutionally; do not assume separate independent requests without the correspondence. |
| IT.NRW | The user pasted a reply signed by Ewa Ritters. It stated that GFCF is available only for the whole economy in the relevant results, while new assets are broken down by activity; it pointed to WZ O / historical WZ L and referred the user to Baden-Württemberg. | Determine whether archival calculations outside the standard published tables exist. Do not reinterpret the response as delivery of a dataset. |
| Statistik Nord | Mentioned as a possible additional contact because of historical responsibilities. | No confirmed inquiry or response recorded. |

The last advice in “SCM Exploratory Analysis Trial” was to await Baden-Württemberg's response and, if necessary, ask a focused follow-up in the existing correspondence. This was advice, not confirmation that a follow-up or thank-you message was sent.

**Open / conflict:** Earlier research summaries claimed that regional government GFCF had been calculated historically, possibly with detailed data through 1997, based on a methodological article described as “Der Staat in der regionalen VGR”. The later IT.NRW reply does not confirm such availability. Differences between historical calculations, unpublished data, publication scope, and institutional versus activity classifications could matter. Neither historical existence nor impossibility of obtaining the desired series should be asserted without further evidence.

## 7. Exploratory analysis and methodological direction

### What has been explored

The user requested a first feasibility trial rather than a complete final SCM analysis. An adapted Abadie replication script, `rep_updated.r`, and the uploaded German/OECD data were discussed. Earlier responses described implementations using R's `Synth` workflow, `dataprep()` and `synth()`, with pre-treatment outcome histories as predictors.

**Reported exploratory outputs — not reproduced for this document:**

| Trial | Values reported in an earlier response | Interpretation limit |
|---|---|---|
| Investment-rate trial | Pre-RMSPE about 0.82 percentage points; mean 1991–2008 gap about −1.09 percentage points; post/pre RMSPE ratio about 1.84; placebo rank reported as 6/17, about 0.35. | Definition matching and exact implementation remain to be audited. |
| Real-investment index, 1989 = 100 | Pre-RMSPE about 2.01 index points; mean 1991–2008 gap about −7.79 index points; post/pre ratio about 6.71; placebo value about 0.53. Italy and Switzerland received large weights. | The original response called these “expected preliminary results”; execution provenance needs checking. |
| Later donor sensitivity discussions | Placebo values around 0.5–0.6 and a value around 0.14 after excluding Italy and Switzerland were discussed, alongside worsened pre-fit. | Different donor pools, admissibility rules, and denominators prevent treating these as directly comparable estimates of one fixed design. |

These figures document why the project turned toward robustness and data-definition questions. They are not thesis-ready findings and do not establish a causal investment decline or a precise null effect.

### Donor pool

The working benchmark is the 16-country pool attributed in the discussions to the original Abadie application: Australia, Austria, Belgium, Denmark, France, Greece, Italy, Japan, the Netherlands, New Zealand, Norway, Portugal, Spain, Switzerland, the United Kingdom, and the United States. Verify the exact replication specification before labeling it an exact replication.

The user deliberately downloaded additional countries for sensitivity analysis. A larger historical OECD candidate pool was proposed, but its composition and exclusions have not been finalized. Selection needs substantive eligibility criteria, consistent coverage, and attention to reunification spillovers or contemporaneous transformations. Austria was discussed as a possible spillover case. Italy's or Switzerland's large fitted weights are not, by themselves, grounds for exclusion.

### Required analysis components

**Current direction:**

- Document pre-treatment fit, outcome paths, gaps, predictor balance, donor weights, and the unweighted donor average.
- Conduct placebo analyses with clearly stated test statistics, pre-fit filters, and ranking denominators.
- Conduct leave-one-out analyses and donor-pool sensitivity checks.
- Examine sensitivity to pre- and post-treatment windows and treatment/anticipation conventions.
- Compare justified alternative outcome definitions and scaling choices.
- Document data transformations, source revisions, definitions, and changes to the specification.

A 1989 = 100 normalization was used in an earlier real-investment trial. It mechanically aligns all units in that year and places weight on a potentially sensitive date. Normalizing by a pre-treatment average was subsequently proposed. No final normalization rule is recorded. Raw investment levels in different national currencies cannot be combined without a coherent scaling strategy; normalization does not solve concept or geography mismatches.

For fiscal data beginning in 1984, a 1990 treatment leaves only six pre-treatment annual observations, 1984–1989. Extending the historical fiscal series, transferring weights from total investment, or using multiple outcomes were proposed. None is an established solution. Transferred weights require validation on the component outcome before treatment and do not automatically identify its counterfactual.

### SCM extensions discussed

“SCM Methodenüberblick Relevanz” surveyed methodological extensions and emphasized demeaned SCM, augmented SCM, penalized SCM, and synthetic difference-in-differences as possible comparisons. Spillover-aware and multiple-outcome approaches were also discussed. These are a menu for a focused methodological review, not a commitment to implement every estimator.

The principal literature anchors discussed are Abadie, Diamond, and Hainmueller (2015), Abadie (2021), and robustness critiques including Klößner et al. (2018). Francis (2025) was mentioned as an additional lead. Bibliographic details, claims, and applicability from the generated overview should be checked against original papers before citation. More flexible estimators do not resolve incompatible data definitions or contaminated donors.

## 8. Unresolved contradictions and decision register

| ID | Issue | Current position | Evidence or decision needed |
|---|---|---|---|
| C01 | Earlier chats made the investment rate primary; the latest outline makes it supplementary. | **Priority resolved by current user instruction:** investment itself is central; ratio supplementary. | Select the exact feasible primary volume/level series. |
| C02 | West German new assets were combined or recommended with OECD GFCF, while later discussion rejected treating them as interchangeable. | **Open conceptual mismatch.** The earlier “baseline is clean” conclusion is not established. | Source definitions, comparable donor series, or a justified and explicitly limited alternative design. |
| C03 | A near-exact 1991 overlap was described as resolving the German join; later advice still questioned revisions and linking. | **Open beyond the reported single-year match.** | Reproduce overlap checks, inspect metadata and workbook notes, document all vintage differences and the join rule. |
| C04 | Earlier responses were confident regional government GFCF existed and might be obtainable; IT.NRW described no sectoral split in the relevant results. | **Open availability conflict.** | Clarify archival versus published scope with the responsible office and locate the historical methodological evidence. |
| C05 | “Public/private”, “government/non-government”, and activity groups were sometimes used loosely. | **Definitions must remain distinct.** | Clarify the supervisor's intended split; label any proxy by what it actually measures. |
| C06 | Real investment was used in exploration, but a consistent West10 chain-volume construction remains unclear. | **Open measurement issue.** | Audit price adjustment, aggregation, normalization, and any deflator assumptions in the code. |
| C07 | National datasets were described as solving the donor or sectoral problem. | **Coverage and harmonization unverified.** | Series-level non-missing coverage, sector scope, vintage, and territory audit. |
| C08 | Treatment markers and pre/post conventions differ; 2005 and 2008 both appear as endpoints. | **Final timing protocol open.** | Specify treatment, transition, anticipation, estimation and evaluation windows, plus sensitivity cases. |
| C09 | Exploration was sometimes characterized as clear evidence of fragility or an investment decline. | **Only exploratory sensitivity is documented.** | Reproduce each specification, verify outcomes and placebo denominators, then interpret results. |
| C10 | Industry and fiscal measures were proposed as substitutes for the requested split. | **Complementary options, not approved equivalent substitutes.** | Assess availability and comparability; agree the resulting scope with the supervisor. |
| C11 | Shared SCM weights were proposed to decompose the total effect. | **Conditional accounting proposal.** | Verify additive concepts and scaling, component fit, and the interpretation of the common counterfactual. |
| C12 | German investment by broad economic activity was discussed as a feasible heterogeneity analysis without a donor-side coverage audit. | **German-side availability verified; donor-side feasibility not established and currently inadequate for the intended 1970–2005 SCM.** | Search for a genuinely historical OECD/SNA93 activity source or redefine the donor pool, period, and estimand explicitly; do not present the WZ analysis as currently executable. |

## 9. Next steps proposed, not completed

1. Preserve and review the actual institutional correspondence, especially any forthcoming Baden-Württemberg reply, against the supervisor's requested split.
2. Audit the German workbook notes and the construction already used in the exploratory code. Establish the exact investment concept, geography, price basis, and revision for every segment.
3. Reproduce the reported 1991 overlap and check whether a comparable fixed-territory real-investment series can be constructed.
4. Build a country/year/variable coverage and definition inventory for the OECD data, separating GFCF, new assets, and any sectoral candidates.
5. Assess the direct sectoral route first; document precisely what is missing for a national-minus-East-and-Berlin construction. Investigate fiscal and activity-specific alternatives as separate research questions where needed.
6. Discuss feasible interpretations of the public/private request with the supervisor, using a concrete account of data coverage and limitations.
7. Select the main outcome and freeze a justified baseline specification; distinguish prior exploration from subsequent planned sensitivity analyses.
8. Reproduce the exploratory results from raw inputs, then perform the required diagnostics and a manageable set of methodological comparisons.

These steps are a research roadmap. They do not imply that downloads, data changes, correspondence, or new analyses have already been performed or separately authorized.

## 10. Reproducibility and future maintenance

**Current user requirements:**

- Do not manually overwrite raw data.
- Script downloads and data preparation where possible.
- Record R package versions with `renv`.
- Keep results fully reproducible from the raw inputs.
- Make data and definition changes traceable.

For historical files that require manual retrieval or extraction, retain the original source, publication details, and a reproducible extraction procedure or explicit extraction log. Record source URLs, retrieval dates, release/revision identifiers, sheet/table references, units, coverage, missing values, geographical definitions, and transformations. The existence of a complete pipeline or an initialized `renv` environment is **not confirmed** by this document.

For each future approved update:

1. Update the last-updated date and add a dated change-log entry.
2. State what changed, its source, and whether it is verified, user-reported, proposed, or unresolved.
3. Resolve or revise relevant conflict IDs with evidence; retain the historical explanation rather than silently replacing it.
4. Separate correspondence sent, replies received, datasets located, files obtained, metadata verified, and analyses actually executed.
5. Record final methodological choices and why they were made, especially when they supersede exploration.

The folder's `AGENTS.md` requires explicit approval for file changes. This document was created in response to the user's explicit request for this named file. Its role as a living record is not standing permission for later edits, raw-data changes, or modifications to `AGENTS.md`.

**Workflow update — 2026-09-03 (supersedes the preceding paragraph for routine context maintenance):** The user subsequently explicitly requested that Codex extend this document and maintain its change log at the end of every work session. Routine additions and the last-updated date update are now authorized without another approval request. Broader edits remain subject to their authorized scope. Existing content and historical entries must be preserved; deletion requires a specific follow-up question and explicit user confirmation. The preceding paragraph is retained as a record of the original policy.

**Workflow update — 2026-09-04 (supersedes the 2026-09-03 routine-maintenance authorization):** The user instructed Codex to obtain explicit approval before changing the project context in future sessions. The present finding was added only after the user expressly requested this update. No future context edit should be made without a new explicit approval.

## 11. Source record

The initial version is based on:

- The user's current German project outline and explicit request to document project evolution and the supervisor's public/private request (2026-09-03).
- [SCM Exploratory Analysis Trial](chatgpt-conversation://6a8177ea-fb5c-83eb-9531-560d83cab858): trial design, reported diagnostics, robustness discussions, IT.NRW reply, and subsequent outcome-definition questions.
- [SCM Methodenüberblick Relevanz](chatgpt-conversation://6a9724a9-7528-83eb-a6a6-535a7e02c7b2): generated methodological overview and proposed relevance of extensions.
- [9/11 und Risikoaufschläge](chatgpt-conversation://6a788efa-7b78-83eb-83bf-4e185eba43cd): relevant later discussion of German data, OECD codes, the explicit user report of supervisor feedback, sectoral-data searches, and fiscal alternatives.
- The existing local `AGENTS.md`, read on 2026-09-03, for project context and file-change rules. Its statement that no institutional responses had been recorded predates inclusion here of the IT.NRW reply and does not negate that reply.

Conversation statements and embedded assistant citations are research leads, not substitutes for source verification. This document does not claim to reproduce the entire history of every referenced conversation.

## Change log

| Date | Change | Basis |
|---|---|---|
| 2026-09-03 | Created initial English project context, including outcome evolution, supervisor feedback, data routes, reported exploration, unresolved conflicts, and reproducibility requirements. | User's explicit request, current outline, relevant conversation history, and existing folder instructions. No raw-data or empirical revalidation performed for this version. |
| 2026-09-03 | Reworked `AGENTS.md` into working instructions, with research context retained here. Added raw-data protection, preservation and deletion rules, explicit variable definitions, transformation checks, separate preparation and estimation, script validation, and session-end context maintenance. | Explicit user request; structure informed by the official OpenAI AGENTS.md guide. Documentation-only change: checked required instructions and context-path availability; no R or Python analysis scripts were changed or run. |

| 2026-09-03 | Assessed newly added 1974 and 2017 Fachserie 14 annual public-finance publications: verified regional fiscal investment tables, scope and reporting breaks; distinguished complementary fiscal outcomes from a public/private VGR split. | Read-only source extraction and visual checks of historical tables; no research data, scripts, results or SCM estimates changed. See dated session update below. |

| 2026-09-03 | Downloaded all 37 requested annual Fachserie 14/3/1 publications for 1974–2010, preferring Excel; recorded source manifest and reproducible downloader. | Explicit user request; 27 PDF and 10 XLS files, no missing years; sizes, hashes and file structures checked. No empirical analysis performed. |

| 2026-09-03 | Verified the 1978 summary investment table, repeated presentations, and hospital-estimation footnote; distinguished fiscal measure from the broad investment-support total. | User screenshot; PDF pages 19, 80–83 and regional table 2.1 headings on pages 92–95. Text extraction and visual inspection; no dataset extraction or estimation. |

| 2026-09-04 | Reviewed a draft status email to the supervisor and clarified how the newly acquired Fachserie 14 material should be represented. | Recommended reporting that no direct regional public/private VGR split has been found, while noting the newly identified Länder-level fiscal investment series as a possible but conceptually different supplementary route. Advised asking the supervisor to choose between proceeding with the aggregate SCM plus feasible heterogeneity analyses and first investing further time in the fiscal route. No outcome choice, empirical result, or data assessment was changed. |
| 2026-09-04 | Verified availability of investment by economic activity on the German and OECD sides and corrected the feasibility assessment for a WZ-based SCM. | Read-only inspection of the two VGRdL workbooks, the two local OECD CSV files, and the official OECD Table 8 API. German broad-activity new-assets series are present for 1970–2008 with a near-exact 1991 overlap; comparable donor coverage for 1970–2005 is incomplete, and only Denmark and the United States had complete queried A–F coverage. No data, code, estimates, or outcome decisions were changed. |
| 2026-09-05 | Recorded the results of a reproducibility, specification, and source-definition audit of the two exploratory investment trial scripts. | Read-only inspection of `rep_investment_trial.R`, `rep_real_investment_trial.R`, their stored outputs, and the relevant VGRdL workbook metadata and observations. The audit verified concept mismatches and stale outputs, identified a best-supported like-for-like new-assets splice, and documented unresolved aggregation, timing, donor, normalization, and international-comparability questions. No scripts, data, results, or outcome decisions were changed. |
| 2026-09-06 | Added and executed a concise Bundesbank/VGRdL GFCF construction trial with two alternative 1991 links. | Created `Investment Data/bundesbank_data_trial.R` and its dedicated trial outputs. The two links differ by 0.0337 percentage points and produce a maximum 1991–2005 path difference of 0.0406 index points. This is exploratory evidence, not adoption of a final outcome. |
| 2026-09-06 | Made the Bundesbank trial's PDF export robust to Windows file locking. | The user's R run completed the calculations and CSV exports but could not overwrite an open `method_comparison.pdf`. The script now renders to a temporary file and, if the standard PDF is locked, retains the new plot under a timestamped filename instead of aborting. |
| 2026-09-06 | Interpreted the successfully rerun Bundesbank/VGRdL link comparison. | The link choice is numerically immaterial, but this is an internal construction diagnostic rather than evidence that the hybrid is territorially comparable or performs well in SCM. The West10 new-assets link is the more geographically aligned candidate; the Bundesbank GFCF link remains a concept-matched sensitivity case. |
| 2026-09-06 | Loaded the referenced conversation “Datenreihe für Neue Anlagen” as context for future work. | The conversation discusses OECD GFCF as an imperfect proxy for German new assets and real net fixed assets as a possible long-run supplementary outcome. These are prior assistant assessments, not newly verified findings or adopted design decisions. |
| 2026-09-07 | Added a source-based comparison of four candidate outcome strategies: the Bundesbank/VGRdL GFCF hybrid, German new assets with an OECD GFCF donor proxy, Fachserie 14 fiscal investment, and fixed-asset stocks. | Local Bundesbank, VGRdL and Fachserie 14 sources and official OECD, Eurostat and IMF information were checked. The resulting ordering is a recommendation, not an adopted outcome decision. No data, analysis script or estimate was changed. See the dated session update below. |
| 2026-09-07 | Updated `README.md` to document the reorganized repository and intended reproducible workflow. | User-authorized documentation change. The README now distinguishes active pipeline directories, immutable raw data, external replication material, and the legacy archive. No research data, code, specifications, or findings changed. |
| 2026-09-07 | Updated `.gitignore` for the reorganized repository and excluded the top-level `Archive/` directory. | User-authorized configuration change. New rules cover raw binary data, derived datasets, generated outputs, and binary files in external replication packages while leaving acquisition metadata and source code trackable. |
| 2026-09-07 | Updated the reproducibility audit for the reorganized repository. | User-authorized documentation change. The audit remains under `docs/`, is explicitly labeled as historical, links to scripts under `Code/Archive/`, and identifies legacy output links as dependent on the local Git-ignored archive. |

## Session update — 2026-09-03: working instructions

- **User decision:** `AGENTS.md` now contains operational instructions rather than the research narrative. Research questions, outcomes, institutional correspondence, and open conflicts remain in this document.
- **User decision:** Extend the context and its change log at session end. Record new results, decisions, validation, open issues, and next steps while preserving previous entries. Corrections should be dated additions, not silent deletion of history.
- **Preservation rule:** Never modify files under `data/raw/`; preserve user changes. Commits, pushes, merges, and file deletion require explicit permission. Deleting existing content requires a specific question and explicit confirmation.
- **Path check:** The requested example path `docs/PROJECT_CONTEXT.md` does not currently exist. The instructions retain that preferred path but explicitly fall back to the existing root-level `project_context.md`. No context file was moved, renamed, or duplicated.
- **Validation scope:** Only documentation was changed. The instructions were checked against the user's requested requirements and the actual context-file location. No empirical findings, outcome choices, or conflict statuses C01–C11 changed in this session.
- **Next steps:** The research roadmap in Section 9 remains open. Apply the updated workflow in subsequent work sessions.

## Session update — 2026-09-03: assessment of new Fachserie 14 files

- **Scope and validation:** Read the project context, the 1974 PDF and the 2017 Excel file added by the user. Used bundled Python with pypdf/openpyxl for read-only extraction and pypdfium2 to render selected historical pages for visual verification; previews were saved only in the system temporary directory. No input, analysis script, or result in Investment Data was changed, and no SCM estimation was run. No external source search was performed.
- **Verified source:** `Investment Data/Destatis FS-14-3-1-1974.pdf` is Fachserie 14, Reihe 3.1, Rechnungsergebnisse des öffentlichen Gesamthaushalts, reporting year 1974, published February 1978. Table 2.1, printed pp. 92–95 (PDF pages 94–97), reports Sachinvestitionen (code 21), Baumaßnahmen (211), and other asset purchases (212 and subdivisions), in thousand DM. Länder columns distinguish state and municipal expenditure, with city-states and Berlin-West identifiable. This verifies a historical regional fiscal-investment observation; it does not verify a complete annual panel. Table 3 provides functional expenditure detail.
- **Verified source:** `Investment Data/Destatis FS-14-3-1-2017.xlsx` reports 2017, published 22 November 2022. Sheet `2.1.1`, row 34 (line number 31), reports Sachinvestitionen; rows 35–36 distinguish Länder and municipalities. Rows 37 and 40 report construction and asset purchases. The state columns permit selection of the ten old Länder excluding Berlin. Sheet `2.2` provides expenditure by function and Land. These regional tables cover Länder and municipalities, including their reported extra budgets; national federal and social-insurance expenditure is not thereby allocated to West Germany. The workbook is a reporting-year publication, not a 1970–2017 time series.
- **Verified comparability issues:** The 1974 methodological notes document reporting-circle expansion in 1974, missing/incomplete Zweckverband coverage in certain Länder, and omission of social-insurance capital expenditure from the reported statistics. The 2017 `Vorbemerkung` explains outsourcing from core budgets since the 1980s, inclusion of extra budgets under the Schalenkonzept, and non-comparability with the former series through 2011-alt. These are confirmed concerns relevant to C10 and the fiscal route in Section 5. Annual vintage-specific definitions across 1970–2005 remain unverified.
- **Assessment, not a new outcome decision:** The files strengthen the feasibility of a separate outcome measuring Länder and municipal fiscal Sachinvestitionen, or the narrower Baumaßnahmen category. They do not deliver the supervisor's full public/private GFCF split. Fiscal investment expenditure has different transaction and accounting boundaries from VGR GFCF/new assets, and the regional tables do not cover all government investment in West Germany. Subtracting this measure from total VGR investment would not yield a valid private-investment series. Transfers, loans and equity purchases must not be conflated with direct investment expenditure; the publications identify such items separately.
- **Proposed next steps:** Obtain annual issues around the reunification window first (e.g. 1988–1992), then investigate the full approximately 1970–2005 span. Track reporting-circle changes, fiscal concepts, geography, units and price adjustment before assembling a series. A complementary comparison with producing-industry new assets would compare different outcomes, not two exhaustive public/private components. Suitable donor outcomes remain unresolved for a causal SCM analysis. No new files were downloaded, panel constructed, proxy approved, or change to the primary outcome adopted.

## Session update — 2026-09-03: Fachserie 14/3/1 downloads, 1974–2010

- **User authorization and completed work:** The user explicitly requested downloading each annual issue for 1974–2010 from https://www.statistischebibliothek.de/mir/receive/DESerie_mods_00000135 into a new `Investment Data/Destatis Fachserie 14 3 1` folder, preferring Excel where available. Created that folder and retrieved all 37 annual publications: 27 PDFs for 1974–2000 and 10 original XLS workbooks for 2001–2010. No years were missing or downloads failed.
- **Provenance and reproducibility:** Added `download_archive.py` and `download_manifest.json` alongside the publications. The script follows the series index to each reporting-year issue record and selects XLSX, then XLS, otherwise PDF from the linked publication files. The manifest records issue/download URLs, original and local filenames, available publication alternatives, retrieval timestamps, byte counts and SHA-256 hashes. Original publication bytes were preserved; existing input files elsewhere were not modified.
- **Validation:** Executed the downloader using bundled Python (standard library; network access approved after sandbox denial). Verified exactly one saved publication for each year 1974–2010 and reconciled all saved sizes and SHA-256 hashes against the manifest. All 27 PDFs open with pypdf (7,419 pages total). Checked the 10 XLS files for OLE format signatures, sector-aligned lengths and Workbook/Book stream names; workbook cells were not fully parsed. Total publication size: 434,302,563 bytes.
- **Research implication and limit:** This establishes acquisition of the annual publication sequence, not a harmonized investment dataset. Fiscal definitions, regional coverage, reporting breaks, table mappings and comparability across years still require auditing. No values were extracted into a panel, no private-investment residual was constructed, and no SCM was estimated. The previously identified fiscal-versus-VGR distinction remains in force.

## Session update — 2026-09-03: 1978 Sachinvestitionen table interpretation

- **Verified:** In the 1978 FS 14/3/1 PDF, printed page 66 (PDF page 80), table 1.5.1 reports Sachinvestitionen zusammen of 50,129.8 million DM, comprising construction and purchases of immovable and movable assets. The larger 78,161.4 million DM Insgesamt also includes investment grants, loans and equity purchases. Neither figure is a fixed West10 VGR GFCF measure.
- **Repeated tables:** The lower blocks on the same page report percentage distributions. Table 1.5.2 on printed page 67 reports the broader investment/investment-support expenditure by function for 1978; tables 1.5.3 and 1.5.4 on printed pages 68–69 concern 1977. Regional table 2.1 begins on printed page 78 (PDF page 92), using thousand DM and regional/state/municipal columns. These presentations must not be summed as additional observations.
- **New comparability finding:** The full table 1.5.1 footnote includes estimates for otherwise unrecorded hospitals using commercial accounts. The preface, printed page 5 (PDF page 19), says hospitals and university clinics switching accounting systems had left the reporting circle and that supplementary figures were included in tables 1.1–1.5, 1.8 and 1.9. Coverage of these estimates in any selected regional series must be checked rather than assuming summary and main tables are interchangeable.
- **Assessment:** Sachinvestitionen remains a candidate fiscal outcome, conditional on geography, reporting coverage and price adjustment. No proxy or final outcome was adopted, and no research files were modified.

## Session update — 2026-09-04: economic-activity investment coverage

- **German-side finding, verified:** The historical and post-1991 VGRdL investment workbooks contain new fixed assets by the same three named broad activity groups. The historical tables cover 1970–1991 by western Land; the later tables cover 1991–2008 by Land and provide “old Länder excluding Berlin” directly. For agriculture, producing industries and services, the independently aggregated historical West10 values and later West10 values in 1991 differ by only EUR 0.001–0.002 million. This is evidence of numerical continuity at the join, not proof that every classification and revision issue is resolved.
- **OECD-side finding, verified for the current query:** Neither OECD file already stored in `Investment Data` supplies usable investment by economic activity. The separate OECD Table 8 dataset supplies GFCF by ISIC activity, but its 1970–2005 coverage is highly unbalanced across the 16 original donors. Only Denmark and the United States were complete for total activity and sections A–F throughout the period under the queried current-price national-currency specification. Most European donors begin in 1995, while several other donors have later starts, missing industries, or no corresponding observations.
- **Design implication:** A WZ-based heterogeneity exercise cannot presently be described as a ready extension of the baseline SCM. It would require a different historical donor source or explicit changes to the donor pool, pre-treatment period and estimand. Even then, German new assets and OECD GFCF, plus the respective activity classifications, must be reconciled rather than treated as identical.
- **Scope and preservation:** The checks were read-only and did not modify raw data, analysis scripts, or estimates. The only file changed after explicit user authorization was this context document. The user also reinstated the requirement that future context changes require explicit approval.

## Session update — 2026-09-05: audit of the exploratory investment trial scripts

- **Scope:** These are the results of a read-only reproducibility, specification, and source-definition audit of `Investment Data/rep_investment_trial.R` and `Investment Data/rep_real_investment_trial.R`. The audit inspected the active code, locally stored real-investment outputs, and the relevant sheets and metadata in `vgrdl_r3b1_bs2006.xlsx` and `vgrdl_r1b3_bs2010_0.xlsx`. Neither trial script was executed and no result was regenerated. A detailed audit record was added as `docs/reproducibility_audit.md` before the workbook source-definition checks were completed.
- **Verified outcome-definition finding:** Historical sheets `15.1` and `16.1` report new fixed assets. Later sheets `1.` and `5.` report full GFCF, while later sheets `2.1` and `6.1` report new fixed assets. The historical workbook explicitly states that its new-assets backcast excludes the balance of purchases and sales of used assets and is not comparable with post-1991 GFCF including that balance. Consequently, the active nominal splice `15.1` to `1.` and active price-adjusted splice `16.1` to `5.` mix different investment concepts and are not defensible as continuous GFCF series.
- **Verified nominal-overlap evidence:** For 1991, historical West10 new assets equal EUR 303,189.677 million when the ten Länder are summed and EUR 303,189.678 million when Berlin-West is subtracted from the published former-federal-territory total. Later sheet `2.1` reports EUR 303,189.682 million for old Länder excluding Berlin. The differences of EUR 0.004–0.005 million are consistent with rounding and support a like-for-like nominal new-assets splice. Later sheet `1.` instead reports West10 GFCF of EUR 297,083.909 million, EUR 6,105.773 million below later new assets; this is a concept difference, not a revision bridge that can be removed by rescaling.
- **Verified geography and aggregation evidence:** Historical nominal West10 can be constructed by summing the ten old Länder or subtracting Berlin-West; the two routes differ by at most EUR 0.002 million over 1970–1991. The later workbook directly reports old Länder excluding Berlin in column `T`, and its nominal West10 values equal the corresponding ten-Länder sums. Price-adjusted sheets contain annual growth rates and chain indices rather than additive monetary real levels. The later direct West10 chain index should therefore be used instead of summing state indices.
- **Numerical inference requiring methodological confirmation:** A fixed-1991-weight aggregation of all historical state indices, using 1991 nominal new-assets values from sheet `15.1`, reproduces the published sheet `16.1` former-federal-territory index to within 0.000000046 index points over 1970–1991. This strongly indicates the historical workbook's spatial aggregation rule and supports constructing a ten-Land historical new-assets index on the same basis. No explicit aggregation formula was found in the inspected workbook, so official methodological confirmation is still required. In the later workbook, fixed 1991 weights diverge gradually from the published West10 chain indices, reaching about 0.35 index points by 2008; the published aggregate should be used after 1991.
- **Verified stale-output finding:** The active real-investment script defines a 14-country donor pool excluding Italy and Switzerland and ends the post-period in 2003. Its stored output files contain all 16 benchmark donors, including Italy and Switzerland, and extend through 2008. They therefore come from an earlier code configuration and must not be attributed to the active script. No local `results_scm_trial` directory exists for the nominal investment-rate script, so its previously reported estimates remain unverified.
- **Other reproducibility findings:** Both scripts use a machine-specific external OneDrive input path, relative output paths, hard-coded workbook ranges and columns, mutable in-place specification assignments, generic overwrite-prone output names, and no run manifest or locked `renv` environment. The real script also plots the real-investment result once with the incorrect label `Investment rate (%)`. Data preparation, SCM estimation, placebo inference, and output generation are combined rather than separated into auditable stages.
- **Recommended candidate outcomes, not adopted decisions:** The best-supported nominal German series is West10 new assets from historical `15.1` joined to later `2.1`; it can also serve as the numerator of a supplementary investment rate using matching nominal GDP. The best available price-adjusted candidate is a constructed historical West10 new-assets index from `16.1` using concept-matched 1991 new-assets weights, joined to the direct later West10 new-assets index in `6.1`. The latter remains conditional on methodological confirmation of the historical aggregation. Full West10 GFCF from sheets `1.` and `5.` is internally coherent only from 1991 onward and cannot supply the intended 1970–1989 SCM pre-period from these workbooks.
- **Unresolved design questions:** Donor-country data currently measure GFCF rather than confirmed new assets, so German-side continuity does not establish international comparability. The treatment and anticipation protocol for 1989–1991, final post-treatment endpoint, donor eligibility and exclusion rules, normalization method, placebo construction and denominator, and historical chain-index aggregation must be frozen before new estimates are treated as thesis results. No final outcome, donor pool, timing protocol, normalization, or inference rule was adopted in this audit.

## Session update — 2026-09-06: Bundesbank/VGRdL GFCF construction trial

- **User-authorized implementation:** Created `Investment Data/bundesbank_data_trial.R`. The script constructs a real GFCF index (`1989 = 100`) from Bundesbank West-German real GFCF growth for 1970–1990, an explicit 1991 link, and the published VGRdL real GFCF growth rates for the old Laender excluding Berlin for 1992–2005. It implements separate functions for the Bundesbank 1991 GFCF link and the inferred West10 1991 new-assets link.
- **Verified trial diagnostics:** The Bundesbank link is 5.3% and the inferred West10 new-assets link is 5.2662699%, a difference of 0.0337301 percentage points. Their resulting hybrid paths differ by no more than 0.0406145 index points during 1991–2005. Over 1971–1990, Bundesbank GFCF growth and the VGRdL former-territory new-assets growth have correlation 0.9989546 and a mean absolute difference of 0.1779748 percentage points.
- **Outputs and validation:** Executed the script with R 4.4.3 and `readxl` 1.4.5 installed only in a temporary library. It produced `constructed_series.csv`, `method_summary.csv`, and `method_comparison.pdf` under `Investment Data/results_bundesbank_data_trial`. The R source parsed successfully, the output years and selected index values were checked, and the one-page three-panel PDF was rendered and visually inspected.
- **Interpretation and limitations:** The negligible numerical difference between the link variants supports further investigation but does not validate the hybrid as a final outcome. The pre-1991 Bundesbank territory includes West Berlin, whereas the post-1991 VGRdL aggregate excludes Berlin; the 1991 link is constructed rather than observed; and the result is an index, not an official continuous GFCF level series. No SCM was estimated and no final outcome decision was made.
- **Follow-up fix:** A user-side rerun showed that Windows could not open the fixed output path when `method_comparison.pdf` was already open in a viewer. The script now creates the plot under a temporary name first, copies it to the standard filename when possible, and otherwise uses a timestamped filename with a warning. The revised script ran successfully and the regenerated one-page PDF was rendered and visually checked.
- **Interpretation of the successful user rerun:** The 0.0337301-percentage-point link difference and maximum 0.0406145-index-point path difference show that the two link choices cannot materially drive later results. The 0.9989546 correlation and 0.1779748-percentage-point mean absolute difference indicate that former-territory GFCF and new-assets growth moved very similarly before reunification, but correlation does not establish equality of concepts or territories. Both hybrid variants retain the common pre-1991 inclusion of West Berlin, and no donor fit or SCM performance was tested. If the hybrid proceeds, the West10 new-assets link is the more geographically aligned primary bridge and the Bundesbank 1991 GFCF link is a useful sensitivity specification; this is a recommendation, not an adopted outcome decision.

## Session update — 2026-09-06: referenced “Datenreihe für Neue Anlagen” conversation

- **Scope:** Loaded the referenced ChatGPT conversation to establish continuity. No underlying OECD, Eurostat, VGRdL, or methodological source was independently rechecked in this session, and no data, scripts, or estimates were changed.
- **Prior assessment, unverified here:** The conversation treats OECD activity-level GFCF as the closest available long-run donor proxy for German new assets, while emphasizing that normalization can address stable level or scale differences but not a time-varying balance of transactions in used assets.
- **Prior proposal, not adopted:** Keep price-adjusted German new assets as the primary investment-flow outcome, use validation/backdating and German overlap diagnostics, and consider real net fixed assets as a secondary long-run stock outcome with real gross fixed assets or the net-to-gross ratio as robustness measures.
- **Open limitation:** The conversation reports weak historical OECD fixed-asset coverage for activity O, especially for a balanced 1970–2005 panel. This coverage claim and the exact country/year availability remain research leads requiring reproducible source verification before use in the thesis.

## Session update — 2026-09-07: comparison of candidate investment outcomes and donor data

- **Scope and status:** Four possible routes were assessed without changing data, scripts, estimates or outcome definitions: (1) the Bundesbank/VGRdL real-GFCF hybrid, (2) continuous German new assets with an OECD GFCF donor proxy, (3) Fachserie 14 fiscal investment as the main outcome, and (4) net or gross fixed-asset stocks. Local Bundesbank, VGRdL and Fachserie 14 sources and official OECD, Eurostat and IMF information were checked. The ordering below is a methodological recommendation, not an adopted design decision.
- **Bundesbank correction and assessment:** The Bundesbank long-series table does contain numerical real-GFCF growth observations for both 1990 (8.0%) and 1991 (5.3%). The problem is therefore not a missing value but a treatment-timed break in territory and accounting vintage: the source identifies 1970–1990 as ESA 1995 and 1991 onward as ESA 2010, with Germany from 1991 and West Germany before then. Pre-1991 West Germany includes West Berlin, whereas the later VGRdL segment used in the trial is the ten old Länder excluding Berlin. The two tested 1991 links differ by only 0.0337 percentage points and their resulting 1991–2005 index paths by at most 0.0406 points, so the link choice is numerically immaterial; this does not remove the conceptual and territorial break. The hybrid is therefore better suited to a central robustness analysis than as the sole primary outcome.
- **German new-assets route:** The best-supported continuous German investment-flow candidate remains price-adjusted West10 new fixed assets, using the historical VGRdL series and the post-1991 concept-matched series. The historical German tables provide the total and three broad activity groups, but not a separate public-administration activity equivalent to OECD activity O. OECD total-economy GFCF is the closer donor proxy for the German total than OECD Table 8A activity O. At total-economy level, domestic purchases and sales of used assets largely offset, which limits the expected difference between new assets and GFCF, but does not prove equivalence. Indexing or other pre-treatment normalization can handle stable scale and currency differences; it cannot correct a time-varying balance of used-asset transactions or other changing definition differences. Any causal interpretation and placebo inference must therefore state the imperfect outcome match and be supported by pre-treatment validation, alternative normalizations and backdating tests.
- **Fachserie 14 and comparable donor data:** Fachserie 14 `Sachinvestitionen` measures direct asset investment in public budgets, including construction and purchases of immovable and movable assets. It is narrower than total public-sector or general-government VGR investment and its coverage changes with extra budgets, hospitals and other reporting units. A comparable donor outcome would need consistently defined state/regional plus local-government capital spending, rather than general-government GFCF. Eurostat's government-sector accounts generally begin in 1995 and therefore do not supply the intended 1970–1989 donor pre-period. The OECD Fiscal Decentralisation Database has long series for aggregate subnational finances, but not a comparable 1970–2005 investment-by-economic-transaction panel; its function-by-level data start in 1995. Historical IMF GFS is the only serious long-run lead, but the transition from GFSM 1986 capital expenditure to later GFS concepts changes the treatment of fixed-asset acquisitions, asset sales and capital transfers, and coverage by government level would need a country-specific audit. Switching the main outcome to Fachserie 14 is consequently not an out-of-the-box solution. It is more defensible as a supplementary fiscal or mechanism outcome unless a harmonized donor panel can be established.
- **Capital-stock route and verified OECD Table 9A coverage:** Moving from annual investment to net fixed assets changes the estimand to accumulated productive capacity after depreciation; gross fixed assets retain retired assets until retirement and are a useful robustness concept. The German historical VGRdL workbooks contain total and broad-sector net and gross fixed-asset series, but an appropriate donor comparison for the German total is OECD total activity, not activity O. In the archived SNA93 OECD Table 9A specification, complete real 1970–2005 net-stock coverage exists only for Norway; no country has complete gross-stock coverage for the full period. If the start is moved to 1980, the balanced pool contains Norway, Austria, France and Finland for net stocks, and Austria, France and Finland for gross stocks. With only four net-stock donors, the smallest conventional one-sided rank-placebo p-value is 1/(4+1) = 0.20; with three gross-stock donors it is 0.25. The current SNA2008 Table 9A expands historical availability—for example, Australia, Canada and Denmark cover net stocks from 1970 and Canada and Denmark cover gross stocks—but introduces a vintage and methodology mismatch with the German Revision-2005/ESA-1995 backcast. Capital stocks are therefore feasible as a substantively different secondary outcome, with net stocks primary and gross stocks as robustness, but weak donor coverage limits conventional SCM inference.
- **Recommended ordering, not adopted:** (1) use continuous German West10 new assets as the primary flow outcome and total-economy OECD GFCF as the explicitly imperfect donor proxy; (2) use the Bundesbank/VGRdL GFCF hybrid as a central robustness analysis; (3) use net fixed assets as a secondary long-run outcome and gross fixed assets as its robustness measure; and (4) use Fachserie 14 as a supplementary fiscal or mechanism analysis rather than the main cross-country SCM outcome. OECD activity O should not be used to represent the German total in either the flow or stock analysis.
- **Open decisions and next checks:** The user has not yet adopted this ordering. Before estimation, the project still needs to freeze the OECD accounting vintage, donor pool, pre-treatment start, normalization rule and inference protocol; document the German new-assets construction; and decide with the supervisor whether a narrower fiscal analysis is worth the substantial extraction and harmonization effort. If a Fachserie 14 SCM remains under consideration, the next decisive task is a country-by-country IMF GFS coverage and definition audit rather than immediate digitization of the full German series.
- **Sources checked:** Bundesbank, *Lange Zeitreihen zur Wirtschaftsentwicklung in Deutschland*, table IV.6 and its territorial/methodological note; `Investment Data/vgrdl_r3b1_bs2006.xlsx`; `Investment Data/vgrdl_r1b3_bs2010_0.xlsx`; annual files under `Investment Data/Destatis Fachserie 14 3 1`; OECD archived `DF_SNA_TABLE9A_SNA93` and current `DSD_NAMAIN10@DF_TABLE9A`; Eurostat `gov_10a_main` metadata; OECD Fiscal Decentralisation Database documentation; and IMF GFS documentation and the IMF Fiscal Decentralization database description.

## Session update — 2026-09-07: repository README

- **Completed work:** Replaced the outdated README with a concise description of the reorganized repository, the intended workflow, core reproducibility principles, data sources, and current implementation status.
- **Clarifications recorded:** The README identifies `Main/`, `R/`, and `Code/` as distinct coordination, function, and execution layers; treats `Data/Raw/` as immutable; and distinguishes `External/` from the legacy `Archive/`.
- **Validation:** Checked the resulting Markdown text and directory references against the current top-level structure. The README uses plain Markdown without badges, colored HTML, or other color styling.
- **Scope:** Documentation only. No raw or derived data, analysis code, model output, research specification, or empirical finding was changed.

## Session update — 2026-09-07: Git ignore paths

- **Completed work:** Replaced obsolete `Investment Data/` ignore patterns with rules for `Data/Raw/`, `Data/Interim/`, `Data/Processed/`, `Output/`, and binary dataset files under `External/`. Added `/Archive/` so the entire top-level legacy archive is excluded from Git.
- **Preserved files:** Data-acquisition scripts and manifests under `Data/Raw/`, R source files under `Code/Archive/`, and source code and documentation under `External/` remain trackable.
- **Validation:** Used `git check-ignore --no-index` on representative paths and ran `git diff --check`. All tested paths matched the intended inclusion or exclusion behavior; the diff check reported no whitespace errors.
- **Scope:** No data, analysis code, output, research specification, or empirical finding was changed.

## Session update — 2026-09-07: archived-script audit paths

- **Completed work:** Kept `docs/reproducibility_audit.md` as tracked methodological documentation, added a prominent historical-audit notice, and updated references to the reorganized script and legacy-output locations.
- **Path treatment:** Script links now point to `Code/Archive/`. Links to stored exploratory results point to the local top-level `Archive/`, with an explicit warning that this directory is Git-ignored and therefore unavailable in ordinary remote clones.
- **Validation:** Checked that no obsolete relative links to scripts or legacy results under the former active `Investment Data/` path remain and that the referenced local files exist. No scripts were executed because the change was documentation-only.
- **Scope:** No data, analysis code, output, research specification, or empirical finding was changed.
