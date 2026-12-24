\name{gs_temporal_grid}
\alias{gs_temporal_grid}
\title{Build a space-time prediction grid}
\usage{
gs_temporal_grid(data, times, spatial_grid = NULL, geometry = NULL)
}
\arguments{
\item{data}{Spatial data (or a GeoStatFit) defining the grid extent.}
\item{times}{Time points (Date/POSIXct) of the space-time grid.}
\item{spatial_grid}{Optional stars x-y grid to extend over time (NULL = built from the data extent).}
\item{geometry}{Optional geometry specification.}
}
\value{
A stars x-y-time grid for gs_predict_st().
}
\description{
Build a space-time prediction grid.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_spec}}, \code{\link{st_cov}}, \code{\link{gs_variogram_st}}, \code{\link{gs_fit_st}}, \code{\link{gs_predict_st}}, \code{\link{STSpec}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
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
gs_temporal_grid(d, times = as.Date(c("2026-01-01", "2026-02-01")))
}
