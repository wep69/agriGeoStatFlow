\name{gs_crs_check}
\alias{gs_crs_check}
\title{Check that coordinates use a projected CRS suitable for distances}
\usage{
gs_crs_check(data, require_projected = TRUE, action = c("error", "warn", "return"))
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{require_projected}{If TRUE, geographic (degree) coordinates are refused for distance-based work.}
\item{action}{What to do on a failed check: error, warn, or return the check result.}
}
\value{
An agrigeostat_crs_check list (valid, projected, crs, message); `action` controls whether an unsuitable CRS errors, warns or is only returned.
}
\description{
Check that coordinates use a projected CRS suitable for distances.
}
\details{
Module: Data, CRS and geometry. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_data}}, \code{\link{gs_validate_data}}, \code{\link{geom_2d}}, \code{\link{GeometrySpec}}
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
gs_crs_check(d)
}
