library(data.table)

# ---- load ----
d <- fread("statscan_14-10-0287-01.csv")
setnames(d, c("Labour force characteristics", "Age group", "Statistics", "Data type"),
            c("LFC", "Age", "Stat", "DType"))
d[, c("SYMBOL", "TERMINATED") := NULL]

# ---- clean ----
key <- c("REF_DATE", "GEO", "LFC", "Gender", "Age", "Stat", "DType")
cat("rows            :", nrow(d), "\n")
cat("duplicates      :", sum(duplicated(d, by = key)), "\n")
cat("missing VALUE   :", sum(is.na(d$VALUE)), "(all STATUS 'x' = suppressed)\n")
cat("rates outside 0-100:", d[UOM == "Percent" & !is.na(VALUE) & (VALUE < 0 | VALUE > 100), .N], "\n")
cat("negative counts :", d[UOM != "Percent" & !is.na(VALUE) & VALUE < 0, .N], "\n")
cat("period          :", format(min(d$REF_DATE)), "to", format(max(d$REF_DATE)), "\n\n")

# ---- core series: unemployment rate, 15+, both genders, seasonally adjusted ----
u <- d[Stat == "Estimate" & DType == "Seasonally adjusted" &
       Age == "15 years and over" & Gender == "Total - Gender" &
       LFC == "Unemployment rate", .(REF_DATE, GEO, rate = VALUE)]

latest <- max(u$REF_DATE)
ab  <- u[GEO == "Alberta"]
can <- u[GEO == "Canada"]
gap <- merge(ab[, .(REF_DATE, ab = rate)], can[, .(REF_DATE, can = rate)], by = "REF_DATE")
gap[, diff := ab - can]

cat("latest month    :", format(latest), "\n")
cat("Alberta         :", ab[REF_DATE == latest, rate], "%\n")
cat("Canada          :", can[REF_DATE == latest, rate], "%\n")
cat("mean gap        :", round(mean(gap$diff), 2), "pp\n")
cat("months AB > CAN :", sum(gap$diff > 0), "of", nrow(gap), "\n")

# ---- figures ----
dir.create("figures", showWarnings = FALSE)
pal <- c("#eb6834", "#2a78d6", "#1baf7a")

png("figures/ab_vs_canada.png", width = 9, height = 5, units = "in", res = 150)
par(mar = c(4, 4, 3, 2), las = 1)
plot(ab$REF_DATE, ab$rate, type = "l", lwd = 2, col = pal[1],
     ylim = c(0, max(u$rate)), xlab = "", ylab = "Unemployment rate (%)")
lines(can$REF_DATE, can$rate, lwd = 2, col = pal[2])
legend("topright", c("Alberta", "Canada"), col = pal[1:2], lwd = 2, bty = "n")
title("Alberta vs Canada unemployment rate", adj = 0)
dev.off()

p <- u[REF_DATE == latest & GEO != "Canada"][order(rate)]
png("figures/provinces_latest.png", width = 9, height = 5, units = "in", res = 150)
par(mar = c(4, 13, 3, 2), las = 1)
b <- barplot(p$rate, horiz = TRUE, names.arg = p$GEO, border = NA,
             col = ifelse(p$GEO == "Alberta", pal[1], pal[2]),
             xlim = c(0, max(p$rate) * 1.1), xlab = "Unemployment rate (%)")
abline(v = can[REF_DATE == latest, rate], lty = 2)
text(p$rate, b, p$rate, pos = 2, col = "white", cex = 0.8)
title(paste("Unemployment rate by province,", format(latest, "%B %Y")), adj = 0)
dev.off()

a <- d[Stat == "Estimate" & DType == "Unadjusted" & GEO == "Alberta" &
       LFC == "Unemployment rate" & REF_DATE == latest &
       Age %in% c("15 years and over", "15 to 24 years", "25 to 54 years", "55 years and over")]
a[, Gender := factor(Gender, c("Total - Gender", "Men+", "Women+"))]
w <- dcast(a, Gender ~ Age, value.var = "VALUE")
m <- as.matrix(w[, -1])
rownames(m) <- w$Gender
m <- m[, c("15 years and over", "15 to 24 years", "25 to 54 years", "55 years and over")]

png("figures/age_gender.png", width = 9, height = 5, units = "in", res = 150)
par(mar = c(4, 4, 3, 2), las = 1)
barplot(m, beside = TRUE, col = pal, border = NA,
        ylim = c(0, max(m) * 1.15), ylab = "Unemployment rate (%)", cex.names = 0.8)
legend("topright", rownames(m), fill = pal, border = NA, bty = "n")
title(paste("Alberta unemployment by age and gender,", format(latest, "%B %Y")), adj = 0)
dev.off()

cat("\nfigures written to figures/\n")
