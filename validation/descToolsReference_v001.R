# Reference values stored in tests/testLinCCC.m. Run: Rscript validation/descToolsReference_v001.R
suppressMessages(library(DescTools))
cat("DescTools", as.character(packageVersion("DescTools")), "\n")
cat("case alpha ccc lower upper C.b s.shift l.shift\n")
pr <- function(name, y1, y2, a) {
  o <- CCC(y1, y2, ci = "z-transform", conf.level = 1 - a)
  cat(sprintf("%s %.2f %.12f %.12f %.12f %.12f %.12f %.12f\n", name, a, o$rho.c$est,
              o$rho.c$lwr.ci, o$rho.c$upr.ci, o$C.b, o$s.shift, o$l.shift))
}
p1 <- c(494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427)
p2 <- c(512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451)
x <- 1:12
shiftY <- c(2.9,3.4,5.2,5.8,7.1,7.4,9.6,9.9,11.2,12.8,13.1,14.6)
scaleY <- c(1.2,3.9,4.1,7.8,7.9,10.1,13.2,12.9,16.8,16.1,20.2,19.9)
negY <- c(11.1,9.2,10.4,7.1,8.3,6.2,6.9,3.8,4.4,2.1,2.5,0.4)
pr("pefr", p1, p2, 0.05); pr("pefr", p1, p2, 0.10); pr("shift", x, shiftY, 0.05)
pr("scale", x, scaleY, 0.05); pr("scale", x, scaleY, 0.01); pr("neg", x, negY, 0.05)
