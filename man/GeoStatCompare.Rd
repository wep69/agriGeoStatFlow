\name{GeoStatCompare}
\alias{GeoStatCompare}
\title{S7 class storing a model-comparison table and criterion}
\usage{
GeoStatCompare(table = NULL, criterion = character(0), metadata = NULL)
}
\arguments{
\item{table}{Table stored in the object.}
\item{criterion}{Stored comparison criterion name.}
\item{metadata}{Provenance/metadata list stored with the object.}
}
\value{
A GeoStatCompare object.
}
\description{
S7 class storing a model-comparison table and criterion.
}
\details{
Module: Validation, comparison and diagnostics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Cross-validation is faithful to the declared model and scheme; spatial schemes (blocks, buffered, NNDM-style) estimate transfer error, not interpolation error at nearby points. Read the scheme, calibration and nearest-neighbour-distance components before comparing numbers across schemes.
}
\seealso{
\code{\link{gs_cv}}, \code{\link{gs_compare}}, \code{\link{gs_diagnostics}}, \code{\link{gs_validate}}, \code{\link{GeoStatCV}}, \code{\link{GeoStatDiagnostics}}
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
ok <- gs_cv(gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok")),
  scheme = spcv_blocks(k = 4, seed = 1))
exp <- gs_cv(gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Exp", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok")),
  scheme = spcv_blocks(k = 4, seed = 1))
gs_compare(ok, exp, criterion = "rmse", seed = 1, n_boot = 99)
}
