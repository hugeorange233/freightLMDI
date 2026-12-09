# freightLMDI 0.2.0

- Added `freight_contribution()` as the default additive business diagnostic.
- Additive contributions support losses, sign changes, new groups, and exited groups without imposing a product identity.
- Changed `freight_lmdi(model = "profit")` to the simpler two-factor identity `profit = TEU * profit per TEU`.
- Moved the former three-factor template to `freight_lmdi(model = "profit_three_factor")` and labelled it as a method demonstration, not independent causal drivers.
- Expanded tests and real-data validation; real data remains excluded from the public repository.

# freightLMDI 0.1.0

- Added exact LMDI-I decomposition for positive multiplicative identities.
- Added freight TEU and profit templates.
- Added pooled two-proportion z-tests, Welch tests, and Wilcoxon sensitivity checks.
- Added broad SVIP candidate scoring with missing-dimension re-weighting.
- Added data diagnostics, exclusion reasons, and independent demo verification.
