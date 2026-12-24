\name{gs_data}
\alias{gs_data}
\title{Load packaged teaching data or normalise a data frame/sf object to spatial points}
\usage{
gs_data(data, response = NULL, coords = c("x", "y"), crs = NULL, remove = FALSE)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{coords}{Names of the coordinate columns in a data frame.}
\item{crs}{Coordinate reference system (EPSG code or CRS object); projected metre coordinates are required for distances.}
\item{remove}{If TRUE, drop the coordinate columns from the returned sf object (as in sf::st_as_sf()); default FALSE keeps them.}
}
\value{
An sf point object with the declared CRS (coordinate columns dropped only when remove = TRUE).
}
\description{
Load packaged teaching data or normalise a data frame/sf object to spatial points.
}
\details{
Module: Data, CRS and geometry. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_validate_data}}, \code{\link{gs_crs_check}}, \code{\link{geom_2d}}, \code{\link{GeometrySpec}}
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
d
}
