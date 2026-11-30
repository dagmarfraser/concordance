# Validation checks (v001, 2026-11-30)

Run from the repository root; saved results are in `outputs/` (local paths replaced by `<repo>`, `<legacy>`).

| Script | Command | Output |
|---|---|---|
| `descToolsReference_v001.R` | `Rscript validation/descToolsReference_v001.R` | `descToolsReference_v001.txt` |
| `runSuite_v001.m` | `matlab -batch "cd validation; runSuite_v001"` | `suiteAfterFix_v001.txt`, `suiteAfterFix_legacy_v001.txt` (CONCORDANCE_LEGACY_DIR set) |
| `coverageCheck_v001.m` | `coverageCheck_v001("ce2f616")`, `coverageCheck_v001()` | `coverageCheck_v001_<ref>.txt` |
| `mutationCheck_v001.m` | `mutationCheck_v001("ce2f616")`, `mutationCheck_v001()` | `mutationCheck_v001_<ref>.txt` |

`testsAgainstUnfixed_v001.txt` is the new `tests/testLinCCC.m` run against the unfixed `toolbox/linCCC.m` of ce2f616 (7 failures).
