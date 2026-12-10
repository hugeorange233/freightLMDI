# freightLMDI 0.3.0

- Added `freight_mix()` for customer, lane, and department portfolio analysis. It separates changes in profit per TEU into TEU-share mix effects and within-group yield effects.
- Added `freight_concentration()` with group shares, ranks, top-N share, HHI, and effective group count.
- Added `profit_per_job` to `freight_aggregate()` output.
- Added tests for mix reconciliation, entering and exiting portfolio groups, and concentration metrics.
- Rewrote package documentation around freight KPIs, formulas, and executable workflows.

# freightLMDI 0.2.0

- Added `freight_contribution()` for period changes by business group.
- Added support for losses, sign changes, new groups, and exited groups.
- Added two-factor profit and TEU templates in `freight_lmdi()`.
- Expanded tests and private-data validation; private data remains excluded from the public repository.

# freightLMDI 0.1.0

- Added exact LMDI-I decomposition for positive multiplicative identities.
- Added freight TEU and profit templates.
- Added pooled two-proportion z-tests, Welch tests, and Wilcoxon sensitivity checks.
- Added broad SVIP candidate scoring with missing-dimension re-weighting.
- Added data diagnostics, exclusion reasons, and independent demo verification.
