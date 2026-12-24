\name{gs_vario_cloud}
\alias{gs_vario_cloud}
\title{Variogram cloud (pairwise semivariances against distance)}
\usage{
gs_vario_cloud(data, response, direction = NULL, tolerance = 22.5)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{direction}{Azimuth in degrees, clockwise from north, of the directional variogram cloud (NULL = omnidirectional).}
\item{tolerance}{Angular tolerance in degrees around `direction` (gstat tol.hor; default 22.5).}
}
\value{
A tibble of pairwise semivariances (gstat cloud variogram); no plot is returned.
}
\description{
Variogram cloud (pairwise semivariances against distance).
}
\details{
Module: Exploratory spatial data analysis. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_esda}}, \code{\link{gs_hist}}, \code{\link{gs_qq}}, \code{\link{gs_voronoi}}, \code{\link{gs_trend}}, \code{\link{GeoStatESDA}}, \code{\link{GeoStatTrend}}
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
head(gs_vario_cloud(d, "pH"))
}
