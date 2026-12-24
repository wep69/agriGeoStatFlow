\name{gs_variogram_st}
\alias{gs_variogram_st}
\title{Empirical spatiotemporal variogram}
\usage{
gs_variogram_st(data,
    response,
    st,
    spatial_lags = NULL,
    temporal_lags = NULL,
    cutoff = NULL,
    ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{st}{Spatiotemporal specification/object.}
\item{spatial_lags}{Spatial lag width, or increasing lag boundaries, for the ST variogram (NULL = data-derived).}
\item{temporal_lags}{Temporal lags (in the declared time units) for the ST variogram (NULL = 0:5).}
\item{cutoff}{Maximum spatial variogram distance (NULL = one third of the maximum pair distance).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatVariogramST object.
}
\description{
Empirical spatiotemporal variogram.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_spec}}, \code{\link{st_cov}}, \code{\link{gs_fit_st}}, \code{\link{gs_predict_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STSpec}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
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
vst
}
