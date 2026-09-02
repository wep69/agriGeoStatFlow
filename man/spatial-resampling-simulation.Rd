\name{spatial-resampling-simulation}
\alias{spatial-resampling-simulation}
\title{Spatial resampling, simulation, bootstrap, and uncertainty}
\description{Version 0.6.0 workflow helpers for dependence-aware validation and explicit stochastic uncertainty products.}
\usage{
spcv_blocks(size = NULL, k = NULL, reps = 1L, buffer = 0)
spcv_kmeans(k = 5L, reps = 1L, scale = TRUE)
spcv_buffer(radius, reps = NULL, leave_one = TRUE)
spcv_ltlo(space_group = NULL, time_group = NULL, buffer_space = 0, buffer_time = 0)
gs_simulate(object, newdata, nsim = 100L, conditional = TRUE, engine = NULL, seed = NULL, ...)
gs_bootstrap(object, newdata = NULL, n = 999L, scheme = c("variogram", "parametric", "spatial_blocks"), level = 0.95, seed = NULL, ...)
gs_uncertainty(object, type = c("se", "interval", "simulation", "coverage"), level = 0.95, ...)
}
\details{
Spatial cross-validation refits the spatial model within each training fold. Conditional simulation is delegated to \pkg{gstat}. The restricted unconditional simulator is dense, two-dimensional, isotropic, and intended for validated parametric workflows rather than large-grid production. The variogram bootstrap refits covariance from parametric simulations while retaining the observed response; the parametric bootstrap refits both simulated response and covariance. Spatial-block refit distributions are labelled explicitly and are not presented as iid bootstrap samples. Uncertainty sources remain separate in \code{GeoStatUncertainty} objects.
}
\keyword{spatial}
