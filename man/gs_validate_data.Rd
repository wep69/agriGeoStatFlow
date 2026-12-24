\name{gs_validate_data}
\alias{gs_validate_data}
\title{Validate geometry, CRS, coordinates and response before modelling}
\usage{
gs_validate_data(data, response = NULL, allow_missing = FALSE, allow_duplicates = TRUE)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{allow_missing}{If TRUE, missing responses are tolerated and counted, not silently dropped.}
\item{allow_duplicates}{If TRUE, duplicated coordinates are tolerated and reported.}
}
\value{
The validated sf data, returned visibly; invalid data are an error naming the failed check. No validation report is returned.
}
\description{
Validate geometry, CRS, coordinates and response before modelling.
}
\details{
Module: Data, CRS and geometry. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_data}}, \code{\link{gs_crs_check}}, \code{\link{geom_2d}}, \code{\link{GeometrySpec}}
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
gs_validate_data(d, "pH")
}
