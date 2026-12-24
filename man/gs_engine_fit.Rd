\name{gs_engine_fit}
\alias{gs_engine_fit}
\title{Extract the stored backend (engine) object from a fit}
\usage{
gs_engine_fit(object)
}
\arguments{
\item{object}{A GeoStatFit or GeoStatVariogramFit whose backend object is extracted.}
}
\value{
The stored engine fit object (e.g. the gstat object) of a GeoStatFit/GeoStatVariogramFit.
}
\description{
Extract the stored backend (engine) object from a fit.
}
\details{
Module: Deterministic interpolation and subsets. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_idw}}, \code{\link{gs_polynomial}}, \code{\link{gs_rbf}}, \code{\link{gs_subset}}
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
gs_engine_fit(fit)
}
