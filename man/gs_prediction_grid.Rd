\name{gs_prediction_grid}
\alias{gs_prediction_grid}
\title{Build a regular prediction grid over the data extent}
\usage{
gs_prediction_grid(data,
    resolution = NULL,
    nx = NULL,
    ny = NULL,
    mask = NULL,
    crs = NULL)
}
\arguments{
\item{data}{Spatial data defining the prediction extent.}
\item{resolution}{Grid resolution in coordinate units.}
\item{nx}{Number of grid cells in x.}
\item{ny}{Number of grid cells in y.}
\item{mask}{Mask (sf/stars) restricting the grid/product.}
\item{crs}{Coordinate reference system (EPSG code or CRS object); projected metre coordinates are required for distances.}
}
\value{
An sf/stars prediction grid.
}
\description{
Build a regular prediction grid over the data extent.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}, \code{\link{GeoStatFit}}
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
gs_prediction_grid(d, nx = 10, ny = 8)
}
