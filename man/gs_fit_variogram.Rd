\name{gs_fit_variogram}
\alias{gs_fit_variogram}
\title{Fit a variogram model to the empirical variogram (with computed envelope when declared)}
\usage{
gs_fit_variogram(spec, empirical, weights = c("cressie", "equal"), ...)
}
\arguments{
\item{spec}{A VariogramSpec from vgm_spec().}
\item{empirical}{Empirical variogram from gs_variogram().}
\item{weights}{Fitting-weight scheme: "cressie" (default) or "equal".}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatVariogramFit object.
}
\description{
Fit a variogram model to the empirical variogram (with computed envelope when declared).
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}, \code{\link{GeoStatFit}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
emp <- gs_variogram(d, "pH", lag = 75, n_lags = 6)
gs_fit_variogram(vgm_spec("Sph"), emp)
}
