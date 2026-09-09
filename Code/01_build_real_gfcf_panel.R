# Build the documented real-GFCF country-year panel used as an input to SCM.
#
# This execution script coordinates loaders, preparation, and merging. It does
# not estimate a synthetic control. Derived files are written only below
# Data/Interim; all source files under Data/Raw and External remain untouched.

script_file_argument <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
if (length(script_file_argument) == 1L) {
  script_path <- sub("^--file=", "", script_file_argument)
  script_directory <- dirname(normalizePath(script_path, winslash = "/", mustWork = TRUE))
  source(file.path(script_directory, "..", "R", "pipeline_utils.R"))
  project_root <- find_project_root(script_directory)
} else {
  # Interactive execution assumes the R project root is the working directory.
  source(file.path("R", "pipeline_utils.R"))
  project_root <- find_project_root()
}

source(file.path(project_root, "R", "load_raw_data.R"))
source(file.path(project_root, "R", "load_external_data.R"))
source(file.path(project_root, "R", "prepare_real_gfcf_data.R"))
source(file.path(project_root, "R", "merge_scm_data.R"))

# Primary specification approved for preparation:
# - treated outcome: total real GFCF (not Neue Anlagen);
# - 1970-1991: former federal territory including West Berlin (Destatis);
# - 1992-2008: West10 excluding Berlin (VGRdL growth, linked in 1991);
# - donors: OECD P51/V for the original 16-country donor pool;
# - scale: each unit's 1970-1988 arithmetic mean equals 100.
#
# The default normalization deliberately excludes 1989. It therefore does not
# mechanically force Germany and donors to have the same treatment-adjacent
# value. It also does not turn the series into constant-PPP monetary levels.
build <- build_real_gfcf_scm_panel(
  project_root = project_root,
  donor_codes = default_scm_donor_codes(),
  years = 1970:2008,
  normalization_years = 1970:1988
)

output_directory <- file.path(project_root, "Data", "Interim")
dir.create(output_directory, recursive = TRUE, showWarnings = FALSE)

# The RDS retains types and all diagnostics in one object. CSV exports make the
# panel, coverage, assumptions, and join checks easy to inspect independently.
saveRDS(build, file.path(output_directory, "scm_real_gfcf_build.rds"))
utils::write.csv(
  build$panel,
  file.path(output_directory, "scm_real_gfcf_panel.csv"),
  row.names = FALSE,
  na = ""
)
utils::write.csv(
  build$coverage,
  file.path(output_directory, "scm_real_gfcf_coverage.csv"),
  row.names = FALSE,
  na = ""
)
utils::write.csv(
  build$merge_report,
  file.path(output_directory, "scm_real_gfcf_merge_report.csv"),
  row.names = FALSE,
  na = ""
)
utils::write.csv(
  build$source_metadata,
  file.path(output_directory, "scm_real_gfcf_source_metadata.csv"),
  row.names = FALSE,
  na = ""
)
utils::write.csv(
  build$config,
  file.path(output_directory, "scm_real_gfcf_config.csv"),
  row.names = FALSE,
  na = ""
)

message(
  "Built ", nrow(build$panel), " rows for ",
  length(unique(build$panel$unit_code)), " units and ",
  length(unique(build$panel$year)), " years."
)
message("Derived files written to: ", normalizePath(output_directory, winslash = "/"))
