# Bachelor Thesis — German Reunification and Investment

This repository contains the data, code, documentation, and thesis materials for an analysis of the causal effect of German reunification on investment in West Germany using the Synthetic Control Method (SCM).

The project is being reorganized from exploratory analyses into a reproducible research pipeline. Some directories therefore currently serve as scaffolding for the final implementation.

## Research project

The main research question is:

> What causal effect did German reunification have on investment in West Germany?

The analysis builds on Abadie, Diamond, and Hainmueller (2015), replacing GDP with investment-related outcomes. The current research design, findings, decisions, and unresolved questions are documented in [`project_context.md`](project_context.md).

## Repository structure

```text
Bachelor_Thesis_Holzbeck/
├── Main/              Project configuration and pipeline entry point
├── R/                 Reusable R functions
├── Code/              Ordered analysis scripts
│   └── Archive/       Exploratory scripts not yet integrated
├── Data/
│   ├── Raw/           Immutable original source files
│   ├── Interim/       Intermediate derived data
│   └── Processed/     Validated, analysis-ready datasets
├── Output/
│   ├── Figures/       Generated figures
│   ├── Tables/        Generated tables
│   └── Models/        Model objects and associated metadata
├── Tests/             Automated data and code checks
├── docs/              Methodological and reproducibility documentation
├── Thesis/            Thesis text and bibliography
├── Literature/        Research literature and notes
├── External/          Third-party code and replication material
├── Archive/           Legacy workspace and historical outputs
├── project_context.md Living record of the research project
└── Bachelor_Thesis_Holzbeck.Rproj
```

`Main/` will coordinate the workflow through shared configuration and a central entry point. `R/` will define reusable functions, while numbered scripts in `Code/` will execute the successive stages of the analysis. `External/` preserves third-party material separately from the project's own code, and `Archive/` retains the pre-reorganization workspace for provenance rather than active use.

## Intended workflow

1. Acquire and register the original source data.
2. Import and validate each source.
3. Construct the fixed-territory West German series.
4. Harmonize German and donor-country investment measures.
5. Create and validate the processed SCM panel.
6. Estimate the main model and run inference and robustness analyses.
7. Generate documented figures, tables, and model outputs.

Data preparation and SCM estimation are kept separate. Estimation code should consume validated processed data rather than reconstructing or changing the outcome.

## Reproducibility principles

- Raw source files are immutable.
- Outcome definitions, units, price bases, geography, and transformations must be explicit.
- Identifiers, years, duplicates, missing values, and joins must be validated after each transformation.
- Analysis settings should be stored in named configurations.
- Generated results must be traceable to their inputs, code, and specification.
- Exploratory results remain archived and are not treated as final thesis findings.

The project is intended to use `renv` to record the R package environment once the active analytical pipeline has been established.

## Data sources

The project uses data from sources including OECD National Accounts, VGRdL, Destatis, and the Deutsche Bundesbank. Some raw data and publications may not be tracked in Git because of their size, format, or redistribution conditions. Source details, retrieval dates, revisions, coverage, and transformations should be recorded in the data-preparation workflow and project documentation.

## Current status

The repository structure has been established, but the final reproducible pipeline has not yet been implemented. Existing exploratory scripts are stored in `Code/Archive/`; the active pipeline directories will be populated as the research design and outcome specification are finalized.
