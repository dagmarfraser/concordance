# Reference values stored in tests/testLimitsOfAgreement.m. Run: Rscript validation/blandAltmanReference.R
# bland.altman.stats gives the intervals of the limits from the 1986 approximation, 3*s^2/n: they are compared
# with the fields of limitsOfAgreement that end in 1986.
library(BlandAltmanLeh)
cat("BlandAltmanLeh", as.character(packageVersion("BlandAltmanLeh")), "\n")
cat("case bias sd lower.limit upper.limit bias.ci.lower bias.ci.upper",
    "lower.limit.ci.lower lower.limit.ci.upper upper.limit.ci.lower upper.limit.ci.upper\n")
pr <- function(name, y1, y2) {
  o <- bland.altman.stats(y1, y2)
  cat(name, sprintf("%.12f", c(o$mean.diffs, o$critical.diff / o$two, o$lower.limit, o$upper.limit,
                               o$CI.lines[["mean.diff.ci.lower"]], o$CI.lines[["mean.diff.ci.upper"]],
                               o$CI.lines[["lower.limit.ci.lower"]], o$CI.lines[["lower.limit.ci.upper"]],
                               o$CI.lines[["upper.limit.ci.lower"]], o$CI.lines[["upper.limit.ci.upper"]])), "\n")
}
# Bland and Altman (1986): first reading with the Wright and the mini Wright peak flow meter, 17 people
pr("peakFlow",
  c(494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427),
  c(512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451))
# Bland and Altman (1999, Table 1): first systolic reading by observer J and by machine S, 85 people
pr("bloodPressure",
  c(100,108,76,108,124,122,116,114,100,108,100,108,112,104,106,122,100,118,140,150,
  166,148,174,174,140,128,146,146,220,208,94,114,126,124,110,90,106,218,130,136,
  100,100,124,164,100,136,114,148,160,84,156,110,100,100,86,106,108,168,166,146,
  204,96,134,138,134,156,124,114,112,112,202,132,158,88,170,182,112,120,110,112,
  154,116,108,106,122),
  c(122,121,95,127,140,139,122,130,119,126,107,123,131,123,127,142,104,117,139,143,
  181,149,173,160,158,139,153,138,228,190,103,131,131,126,121,97,116,215,141,153,
  113,109,145,192,112,152,141,206,151,112,162,117,119,136,112,120,117,194,167,173,
  228,77,154,154,145,200,188,149,136,128,204,184,163,93,178,202,162,227,133,202,
  158,124,114,137,121))
