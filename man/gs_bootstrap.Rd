\name{gs_bootstrap}
\alias{gs_bootstrap}
\title{Bootstrap uncertainty (predictive bootstrap; coverage labelled, approx. 0.90 in known-truth checks)}
\usage{
gs_bootstrap(object,
    newdata = NULL,
    n = 999L,
    scheme = c("variogram",
    "parametric",
    "spatial_blocks"),
    level = 0.95,
    seed = NULL,
    ...)
}
\arguments{
\item{object}{A GeoStatFit to bootstrap.}
\item{newdata}{Prediction locations/grid for the bootstrap surface (NULL = data locations).}
\item{n}{Number of bootstrap replicates (default 999; small values suit examples).}
\item{scheme}{Bootstrap scheme: "variogram", "parametric" or "spatial_blocks".}
\item{level}{Nominal interval/coverage level in (0, 1); realised coverage is labelled, not assumed equal to nominal (stored on S7 result classes).}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatBootstrap object.
}
\description{
Bootstrap uncertainty (predictive bootstrap; coverage labelled, approx. 0.90 in known-truth checks).
}
\details{
Module: Resampling, simulation and uncertainty. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Calibration is labelled, not assumed: the predictive bootstrap covered at about 0.90 for a nominal 0.95 in known-truth simulation (Phase 1), and conformal coverage is marginal under the named exchangeability/estimand declaration only - never conditional on location, and it can collapse under regime shift. Interval source and estimand are stored and must be read before interpreting.
}
\seealso{
\code{\link{spcv_blocks}}, \code{\link{spcv_kmeans}}, \code{\link{spcv_buffer}}, \code{\link{spcv_ltlo}}, \code{\link{gs_simulate}}, \code{\link{gs_uncertainty}}, \code{\link{SpatialCVSpec}}, \code{\link{GeoStatSimulation}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
grid <- gs_prediction_grid(d, nx = 10, ny = 8)
gs_bootstrap(fit, grid, n = 20, seed = 1)
}
