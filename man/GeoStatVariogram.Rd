\name{GeoStatVariogram}
\alias{GeoStatVariogram}
\title{S7 class storing an empirical variogram and its settings}
\usage{
GeoStatVariogram(data = NULL,
    backend_data = NULL,
    response = character(0),
    settings = NULL,
    engine = character(0))
}
\arguments{
\item{data}{Stored empirical variogram table.}
\item{backend_data}{Backend data object retained for the engine adapter.}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{settings}{Settings used to compute the object, retained for reproducibility.}
\item{engine}{Named engine/backend (stored label on S7 classes); optional engines live in Suggests and are required only when declared.}
}
\value{
A GeoStatVariogram object.
}
\description{
S7 class storing an empirical variogram and its settings.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogramFit}}, \code{\link{GeoStatFit}}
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
gs_variogram(d, "pH", lag = 75, n_lags = 6)
}
