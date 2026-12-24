\name{gs_interpolate_multi}
\alias{gs_interpolate_multi}
\title{Fit multivariate cokriging under an LMC (predict with gs_predict())}
\usage{
gs_interpolate_multi(data,
    primary,
    secondary,
    method = "cok",
    variogram = "auto.lmc",
    engine = "gstat",
    ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{primary}{Primary variable.}
\item{secondary}{Secondary variable.}
\item{method}{Multivariate method name (default "cok", cokriging).}
\item{variogram}{Variogram declaration: "auto.lmc" (default) or a fitted LMC declaration.}
\item{engine}{Cokriging engine name (default "gstat").}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatFit object (method "cok"); no surface is returned directly.
}
\description{
Fit multivariate cokriging under an LMC (predict with gs_predict()).
}
\details{
Module: Multivariate and advanced kriging. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_cross_variogram}}, \code{\link{gs_lmc}}, \code{\link{gs_indicator}}, \code{\link{gs_probability}}, \code{\link{gs_disjunctive}}, \code{\link{gs_check_bivariate}}, \code{\link{GeoStatLMC}}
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
gs_interpolate_multi(d, "pH", "clay")
}
