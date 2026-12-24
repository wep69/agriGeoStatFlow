\name{gs_qq}
\alias{gs_qq}
\title{Normal QQ diagnostic for a spatial response}
\usage{
gs_qq(data, response, against = "normal")
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{against}{Reference distribution: "normal" (default), a column name, or a numeric vector.}
}
\value{
A ggplot QQ plot (against the normal distribution, a column, or a numeric vector).
}
\description{
Normal QQ diagnostic for a spatial response.
}
\details{
Module: Exploratory spatial data analysis. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_esda}}, \code{\link{gs_hist}}, \code{\link{gs_voronoi}}, \code{\link{gs_trend}}, \code{\link{gs_vario_cloud}}, \code{\link{GeoStatESDA}}, \code{\link{GeoStatTrend}}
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
gs_qq(d, "pH")
}
