# S7 classes used by agriGeoStatFlow

S7 classes representing model specifications, fitted models, empirical
and fitted variograms, preprocessing records, prediction products,
validation results, comparisons, diagnostics, and training/test
partitions, sampling designs, linear models of coregionalization,
spatial-resampling specifications, stochastic simulation products,
bootstrap refit distributions, uncertainty summaries, Bayesian prior
specifications, and SPDE mesh specifications, automated-search spaces,
and auditable automated-search portfolios. Spatial observations remain
in standard `sf` and `stars` containers rather than being copied into a
package-specific raw-data class.

## Details

Users normally construct these objects through exported helper functions
rather than by calling the class constructors directly. Backend objects
are retained inside fitted wrappers and can be obtained with
[`gs_engine_fit()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md).
