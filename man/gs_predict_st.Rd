\name{gs_predict_st}
\alias{gs_predict_st}
\title{Predict from a spatiotemporal fit over space-time locations}
\usage{
gs_predict_st(object,
    newdata,
    type = c("prediction",
    "se"),
    neighborhood = NULL,
    chunk_size = NULL,
    ...)
}
\arguments{
\item{object}{A spatiotemporal GeoStatFit from gs_fit_st().}
\item{newdata}{Locations (sf points or stars grid) at which to predict.}
\item{type}{Product type: "prediction" (default) or "se".}
\item{neighborhood}{Neighbourhood specification (see nb()).}
\item{chunk_size}{Prediction chunk size in rows; honoured for sf point prediction (stars grids are refused, not silently unchunked).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatSurface object for stars temporal grids; sf points with prediction/se columns for point newdata.
}
\description{
Predict from a spatiotemporal fit over space-time locations.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Point (sf) prediction and stars temporal-grid prediction are both supported; the example uses a temporal grid.
}
\seealso{
\code{\link{st_spec}}, \code{\link{st_cov}}, \code{\link{gs_variogram_st}}, \code{\link{gs_fit_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STSpec}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
}
\references{
Gräler, B., Pebesma, E. & Heuvelink, G. (2016). Spatio-temporal interpolation using gstat. The R Journal, 8, 204-218. doi:10.32614/RJ-2016-014
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
d <- d[1:8, ]
dst <- do.call(rbind, lapply(1:4, function(i) {
  w <- d; w$date <- as.Date("2026-01-01") + (i - 1) * 30
  w$pH <- w$pH + 0.05 * i; w
}))
vst <- gs_variogram_st(dst, "pH", st_spec(date, units = "days"),
                       temporal_lags = 0:3)
cov <- st_cov("separable", sill = 4,
              space = vgm_spec("Exp", psill = 1, range = 100),
              time = vgm_spec("Exp", psill = 1, range = 2))
fit_st <- gs_fit_st(vst, covariance = cov)
tgrid <- gs_temporal_grid(d, times = as.Date(c("2026-05-01", "2026-06-01")),
                          spatial_grid = gs_prediction_grid(d, nx = 5, ny = 4))
gs_predict_st(fit_st, tgrid)
}
