# concordance

A small, standalone MATLAB toolbox for Lin's Concordance Correlation
Coefficient (CCC): a measure of agreement between two continuous
variables, distinct from (and stricter than) Pearson correlation -- two
variables can correlate perfectly while disagreeing completely, and CCC
catches that where Pearson's r doesn't.

Originally written for a kinematics research project
([velocity-curvature-power-law-simulation](https://github.com/dagmarfraser/velocity-curvature-power-law-simulation)),
then generalised into this standalone, dependency-light package.

**Status:** v1.0.1 (2026-07-27).

---

## What's in it

One function: `linCCC.m` -- computes CCC, its confidence interval, and a
precision/accuracy decomposition (Pearson r and bias correction Cb).
Optionally cross-validates against R's `DescTools::CCC()` for an
independent second opinion, via `CompareR=true`.

The core computation needs no R; the confidence interval uses `norminv`
(Statistics and Machine Learning Toolbox). `CompareR` needs R with the
DescTools package. If either is missing, or the R call fails, it warns and
returns `rInfo.available = false`; it never errors and never skips silently.
Set the environment variable `CONCORDANCE_RSCRIPT` to point at a particular
Rscript. **`CompareR` is untested on Windows:** there it warns
(`linCCC:CompareRUntestedWindows`) and attempts the call.

`linCCC` errors on constant or `Inf` input, and warns
(`linCCC:SmallSample`) below 20 pairs, where the interval is approximate.

**Correction:** versions up to v1.0.1 returned a wrong confidence interval,
far too wide. Recompute any interval obtained from them. Point values (CCC,
r, Cb) were not affected.

## Installation

```matlab
addpath('/path/to/concordance/toolbox');
```

## Quick example

```matlab
methodA = randn(30, 1) * 10 + 100;
methodB = methodA + randn(30, 1) * 3;

result = linCCC(methodA, methodB);
fprintf('CCC = %.4f\n', result.ccc);

% Or with no output argument, for a printed interpretation:
linCCC(methodA, methodB);
```

See `doc/GettingStarted.m` for a full tour, and
`examples/AgreementAnalysisWorkedExample.m` for a realistic
method-comparison scenario distinguishing good agreement from systematic
bias and proportional (scale) bias.

## Why CCC and not just Pearson r

Pearson r measures whether two variables move together linearly -- it's
blind to systematic offsets or scale differences. Two measurement methods
can correlate at r=0.99 while one consistently reads higher than the
other; Pearson won't flag this, but CCC will, because CCC specifically
penalises deviation from the 45-degree identity line, not just linear
association. See `doc/GettingStarted.m` for a worked demonstration of
exactly this.

## Validation

What is checked, and against what:

- **CCC, confidence bounds, Cb and shifts** against stored R
  `DescTools::CCC()` 0.99.60 values (Bland-Altman PEFR data and cases with
  location shift, scale shift, negative agreement and several levels), and
  against live R when present.
- **Interval coverage** by seeded simulation with a known CCC: the nominal 95%
  interval covered 91.3 to 95.3% for n = 10 to 100, lowest at small n,
  bivariate normal data only.
- **Mathematical properties:** closed forms, symmetry, `ccc = r * Cb`,
  behaviour at |CCC| = 1 and zero correlation.
- **Mutation checks:** deliberate errors in a copy of the code must be caught
  by the tests.

The scripts and their saved output are in `validation/`. Comparison with the
original internal function covers point values only and is not validation.

## Testing

```matlab
results = runtests('/path/to/concordance/tests');
```

Live R tests are skipped when Rscript is unavailable, and the legacy
comparison is skipped unless `CONCORDANCE_LEGACY_DIR` is set; the stored
references run everywhere.

## Credits

- Lin LI-K (1989). A concordance correlation coefficient to evaluate
  reproducibility. Biometrics 45(1):255-268.
- Lin LI-K (2000). A note on the concordance correlation coefficient.
  Biometrics 56(1):324-325. [Correction to the variance formula]
- McBride GB (2005). A proposal for strength-of-agreement criteria for
  Lin's concordance correlation coefficient. NIWA Client Report.
- Bland JM, Altman DG (1986). Statistical methods for assessing agreement
  between two methods of clinical measurement. Lancet 327:307-310.
  (Source of the canonical PEFR validation dataset.)
- Signorell A (2025). DescTools: Tools for Descriptive Statistics. R
  package version 0.99.60. (Reference implementation for `CompareR`;
  version as verified installed and tested against on this machine,
  2026-07-20.)

## Origin

Extracted and generalised from `linCCC_v001.m`, an internal function of
[velocity-curvature-power-law-simulation](https://github.com/dagmarfraser/velocity-curvature-power-law-simulation)
(University of Birmingham, School of Psychology). Each
extraction/generalisation change is documented in `linCCC.m`'s own
docstring and in `CHANGELOG.md`. `concordance` has no dependency back on
that project.

## License

MIT. See `license.txt`.
