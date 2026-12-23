# concordance

A small, standalone MATLAB toolbox for Lin's Concordance Correlation
Coefficient (CCC). The CCC measures agreement between two continuous
variables: how close paired values fall to the 45-degree identity line. It is
stricter than Pearson correlation. Two variables can correlate perfectly while
disagreeing completely, and the CCC catches that. There are three functions:

- `linCCC` returns the CCC, a confidence interval, and a split into precision
  (Pearson r) and accuracy (bias correction factor Cb).
- `limitsOfAgreement` returns Bland and Altman's 95% limits of agreement: how far
  apart two measurements are likely to be, in the units of the measurement.
- `kooLiBand` names Koo and Li's reliability band for a confidence interval.

Originally written for a kinematics research project
([velocity-curvature-power-law-simulation](https://github.com/dagmarfraser/velocity-curvature-power-law-simulation)),
then generalised into this standalone, dependency-light package. Also on
[MATLAB File Exchange](https://www.mathworks.com/matlabcentral/fileexchange/184267).

**Status:** v2.0.2 (2026-12-23).

---

## Correction in 1.1.0: confidence intervals

> **Versions up to 1.0.1 returned wrong confidence intervals. They were far too
> wide.** In simulation a nominal 95% interval covered the true value 99.6 to
> 100% of the time.
>
> - **Affected:** `LowerCI` and `UpperCI` (now `cccCI`), and `seZ`.
> - **Not affected:** `ccc`, `r`, `Cb`, `u` and `v`.
> - **Who should rerun:** anyone who reported an interval or standard error
>   from an earlier version, or made a decision from one (for example a
>   threshold on the lower bound).

For example, on the Bland-Altman peak flow data (n = 17) the old 95% interval
was [0.718, 0.989]. The correct one is [0.850, 0.979].

## Changed in 2.0.0: field names

`linCCC` returns its interval as one pair, `cccCI = [lower upper]`, in place of
`LowerCI` and `UpperCI`, in the same style as `limitsOfAgreement`. The values are the
same. To update a call:

| Before | Now |
|---|---|
| `result.LowerCI` | `result.cccCI(1)` |
| `result.UpperCI` | `result.cccCI(2)` |
| `result.rInfo.LowerCI`, `result.rInfo.UpperCI` | `result.rInfo.cccCI` |

## Installation

```matlab
addpath('/path/to/concordance/toolbox');
```

Or download `Concordance.Toolbox.mltbx` and `installRelease.m` from the
[Releases page](https://github.com/dagmarfraser/concordance/releases) into one
folder, and run `installRelease("Concordance.Toolbox.mltbx")` there. It lists the
earlier versions it finds and asks before it replaces them. After a double-click,
MATLAB can keep both versions and go on using the old one. Restart MATLAB afterwards.

Needs MATLAB and the Statistics and Machine Learning Toolbox (`norminv`).
The declared minimum release is R2025a. This version was tested on R2026a
(macOS).

## Quick start

```matlab
rng(1);
methodA = randn(30, 1) * 10 + 100;
methodB = methodA + randn(30, 1) * 3;

result = linCCC(methodA, methodB);
fprintf('CCC = %.4f, 95%% CI [%.4f, %.4f]\n', ...
    result.ccc, result.cccCI);
% CCC = 0.9708, 95% CI [0.9400, 0.9859]

linCCC(methodA, methodB, 0.01)   % 99% interval

linCCC(methodA, methodB);        % no output: prints a summary

limitsOfAgreement(methodA, methodB);   % the same for the limits of agreement

kooLiBand([0.81 0.93])           % "Good to excellent"
```

See `toolbox/doc/GettingStarted.m` for a tour, and
`toolbox/examples/AgreementAnalysisWorkedExample.m` for a method-comparison
example that separates good agreement from offset and scale bias.

## Outputs

| Field | Meaning |
|---|---|
| `ccc` | Concordance correlation coefficient (Lin 1989, 1/n moments) |
| `cccCI` | Confidence interval `[lower upper]`, via the Z-transformation |
| `r` | Pearson correlation (precision) |
| `Cb` | Bias correction factor (accuracy); `ccc = r * Cb` |
| `u`, `v` | Location shift and scale shift |
| `n` | Pairs used, after removing pairs with `NaN` |
| `Z`, `seZ` | `atanh(ccc)` and its standard error |
| `alpha` | Significance level used |
| `kooLi` | Koo and Li's (2016) band of the 95% interval |
| `rInfo` | R comparison (see below) |

`u` is `(mean(y1) - mean(y2))` scaled, and `v` is `std(y1) / std(y2)`. R's
`DescTools` defines both the other way round.

The interval uses the large-sample variance of Lin (1989), assuming bivariate
normal data. Two of its coefficients differ from the 1989 print: they are the
corrected ones of Lin (2000, item 3), also given by McBride (2005, eq. A.9).
The bounds match R's `DescTools::CCC()`.

`kooLi` is the band of Koo and Li (2016): excellent above 0.90, good above 0.75,
moderate above 0.50, otherwise poor. It is for the 95% confidence interval, as Koo
and Li advise, whatever `alpha` you use, so one result can span two bands, such
as "Good to excellent". The bands were made for the intraclass correlation, and
apply here because the CCC is its absolute-agreement form (see "Relation to the
intraclass correlation"). Koo and Li advise at least 30 varied subjects and 3
raters; the CCC has 2. They do not say where the edges themselves belong: we count
exactly 0.50 as moderate, and exactly 0.75 and 0.90 as good.
`kooLiBand([lower upper])` gives the band of an interval from elsewhere, such as a
bootstrap.

With no output argument, `linCCC` prints that band, and beside it one of McBride's
(2005): almost perfect above 0.99, substantial above 0.95, moderate above 0.90,
otherwise poor. As McBride proposed, this is the band of the lower one-sided 95%
confidence limit, not of the CCC itself. The limit is printed too; it is
`cccCI(1)` from `linCCC(y1, y2, 0.10)`, whatever `alpha` you use.

The two scales can disagree strongly: a CCC of 0.89 can be "poor agreement" on one
and "good to excellent reliability" on the other. Decide which one you will
report before you see the result, and name it.

## Input checks

- `Inf` in either input is an error (`linCCC:NonFiniteInput`).
- A constant input is an error (`linCCC:ConstantInput`).
- Unequal lengths, or fewer than 3 pairs, are errors.
- Fewer than 20 pairs gives a warning (`linCCC:SmallSample`). Treat the
  interval as approximate. The limit of 20 is our own convention, based on
  `validation/coverageCheck.m`: the nominal 95% interval covered as little as
  91% at 10 pairs (`validation/outputs/coverageCheck.txt`). McBride (2005)
  advises at least 25, preferably 50.
- At |CCC| = 1 the interval is `NaN`.

## Optional comparison with R

```matlab
result = linCCC(methodA, methodB, 0.05, CompareR=true);
```

This computes the CCC and its interval again with `DescTools::CCC()` and
returns them in `result.rInfo`. It needs R with the `DescTools` package. Rscript
is taken from the environment variable `CONCORDANCE_RSCRIPT` if set, otherwise
from the PATH, otherwise from the standard install folders on macOS and Linux. If R
or the package is missing, or the call fails, `linCCC` warns and returns `rInfo.available = false`.

**`CompareR` is untested on Windows.** There it warns
(`linCCC:CompareRUntestedWindows`) and attempts the call.

## Validation

**Tested**

- CCC, interval bounds, Cb and shifts against stored `DescTools` 0.99.60
  values: the Bland-Altman peak expiratory flow rate (PEFR) data, and cases with location shift, scale
  shift, negative agreement and several levels. Also against live R when
  present.
- Interval coverage by seeded simulation with a known CCC. The nominal 95%
  interval covered 91.0 to 95.4% for n = 10 to 100, lowest at small n, with
  each case drawn from its own random substream; two further master seeds give
  91.1 to 95.4% and 90.8 to 95.4%.
- Closed forms, symmetry, `ccc = r * Cb`, behaviour at |CCC| = 1 and at zero
  correlation, input checks and R failure paths.
- Limits of agreement: see below.
- Mutation checks: 74 deliberate errors introduced into a copy of the code.
  The tests caught all of them.

**Not tested**

- Coverage for non-normal data.
- `CompareR` on Windows.
- MATLAB releases other than R2026a.

Earlier releases checked the point value only, which is why the interval error
went unnoticed. The check scripts and their saved output are in `validation/`.

## Testing

```matlab
results = runtests('/path/to/concordance/tests');
```

There are 72 tests. Live R tests need R installed. Check that all 72 are
listed: a test file that fails to load is not counted.

## Limits of agreement

The CCC is one number without units, and it depends on how varied the people are:
the same errors give a higher CCC in a more varied group. The limits of agreement
(Bland and Altman, 1986) answer a different question: how far apart will the two
measurements of one person be? About 95% of the differences are expected to lie
between bias - 1.96 SD and bias + 1.96 SD, where the bias and the SD are those of
the differences. The two go well together: the CCC for comparison with other studies,
the limits for judging whether the disagreement matters.

```matlab
a = limitsOfAgreement(methodA, methodB);
fprintf('bias %.2f, limits %.2f to %.2f\n', a.bias, a.lowerLimit, a.upperLimit);
```

There is no scale of good and poor limits. Decide beforehand how large a
difference would matter.

Look at the differences against the averages before trusting the limits:

```matlab
scatter(a.average, a.difference)
yline([a.lowerLimit a.bias a.upperLimit])
```

- **The spread grows with the average:** take logs of both measurements first.
  `exp` of the limits then gives limits for the ratio of the two (Bland and
  Altman, 1999, section 3.1).
- **Several pairs per person:** the limits can be too narrow, because they assume
  that every pair is independent. Bland and Altman (2007) give methods for this
  case. `limitsOfAgreement` does not do them.

The function also gives a confidence interval for the bias and for each limit.
The papers give two formulas for the interval of a limit, and both are returned:

| Fields | Variance of a limit | Source |
|---|---|---|
| `lowerLimitCI`, `upperLimitCI` | s²(1/n + 1.96²/(2(n - 1))) | Bland and Altman (1999, section 2.2) |
| `lowerLimitCI1986`, `upperLimitCI1986` | 3s²/n, a simpler approximation | Bland and Altman (1986); R `BlandAltmanLeh` |

They differ little: the 1986 interval is 6% narrower at 5 pairs, 2% narrower at 10, and
very slightly wider from 26 pairs. We suggest the 1999 one, which is the fuller formula. The limits
themselves are the same in both, with 1.96 SD; the 1986 paper rounds 1.96 to 2 in its
examples.

Half the distance between the limits is 1.96 SD of the differences, which for
two visits is the minimal detectable change described in the next section.

**Tested**

- The worked examples of the 1986 paper (peak flow, 17 people) and the 1999 paper
  (blood pressure, 85 people).
- Bias, SD, limits, the interval of the bias and the 1986 intervals of the limits
  against R `BlandAltmanLeh` 0.3.1 on both data sets, stored and live.
- Coverage of the intervals by seeded simulation with normal differences:
  `validation/outputs/limitsCoverageCheck.txt`. The nominal 95% interval covered the
  bias 94.6 to 95.2% of the time, and each limit about 92% at 5 pairs, 93% at 10,
  94% at 17 and 30, and 95% at 100. The 1986
  intervals did the same or slightly worse: about 91% at 5 pairs and 93% at 10.

## Relation to the intraclass correlation

The intraclass correlation coefficient (ICC) is the share of the total
variance in a set of scores that comes from real differences between
subjects, with the rest put down to measurement error. Below, the two sets of
values are called two visits (test and retest), but the same holds for two
methods or two raters.

With observers treated as fixed, the CCC is the absolute-agreement ICC,
ICC(A,1) (Carrasco and Jover, 2003). For two sets of n paired values the
sample estimates are related exactly:
`ICC(A,1) = CCC / (1 - (1 - CCC) / n)`. In the population they are the same
number, so the confidence interval of the CCC is also one for this ICC.
Agreement between two single measurements, by the same two raters or visits, is
also the form Koo and Li (2016) recommend for test-retest studies.

The consistency form, ICC(3,1) (ICC(C,1) in McGraw and Wong, 1996), is a
different measure. It ignores a shift between the two visits: add a constant
to every second-visit value and ICC(3,1) does not change, while the CCC and
ICC(A,1) fall. It equals the CCC exactly only when the two visit means are
equal. In general CCC = r × Cb, where Cb, the bias correction factor, carries both
the shift and any difference in scale.

The same choice matters for the standard error of measurement (SEM). The SEM
is the typical size of the error in one person's single score, in the units
of the measurement: the standard deviation (SD) you would see if you measured the same person
many times. It is usually estimated as SEM = SD × √(1 − ICC), where SD is the
SD of all the scores (Weir, 2005). The ICC form decides whether a visit bias
is inside the SEM: with ICC(3,1) it is left out, and with ICC(A,1) it is
included.

The SEM sets the minimal detectable change (MDC), the smallest change in one
person's score that is unlikely to be measurement error alone. Both visits
carry error, so the difference between them has SD √2 × SEM, and at 95%
confidence MDC = 1.96 × √2 × SEM ≈ 2.77 × SEM (Weir's "minimal difference").
Read the other way, a change of size MDC can be detected only if
SEM < MDC / 2.77. Because the SEM depends on the ICC form, so does the MDC.

A cleaner route reads the SEM off the variance components of the same
two-way fit: SEM = √(error variance) leaves the bias out, and
SEM = √(visit variance + error variance) puts it in. The second equals the
square root of the one-way within-subjects mean square. Weir prefers the
first, once any trend between visits has been designed out of the
measurement schedule. The two routes agree exactly when SD is the total SD
from that fit, and only roughly when it is the raw SD of all the values. In
small samples the visit variance can be estimated below zero, as it is for
the PEFR data.

All of these come from one repeated-measures analysis of variance (ANOVA),
with subjects and visits as its two factors, as Weir sets out. The visits F
test is the test for bias; with two visits it is the paired t-test squared,
and √(error mean square) is the SD of the differences divided by √2. In a
between-group comparison, unreliability shrinks the observed effect size by
about √ICC, so the sample size needed grows roughly as 1/ICC. In an analysis
of covariance (ANCOVA) of the retest on the baseline, the slope is close to
the ICC when the two visits have similar spread. Its residual SD, about
SD × √(1 − ICC²), is the standard error of prediction that Weir says should
strictly replace SEM × √2 in the MDC.
A linear mixed model with a random intercept per subject gives the same
quantities: the ICC is the subject variance over the total, and the residual
SD is the error-only SEM.

`tests/testICCRelation.m` checks each statement in this section: the exact
ones on the PEFR data, the "about" ones by seeded simulation, and the mixed
model with `fitlme` where the Statistics and Machine Learning Toolbox is
installed.

## Why CCC and not just Pearson r

Pearson r measures whether two variables move together linearly. It is blind to
systematic offsets and scale differences. Two methods can correlate at r = 0.99
while one consistently reads higher than the other. The CCC penalises that
departure from the identity line.

## Related MATLAB code

`concordance` is not the first MATLAB code for agreement, and it did not get there first on the interval either.

- **`f_CCC`** (Matthew, 2018; File Exchange 66896, MIT licence) computes Lin's CCC with a confidence interval, returning it in the form
  of R's `DescTools::CCC`, and its source quotes R's output for one example. Reading its source, its variance formula is the one
  `concordance` uses since 1.1.0. Earlier versions of `concordance` had that formula wrong.
- **Intraclass Correlation Coefficient (ICC)** (Salarian, 2016; File Exchange 22099, version 1.3.1) computes six forms of the ICC with
  intervals and a test. Its absolute-agreement form `'A-1'` is the ICC that the CCC maps to above.

What `concordance` adds is mostly checking: stored and live comparison with `DescTools`, a coverage simulation, and tests that
deliberately break the code (see Validation). We have not run either of the two packages against it.

## References

- Lin LI-K (1989). A concordance correlation coefficient to evaluate
  reproducibility. Biometrics 45(1):255-268. doi:10.2307/2532051
- Lin LI-K (2000). A note on the concordance correlation coefficient.
  Biometrics 56(1):324-325. doi:10.1111/j.0006-341X.2000.00324.x (A letter,
  printed under "Corrections".)
- Carrasco JL, Jover L (2003). Estimating the generalized concordance
  correlation coefficient through variance components. Biometrics
  59(4):849-858. doi:10.1111/j.0006-341X.2003.00099.x
- McBride GB (2005). A proposal for strength-of-agreement criteria for Lin's
  concordance correlation coefficient. NIWA Client Report HAM2005-062.
- McGraw KO, Wong SP (1996). Forming inferences about some intraclass
  correlation coefficients. Psychological Methods 1(1):30-46.
  doi:10.1037/1082-989X.1.1.30
- Weir JP (2005). Quantifying test-retest reliability using the intraclass
  correlation coefficient and the SEM. Journal of Strength and Conditioning
  Research 19(1):231-240. PMID 15705040, https://pubmed.ncbi.nlm.nih.gov/15705040/
- Bland JM, Altman DG (1986). Statistical methods for assessing agreement
  between two methods of clinical measurement. Lancet 327:307-310. (Source of
  the PEFR data and of the limits of agreement.)
- Bland JM, Altman DG (1999). Measuring agreement in method comparison studies.
  Statistical Methods in Medical Research 8(2):135-160.
  doi:10.1177/096228029900800204
- Bland JM, Altman DG (2007). Agreement between methods of measurement with
  multiple observations per individual. Journal of Biopharmaceutical Statistics
  17(4):571-582. doi:10.1080/10543400701329422
- Lehnert B (2015). BlandAltmanLeh: Plots (Slightly Extended) Bland-Altman Plots.
  R package version 0.3.1. doi:10.32614/CRAN.package.BlandAltmanLeh
- Signorell A (2025). DescTools: Tools for Descriptive Statistics. R package
  version 0.99.60.
- Koo TK, Li MY (2016). A guideline of selecting and reporting intraclass
  correlation coefficients for reliability research. Journal of Chiropractic
  Medicine 15(2):155-163. doi:10.1016/j.jcm.2016.02.012
- Matthew R (2018). f_CCC. MATLAB Central File Exchange 66896. https://www.mathworks.com/matlabcentral/fileexchange/66896-f_ccc
  (https://github.com/robertpetermatthew/f_CCC)
- Salarian A (2016). Intraclass Correlation Coefficient (ICC), version 1.3.1. MATLAB Central File Exchange 22099.
  https://www.mathworks.com/matlabcentral/fileexchange/22099-intraclass-correlation-coefficient-icc

## Origin

Extracted and generalised from `linCCC_v001.m`, an internal function of
[velocity-curvature-power-law-simulation](https://github.com/dagmarfraser/velocity-curvature-power-law-simulation)
(University of Birmingham, School of Psychology). Changes are recorded in
`CHANGELOG.md`. `concordance` has no dependency back on that project.

## License

MIT. See `license.txt`.
