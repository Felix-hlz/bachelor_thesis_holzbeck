# The Effect of German Reunification on Investment in Western Germany

### A Synthetic Control Analysis

Felix Holzbeck — BSc thesis in Economics, University of Bonn \
Supervised by Prof. Dr. Benjamin Born

The thesis is available as `Thesis/build/main.pdf`.

## Structure

```
SCM_Main/
├── run_all.R          # runs the whole analysis
├── run_headline.R     # full runs with placebo tests
├── run_robustness.R   # robustness table
├── R/                 # data preparation, estimators, inference, figures and tables
├── Data/
│   ├── Raw/           # raw data; not in the repository
│   ├── External/      # replication data of Abadie et al. (2015); not in the repository
│   └── Prepared/      # prepared panels used by the estimation
├── Output/            # all results
└── DOCUMENTATION.md   # how the code works

Thesis/                # PDF of the thesis
SOURCES.md             # data sources
renv.lock              # R and package versions
```

## Reproducing the results

Requires R 4.4.3. Run every command from the repository root.

On Windows, `Rscript` is usually not on the PATH. In PowerShell, add it for
the current window first (adjust the version in the path if needed; see
Troubleshooting if you have another R version):
```powershell
$env:Path += ";C:\Program Files\R\R-4.4.3\bin"
```

1. Clone or download the repository and install the packages:
   ```bash
   git clone https://github.com/Felix-hlz/bachelor_thesis_holzbeck.git
   cd bachelor_thesis_holzbeck
   Rscript -e "renv::restore(prompt = FALSE)"
   ```
2. Run the analysis from the prepared data in the repository:
   ```bash
   Rscript SCM_Main/run_all.R --from-prepared
   ```
3. Or run it from the raw data: copy the raw files to `SCM_Main/Data/Raw/`
   and `SCM_Main/Data/External/` (expected paths at the top of
   `SCM_Main/R/00_setup.R`), then run
   ```bash
   Rscript SCM_Main/run_all.R
   ```

`run_all.R` runs both data vintages (about 4-6 hours with 6 parallel workers);
add `rev2005` to run only the main analysis. It calls, in order:

- `R/16_`, `R/13_` - prepared panels from the raw data
- `R/35_` - estimator selection
- `run_headline.R`, `R/30_` - full runs and permutation tests
- `R/14_`, `R/41_`, `R/45_`, `run_robustness.R`, `R/48_` - diagnostics and robustness checks
- `R/40_` - thesis figures and tables

`R/16_` and the seam diagnostic `R/14_` run only for the earlier vintage.
`--from-prepared` skips the three steps that read the raw data (`R/16_`, `R/13_`
and `R/14_`); `R/40_` then draws the seam figure from the tracked
`SCM_Main/Output/diagnostics/seam/seam_series.csv`.

### Troubleshooting

- **`Rscript` is not recognised.** R is not on the PATH; add its `bin`
  folder as shown above.
- **Many packages fail to install or are built from source.** Check
  `Rscript --version`: the lockfile is for R 4.4.3, and other versions
  lack matching binary packages. Install R 4.4.3 from the
  [CRAN archive](https://cran.r-project.org/bin/windows/base/old/4.4.3/)
  (it can sit next to other versions) and rerun `renv::restore()`.
- **`there is no package called ...`.** `renv::restore()` did not finish;
  `renv::status()` lists what is missing.
- **The run stops at `R/16_`.** The raw data are not in the repository;
  download them (see Data) or use `--from-prepared`.
- **`LoadLibrary failure: An Application Control policy has blocked this
  file`.** Windows 11 Smart App Control or an organisation's
  application-control policy blocks the compiled code of R packages, and
  it allows no exceptions. The analysis then cannot run on that computer
  unless the policy is switched off (Smart App Control can only be turned
  back on by resetting Windows). Use another computer instead.
- **Fewer than 6 CPU cores or little memory.** Run
  `$env:SCM_WORKERS = 2` first (each worker needs about 0.3 GB).
- **macOS or Linux.** Only Windows was tested; on macOS or Linux, packages
  may be compiled from source.

## Data

Treated unit: West Germany (the ten old Länder without Berlin), real
investment from the VGRdL Revision 2005 (main analysis) and an earlier
vintage of the Statistisches Landesamt Baden-Württemberg (robustness check).
Donors: OECD SNA93 (16 countries, total investment) and OECD STAN (8
countries, investment by branch). Covariates: Abadie et al. (2015), OECD and
AMECO interest rates. CEPII TRADHIST trade flows identify the trade-exposed
donors that the spillover check excludes.

The raw data are not in the repository because of their size and licences;
`SOURCES.md` lists every source. They are available in this
[Dropbox folder](https://www.dropbox.com/scl/fo/jd2wqemp7nlph8h30vtso/AMPe9HQFcK4AoKFzursBdeQ?rlkey=8ai349n2nwhh2racdfsrdd8fu&st=vdiwd2e5&dl=0).
To rebuild the prepared panels from the raw data, download its `Raw` and
`External` folders into `SCM_Main/Data/` after cloning the project and follow step 3 above; unpack any ZIP files first. If you run
into problems, please reach out to s36fholz@uni-bonn.de.

## Output

All figures and tables of the thesis are saved to
`SCM_Main/Output/vintage_rev2005/thesis/` (main analysis) and
`SCM_Main/Output/thesis/` (earlier vintage).