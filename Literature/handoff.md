# Literature collection handoff

Completed: 2 September 2026.

## Current status and deliverables

- `Literature cleaned/` contains exactly 19 distinct PDF copies, named with all author surnames, publication year, and full title.
- `outputs/01a0619d-f349-7941-bfef-71b83f07d348/Literature review.xlsx` is the completed Excel literature matrix.
- All 20 original PDFs remain in their original locations with their original names and contents. SHA-256 verification confirms that every original is unchanged and every cleaned copy is byte-identical to its source. Existing annotations and PDF metadata are preserved.

The workbook contains six sheets:

| Sheet | Contents |
|---|---|
| Read me | Scope, evidence conventions, limitations, and formula-based record counts |
| Studies | 19 paper-level records: research question, data overview, setting, methods, findings, key papers, evidence pages, and limitations |
| Data sources | 187 entries covering named providers, datasets, robustness inputs, contextual material, and explicit source-detail gaps |
| Findings | 45 findings with evidence type, page references, and interpretation caveats |
| Key papers | 64 curated intellectual links, with explanations and links to paper IDs when the cited paper is in this collection |
| File inventory | 20 original-file records mapped to 19 copies, with authors, publication information, page counts, file sizes, SHA-256 hashes, and naming decisions |

Every distinct paper appears in each of the four research sheets. Data-source counts refer to entries, not unique databases; some entries group related series or providers.

## Copying and naming decisions

The following originals are byte-identical and map to one cleaned copy:

- `1-s2.0-S0014292126001364-main.pdf`
- `Brigone et al 2026.pdf`

The correct author spelling is Brignone; the paper is Brignone, Gambetti and Ricci (2026), *Geopolitical risk shocks: When size matters*. Neither duplicate original was removed.

Publication details were taken from the documents rather than cryptic filenames. Corrections include Abadie and Gardeazabal's Basque Country paper to 2003, Abadie and Dermisi's Chicago paper to 2008 and the surname Dermisi, and Christiano, Motto and Rostagno's *Risk Shocks* to 2014. Francis's replication is the November 2025 I4R working paper, not a 2015 publication.

To make full titles valid Windows filenames, colons become ` -`, slashes become hyphens, question marks are omitted, and double quotes become single quotes. These changes affect copy filenames only. No PDF contents were edited, OCR-rewritten, compressed, or regenerated.

## Research and evidence decisions

The supplied PDFs were the main evidence. Page references use one-based PDF page numbers, including cover pages. Section and table references provide additional location information. A reference labeled “Supplement PDF” refers to the linked external appendix instead.

Public AEA supplementary material was consulted to fill source-table details omitted from the supplied articles:

- Caldara and Iacoviello: https://www.aeaweb.org/articles/materials/16319
- Federle and coauthors: https://www.aeaweb.org/articles/materials/24710
- Funke, Schularick and Trebesch: https://www.aeaweb.org/articles/materials/19861

Brodeur's supplement (https://www.aeaweb.org/articles/materials/9607) and the *Risk Shocks* supplement (https://www.aeaweb.org/articles/materials/2531) were also searched for provider details. Supplement URLs are attached to the relevant added entries. No supplementary PDFs were added to the cleaned collection.

Findings are attributed to the respective authors. Key papers are selected for their methodological, theoretical, data, or empirical contribution to the paper; this is a curated synthesis, not the complete reference list or a citation-count ranking. Original statistical models were not rerun.

## Remaining limitations

- Some articles identify variables without identifying their exact provider or series. These are explicitly recorded as source-detail gaps rather than filled by inference. Examples include extra robustness predictors in the 2010 synthetic-control paper, some country-specific series in *Geopolitical risk perceptions*, county population in Brodeur, and some exact series identifiers in *Risk Shocks*.
- The 2019 terrorism paper is a narrative review. Its major underlying collections and evidence sources are recorded, but the datasets of every study it cites were not individually reconstructed. Likewise, the complete historical-source bibliographies underlying war and populist-leader coding are not reproduced.
- P07 (Abadie, Diamond and Hainmueller, 2015) describes GDP as real; P14 (Francis, 2025) disputes the labeling and reports sensitivity to reference years and donor choices. The workbook distinguishes the original result from the replication critique. P08 reuses that German application. The dispute was not independently adjudicated, and the erratum discussed by Francis was not separately retrieved.
- Apparent source-table labeling inconsistencies are retained and flagged rather than silently corrected, including UMCSENT in P01 and a Haver series identifier in P10.
- The workbook is wide because it preserves useful explanatory detail. It includes table filters and wrapped text. The exporter did not preserve freeze panes, so the Read me explains how to enable them in Excel. Renamed PDF filenames are plain text in File inventory; open the matching file from `Literature cleaned`.

## Files created and validation

New files are the 19 copied PDFs, the Excel workbook, this handoff, and working materials under `tmp/literature_extract/`. That working directory contains the manifest, curated research records, preparation/build/verification scripts, and PDF/workbook previews. The output directory also contains an automatically generated workbook inspection report. Pre-existing original PDFs and the pre-existing extraction cache were not edited.

Validation checked all original and copy SHA-256 hashes, the exact cleaned-folder count, coverage of all 19 paper IDs in each research sheet, workbook ZIP integrity, expected sheet/record counts, and absence of spreadsheet error cells. Rendered previews of all six sheets were visually inspected. The final verification record is `tmp/literature_extract/verification.json`.

The workbook is the user-facing editable deliverable. Rerunning the builder would replace workbook edits with the curated research data, so preserve any later manual changes first. The working directory includes a junction to the bundled Node dependencies; do not recursively traverse it during cleanup.

## Potential next steps

1. Resolve explicitly flagged provider and series gaps from the authors' replication packages or data dictionaries.
2. If exhaustive historical-source provenance is required, expand the war and leader-coding bibliographies and code the individual studies discussed in the review article.
3. Develop a focused cross-paper synthesis by method, type of shock, geography, outcome, and identification strength.
4. Independently reproduce selected results, particularly the German reunification synthetic-control application and the later critique, before relying on those estimates for new empirical work.
