# Estimate the provisional real-GFCF synthetic-control baseline.
#
# Input:  Data/Interim/scm_real_gfcf_build.rds
# Output: Model object, audit tables, and figures below Output/.
#
# The prepared outcome is consumed without reconstruction. Estimation follows
# the two-stage V/W workflow in the Abadie et al. (2015) replication code, using
# the project's prepared real-GFCF outcome and merged replication covariates.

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

source(file.path(project_root, "R", "validate_scm.R"))
source(file.path(project_root, "R", "estimate_scm.R"))
source(file.path(project_root, "R", "plot_scm.R"))

if (!requireNamespace("Synth", quietly = TRUE)) {
  stop(
    "Package `Synth` is unavailable. Restore the existing renv environment; do not install silently.",
    call. = FALSE
  )
}

input_path <- file.path(project_root, "Data", "Interim", "scm_real_gfcf_build.rds")
if (!file.exists(input_path)) {
  stop(
    "Prepared SCM build not found: ", input_path,
    ". Run Code/01_build_real_gfcf_panel.R first.",
    call. = FALSE
  )
}
build <- readRDS(input_path)
required_components <- c("panel", "coverage", "merge_report", "source_metadata", "config")
missing_components <- setdiff(required_components, names(build))
if (length(missing_components) > 0L) {
  stop(
    "Prepared SCM build is missing component(s): ",
    paste(missing_components, collapse = ", "),
    call. = FALSE
  )
}

panel <- build$panel
spec <- default_baseline_scm_spec()

# Estimate every model before writing files so a failed model cannot be mistaken
# for a completed baseline run with only partial outputs.
message("Estimating the West German baseline SCM ...")
analysis <- run_baseline_scm_analysis(
  panel = panel,
  spec = spec
)
baseline <- analysis$baseline
placebos <- analysis$placebos
leave_one_out <- analysis$leave_one_out

# Final object-level assertions before any output is written.
if (nrow(baseline$path) != length(spec$plot_years) ||
    !identical(baseline$path$year, as.integer(spec$plot_years))) {
  stop("Baseline path failed the year-range check.", call. = FALSE)
}
if (abs(sum(baseline$weights$weight) - 1) > 1e-5 ||
    any(baseline$weights$weight < -1e-7)) {
  stop("Baseline donor weights failed the simplex check.", call. = FALSE)
}
if (nrow(placebos$summary) != length(unique(panel$unit_code)) ||
    nrow(placebos$gaps) != length(spec$plot_years)) {
  stop("Placebo outputs failed the unit/year dimension checks.", call. = FALSE)
}
if (nrow(leave_one_out$summary) !=
    sum(baseline$weights$weight > spec$positive_weight_tolerance)) {
  stop("Leave-one-out models do not match the positive-weight donor count.", call. = FALSE)
}

model_directory <- file.path(project_root, "Output", "Models")
table_directory <- file.path(project_root, "Output", "Tables")
figure_directory <- file.path(project_root, "Output", "Figures")
dir.create(model_directory, recursive = TRUE, showWarnings = FALSE)
dir.create(table_directory, recursive = TRUE, showWarnings = FALSE)
dir.create(figure_directory, recursive = TRUE, showWarnings = FALSE)

config <- baseline_scm_config_table(spec)
german_assumption <- unique(stats::na.omit(
  panel$territory_assumption[panel$unit_code == spec$treated_unit_code]
))
config <- rbind(
  config,
  data.frame(
    setting = c(
      "input_build",
      "input_units",
      "input_years",
      "donor_pool",
      "replication_workflow",
      "territorial_limitation",
      "R_version",
      "Synth_version"
    ),
    value = c(
      "Data/Interim/scm_real_gfcf_build.rds",
      as.character(length(unique(panel$unit_code))),
      .format_year_set(panel$year),
      paste(baseline$donor_unit_codes, collapse = ","),
      paste(
        "Two-stage training/main Synth workflow with training-model V weights",
        "supplied to the main model, following Abadie et al. (2015)"
      ),
      paste(german_assumption, collapse = " "),
      paste(R.version$major, R.version$minor, sep = "."),
      as.character(utils::packageVersion("Synth"))
    ),
    stringsAsFactors = FALSE
  )
)

analysis_object <- list(
  specification = spec,
  configuration = config,
  input_build_config = build$config,
  input_source_metadata = build$source_metadata,
  baseline = baseline,
  placebos = placebos,
  leave_one_out = leave_one_out,
  session_info = utils::sessionInfo()
)
class(analysis_object) <- c("scm_baseline_analysis", "list")

saveRDS(
  analysis_object,
  file.path(model_directory, "scm_baseline_analysis.rds")
)

write_csv <- function(data, filename) {
  utils::write.csv(
    data,
    file.path(table_directory, filename),
    row.names = FALSE,
    na = ""
  )
}

write_csv(config, "scm_baseline_config.csv")
write_csv(baseline$weights, "scm_baseline_weights.csv")
write_csv(baseline$predictor_balance, "scm_baseline_predictor_balance.csv")
write_csv(baseline$path, "scm_baseline_path.csv")
write_csv(baseline$performance, "scm_baseline_performance.csv")
write_csv(placebos$summary, "scm_baseline_placebo_rmspe.csv")
write_csv(placebos$p_values, "scm_baseline_placebo_p_values.csv")
write_csv(placebos$gaps, "scm_baseline_placebo_gaps.csv")
write_csv(leave_one_out$summary, "scm_baseline_leave_one_out.csv")
write_csv(leave_one_out$paths, "scm_baseline_leave_one_out_paths.csv")

plot_scm_outcome_overview(
  panel,
  file.path(figure_directory, "scm_baseline_outcome_overview.pdf"),
  spec
)
plot_german_gfcf_link_diagnostic(
  panel,
  file.path(figure_directory, "scm_baseline_german_link_diagnostic.pdf"),
  spec
)
plot_scm_baseline_path(
  baseline,
  file.path(figure_directory, "scm_baseline_path.pdf"),
  spec
)
plot_scm_baseline_gap(
  baseline,
  file.path(figure_directory, "scm_baseline_gap.pdf"),
  spec
)
plot_scm_placebo_gaps(
  placebos,
  file.path(figure_directory, "scm_baseline_placebo_gaps.pdf"),
  spec
)
plot_scm_rmspe_ratios(
  placebos,
  file.path(figure_directory, "scm_baseline_rmspe_ratios.pdf"),
  spec
)
plot_scm_leave_one_out(
  leave_one_out,
  file.path(figure_directory, "scm_baseline_leave_one_out.pdf"),
  spec
)

message(
  "Baseline complete. Pre-RMSPE = ",
  format(baseline$diagnostics$pre_rmspe, digits = 6),
  "; post/pre RMSPE ratio = ",
  format(baseline$diagnostics$post_pre_rmspe_ratio, digits = 6),
  "; unrestricted exact rank p-value = ",
  format(placebos$p_values$exact_rank_p_value[placebos$p_values$sample == "all_units"], digits = 6),
  "."
)
message("Outputs written below: ", normalizePath(file.path(project_root, "Output"), winslash = "/"))
