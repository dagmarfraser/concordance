# Validation checks

Run from the repository root; saved results are in `outputs/` (local paths replaced by `<repo>`, `<home>`).
The scripts print their results; each output file is the console text of one run.

| Script | Command | Output |
|---|---|---|
| `runSuite.m` | `matlab -batch "cd validation; runSuite"` | `suite.txt` |
| `mutationCheck.m` | `mutationCheck()` | `mutationCheck.txt` |
| `coverageCheck.m` | `coverageCheck()` | `coverageCheck.txt`, `coverageCheckManifest.csv` (three master seeds, one substream per cell) |
| `limitsCoverageCheck.m` | `limitsCoverageCheck()` | `limitsCoverageCheck.txt`, `limitsCoverageCheckManifest.csv` |
| `checkDocsRun.m` | `checkDocsRun()` | `checkDocsRun.txt` |
| `checkReadmeQuickStart.m` | `checkReadmeQuickStart()` | `checkReadmeQuickStart.txt` |
| `descToolsReference.R` | `Rscript validation/descToolsReference.R` | `descToolsReference.txt` |
| `blandAltmanReference.R` | `Rscript validation/blandAltmanReference.R` | `blandAltmanReference.txt` |

Record of the interval defect (code at ce2f616): `coverageCheck_ce2f616.txt` and `mutationCheck_ce2f616.txt`, made by
the earlier scripts `coverageCheck_v001("ce2f616")` and `mutationCheck_v001("ce2f616")`, which are at tag `v1.1.0`.
`testsAgainstUnfixedInterval.txt` and `testsAgainstUnfixedWarnings.txt` are new tests run before the matching code
change (the interval fix, then the small-sample and CompareR warnings).

Up to v1.1.1 these files carried version suffixes (`runSuite_v001.m`, `suite_v110.txt` and so on); the CHANGELOG lists
the old names, and tag `v1.1.1` holds them.

A test file that fails to load makes `runtests` report only the remaining files: check the test count against `suite.txt`.
