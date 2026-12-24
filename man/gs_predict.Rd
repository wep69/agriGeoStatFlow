\name{gs_predict}
\alias{gs_predict}
\title{Predict from a fitted model at new locations (one declared product type per call)}
\usage{
gs_predict(object,
    newdata,
    type = c("prediction",
    "se",
    "probability",
    "se_indicator",
    "quantile"),
    ...,
    chunk_size = NULL,
    quantiles = NULL)
}
\arguments{
\item{object}{A GeoStatFit to predict from.}
\item{newdata}{Locations (sf points or stars grid) at which to predict.}
\item{type}{Product type: "prediction" (default), "se", "probability", "se_indicator" or "quantile" (Geo-ML only). SE is a separate surface requested with type = "se".}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
\item{chunk_size}{Prediction chunk size in rows; honoured for sf point prediction (stars grids are refused, not silently unchunked).}
\item{quantiles}{Quantile levels for Geo-ML QRF fits only (refused otherwise).}
}
\value{
A GeoStatSurface object for grid prediction (sf points for point prediction). Prediction SE is a separate call with type = "se"; the default surface carries only the prediction attribute.
}
\description{
Predict from a fitted model at new locations (one declared product type per call).
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}, \code{\link{GeoStatFit}}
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
