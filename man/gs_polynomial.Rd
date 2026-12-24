\name{gs_polynomial}
\alias{gs_polynomial}
\title{Polynomial trend-surface interpolation (deterministic baseline)}
\usage{
gs_polynomial(data, response, newdata, order = 1L, local = FALSE, span = NULL)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{newdata}{Locations (sf points or stars grid) at which to predict.}
\item{order}{Polynomial surface order (degree; default 1).}
\item{local}{If TRUE, fit local (moving-window) polynomial surfaces instead of one global trend surface.}
\item{span}{Smoothing span declaration.}
}
\value{
A GeoStatSurface object.
}
\description{
Polynomial trend-surface interpolation (deterministic baseline).
}
\details{
Module: Deterministic interpolation and subsets. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_idw}}, \code{\link{gs_rbf}}, \code{\link{gs_subset}}, \code{\link{gs_engine_fit}}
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
gs_polynomial(d, "pH", gs_prediction_grid(d, nx = 10, ny = 8), order = 1)
}
