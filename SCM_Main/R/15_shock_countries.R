# Shock countries from the IMF systemic banking crises database.
#
# Source: Laeven and Valencia (2026), "Systemic Banking Crises: 1970-2025",
# data file SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx, sheet
# "Crisis Resolution and Outcomes" (read-only copy in Data/Raw/IMF).
#
# Step 1: keep the crises that reach the post-treatment period 1989-2002.
#         At the start of the period the crisis END decides: the crisis must
#         end in 1988 (the last pre-treatment year; first treated year 1989) or
#         later. At its end the crisis START decides: it must begin in 2002 or
#         earlier. A crisis without an end year counts as ongoing.
# Step 2: keep those with an output loss above 10 percent. Output loss is the
#         source's definition (footnote 1/): the cumulative gap between actual
#         and HP-trend real GDP over [T, T+3], in percent of trend GDP, with T
#         the crisis start year.
# The countries passing both steps form `shock_countries`.
#
# Why only the post-treatment period: ADH (2015) recommend excluding donors
# with large idiosyncratic shocks "during the study period". Every exclusion
# they and ADH (2010) actually make concerns shocks after the intervention
# (ADH 2015 fn. 14: CAN, FIN, SWE, IRL in the 1990s; ADH 2010: programmes
# "in the 1989-2000 period"). A donor's post-treatment path must stand in
# for the treated unit's counterfactual; a pre-treatment shock shows up in
# the pre-treatment fit instead. See project_context.md.
#
# Caveat: the source truncates crisis durations at 5 years (marker 5/), so a
# truncated end year is a lower bound. Truncated crises ending in 1985-1988
# (checked 2026-09-25): Chile 1981-85, Ecuador 1982-86, Mexico 1981-85,
# Uruguay 1981-85. None is an ADH-16 or STAN-8 donor. The flag
# `end_truncated_5y` keeps truncation visible in the output.
#
# Run from the repository root or from SCM_Main:
#   Rscript SCM_Main/R/15_shock_countries.R
# The script reads only the raw workbook and writes to Data/Prepared.

options(stringsAsFactors = FALSE)

locate_scm_main <- function() {
  args_file <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  candidates <- character()
  if (length(args_file) == 1L) {
    script_dir <- dirname(normalizePath(sub("^--file=", "", args_file), winslash = "/"))
    candidates <- c(dirname(script_dir), script_dir)
  }
  here <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  candidates <- c(candidates, here, file.path(here, "SCM_Main"))
  for (candidate in candidates) {
    if (basename(candidate) == "SCM_Main" && dir.exists(candidate)) {
      return(normalizePath(candidate, winslash = "/"))
    }
  }
  stop("Could not locate the SCM_Main folder.", call. = FALSE)
}

# The ADH-16 donor pool, with the country names used in the IMF workbook.
adh16_donors <- c(
  Australia = "AUS", Austria = "AUT", Belgium = "BEL", Denmark = "DNK",
  France = "FRA", Greece = "GRC", Italy = "ITA", Japan = "JPN",
  Netherlands = "NLD", `New Zealand` = "NZL", Norway = "NOR", Portugal = "PRT",
  Spain = "ESP", Switzerland = "CHE", `United Kingdom` = "GBR", `United States` = "USA"
)
stan8_donors <- c("AUS", "AUT", "BEL", "ITA", "NLD", "NOR", "ESP", "USA")

#' Read the "Crisis Resolution and Outcomes" sheet into one row per crisis
#'
#' Footnote markers such as "5/" are removed from country names and end years
#' and kept as flags. The source's missing-value markers ("...", "…") become NA.
read_imf_crises <- function(path) {
  raw <- readxl::read_excel(
    path, sheet = "Crisis Resolution and Outcomes",
    col_names = FALSE, col_types = "text", .name_repair = "minimal"
  )
  raw <- as.data.frame(raw)
  header_row <- which(trimws(raw[[1]]) == "Country")
  stopifnot(length(header_row) == 1L)
  header <- trimws(gsub("[\r\n]+", " ", unlist(raw[header_row, ])))
  col_start <- which(header == "Start")
  col_end <- which(header == "End")
  col_loss <- grep("^Output loss", header)
  stopifnot(length(col_start) == 1L, length(col_end) == 1L, length(col_loss) == 1L)

  # Crisis rows end where the footnotes ("1/ Output losses ...") begin.
  footnote_row <- which(grepl("^1/", trimws(raw[[1]])))
  stopifnot(length(footnote_row) == 1L, footnote_row > header_row + 1L)
  body <- raw[(header_row + 1L):(footnote_row - 1L), , drop = FALSE]
  body <- body[!is.na(body[[1]]) & nzchar(trimws(body[[1]])), , drop = FALSE]

  marker <- "\\s*[0-9]+/\\s*$"
  is_missing <- function(x) is.na(x) | trimws(x) %in% c("...", "…", "")
  country_raw <- trimws(body[[1]])
  end_raw <- trimws(body[[col_end]])
  loss_raw <- trimws(body[[col_loss]])

  crises <- data.frame(
    country = trimws(sub(marker, "", country_raw)),
    start = suppressWarnings(as.integer(trimws(body[[col_start]]))),
    end = suppressWarnings(as.integer(sub(marker, "", end_raw))),
    output_loss_percent = ifelse(is_missing(loss_raw), NA_real_,
                                 suppressWarnings(as.numeric(loss_raw))),
    borderline_case = grepl("6/\\s*$", country_raw),
    end_truncated_5y = grepl("5/\\s*$", end_raw)
  )

  # Every start year must parse, and every non-missing loss must be numeric.
  stopifnot(!anyNA(crises$start), all(crises$start >= 1970L & crises$start <= 2030L))
  stopifnot(identical(is.na(crises$output_loss_percent), is_missing(loss_raw)))
  stopifnot(!anyDuplicated(crises[, c("country", "start")]))
  crises
}

#' Build the shock-country list
#'
#' @param min_end Earliest crisis end year that qualifies (1988, the last
#'   pre-treatment year with the first treated year 1989).
#' @param post_end Last year of the post-treatment series; the latest crisis
#'   start year that qualifies.
#' @param loss_threshold Output-loss threshold in percent; crises strictly
#'   above it qualify.
#' @param subdir Folder below Data/Prepared for the output (since 2026-11-04:
#'   the treated vintage's folder, e.g. "vintage_rev2005"; none by default).
#'   With a folder, `shock_window.csv` records the window, which 01_
#'   `shock_donors()` checks against the run's post-period.
build_shock_countries <- function(min_end = 1988L, post_end = 2002L,
                                  loss_threshold = 10, subdir = character()) {
  root <- locate_scm_main()
  source_file <- file.path(root, "Data", "Raw", "IMF",
                           "SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx")
  if (!file.exists(source_file)) stop("Missing raw input: ", source_file, call. = FALSE)
  crises <- read_imf_crises(source_file)

  # Step 1: crises overlapping the post-treatment period. The end year decides
  # at the start of the period, the start year at its end; no end = ongoing.
  ends_in_post <- is.na(crises$end) | crises$end >= min_end
  starts_by_post_end <- crises$start <= post_end
  in_window <- crises[ends_in_post & starts_by_post_end, , drop = FALSE]
  stopifnot(all(is.na(in_window$end) | in_window$end >= in_window$start))
  in_window <- in_window[order(in_window$country, in_window$start), , drop = FALSE]

  # Step 2: output loss above the threshold. A missing loss does not qualify.
  in_window$loss_above_threshold <- !is.na(in_window$output_loss_percent) &
    in_window$output_loss_percent > loss_threshold
  in_window$iso3_adh16 <- unname(adh16_donors[in_window$country])
  in_window$adh16_donor <- !is.na(in_window$iso3_adh16)
  in_window$stan8_donor <- in_window$iso3_adh16 %in% stan8_donors

  qualifying <- in_window[in_window$loss_above_threshold, , drop = FALSE]
  shock_countries <- sort(unique(qualifying$country))
  stopifnot(length(shock_countries) > 0L, !anyNA(shock_countries))

  shock_table <- data.frame(
    country = shock_countries,
    iso3_adh16 = unname(adh16_donors[shock_countries]),
    crisis_starts = vapply(shock_countries, function(cn) {
      paste(qualifying$start[qualifying$country == cn], collapse = ";")
    }, character(1)),
    max_output_loss_percent = vapply(shock_countries, function(cn) {
      max(qualifying$output_loss_percent[qualifying$country == cn])
    }, numeric(1)),
    row.names = NULL
  )
  shock_table$adh16_donor <- !is.na(shock_table$iso3_adh16)
  shock_table$stan8_donor <- shock_table$iso3_adh16 %in% stan8_donors

  prepared <- do.call(file.path, as.list(c(root, "Data", "Prepared", subdir)))
  dir.create(prepared, recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(in_window, file.path(prepared, "imf_crises_in_window.csv"),
                   row.names = FALSE, na = "")
  utils::write.csv(shock_table, file.path(prepared, "shock_countries.csv"),
                   row.names = FALSE, na = "")
  if (length(subdir)) {
    utils::write.csv(data.frame(min_end = min_end, post_end = post_end, loss_threshold = loss_threshold),
                     file.path(prepared, "shock_window.csv"), row.names = FALSE)
  }

  message(sprintf(
    "Crises ending %d or later and starting by %d: %d (output loss missing: %d); above %g%%: %d crises in %d countries.",
    min_end, post_end, nrow(in_window), sum(is.na(in_window$output_loss_percent)),
    loss_threshold, nrow(qualifying), length(shock_countries)
  ))
  message("Shock countries in the ADH-16 pool: ",
          paste(shock_table$iso3_adh16[shock_table$adh16_donor], collapse = ", "))

  invisible(list(shock_countries = shock_countries, shock_table = shock_table,
                 crises_in_window = in_window))
}

if (sys.nframe() == 0L) {
  # Treated vintage (since 2026-11-04; 01_ `treated_vintage`): the default run
  # keeps its list in Data/Prepared/; another vintage applies the rule over its
  # own post-period and writes to its own folder, both taken from 01_.
  if (identical(Sys.getenv("SCM_TREATED_VINTAGE", unset = "stala"), "stala")) {
    result <- build_shock_countries()
  } else {
    source(file.path(locate_scm_main(), "R", "00_setup.R"))
    source(file.path(scm_root, "R", "01_specifications.R"))
    result <- build_shock_countries(min_end = first_treated_year - 1L, post_end = post_end_year,
                                    subdir = prepared_root())
  }
  shock_countries <- result$shock_countries
}
