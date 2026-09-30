# Seam diagnosis: StaLa West10 new fixed assets against VGRdL Revision 2005
# (README §6, "Seam diagnosis"; §9, pitfall 10). Nominal values only; plus a
# StaLa-internal price-basis check of the real GFCF headline (`seam_price_check()`).
#
# The treated StaLa series joins two calculation statuses at 1990/1991 without
# an overlap year: a backcast of 1970-1990 (status 2001) and the BS2004 block of
# 1991-2002, both ESVG 1995 before Revision 2005. The StaLa growth rate 1990/91
# therefore mixes two vintages. VGRdL Revision 2005 has one vintage across the
# seam: `vgrdl_r3b1_bs2006.xlsx` holds 1970-1991 (so its 1990/91 growth lies
# inside one workbook) and `vgrdl_r1b3_bs2010_0.xlsx` continues from 1991; the
# two agree on the 1991 West10 level. The diagnosis asks whether the StaLa
# growth at the seam departs from the Revision-2005 growth by more than the two
# vintages differ in ordinary years.
#
# Series: new fixed assets (Neue Anlagen), West10 = the ten old Laender without
# Berlin, for the total economy (arm-2 total; proxy for the arm-1 GFCF outcome,
# since Revision 2005 publishes no full GFCF before 1991) and the three arm-2
# branches: agriculture, forestry and fishing; producing industry; services.
# Revision-2005 tables per series k = 1 (total), 2, 3, 4 (branches): r3b1 15.k
# (1970-1991) and r1b3 2.k (1991-2008).
#
# Price basis: current prices, million EUR, on both sides (user decision
# 2026-09-27: nominal only). Nominal values are additive, so West10 is the sum
# of the ten Laender (r3b1 15.k) or the published "alte Bundeslaender ohne
# Berlin" column (r1b3 2.k), and no index-formula difference enters the
# comparison. *(Superseded: until 2026-09-27 the script also compared StaLa
# 1995 prices with a self-chained Revision-2005 volume index.)*
#
# Classification (checked 2026-09-27): StaLa uses WZ 93, Revision 2005 WZ 2003.
# The WZ 93 -> WZ 2003 conversion key moves only a few small activities
# between the three broad branches (e.g. meter reading by utilities, computer
# assembly, ordnance clearance on building sites); see project_context.md.
#
# Seam statistics for interval t-1/t (g in percent):
#   level_shift_pct      = 100 * (growth_factor_ratio - 1), with
#   growth_factor_ratio  = (1 + g_StaLa) / (1 + g_VGRdL): the relative level
#                          shift of the StaLa series against Revision 2005 in
#                          that interval; it equals the change of the level
#                          ratio StaLa/VGRdL from t-1 to t.
#                          HEADLINE MEASURE (user preference 2026-09-26):
#                          defined for any sign of growth.
#   shift_1990_1992_pct  = level shift from 1990 to 1992 (product of the factor
#                          ratios of 1990/91 and 1991/92; same value in all
#                          rows of a series): separates a persistent break from a
#                          one-year blip in the StaLa 1991 value that reverts
#                          in 1991/92;
#   growth_diff_pp       = g_StaLa - g_VGRdL (almost equal to the level shift);
#   growth_rate_ratio    = g_StaLa / g_VGRdL (secondary, kept for reference;
#                          unstable when g_VGRdL is near zero, flagged below
#                          1 pp);
#   z_vs_ordinary        = (level shift - mean) / SD of the level shifts in the
#                          ordinary intervals (1970/71-1989/90, 1991/92-2001/02);
#   n_ordinary_as_large  = ordinary intervals at least as far from the ordinary
#                          mean as the interval (centred like z).
#
# Outputs (Output/diagnostics/seam/):
#   seam_series.csv       one row per series and year 1970-2002: levels, level
#                         ratio, indices (own 1970-1989 mean = 100), growth
#                         rates, level shift;
#   seam_summary.csv      one row per series and interval 1989/90, 1990/91
#                         (seam), 1991/92, with the ordinary-year benchmark;
#   seam_level_shift_1990_1991.csv  reporting table: one row per series with
#                         the 1990/91 growth rates and level shift;
#   Figures/seam_<series>.{pdf,png}  per series: index overlay 1970-2002, with
#                         the 1990/91 level shift in the subtitle (the level-
#                         shift bar panel was removed 2026-09-27, user request);
#   Figures/seam_overview.{pdf,png}  seam level shift of every series against
#                         its ordinary intervals;
#   seam_price_check.csv  price-basis check of the headline (review
#                         2026-09-30; `seam_price_check()`): StaLa GFCF and new
#                         assets 1970-2002, real and nominal, implicit
#                         deflators and their growth, and the GFCF/new-assets
#                         ratio. The comparison above is nominal new assets; the
#                         headline is real GFCF, so the deflators and the ratio
#                         show whether the steps between them break at the seam.
#
# Raw inputs are read only. Run from the repository root or from SCM_Main:
#   Rscript SCM_Main/R/14_seam_diagnosis.R

if (sys.nframe() == 0L && !exists("scm_root")) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(script), "00_setup.R"))
  for (f in c("01_specifications.R", "10_data_treated.R")) source_module(f)
}
if (!exists("build_stala_series") || !exists("normalize_index")) {
  stop("Source R/00_setup.R, 01_specifications.R and 10_data_treated.R before ",
       "R/14_seam_diagnosis.R.", call. = FALSE)
}

seam_years <- c(from = 1990L, to = 1991L)
seam_window <- 1970:2002
seam_index_window <- 1970:1989
# Below this |g_VGRdL| (pp) the ratio of growth rates is flagged as unstable.
ratio_min_growth_pp <- 1

# Series: `outcome` as in stala_outcome_catalog (10_data_treated.R); `table`
# is k in the VGRdL table numbers; `branch_text` identifies the sheet.
seam_outcomes <- data.frame(
  outcome = c("new_assets_total", "agriculture", "producing_industry", "services"),
  label = c("Total economy", "Agriculture, forestry and fishing", "Producing industry",
            "Services"),
  table = 1:4,
  branch_text = c("Insgesamt", "Land- und Forstwirtschaft", "Produzierendes Gewerbe",
                  "Dienstleistungsbereiche")
)

# Column positions of the ten old Laender without Berlin.
# Historical sheets (B:L): BW, BY, Berlin-West, HB, HH, HE, NI, NW, RP, SL, SH.
vgrdl_hist_west10 <- c(1, 2, 4:11)
# r1b3 sheets (B:Q): the 16 Laender alphabetically, as in read_stala_post().
vgrdl_post_west10 <- c(1, 2, 5, 6, 7, 9, 10, 11, 12, 15)

read_cells <- function(file, sheet, range) {
  as.data.frame(readxl::read_excel(file, sheet = sheet, range = range, col_names = FALSE,
                                   .name_repair = "unique_quiet"))
}

#' Check the title/unit block (columns A-B, rows 1-5) of a VGRdL sheet
#'
#' Continuation sheets ("Noch:") carry the table title in column B.
check_vgrdl_meta <- function(file, sheet, fragments) {
  meta <- paste(unlist(read_cells(file, sheet, "A1:B5")), collapse = " | ")
  missing <- fragments[!vapply(fragments, grepl, logical(1L), x = meta, fixed = TRUE)]
  if (length(missing)) {
    stop("VGRdL sheet ", sheet, " lacks the expected text: ",
         paste(missing, collapse = "; "), call. = FALSE)
  }
  invisible(TRUE)
}

#' Rows `rows` of a VGRdL historical (r3b1) sheet: 11 western Laender + former territory
#'
#' Returns a matrix with the years as row names; stops unless the header is the
#' historical layout and the years are exactly `years`.
read_vgrdl_historical_block <- function(sheet, rows, years) {
  file <- input_file("vgrdl_rev2005_r3b1")
  header <- unlist(read_cells(file, sheet, "A3:M3"))
  if (!identical(unname(normalize_historical_label(header)),
                 normalize_historical_label(expected_historical_labels))) {
    stop("Unexpected header layout in VGRdL r3b1 sheet ", sheet, call. = FALSE)
  }
  x <- read_cells(file, sheet, sprintf("A%d:M%d", min(rows), max(rows)))
  if (!identical(as.integer(x[[1L]]), as.integer(years))) {
    stop("VGRdL r3b1 sheet ", sheet, " rows ", min(rows), "-", max(rows),
         " are not the years ", format_year_set(years), call. = FALSE)
  }
  values <- numeric_matrix(x[2:13], paste0("VGRdL r3b1 sheet ", sheet))
  dimnames(values) <- list(years, c(sprintf("land_%02d", 1:11), "former_territory"))
  values
}

#' Rows `rows` of a VGRdL r1b3 sheet: 16 Laender, Germany, East/West aggregates
#'
#' Columns 1-16 are the Laender, 19 is "alte Bundeslaender ohne Berlin".
read_vgrdl_post_block <- function(sheet, rows, years) {
  file <- input_file("vgrdl_rev2005_r1b3")
  header <- unlist(read_cells(file, sheet, "A3:W3"))
  expected_fragments <- c(
    "Jahr", "Baden", "Bayern", "Berlin", "Branden", "Bremen", "Hamburg",
    "Hessen", "Mecklenburg", "Nieder", "Nordrhein", "Rheinland", "Saarland",
    "Sachsen", "Sachsen-Anhalt", "Schleswig", "Th", "Deutschland"
  )
  layout_ok <- length(header) == 23L && all(mapply(
    function(value, fragment) grepl(clean_label(fragment), clean_label(value), fixed = TRUE),
    header[1:18], expected_fragments
  )) && grepl("alte", header[20L]) && grepl("ohne Berlin", header[20L])
  if (!layout_ok) stop("Unexpected header layout in VGRdL r1b3 sheet ", sheet, call. = FALSE)
  x <- read_cells(file, sheet, sprintf("A%d:W%d", min(rows), max(rows)))
  if (!identical(as.integer(x[[1L]]), as.integer(years))) {
    stop("VGRdL r1b3 sheet ", sheet, " rows ", min(rows), "-", max(rows),
         " are not the years ", format_year_set(years), call. = FALSE)
  }
  values <- numeric_matrix(x[2:23], paste0("VGRdL r1b3 sheet ", sheet))
  dimnames(values) <- list(years, c(sprintf("land_%02d", 1:16), "germany",
                                    "west_incl_berlin", "west10", "east_incl_berlin",
                                    "east5", "germany_2"))
  values
}

#' One West10 nominal new-assets series under VGRdL Revision 2005, 1970-2002
#'
#' `table` is k of tables 15.k (r3b1) and 2.k (r1b3); `outcome` and
#' `branch_text` label and identify the series. Returns list(series, checks):
#' `series` has year and West10 in million EUR at current prices.
build_vgrdl_west10 <- function(table, outcome, branch_text) {
  r3b1 <- input_file("vgrdl_rev2005_r3b1")
  r1b3 <- input_file("vgrdl_rev2005_r1b3")
  sheet <- c(hist = paste0("15.", table), post = paste0("2.", table))
  check_vgrdl_meta(r3b1, sheet[["hist"]],
                   c("Neue Anlagen in jeweiligen Preisen", "Mill. Euro", branch_text))
  check_vgrdl_meta(r1b3, sheet[["post"]],
                   c("Neue Anlagen in jeweiligen Preisen", "Mill. Euro", branch_text))

  # 1970-1991 from r3b1: the Laender must add up to the former territory.
  hist <- read_vgrdl_historical_block(sheet[["hist"]], 6:27, 1970:1991)
  hist_check <- max(abs(rowSums(hist[, 1:11]) - hist[, "former_territory"]))
  if (hist_check >= source_rounding_tolerance) {
    stop("VGRdL r3b1 ", sheet[["hist"]], ": Laender do not add up to the former territory.",
         call. = FALSE)
  }

  # 1991-2008 from r1b3: the ten Laender must add up to the West10 column.
  post <- read_vgrdl_post_block(sheet[["post"]], 6:23, 1991:2008)
  post_check <- max(abs(rowSums(post[, vgrdl_post_west10]) - post[, "west10"]))
  if (post_check >= source_rounding_tolerance) {
    stop("VGRdL r1b3 ", sheet[["post"]], ": the ten Laender do not add up to the West10 column.",
         call. = FALSE)
  }

  # Overlap year 1991: both workbooks must give the same West10 level.
  overlap_1991 <- sum(hist["1991", vgrdl_hist_west10]) - post["1991", "west10"]
  if (abs(overlap_1991) >= source_rounding_tolerance) {
    stop("VGRdL West10 nominal 1991 (", outcome, ") differs between r3b1 and r1b3 by ",
         signif(overlap_1991, 4), " million EUR.", call. = FALSE)
  }

  # West10 series: r3b1 to 1991, r1b3 from 1992.
  years <- seam_window
  series <- data.frame(
    outcome = outcome,
    year = years,
    nominal_million_eur_current = unname(c(rowSums(hist[, vgrdl_hist_west10]),
                                           post[as.character(1992:max(years)), "west10"])),
    source_block = ifelse(years <= 1991L, "r3b1_bs2006 (1970-1991)", "r1b3_bs2010 (1991-2008)")
  )
  assert_unique_keys(series, "year", paste("VGRdL West10 series", outcome))
  if (!identical(series$year, years) || anyNA(series) ||
      any(series$nominal_million_eur_current <= 0)) {
    stop("VGRdL West10 series ", outcome, " incomplete or non-positive in ",
         format_year_set(years), call. = FALSE)
  }
  checks <- data.frame(outcome = outcome, hist_land_sum = hist_check, post_land_sum = post_check,
                       overlap_1991_million_eur = unname(overlap_1991))
  list(series = series, checks = checks)
}

#' StaLa West10 nominal new fixed assets for `outcomes` (10_data_treated.R)
build_stala_new_assets <- function(outcomes = seam_outcomes$outcome) {
  nominal <- build_stala_series("nominal")
  do.call(rbind, lapply(outcomes, function(o) {
    n <- nominal[nominal$outcome == o, ]
    n <- n[order(n$year), ]
    if (!identical(as.integer(n$year), seam_window)) {
      stop("StaLa series ", o, " does not cover ", format_year_set(seam_window), call. = FALSE)
    }
    data.frame(
      outcome = o,
      year = n$year,
      nominal_million_eur_current = n[[stala_value_column[["nominal"]]]],
      source_block = n$source_block
    )
  }))
}

growth_pct <- function(x) c(NA_real_, 100 * (x[-1L] / x[-length(x)] - 1))

#' Year-by-year comparison of one series
seam_comparison <- function(stala, vgrdl) {
  stopifnot(identical(stala$year, vgrdl$year), identical(stala$outcome, vgrdl$outcome))
  out <- data.frame(
    outcome = stala$outcome,
    year = stala$year,
    stala_nominal_million_eur = stala$nominal_million_eur_current,
    stala_block = stala$source_block,
    vgrdl_nominal_million_eur = vgrdl$nominal_million_eur_current,
    vgrdl_block = vgrdl$source_block
  )
  out$level_ratio_stala_vgrdl <- out$stala_nominal_million_eur / out$vgrdl_nominal_million_eur
  out$stala_index <- normalize_index(out$stala_nominal_million_eur, out$year, seam_index_window)
  out$vgrdl_index <- normalize_index(out$vgrdl_nominal_million_eur, out$year, seam_index_window)
  out$index_gap_points <- out$stala_index - out$vgrdl_index
  out$stala_growth_pct <- growth_pct(out$stala_nominal_million_eur)
  out$vgrdl_growth_pct <- growth_pct(out$vgrdl_nominal_million_eur)
  out$growth_factor_ratio <- (1 + out$stala_growth_pct / 100) / (1 + out$vgrdl_growth_pct / 100)
  out$level_shift_pct <- 100 * (out$growth_factor_ratio - 1)
  out$growth_diff_pp <- out$stala_growth_pct - out$vgrdl_growth_pct
  out$interval <- ifelse(out$year == seam_years[["to"]], "seam",
                         ifelse(out$year == min(out$year), NA_character_, "ordinary"))
  assert_unique_keys(out, "year", paste("Seam comparison", stala$outcome[1L]))
  out
}

#' Seam statistics per series for 1989/90, 1990/91 and 1991/92
seam_summary <- function(comparison) {
  out <- do.call(rbind, lapply(split(comparison, comparison$outcome), function(d) {
    is_ordinary <- d$interval %in% "ordinary"
    ordinary <- d$level_shift_pct[is_ordinary]
    stopifnot(sum(d$interval %in% "seam") == 1L, length(ordinary) == length(seam_window) - 2L)
    centre <- mean(ordinary)
    rows <- d[d$year %in% (seam_years[["to"]] + (-1:1)), ]
    post <- d$year >= seam_years[["from"]]
    data.frame(
      outcome = d$outcome[1L],
      interval = paste0(rows$year - 1L, "/", rows$year),
      is_seam = rows$interval == "seam",
      level_shift_pct = rows$level_shift_pct,
      growth_factor_ratio = rows$growth_factor_ratio,
      z_vs_ordinary = (rows$level_shift_pct - centre) / stats::sd(ordinary),
      n_ordinary_as_large = vapply(rows$level_shift_pct, function(v) {
        sum(abs(ordinary - centre) >= abs(v - centre))
      }, integer(1L)),
      n_ordinary = length(ordinary),
      shift_1990_1992_pct = 100 * (prod(d$growth_factor_ratio[d$year %in% (seam_years[["to"]] + 0:1)]) - 1),
      stala_growth_pct = rows$stala_growth_pct,
      vgrdl_growth_pct = rows$vgrdl_growth_pct,
      growth_diff_pp = rows$growth_diff_pp,
      growth_rate_ratio = rows$stala_growth_pct / rows$vgrdl_growth_pct,
      growth_rate_ratio_unstable = abs(rows$vgrdl_growth_pct) < ratio_min_growth_pp,
      ordinary_mean_shift_pct = centre,
      ordinary_sd_shift_pct = stats::sd(ordinary),
      ordinary_max_abs_shift_pct = max(abs(ordinary)),
      ordinary_mean_shift_pre_pct = mean(d$level_shift_pct[is_ordinary & d$year <= seam_years[["from"]]]),
      ordinary_mean_shift_post_pct = mean(d$level_shift_pct[is_ordinary & d$year > seam_years[["to"]]]),
      index_gap_2002_points = d$index_gap_points[d$year == max(d$year)],
      mean_index_gap_1990_2002_points = mean(d$index_gap_points[post]),
      rms_index_gap_1970_1989_points = sqrt(mean(d$index_gap_points[d$year %in% seam_index_window]^2))
    )
  }))
  out <- out[order(match(out$outcome, seam_outcomes$outcome), out$interval), ]
  rownames(out) <- NULL
  out
}

# ---------------------------------------------------------------------------
# Figures
# ---------------------------------------------------------------------------

seam_viz <- list(stala = "#2a78d6", vgrdl = "#eb6834", ink = "#1f1f1e",
                 ink_secondary = "#5f5e5a", grid = "#ecebe7", seam = "#f1efe8",
                 bar = "#b4b2a9", bar_seam = "#1f1f1e")

seam_par <- function(mar = c(3.2, 4.2, 3.6, 1)) {
  graphics::par(mar = mar, las = 1, cex.axis = 0.85, font.main = 1,
                col.axis = seam_viz$ink_secondary, fg = seam_viz$ink_secondary)
}

#' Figure for one series: index overlay 1970-2002, 1990/91 level shift in the subtitle
draw_seam_figure <- function(d, s, label) {
  s <- s[s$is_seam, ]
  seam_par()
  yl <- range(c(d$stala_index, d$vgrdl_index))
  yl[2] <- yl[2] + 0.25 * diff(yl)  # headroom for the legend
  graphics::plot(NA, xlim = range(d$year), ylim = yl, xlab = "",
                 ylab = "Index (1970-1989 mean = 100)", main = "", cex.lab = 0.85)
  graphics::rect(seam_years[["from"]], yl[1] - 1e3, seam_years[["to"]], yl[2] + 1e3,
                 col = seam_viz$seam, border = NA)
  graphics::abline(h = pretty(yl), col = seam_viz$grid)
  graphics::abline(h = 100, col = seam_viz$bar, lty = 3)
  graphics::lines(d$year, d$vgrdl_index, col = seam_viz$vgrdl, lwd = 2, lty = 2)
  graphics::lines(d$year, d$stala_index, col = seam_viz$stala, lwd = 2)
  graphics::box(bty = "l")
  graphics::mtext(paste0(label, ": West10 new fixed assets, nominal"), side = 3,
                  line = 2.1, adj = 0, cex = 0.85, col = seam_viz$ink)
  graphics::mtext(sprintf(paste0("current prices on both sides; shaded: seam 1990/91; ",
                                 "level shift 1990/91 StaLa vs VGRdL: %+.2f%%"),
                          s$level_shift_pct),
                  side = 3, line = 0.5, adj = 0, cex = 0.7, col = seam_viz$ink_secondary)
  graphics::legend("topleft", bty = "n", cex = 0.8, lwd = 2, lty = c(1, 2),
                   col = c(seam_viz$stala, seam_viz$vgrdl), text.col = seam_viz$ink,
                   legend = c("StaLa (backcast 2001 to 1990, BS2004 from 1991)",
                              "VGRdL Revision 2005 (one vintage across 1990/91)"))
}

#' Reporting table: the 1990/91 level shift per series (one row each)
seam_report_table <- function(summary) {
  s <- summary[summary$is_seam, ]
  data.frame(
    series = seam_outcomes$label[match(s$outcome, seam_outcomes$outcome)],
    outcome = s$outcome,
    price_basis = "nominal (current prices)",
    stala_growth_1990_1991_pct = s$stala_growth_pct,
    vgrdl_rev2005_growth_1990_1991_pct = s$vgrdl_growth_pct,
    level_shift_1990_1991_pct = s$level_shift_pct,
    growth_factor_ratio_1990_1991 = s$growth_factor_ratio
  )
}

#' Overview: seam level shift of every series against its ordinary intervals
draw_seam_overview <- function(comparison, summary) {
  outcomes <- seam_outcomes$outcome
  n <- length(outcomes)
  ypos <- rev(seq_len(n))
  shifts <- comparison$level_shift_pct[!is.na(comparison$level_shift_pct)]
  xl <- range(c(shifts, 0))
  seam_par(mar = c(4.2, 15, 4.2, 1))
  graphics::plot(NA, xlim = xl, ylim = c(0.5, n + 0.5), yaxt = "n", xlab = "", ylab = "",
                 main = "")
  graphics::abline(v = pretty(xl), col = seam_viz$grid)
  graphics::abline(v = 0, col = seam_viz$ink_secondary)
  for (i in seq_len(n)) {
    d <- comparison[comparison$outcome == outcomes[i], ]
    s <- summary[summary$outcome == outcomes[i] & summary$is_seam, ]
    band <- s$ordinary_mean_shift_pct + c(-2, 2) * s$ordinary_sd_shift_pct
    graphics::segments(band[1], ypos[i], band[2], ypos[i], col = seam_viz$bar, lwd = 6,
                       lend = 1)
    ordinary <- d$level_shift_pct[d$interval %in% "ordinary"]
    graphics::points(ordinary, rep(ypos[i], length(ordinary)), pch = "|",
                     col = seam_viz$ink_secondary, cex = 0.8)
    graphics::points(s$level_shift_pct, ypos[i], pch = 21, bg = seam_viz$bar_seam,
                     col = "white", cex = 1.6, lwd = 1.5)
  }
  graphics::axis(2, at = ypos, labels = seam_outcomes$label, tick = FALSE, cex.axis = 0.8,
                 col.axis = seam_viz$ink)
  graphics::box(bty = "l")
  graphics::mtext("Level shift StaLa vs VGRdL Revision 2005 (%), nominal", side = 1,
                  line = 2.6, cex = 0.8, col = seam_viz$ink)
  graphics::mtext("Seam 1990/91 against ordinary intervals, West10 new fixed assets",
                  side = 3, line = 2.4, adj = 0, cex = 0.9, col = seam_viz$ink)
  graphics::mtext(paste0("dot: 1990/91; ticks: ordinary intervals 1970/71-1989/90 and ",
                         "1991/92-2001/02; grey band: ordinary mean +/- 2 SD"),
                  side = 3, line = 0.8, adj = 0, cex = 0.7, col = seam_viz$ink_secondary)
}

save_seam_figure <- function(dir, name, draw, width = 11, height = 4.2) {
  png_file <- file.path(dir, "Figures", paste0(name, ".png"))
  pdf_file <- file.path(dir, "Figures", paste0(name, ".pdf"))
  for (f in c(png_file, pdf_file)) assert_writable_target(f)
  dir.create(dirname(png_file), recursive = TRUE, showWarnings = FALSE)
  grDevices::png(png_file, width = width, height = height, units = "in", res = 200)
  tryCatch(draw(), finally = grDevices::dev.off())
  grDevices::pdf(pdf_file, width = width, height = height)
  tryCatch(draw(), finally = grDevices::dev.off())
  invisible(c(png_file, pdf_file))
}

# ---------------------------------------------------------------------------
# Runner
# ---------------------------------------------------------------------------

#' Price-basis check of the headline across the seam (review 2026-09-30)
#'
#' The Revision-2005 comparison above is nominal and covers new assets; the
#' arm-1 headline is StaLa real GFCF (1995 prices). Two links are therefore
#' checked within StaLa, 1970-2002: (i) the implicit deflators (nominal / real
#' x 100) of GFCF and new assets, whose growth should show no break at 1990/91
#' (the real series is the nominal series deflated with StaLa's price index);
#' (ii) the ratio GFCF / new assets, real and nominal, whose change at 1990/91
#' shows whether GFCF moves with new assets across the seam. Both are StaLa
#' series, so this does not test StaLa against Revision 2005; it tests the
#' steps from the nominal new-assets check to the real GFCF headline.
seam_price_check <- function() {
  real <- build_stala_series("real")
  nominal <- build_stala_series("nominal")
  pick <- function(d, o, basis) {
    x <- d[d$outcome == o, ]
    x[order(x$year), c("year", stala_value_column[[basis]])]
  }
  g_r <- pick(real, "gfcf_total", "real")
  g_n <- pick(nominal, "gfcf_total", "nominal")
  a_r <- pick(real, "new_assets_total", "real")
  a_n <- pick(nominal, "new_assets_total", "nominal")
  if (!identical(g_r$year, g_n$year) || !identical(g_r$year, a_r$year) ||
      !identical(g_r$year, a_n$year)) {
    stop("Seam price check: StaLa series cover different years.", call. = FALSE)
  }
  out <- data.frame(
    year = g_r$year,
    gfcf_real_million_eur_1995 = g_r[[2L]],
    gfcf_nominal_million_eur = g_n[[2L]],
    new_assets_real_million_eur_1995 = a_r[[2L]],
    new_assets_nominal_million_eur = a_n[[2L]]
  )
  out$gfcf_deflator_1995_100 <- 100 * out$gfcf_nominal_million_eur / out$gfcf_real_million_eur_1995
  out$new_assets_deflator_1995_100 <- 100 * out$new_assets_nominal_million_eur /
    out$new_assets_real_million_eur_1995
  out$gfcf_deflator_growth_pct <- growth_pct(out$gfcf_deflator_1995_100)
  out$new_assets_deflator_growth_pct <- growth_pct(out$new_assets_deflator_1995_100)
  out$ratio_gfcf_new_assets_real <- out$gfcf_real_million_eur_1995 / out$new_assets_real_million_eur_1995
  out$ratio_gfcf_new_assets_nominal <- out$gfcf_nominal_million_eur / out$new_assets_nominal_million_eur
  out$ratio_real_change <- c(NA_real_, diff(out$ratio_gfcf_new_assets_real))
  # Interval t-1/t is stored on year t; 1991 is the seam, the other intervals
  # are the ordinary ones (as in seam_summary()).
  out$is_seam <- out$year == 1991L
  assert_unique_keys(out, "year", "Seam price check")
  out
}

#' Run the seam diagnosis for all series and write the outputs to Output/diagnostics/seam
run_seam_diagnosis <- function(outcomes = seam_outcomes) {
  assert_outputs_writable(file.path("Output", "diagnostics", "seam"))
  vgrdl <- lapply(seq_len(nrow(outcomes)), function(i) {
    build_vgrdl_west10(outcomes$table[i], outcomes$outcome[i], outcomes$branch_text[i])
  })
  vgrdl_series <- do.call(rbind, lapply(vgrdl, `[[`, "series"))
  checks <- do.call(rbind, lapply(vgrdl, `[[`, "checks"))
  rownames(vgrdl_series) <- rownames(checks) <- NULL

  # Revision 2005: the three branches add up to the total (as StaLa does).
  if (all(c("new_assets_total", "agriculture", "producing_industry", "services") %in%
          outcomes$outcome)) {
    pick <- function(o) vgrdl_series$nominal_million_eur_current[vgrdl_series$outcome == o]
    additivity <- max(abs(pick("new_assets_total") -
                            (pick("agriculture") + pick("producing_industry") + pick("services"))))
    if (additivity >= source_rounding_tolerance) {
      stop("VGRdL branches do not add up to the total (max. ", signif(additivity, 3),
           " million EUR).", call. = FALSE)
    }
  }

  stala <- build_stala_new_assets(outcomes$outcome)
  comparison <- do.call(rbind, lapply(outcomes$outcome, function(o) {
    seam_comparison(stala[stala$outcome == o, ], vgrdl_series[vgrdl_series$outcome == o, ])
  }))
  rownames(comparison) <- NULL
  assert_unique_keys(comparison, c("outcome", "year"), "Seam comparison")
  summary <- seam_summary(comparison)

  dir <- dirname(out_path("diagnostics", "seam", "seam_series.csv"))
  write_csv_file(comparison, file.path(dir, "seam_series.csv"))
  write_csv_file(summary, file.path(dir, "seam_summary.csv"))
  report <- seam_report_table(summary)
  write_csv_file(report, file.path(dir, "seam_level_shift_1990_1991.csv"))
  for (i in seq_len(nrow(outcomes))) {
    o <- outcomes$outcome[i]
    save_seam_figure(dir, paste0("seam_", o), function() {
      draw_seam_figure(comparison[comparison$outcome == o, ], summary[summary$outcome == o, ],
                       outcomes$label[i])
    }, width = 7.5, height = 4.8)
  }
  save_seam_figure(dir, "seam_overview", function() draw_seam_overview(comparison, summary),
                   width = 10, height = 4.2)
  price <- seam_price_check()
  write_csv_file(price, file.path(dir, "seam_price_check.csv"))

  message(sprintf("VGRdL checks: Land sums max. %.3g / %.3g, 1991 overlap max. |%.4f| million EUR.",
                  max(checks$hist_land_sum), max(checks$post_land_sum),
                  max(abs(checks$overlap_1991_million_eur))))
  s <- summary[summary$is_seam, ]
  for (i in seq_len(nrow(s))) {
    message(sprintf(paste0("%-18s 1990/91: level shift %+.2f%% (factor ratio %.4f; ",
                           "StaLa %+.2f%%, VGRdL %+.2f%%); z = %+.2f; %d of %d ordinary ",
                           "intervals as far from the mean; 1990 to 1992 %+.2f%%"),
                    s$outcome[i], s$level_shift_pct[i], s$growth_factor_ratio[i],
                    s$stala_growth_pct[i], s$vgrdl_growth_pct[i], s$z_vs_ordinary[i],
                    s$n_ordinary_as_large[i], s$n_ordinary[i], s$shift_1990_1992_pct[i]))
  }
  seam_row <- price[price$is_seam, ]
  ordinary <- price[!price$is_seam & !is.na(price$ratio_real_change), ]
  message(sprintf(paste0("Price check 1990/91: deflator growth GFCF %.2f%%, new assets %.2f%% ",
                         "(1989/90 %.2f / %.2f, 1991/92 %.2f / %.2f); real GFCF/new-assets ratio ",
                         "change %+.4f (ordinary intervals: max. |%.4f|)"),
                  seam_row$gfcf_deflator_growth_pct, seam_row$new_assets_deflator_growth_pct,
                  price$gfcf_deflator_growth_pct[price$year == 1990L],
                  price$new_assets_deflator_growth_pct[price$year == 1990L],
                  price$gfcf_deflator_growth_pct[price$year == 1992L],
                  price$new_assets_deflator_growth_pct[price$year == 1992L],
                  seam_row$ratio_real_change, max(abs(ordinary$ratio_real_change))))
  invisible(list(comparison = comparison, summary = summary, report = report, checks = checks,
                 price = price))
}

if (sys.nframe() == 0L) seam <- run_seam_diagnosis()
