\name{GeoStatSurface}
\alias{GeoStatSurface}
\title{S7 class storing a prediction surface and its provenance}
\usage{
GeoStatSurface(data = NULL, type = character(0), provenance = NULL)
}
\arguments{
\item{data}{Stored prediction product (sf points or stars grid) with the declared attribute(s).}
\item{type}{Declared product/estimand type (e.g. gs_predict() "prediction"/"se"/"probability"; gs_uncertainty() interval/exceedance/conformal/...); the label is stored and never relabelled downstream. In gs_pp_check() the check type; in gs_plot() the plot type (NULL = default for the object).}
\item{provenance}{Provenance record stored with the object.}
}
\value{
A GeoStatSurface object.
}
\description{
S7 class storing a prediction surface and its provenance.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}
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
fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
grid <- gs_prediction_grid(d, nx = 10, ny = 8)
gs_predict(fit, grid)
}
