\name{gs_rbf}
\alias{gs_rbf}
\title{Radial-basis-function interpolation (deterministic baseline)}
\usage{
gs_rbf(data,
    response,
    newdata,
    kernel = c("tps",
    "crs",
    "tension",
    "multiquadric",
    "inverse_multiquadric"),
    smooth = 0,
    engine = "fields")
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{newdata}{Locations (sf points or stars grid) at which to predict.}
\item{kernel}{Kernel declaration (e.g. RBF kernel).}
\item{smooth}{RBF smoothing parameter (>= 0; 0 = exact interpolation).}
\item{engine}{RBF engine name (default "fields", in Suggests).}
}
\value{
A GeoStatSurface object.
}
\description{
Radial-basis-function interpolation (deterministic baseline).
}
\details{
Module: Deterministic interpolation and subsets. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_idw}}, \code{\link{gs_polynomial}}, \code{\link{gs_subset}}, \code{\link{gs_engine_fit}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
## Runs when the optional Suggests package(s) fields are installed; otherwise prints a
## declared SKIP. The default RBF engine is the optional Suggests package fields.
if (requireNamespace("fields", quietly = TRUE)) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  gs_rbf(d, "pH", gs_prediction_grid(d, nx = 10, ny = 8))
} else {
  message("SKIP (declared): gs_rbf example not run; ",
          "install fields (Suggests) to run it.")
}
}
