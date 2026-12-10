# Validation notes

## Executed checks

- The v0.3.0 R source files and Base R smoke tests were executed successfully in a WebAssembly R runtime, and `tools::checkRd()` completed for the package help file.
- Tests cover logarithmic means, exact LMDI, additive contribution, entering and exiting groups, losses, profit sign changes, zero-rate comparisons, and nonpositive LMDI inputs.
- Portfolio tests cover exact reconstruction of the change in overall profit per TEU, entering and exiting groups in `freight_mix()`, group shares, top-N share, HHI, and effective group count in `freight_concentration()`.
- The fictional v0.3.0 demo was executed successfully and produced all 19 expected CSV files. Mix effects, within-group yield effects, concentration shares, top-N share, HHI, and effective group count were independently recomputed from the returned group tables and matched within floating-point tolerance.
- The v0.2.0 full demo was executed locally against a private operational report. Neither that report nor its customer-level results are included in this repository.
- Additive department contributions were independently recomputed from the private input with a second implementation.
- The optional two-factor scale-yield LMDI was independently recomputed and matched within floating-point tolerance.
- The two-proportion z-test, Welch t-test, and Wilcoxon/Mann-Whitney sensitivity result were independently recomputed.
- Public example files under `inst/extdata/` are entirely fictional.

## Interpretation scope

- Additive contribution and LMDI are accounting decompositions, not causal attribution.
- Statistical period comparisons are observational, not randomized experiments.
- SVIP output is a candidate list for business and finance review, not an automatic credit or final-SVIP decision.

## Native package check

A workflow is prepared in the release source archive, but it is not currently enabled in the public repository because the publishing credential lacks GitHub's `workflow` scope. No native `R CMD check` result is claimed. The included Base R and testthat suites are available for an independent native run.

## Data-protection review

The public repository is limited to R source, documentation, tests, and fictional examples. Private input CSV files, Excel reports, result workbooks, customer lists, local demo outputs, raw-data directories, and private validation reports are excluded.
