\name{GeoStatCV}
\alias{GeoStatCV}
\title{S7 class storing cross-validation predictions, metrics and metadata}
\usage{
GeoStatCV(predictions = NULL,
    metrics = NULL,
    engine = character(0),
    method = character(0),
    metadata = NULL)
}
\arguments{
\item{predictions}{Predictions stored in the object.}
\item{metrics}{Stored validation metrics table.}
\item{engine}{Named engine/backend (stored label on S7 classes); optional engines live in Suggests and are required only when declared.}
\item{method}{Stored model method label.}
\item{metadata}{Provenance/metadata list stored with the object.}
}
\value{
A GeoStatCV object.
}
\description{
S7 class storing cross-validation predictions, metrics and metadata.
}
\details{
Module: Validation, comparison and diagnostics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Cross-validation is faithful to the declared model and scheme; spatial schemes (blocks, buffered, NNDM-style) estimate transfer error, not interpolation error at nearby points. Read the scheme, calibration and nearest-neighbour-distance components before comparing numbers across schemes.
}
\seealso{
\code{\link{gs_cv}}, \code{\link{gs_compare}}, \code{\link{gs_diagnostics}}, \code{\link{gs_validate}}, \code{\link{GeoStatCompare}}, \code{\link{GeoStatDiagnostics}}
}
\references{
Roberts, D.R. et al. (2017). Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. Ecography, 40, 913-929 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
grid <- gs_prediction_grid(d, nx = 10, ny = 8)
gs_cv(fit, scheme = spcv_blocks(k = 4, seed = 1))
}
