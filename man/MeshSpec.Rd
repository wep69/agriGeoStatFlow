\name{MeshSpec}
\alias{MeshSpec}
\title{S7 class storing a mesh proposal and provenance}
\usage{
MeshSpec(strategy = character(0),
    max_edge = integer(0),
    cutoff = integer(0),
    offset = integer(0),
    crs = NULL,
    engine_object = NULL,
    provenance = NULL)
}
\arguments{
\item{strategy}{Declared strategy name.}
\item{max_edge}{Maximum mesh edge lengths (inner/outer).}
\item{cutoff}{Stored mesh cutoff distance.}
\item{offset}{Mesh/domain offset distances.}
\item{crs}{Coordinate reference system (EPSG code or CRS object); projected metre coordinates are required for distances.}
\item{engine_object}{Stored engine object (backend fit/mesh), retained for provenance.}
\item{provenance}{Provenance record stored with the object.}
}
\value{
A MeshSpec object.
}
\description{
S7 class storing a mesh proposal and provenance.
}
\details{
Module: Bayesian model-based geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Prior meaning is engine-specific: the same prior_spec() is a PC prior on practical range in INLA/sdmTMB, a lognormal on the GP length scale in brms, and inverse-gamma variance priors in spBayes. Declared priors an engine cannot honour are errors unless explicitly allowed. INLA posterior surfaces are latent/response-mean posteriors (observation noise excluded). FAILED diagnostics warn downstream.
}
\seealso{
\code{\link{prior_spec}}, \code{\link{mesh_auto}}, \code{\link{gs_bayes}}, \code{\link{gs_prior_predictive}}, \code{\link{gs_posterior_predict}}, \code{\link{gs_pp_check}}, \code{\link{gs_loo}}, \code{\link{gs_bayes_diagnostics}}
}
\references{
Lindgren, F., Rue, H. & Lindström, J. (2011). An explicit link between Gaussian fields and Gaussian Markov random fields: the stochastic partial differential equation approach. JRSS-B, 73, 423-498 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
mesh_auto(d, strategy = "balanced")
}
