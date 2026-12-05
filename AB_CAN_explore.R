#!/usr/bin/env Rscript
# =============================================================================
# AB_CAN_explore.R
#
# A high-level tour of Statistics Canada table 14-10-0287-01,
# "Labour force characteristics, monthly, seasonally adjusted and trend-cycle".
#
# Purpose: answer "what is actually IN this file?" before any analysis.
#
# NOTE: the local CSV was trimmed to calendar years 2016+ on 2026-11-15.
# To restore the full 1976-2026 history, re-run AB_CAN_data.R (re-downloads
# ~1.5 GB from Statistics Canada).
# Prints a data profile to the console (and to figures/data_profile.txt),
# then writes five figures to figures/.
#
# Run:  Rscript AB_CAN_explore.R
# Needs: data.table only (no tidyverse / ggplot2 required).
# =============================================================================

suppressPackageStartupMessages(library(data.table))
setDTthreads(parallel::detectCores())

SRC   <- "statscan_14-10-0287-01.csv"
CACHE <- "cache/statcan_slim.rds"
FIGS  <- "figures"
dir.create("cache", showWarnings = FALSE)
dir.create(FIGS,    showWarnings = FALSE)

# ---- Design tokens ----------------------------------------------------------
# Categorical slots 1-3 (blue / orange / aqua). Capped at three on purpose:
# this trio is validated colour-blind-safe for every pair, in light and dark.
PAL   <- c(blue = "#2a78d6", orange = "#eb6834", aqua = "#1baf7a")
SEQ   <- c("#cde2fb", "#9ec5f4", "#6da7ec", "#3987e5", "#256abf", "#184f95")
INK   <- "#0b0b0b"   # primary text
INK2  <- "#52514e"   # secondary text
MUTED <- "#898781"   # axis labels
GRID  <- "#e1e0d9"   # hairline gridlines
AXIS  <- "#c3c2b7"   # baseline
SURF  <- "#fcfcfb"   # chart surface

open_png <- function(name, w = 9, h = 5.2) {
  png(file.path(FIGS, name), width = w, height = h,
      units = "in", res = 150, bg = SURF)
}
# Recessive chrome: thin marks, muted axes, no chart junk.
theme_par <- function(mar = c(3.4, 4.2, 3.2, 1.6)) {
  par(bg = SURF, fg = AXIS, col.axis = MUTED, col.lab = INK2, col.main = INK,
      family = "Helvetica", mar = mar, mgp = c(2.5, 0.45, 0),
      tcl = -0.2, las = 1, cex.axis = 0.78, cex.lab = 0.85)
}
titles <- function(main, sub = NULL) {
  mtext(main, side = 3, line = 1.7, adj = 0, cex = 1.02, font = 2, col = INK)
  if (!is.null(sub)) mtext(sub, side = 3, line = 0.55, adj = 0,
                           cex = 0.76, col = INK2)
}
hgrid <- function() {
  at <- axTicks(2); abline(h = at, col = GRID, lwd = 1)
}

# ---- Load (cached: the raw CSV is ~1.5 GB) ----------------------------------
load_slim <- function() {
  if (file.exists(CACHE) &&
      file.mtime(CACHE) > file.mtime(SRC)) {
    message("Reading cached slim table: ", CACHE)
    return(readRDS(CACHE))
  }
  if (!file.exists(SRC)) stop("Source CSV not found: ", SRC,
                              "\nRun AB_CAN_data.R first to download it.")
  message("Reading ", SRC, " (~1.5 GB, first run only)...")
  d <- fread(SRC, showProgress = FALSE, select = c(
    "REF_DATE", "GEO", "Labour force characteristics", "Gender",
    "Age group", "Statistics", "Data type", "UOM", "VALUE", "STATUS"))
  setnames(d, c("REF_DATE", "GEO", "LFC", "Gender",
                "Age", "Stat", "DType", "UOM", "VALUE", "STATUS"))
  # Factors shrink 5.5M rows of repeated dimension labels substantially.
  for (cl in c("GEO", "LFC", "Gender", "Age", "Stat", "DType", "UOM", "STATUS"))
    d[[cl]] <- as.factor(d[[cl]])
  saveRDS(d, CACHE, compress = FALSE)
  message("Cached to ", CACHE, " - later runs are instant.")
  d
}
d <- load_slim()

# =============================================================================
# PART 1 - PRINTED PROFILE
# =============================================================================
prof <- file.path(FIGS, "data_profile.txt")
con  <- file(prof, "w")
say  <- function(...) {
  txt <- paste0(...)
  cat(txt, "\n", sep = ""); cat(txt, "\n", sep = "", file = con)
}
rule <- function(ch = "-") say(strrep(ch, 78))

DATES  <- sort(unique(d$REF_DATE))
LATEST <- max(DATES)
n_mo   <- length(DATES)

rule("=")
say("StatCan 14-10-0287-01 - Labour force characteristics (monthly)")
rule("=")
say("File        : ", SRC, "  (",
    round(file.size(SRC) / 1024^3, 2), " GB on disk)")
say("Rows        : ", format(nrow(d), big.mark = ","),
    "   Columns in source: 20  (kept ", ncol(d), " here)")
say("Period      : ", format(min(DATES), "%Y-%m"), " to ",
    format(LATEST, "%Y-%m"), "  (", n_mo, " monthly observations)")
say("")
say("SHAPE: this is a LONG / tidy cube. One row = one number.")
say("Each row is identified by six dimensions; VALUE holds the measurement.")
say("")

# --- the dimensions ---
rule()
say("THE SIX DIMENSIONS")
rule()
dims <- list(GEO = "Geography", LFC = "Labour force characteristic",
             Gender = "Gender", Age = "Age group",
             Stat = "Statistics", DType = "Data type")
for (nm in names(dims)) {
  lv <- levels(d[[nm]])
  say(sprintf("%-28s n = %d", paste0(dims[[nm]], " [", nm, "]"), length(lv)))
  say(paste0("   ", paste(lv, collapse = " | ")))
  say("")
}

# --- sparsity ---
full <- prod(sapply(names(dims), function(nm) nlevels(d[[nm]]))) * n_mo
rule()
say("THE CUBE IS NOT FULLY CROSSED")
rule()
say("Every combination would be ", format(full, big.mark = ","), " rows.")
say("The file has              ", format(nrow(d), big.mark = ","), " rows (",
    round(100 * nrow(d) / full), "% of the full cross).")
say("So: do NOT assume a series exists just because its labels do.")
say("")

# --- missingness ---
rule()
say("MISSING VALUES - 'STATUS' EXPLAINS THEM")
rule()
say("VALUE is NA in ", format(sum(is.na(d$VALUE)), big.mark = ","),
    " of ", format(nrow(d), big.mark = ","), " rows (",
    round(100 * mean(is.na(d$VALUE))), "%). This is structural, not corruption:")
say("")
st <- d[, .(rows = .N, missing = sum(is.na(VALUE))), by = Stat][order(-rows)]
st[, pct_missing := paste0(round(100 * missing / rows, 1), "%")]
print(st); capture.output(print(st), file = con, append = TRUE)
say("")
say("STATUS codes present:  '..' = not available for this period")
say("                       'x'  = suppressed (confidentiality)")
say("                       ''   = a real published number")
say("")
cov <- d[!is.na(VALUE), .(first = min(REF_DATE), last = max(REF_DATE),
                          months = uniqueN(REF_DATE)), by = Stat]
print(cov); capture.output(print(cov), file = con, append = TRUE)
say("")
se_first <- min(cov[Stat != "Estimate", first])
say("=> Estimates begin ", format(min(DATES), "%Y-%m"),
    "; standard errors first appear ", format(se_first, "%Y-%m"), ".")
say("   (In the full 1976-2026 table the estimates start 1976-01 and every")
say("    standard error starts 2001-01 - the bulk of the NAs live there.)")
say("")

# --- gotchas ---
rule()
say("GOTCHAS THAT WILL BITE YOU")
rule()
say("1. ALWAYS filter Statistics == 'Estimate'. Otherwise you silently mix")
say("   estimates with their standard errors and quadruple your row count.")
say("2. ALWAYS filter Data type. 'Seasonally adjusted', 'Unadjusted' and")
say("   'Trend-cycle' are three versions of the SAME series.")
say("3. 'Trend-cycle' exists for ONE series only: Employment, both genders,")
say("   15 years and over (", format(nrow(d[DType == "Trend-cycle"]),
    big.mark = ","), " rows). It is not a general option.")
say("4. MIXED UNITS in one column. Six characteristics are 'Persons in")
say("   thousands'; three (Unemployment rate, Participation rate,")
say("   Employment rate) are 'Percent'. Never sum or plot them on one axis.")
say("5. 'Total - Gender' and '15 years and over' are TOTALS sitting in the")
say("   same column as their parts. Summing a column double-counts.")
say("6. Provincial age detail is thinner than Canada's:")
say("   - '55 to 64 years' is published for Canada only.")
say("   - '15 to 19' and '20 to 24' are Unadjusted only for provinces,")
say("     while '15 to 24' is seasonally adjusted. Mind the mismatch.")
say("7. Gender is coded 'Men+' / 'Women+' (the '+' includes some non-binary")
say("   respondents), not 'Male'/'Female'.")
say("")

# --- the minimal recipe ---
rule()
say("THE CANONICAL ONE-SERIES FILTER")
rule()
say("d[LFC   == 'Unemployment rate' &")
say("  GEO   == 'Alberta'           &")
say("  Age   == '15 years and over' &")
say("  Gender== 'Total - Gender'    &")
say("  Stat  == 'Estimate'          &")
say("  DType == 'Seasonally adjusted']")
say("-> exactly ", n_mo, " rows, one per month. If you get a multiple of ",
    n_mo, ",")
say("   you forgot a filter.")
say("")
close(con)

# =============================================================================
# PART 2 - FIGURES
# =============================================================================
# Reusable base filter: published estimates only.
EST <- quote(Stat == "Estimate")

# ---------------------------------------------------------------- Figure 1 ---
# Form: coverage bars. The job is "which periods exist for which slice",
# i.e. extent on a time axis -> horizontal segments, one hue (no identity).
cov_stat <- d[!is.na(VALUE), .(first = min(REF_DATE), last = max(REF_DATE)),
              by = Stat]
cov_dt   <- d[!is.na(VALUE), .(first = min(REF_DATE), last = max(REF_DATE)),
              by = DType]
rows <- rbind(
  data.table(band = "Statistics", lab = as.character(cov_stat$Stat),
             first = cov_stat$first, last = cov_stat$last),
  data.table(band = "Data type",  lab = as.character(cov_dt$DType),
             first = cov_dt$first,  last = cov_dt$last))
rows <- rows[order(band, first)]
rows[, y := .N:1]

open_png("01_coverage.png", w = 9.4, h = 4.8)
theme_par(mar = c(3.4, 15.8, 3.4, 4.2))
xr <- as.Date(c("1974-01-01", "2029-06-01"))
plot(NA, xlim = xr, ylim = c(0.4, max(rows$y) + 0.6),
     axes = FALSE, xlab = "", ylab = "")
abline(v = as.Date(paste0(seq(1980, 2020, 10), "-01-01")),
       col = GRID, lwd = 1)
segments(as.Date(rows$first), rows$y, as.Date(rows$last), rows$y,
         lwd = 9, col = PAL["blue"], lend = 1)
axis.Date(1, at = as.Date(paste0(seq(1980, 2020, 10), "-01-01")),
          format = "%Y", col = AXIS, col.ticks = AXIS)
axis(2, at = rows$y, labels = rows$lab, tick = FALSE, cex.axis = 0.76)
# Direct labels: the start year is the point of the chart.
text(as.Date(rows$first), rows$y, labels = format(rows$first, "%Y"),
     pos = 2, offset = 0.5, cex = 0.68, col = INK2)
text(as.Date(rows$last), rows$y, labels = format(rows$last, "%Y"),
     pos = 4, offset = 0.5, cex = 0.68, col = INK2)
titles("What time span does each slice of the table cover?",
       "Estimates reach back to 1976; every standard error starts in 2001. Bars span first to last published month.")
dev.off()

# ---------------------------------------------------------------- Figure 2 ---
# Form: change over time, 2 series -> line chart. Legend + direct end labels.
ts <- d[eval(EST) & LFC == "Unemployment rate" & Age == "15 years and over" &
          Gender == "Total - Gender" & DType == "Seasonally adjusted" &
          GEO %in% c("Alberta", "Canada"), .(REF_DATE, GEO, VALUE)]
ts <- ts[!is.na(VALUE)]
w  <- dcast(ts, REF_DATE ~ GEO, value.var = "VALUE")
w[, REF_DATE := as.Date(REF_DATE)]

open_png("02_ab_vs_canada.png", w = 9.4, h = 5.0)
theme_par(mar = c(3.4, 4.4, 3.4, 8.8))
plot(NA, xlim = range(w$REF_DATE), ylim = c(0, max(w$Canada, w$Alberta, na.rm = TRUE) * 1.1),
     xlab = "", ylab = "Unemployment rate (%)", axes = FALSE)
hgrid()
lines(w$REF_DATE, w$Canada,  lwd = 2, col = PAL["blue"])
lines(w$REF_DATE, w$Alberta, lwd = 2, col = PAL["orange"])
axis.Date(1, w$REF_DATE, col = AXIS, col.ticks = AXIS)
axis(2, col = AXIS, col.ticks = AXIS)
lastp <- w[.N]
points(rep(lastp$REF_DATE, 2), c(lastp$Canada, lastp$Alberta),
       pch = 21, cex = 0.95, lwd = 1.6,
       col = c(PAL["blue"], PAL["orange"]), bg = SURF)
text(lastp$REF_DATE, lastp$Canada,  paste0(" Canada ", lastp$Canada, "%"),
     pos = 4, cex = 0.72, col = INK2, xpd = NA, offset = 0.3)
text(lastp$REF_DATE, lastp$Alberta, paste0(" Alberta ", lastp$Alberta, "%"),
     pos = 4, cex = 0.72, col = INK2, xpd = NA, offset = 0.3)
legend("topright", legend = c("Canada", "Alberta"), bty = "n",
       lwd = 2, col = c(PAL["blue"], PAL["orange"]),
       text.col = INK2, cex = 0.78, seg.len = 1.6)
above <- mean(w$Alberta > w$Canada, na.rm = TRUE)
gap   <- mean(w$Alberta - w$Canada, na.rm = TRUE)
titles(sprintf("Alberta has run above the national rate in %.0f%% of months", 100 * above),
       sprintf("Unemployment rate, 15+, both genders, seasonally adjusted, %s-%s. Mean gap %+.1f pp.",
               format(min(w$REF_DATE), "%Y"), format(max(w$REF_DATE), "%Y"), gap))
dev.off()

# ---------------------------------------------------------------- Figure 3 ---
# Form: magnitude across named categories -> sorted bars. One measure, one
# axis. Alberta highlighted; single series so no legend, values labelled.
pr <- d[eval(EST) & LFC == "Unemployment rate" & Age == "15 years and over" &
          Gender == "Total - Gender" & DType == "Seasonally adjusted" &
          REF_DATE == LATEST & GEO != "Canada", .(GEO, VALUE)][!is.na(VALUE)]
can <- d[eval(EST) & LFC == "Unemployment rate" & Age == "15 years and over" &
           Gender == "Total - Gender" & DType == "Seasonally adjusted" &
           REF_DATE == LATEST & GEO == "Canada", VALUE]
pr <- pr[order(VALUE)]
cols <- ifelse(pr$GEO == "Alberta", PAL["orange"], SEQ[4])

open_png("03_provinces_latest.png", w = 9.4, h = 5.0)
theme_par(mar = c(4.6, 13.2, 3.4, 3.0))
bp <- barplot(pr$VALUE, horiz = TRUE, names.arg = "", col = cols,
              border = NA, space = 0.34, xlim = c(0, max(pr$VALUE) * 1.18),
              axes = FALSE, xlab = "Unemployment rate (%)")
axis(1, col = AXIS, col.ticks = AXIS)
axis(2, at = bp, labels = as.character(pr$GEO), tick = FALSE, cex.axis = 0.76)
abline(v = can, col = INK2, lwd = 1.4, lty = 2)
text(can, max(bp) + 0.9, sprintf("Canada %.1f%%", can),
     pos = 4, cex = 0.7, col = INK2, xpd = NA, offset = 0.2)
text(pr$VALUE, bp, sprintf("%.1f%%", pr$VALUE), pos = 2,
     cex = 0.72, col = SURF, offset = 0.5)
titles("Where Alberta sits among the provinces",
       sprintf("Unemployment rate, 15+, both genders, seasonally adjusted, %s. Dashed line = national rate.",
               format(LATEST, "%B %Y")))
dev.off()

# ---------------------------------------------------------------- Figure 4 ---
# MIXED UNITS: the nine characteristics cannot share an axis, so facet by
# unit into two panels rather than reaching for a second y-scale.
m <- d[eval(EST) & GEO == "Alberta" & Age == "15 years and over" &
         Gender == "Total - Gender" & DType == "Seasonally adjusted" &
         REF_DATE == LATEST, .(LFC, UOM, VALUE)][!is.na(VALUE)]
cnt <- m[UOM == "Persons in thousands"][order(VALUE)]
pct <- m[UOM == "Percent"][order(VALUE)]

open_png("04_nine_measures.png", w = 9.8, h = 4.6)
par(mfrow = c(1, 2), oma = c(0.8, 0, 3.4, 0))
theme_par(mar = c(4.8, 10.4, 1.2, 3.4))
b1 <- barplot(cnt$VALUE, horiz = TRUE, names.arg = "", col = SEQ[4],
              border = NA, space = 0.34, axes = FALSE,
              xlim = c(0, max(cnt$VALUE) * 1.22),
              xlab = "Persons (thousands)")
axis(1, col = AXIS, col.ticks = AXIS)
axis(2, at = b1, labels = as.character(cnt$LFC), tick = FALSE, cex.axis = 0.74)
text(cnt$VALUE, b1, format(round(cnt$VALUE), big.mark = ","),
     pos = 4, cex = 0.7, col = INK2, offset = 0.3)
mtext("Counts - 'Persons in thousands'", side = 3, line = 0.1, adj = 0,
      cex = 0.8, font = 2, col = INK)

theme_par(mar = c(4.8, 10.4, 1.2, 3.4))
b2 <- barplot(pct$VALUE, horiz = TRUE, names.arg = "", col = PAL["aqua"],
              border = NA, space = 0.34, axes = FALSE,
              xlim = c(0, max(pct$VALUE) * 1.22), xlab = "Percent")
axis(1, col = AXIS, col.ticks = AXIS)
axis(2, at = b2, labels = as.character(pct$LFC), tick = FALSE, cex.axis = 0.74)
text(pct$VALUE, b2, paste0(pct$VALUE, "%"),
     pos = 4, cex = 0.7, col = INK2, offset = 0.3)
mtext("Rates - 'Percent'", side = 3, line = 0.1, adj = 0,
      cex = 0.8, font = 2, col = INK)

mtext("Nine 'Labour force characteristics' - in two different units",
      side = 3, outer = TRUE, line = 1.5, adj = 0.02, cex = 1.02,
      font = 2, col = INK)
mtext(sprintf("Alberta, 15+, both genders, seasonally adjusted, %s. Two panels because one axis cannot carry both units.",
              format(LATEST, "%B %Y")),
      side = 3, outer = TRUE, line = 0.35, adj = 0.02, cex = 0.76, col = INK2)
dev.off()

# ---------------------------------------------------------------- Figure 5 ---
# Form: magnitude across two categories, 3 series -> grouped bars.
# Unadjusted, because narrow provincial age bands have no SA version.
ag <- d[eval(EST) & GEO == "Alberta" & LFC == "Unemployment rate" &
          DType == "Unadjusted" & REF_DATE == LATEST &
          Age %in% c("15 years and over", "15 to 24 years",
                     "25 to 54 years", "55 years and over"),
        .(Age, Gender, VALUE)][!is.na(VALUE)]
ag[, Age := factor(Age, levels = c("15 years and over", "15 to 24 years",
                                   "25 to 54 years", "55 years and over"))]
ag[, Gender := factor(Gender, levels = c("Total - Gender", "Men+", "Women+"))]
mat <- as.matrix(dcast(ag, Gender ~ Age, value.var = "VALUE")[, -1])

open_png("05_age_gender.png", w = 9.4, h = 5.0)
theme_par(mar = c(3.8, 4.4, 3.4, 1.6))
bp <- barplot(mat, beside = TRUE, col = PAL, border = NA,
              space = c(0.22, 0.95), axes = FALSE, names.arg = colnames(mat),
              ylim = c(0, max(mat, na.rm = TRUE) * 1.2),
              ylab = "Unemployment rate (%)", cex.names = 0.78)
hgrid()
barplot(mat, beside = TRUE, col = PAL, border = NA, space = c(0.22, 0.95),
        axes = FALSE, names.arg = rep("", ncol(mat)), add = TRUE)
axis(2, col = AXIS, col.ticks = AXIS)
text(as.vector(bp), as.vector(mat), labels = sprintf("%.1f", as.vector(mat)),
     pos = 3, cex = 0.66, col = INK2, offset = 0.22)
legend("topright", legend = levels(ag$Gender), bty = "n", fill = PAL,
       border = NA, text.col = INK2, cex = 0.78)
titles("Youth unemployment dominates the age structure",
       sprintf("Alberta, unadjusted, %s. Unadjusted because narrow age bands have no seasonally adjusted version.",
               format(LATEST, "%B %Y")))
dev.off()

message("\nWrote profile -> ", prof)
message("Wrote figures -> ", normalizePath(FIGS))
for (f in sort(list.files(FIGS, pattern = "png$"))) message("  - ", f)
