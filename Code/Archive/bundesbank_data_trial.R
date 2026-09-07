##########################################################################
# Trial: real West German GFCF using Bundesbank and VGRdL growth rates
#
# 1970-1990: Bundesbank real GFCF growth, West Germany
# 1991 link: (a) Bundesbank GFCF or (b) West10 new-assets growth
# 1992-2005: VGRdL real GFCF growth, old Laender excluding Berlin
# Output is an index (1989 = 100), not an official level series.
# Caveat: the pre-1991 Bundesbank territory includes West Berlin, whereas
# the post-1991 VGRdL aggregate excludes Berlin.
##########################################################################

if (!requireNamespace("readxl", quietly = TRUE)) {
  stop("Package 'readxl' is required. Install it before running this trial.")
}

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
script_dir <- if (length(script_arg)) {
  dirname(normalizePath(sub("^--file=", "", script_arg[1])))
} else {
  getwd()
}
data_dir <- if (file.exists(file.path(script_dir, "vgrdl_r1b3_bs2010_0.xlsx"))) {
  script_dir
} else {
  file.path(getwd(), "Investment Data")
}

pre_file <- file.path(data_dir, "vgrdl_r3b1_bs2006.xlsx")
post_file <- file.path(data_dir, "vgrdl_r1b3_bs2010_0.xlsx")
results_dir <- file.path(data_dir, "results_bundesbank_data_trial")
if (!all(file.exists(pre_file, post_file))) stop("Required VGRdL files not found.")
dir.create(results_dir, showWarnings = FALSE)

# Manually transcribed from Bundesbank, Lange Zeitreihen, IV.6, page 25.
bb <- data.frame(
  year = 1971:1991,
  growth = c(6.0, 2.7, 0.5, -8.6, -4.5, 3.5, 4.5, 4.8, 6.2,
             2.3, -4.7, -4.6, 3.0, 0.1, 0.7, 3.2, 2.1, 5.0, 7.2,
             8.0, 5.3)
)

read_numeric <- function(path, sheet, range) {
  x <- as.data.frame(readxl::read_excel(
    path, sheet = sheet, range = range, col_names = FALSE,
    .name_repair = "minimal"
  ))
  x[] <- lapply(x, function(z) suppressWarnings(as.numeric(z)))
  x
}

# Step 1: Bundesbank real GFCF path through 1990, normalized to 1989 = 100.
chain_from_base <- function(year, growth, base_year = 1989L) {
  out <- setNames(rep(NA_real_, length(year)), year)
  out[as.character(base_year)] <- 100
  for (y in (base_year + 1L):max(year)) {
    out[as.character(y)] <- out[as.character(y - 1L)] *
      (1 + growth[year == y] / 100)
  }
  for (y in (base_year - 1L):min(year)) {
    out[as.character(y)] <- out[as.character(y + 1L)] /
      (1 + growth[year == y + 1L] / 100)
  }
  as.numeric(out)
}

pre <- data.frame(year = 1970:1990)
pre$growth <- c(NA_real_, bb$growth[bb$year <= 1990])
pre$index <- chain_from_base(pre$year, pre$growth)

# Step 2: VGRdL West10 real GFCF growth from 1992 onward (sheet 5., col. T).
post <- read_numeric(post_file, "5.", "A6:T19")[c(1, 20)]
names(post) <- c("year", "growth")
if (!identical(as.integer(post$year), 1992:2005) || anyNA(post$growth)) {
  stop("Unexpected VGRdL West10 GFCF growth block.")
}

# Alternative 1991 link from fixed-territory West10 new-assets data.
nominal_1991 <- read_numeric(pre_file, "15.1", "A27:M27")
volume_index <- read_numeric(pre_file, "16.1", "A48:M49")
west10_cols <- c(2, 3, 5:12)  # ten old Laender, excluding Berlin-West
weights <- unlist(nominal_1991[1, west10_cols])
weights <- weights / sum(weights)
west10_index_1990 <- sum(weights * unlist(volume_index[1, west10_cols]))
west10_new_assets_link <- 100 / west10_index_1990 * 100 - 100

build_hybrid <- function(link_growth, method) {
  out <- data.frame(year = 1970:2005, growth = NA_real_, index = NA_real_)
  out$growth[out$year <= 1990] <- pre$growth
  out$index[out$year <= 1990] <- pre$index
  out$growth[out$year == 1991] <- link_growth
  out$index[out$year == 1991] <- pre$index[pre$year == 1990] *
    (1 + link_growth / 100)
  for (y in 1992:2005) {
    g <- post$growth[post$year == y]
    out$growth[out$year == y] <- g
    out$index[out$year == y] <- out$index[out$year == y - 1L] * (1 + g / 100)
  }
  out$method <- method
  out
}

# Step 3 and the two requested 1991-link functions.
link_with_bundesbank <- function() {
  build_hybrid(bb$growth[bb$year == 1991], "Bundesbank 1991 GFCF link")
}

link_with_west10_new_assets <- function() {
  build_hybrid(west10_new_assets_link, "West10 1991 new-assets link")
}

series_bb <- link_with_bundesbank()
series_na <- link_with_west10_new_assets()
comparison <- merge(
  series_bb[c("year", "index")], series_na[c("year", "index")], by = "year",
  suffixes = c("_bb_link", "_new_assets_link")
)
comparison$difference <- comparison$index_bb_link -
  comparison$index_new_assets_link

# Diagnostic: Bundesbank GFCF versus published former-territory new-assets
# growth before reunification. This assesses the proxy, not territorial identity.
old_new_assets <- read_numeric(pre_file, "16.1", "A6:M26")[c(1, 13)]
names(old_new_assets) <- c("year", "growth")
diagnostic <- merge(bb, old_new_assets, by = "year", suffixes = c("_bb", "_na"))
diagnostic_pre <- diagnostic[diagnostic$year <= 1990, ]

summary_table <- data.frame(
  metric = c(
    "Bundesbank 1991 link (%)",
    "West10 new-assets 1991 link (%)",
    "Absolute difference between links (pp)",
    "Pre-1991 growth correlation",
    "Pre-1991 mean absolute growth difference (pp)",
    "Maximum index-path difference, 1991-2005"
  ),
  value = c(
    bb$growth[bb$year == 1991],
    west10_new_assets_link,
    abs(bb$growth[bb$year == 1991] - west10_new_assets_link),
    cor(diagnostic_pre$growth_bb, diagnostic_pre$growth_na),
    mean(abs(diagnostic_pre$growth_bb - diagnostic_pre$growth_na)),
    max(abs(comparison$difference[comparison$year >= 1991]))
  )
)

write.csv(comparison, file.path(results_dir, "constructed_series.csv"),
          row.names = FALSE)
write.csv(summary_table, file.path(results_dir, "method_summary.csv"),
          row.names = FALSE)

final_plot <- file.path(results_dir, "method_comparison.pdf")
temporary_plot <- tempfile("method_comparison_", results_dir, ".pdf")
pdf(temporary_plot, width = 7, height = 8)
old_par <- par(mfrow = c(3, 1), mar = c(3.2, 4.2, 2, 1))
matplot(
  comparison$year,
  comparison[c("index_bb_link", "index_new_assets_link")],
  type = "l", lty = c(1, 2), lwd = 2, col = c("black", "grey45"),
  xlab = "", ylab = "Real GFCF index (1989 = 100)",
  main = "Hybrid paths"
)
abline(v = 1990.5, lty = 3)
legend("topleft", c("Bundesbank link", "West10 new-assets link"),
       lty = c(1, 2), lwd = 2, col = c("black", "grey45"), bty = "n")

plot(comparison$year, comparison$difference, type = "l", lwd = 2,
     xlab = "", ylab = "Index-point difference",
     main = "Effect of the 1991 link choice")
abline(h = 0, lty = 3)
abline(v = 1990.5, lty = 3)

matplot(
  diagnostic$year, diagnostic[c("growth_bb", "growth_na")],
  type = "l", lty = c(1, 2), lwd = 2, col = c("black", "grey45"),
  xlab = "Year", ylab = "Annual real growth (%)",
  main = "Pre-period concept diagnostic"
)
legend("bottomleft", c("Bundesbank GFCF", "VGRdL new assets"),
       lty = c(1, 2), lwd = 2, col = c("black", "grey45"), bty = "n")
par(old_par)
dev.off()

# Windows may lock the previous PDF while it is open in a viewer. In that
# case, retain the new plot under a timestamped name instead of failing.
if (suppressWarnings(file.copy(temporary_plot, final_plot, overwrite = TRUE))) {
  unlink(temporary_plot)
} else {
  final_plot <- file.path(
    results_dir,
    paste0("method_comparison_", format(Sys.time(), "%Y%m%d_%H%M%S"), ".pdf")
  )
  if (!file.rename(temporary_plot, final_plot)) stop("Could not save comparison PDF.")
  warning("The existing PDF is open; saved the new plot as ", basename(final_plot))
}

print(summary_table, row.names = FALSE)
cat("\nOutputs:", normalizePath(results_dir), "\n")
cat("Plot:", normalizePath(final_plot), "\n")
