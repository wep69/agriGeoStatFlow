\name{gs_uncertainty}
\alias{gs_uncertainty}
\title{Uncertainty and decision products (intervals, exceedance, conformal, zones) with labelled estimands}
\usage{
gs_uncertainty(object,
    type = c("se",
    "interval",
    "simulation",
    "coverage",
    "calibration",
    "exceedance",
    "ccdf",
    "expected_loss",
    "management_zones",
    "posterior_hdi",
    "conformal"),
    level = 0.95,
    ...)
}
\arguments{
\item{object}{A bootstrap/simulation/CV/surface object carrying the uncertainty source.}
\item{type}{Uncertainty/decision product type (interval, exceedance, conformal, ...); the label and estimand are stored.}
\item{level}{Nominal interval/coverage level in (0, 1); realised coverage is labelled, not assumed equal to nominal (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatUncertainty object.
}
\description{
Uncertainty and decision products (intervals, exceedance, conformal, zones) with labelled estimands.
}
\details{
Module: Resampling, simulation and uncertainty. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Calibration is labelled, not assumed: the predictive bootstrap covered at about 0.90 for a nominal 0.95 in known-truth simulation (Phase 1), and conformal coverage is marginal under the named exchangeability/estimand declaration only - never conditional on location, and it can collapse under regime shift. Interval source and estimand are stored and must be read before interpreting.
}
\seealso{
\code{\link{spcv_blocks}}, \code{\link{spcv_kmeans}}, \code{\link{spcv_buffer}}, \code{\link{spcv_ltlo}}, \code{\link{gs_simulate}}, \code{\link{gs_bootstrap}}, \code{\link{SpatialCVSpec}}, \code{\link{GeoStatSimulation}}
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
boot <- gs_bootstrap(fit, grid, n = 20, seed = 1)
gs_uncertainty(boot, type = "interval", level = 0.95)
}
