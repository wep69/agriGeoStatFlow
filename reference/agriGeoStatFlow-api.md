# agriGeoStatFlow 0.7.0 public API

Public functions for data normalization, CRS and geometry checks,
exploratory spatial data analysis, variography, reversible
preprocessing, deterministic interpolation, classical kriging,
prediction, cross-validation, withheld validation, model comparison,
diagnostics, spatial sampling design, multivariate geostatistics,
advanced kriging, and engine inspection.

## Details

The API is organized around a specification-then-fit grammar. Functions
return standard `sf` or `stars` data where appropriate and S7
specification, fit, validation, or product objects when provenance and
model state must be retained. Version 0.7.0 additionally provides
engine-aware Bayesian prior, mesh, fitting, prediction,
predictive-checking, diagnostics, and compatible PSIS-LOO workflows.
Numerical geostatistical kernels are delegated primarily to gstat;
deterministic polynomial and radial-basis helpers are documented in the
package vignettes.

## See also

[`vignette("v00-foundations-to-advanced-tutorial", package = "agriGeoStatFlow")`](https://wep69.github.io/agriGeoStatFlow/articles/v00-foundations-to-advanced-tutorial.md)
