\name{gs_variogram}
\alias{gs_variogram}
\title{Compute the empirical (semi)variogram, honouring declustering weights when declared}
\usage{
gs_variogram(data,
    response,
    lag = NULL,
    n_lags = 12L,
    direction = NULL,
    tolerance = 22.5,
    estimator = c("matheron",
    "cressie",
    "cressie_hawkins",
    "median"),
    cutoff = NULL,
    geometry = NULL)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{lag}{Variogram lag width in coordinate units.}
\item{n_lags}{Number of variogram lags.}
\item{direction}{Azimuth in degrees, clockwise from north, of the directional variogram (NULL = omnidirectional).}
\item{tolerance}{Angular tolerance in degrees around `direction` (gstat tol.hor; default 22.5).}
\item{estimator}{Declared estimator name.}
\item{cutoff}{Maximum variogram distance (NULL = data-derived).}
\item{geometry}{Optional geometry specification for 3D/directional variography.}
}
\value{
A GeoStatVariogram object.
}
\description{
Compute the empirical (semi)variogram, honouring declustering weights when declared.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}, \code{\link{GeoStatFit}}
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
