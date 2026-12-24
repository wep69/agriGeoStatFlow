\name{gs_lmc}
\alias{gs_lmc}
\title{Fit a linear model of coregionalization (common range estimated)}
\usage{
gs_lmc(empirical,
    models = c("Sph"),
    fit_method = "gstat",
    constraints = "positive_semidefinite",
    ...)
}
\arguments{
\item{empirical}{Multivariate empirical cross-variogram from gs_cross_variogram().}
\item{models}{Variogram model structure name(s) (e.g. "Sph", "Exp", "Mat"); nested structures are declared explicitly.}
\item{fit_method}{LMC fitting method; only "gstat" is supported.}
\item{constraints}{LMC constraint declaration; only "positive_semidefinite" is supported (coregionalization matrices kept PSD).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatLMC object.
}
\description{
Fit a linear model of coregionalization (common range estimated).
}
\details{
Module: Multivariate and advanced kriging. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_cross_variogram}}, \code{\link{gs_interpolate_multi}}, \code{\link{gs_indicator}}, \code{\link{gs_probability}}, \code{\link{gs_disjunctive}}, \code{\link{gs_check_bivariate}}, \code{\link{GeoStatLMC}}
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
d$clay <- 300 + 20 * (d$pH - 5.4) + 5 * sin(d$y / 90)
cross <- gs_cross_variogram(d, "pH", "clay", lag = 75, n_lags = 6)
gs_lmc(cross)
}
