\name{agriGeoStatFlow-classes}
\alias{agriGeoStatFlow-classes}
\title{S7 classes used by agriGeoStatFlow}
\description{
S7 classes representing model specifications, fitted models, empirical and fitted
variograms,
preprocessing records, prediction products, validation results, comparisons,
diagnostics, and
training/test partitions, sampling designs, linear models of coregionalization,
spatial-resampling specifications, stochastic simulation products, bootstrap refit
distributions, uncertainty summaries, Bayesian prior specifications, and SPDE mesh
specifications, automated-search spaces, and auditable automated-search portfolios.
Spatial observations remain in standard \code{sf} and \code{stars}
containers rather than being copied into a package-specific raw-data class.
}
\details{
Users normally construct these objects through exported helper functions rather than by
calling the
class constructors directly. Backend objects are retained inside fitted wrappers and can
be obtained
with \code{gs_engine_fit()}.
}
\keyword{classes}
