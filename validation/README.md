# Validation checks (v1.1.0, 2026-11-30)

Run from the repository root; saved results are in `outputs/` (local paths replaced by `<repo>`, `<legacy>`, `<home>`).

| Script | Command | Output |
|---|---|---|
| `runSuite_v001.m` | `matlab -batch "cd validation; runSuite_v001"` | `suite_v110.txt`, `suite_v110_legacy.txt` (CONCORDANCE_LEGACY_DIR set) |
| `mutationCheck_v002.m` | `mutationCheck_v002()` | `mutationCheck_v110.txt` |
| `coverageCheck_v002.m` | `coverageCheck_v002()` | `coverageCheck_v002_worktree.txt` |
| `checkDocsRun_v001.m` | `checkDocsRun_v001()` | `checkDocsRun_v110.txt` |
| `checkReadmeQuickStart_v001.m` | `checkReadmeQuickStart_v001()` | `checkReadmeQuickStart_v110.txt` |
| `descToolsReference_v001.R` | `Rscript validation/descToolsReference_v001.R` | `descToolsReference_v001.txt` |

Record of the interval defect (code at ce2f616): `coverageCheck_v001("ce2f616")`, `mutationCheck_v001("ce2f616")`,
with outputs `*_ce2f616.txt`. `*_v001_worktree.txt` and `suiteAfterFix*` are the first fix (18b8624);
`mutationCheck_v001()` no longer runs on current code, use v002. `testsAgainstUnfixed_v00N.txt` are new tests run
before the matching code change.

A test file that fails to load makes `runtests` report only the remaining files: check the test count (36).
