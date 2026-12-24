\name{gs_voronoi}
\alias{gs_voronoi}
\title{Local neighbourhood statistic around each sampling point (Voronoi-style ESDA)}
\usage{
gs_voronoi(data,
    response,
    stat = c("mean",
    "median",
    "mode",
    "cluster",
    "entropy",
    "sd",
    "iqr"))
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{stat}{Declared statistic name.}
}
\value{
The input sf points with an added local_stat column (statistic over the nearest neighbours); no polygons are returned.
}
\description{
Local neighbourhood statistic around each sampling point (Voronoi-style ESDA).
}
\details{
Module: Exploratory spatial data analysis. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_esda}}, \code{\link{gs_hist}}, \code{\link{gs_qq}}, \code{\link{gs_trend}}, \code{\link{gs_vario_cloud}}, \code{\link{GeoStatESDA}}, \code{\link{GeoStatTrend}}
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
gs_voronoi(d, "pH")
}
