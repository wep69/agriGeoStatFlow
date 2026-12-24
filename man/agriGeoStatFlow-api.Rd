\name{agriGeoStatFlow-api}
\alias{agriGeoStatFlow-api}
\title{agriGeoStatFlow 1.3.0 public API}
\description{
Public functions for data normalization, CRS and geometry checks, exploratory spatial
data analysis,
variography, reversible preprocessing, deterministic interpolation, classical kriging,
prediction,
cross-validation, withheld validation, model comparison, diagnostics, spatial sampling
design, multivariate geostatistics, advanced kriging, and engine inspection.
}
\details{
The API is organized around a specification-then-fit grammar. Functions return standard
\code{sf} or
\code{stars} data where appropriate and S7 specification, fit, validation, or product
objects when
provenance and model state must be retained. Phase 3B (1.3.0) adds the Bayesian layer
with per-engine prior translation (declared priors an engine cannot honour are errors),
mandatory sampling diagnostics that warn downstream, posterior HDI/pd/ROPE
(rope_pct/rope_proportion are proportions in [0,1]), decision products (exceedance,
ccdf, expected_loss, management_zones) labelled posterior_probability vs
ensemble_frequency, and labelled conformal intervals requiring named
exchangeability/estimand declarations. Version 0.7.0 additionally provides engine-aware
Bayesian prior, mesh, fitting, prediction, predictive-checking, diagnostics, and
compatible PSIS-LOO workflows. Numerical geostatistical kernels are
delegated primarily to \pkg{gstat}; deterministic polynomial and radial-basis helpers
are documented
in the package vignettes.

Phase 1 contracts (1.0.2 development line): universal kriging estimates its
variogram from trend residuals, never the raw response; LMC and probability
kriging estimate their common range; anisotropy \code{rotation} in
\code{aniso()} is the azimuth of the major axis, clockwise from north, held
fixed and recorded; \code{meas_error} passed to \code{gs_spec()} produces
filtered (latent-signal) prediction, \code{decluster} weights enter
empirical-variogram estimation, ellipse/sector neighborhoods and
\code{chunk_size} are honoured for \code{sf} point prediction, and
unsupported combinations are explicit errors rather than silent no-ops.
Back-transformations enforce their domain (out-of-domain values are
\code{NA} with a counted warning) and NST tails extrapolate linearly by
default instead of truncating to the observed extremes. Nested
(multi-structure) univariate variograms declared in \code{vgm_spec()} are
fitted as declared. Replicated locations are averaged (mean response and
covariates, counts in the fit provenance) for kriging/IDW prediction,
because two or more duplicated locations make the kriging system
singular; the stored data, empirical variogram and CV folds keep every
row, and declared \code{meas_error} instead filters each replicate
separately.

Phase 3A contracts (1.2.0 development line): probabilistic calibration
(CRPS, interval score, PIT, coverage by level with MCSE) over CV,
simulation and predictive bootstrap, labelled by source; declared
validation estimands with NNDM/kNNDM distance-matched folds; Geo-ML
anti-leakage guards and AOA as the declared prediction default; robust
variogram estimators (Cressie-Hawkins, median) and calculated pointwise
envelopes stored in \code{diagnostics$envelope}; fold-bootstrap criterion
uncertainty in comparisons/automated search/tuning, with \code{NA} and a
named status where no replicate structure exists. No public API is added:
behaviour enters through existing verbs, spec/\code{...} declarations, new
columns and metadata.
}
\seealso{\code{vignette("v00-foundations-to-advanced-tutorial", package =
"agriGeoStatFlow")}}
\keyword{spatial}
