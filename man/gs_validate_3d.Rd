\name{gs_validate_3d}
\alias{gs_validate_3d}
\title{Validate 3D soil-profile data against the declared geometry contract}
\usage{
gs_validate_3d(data, geometry, check_duplicates = TRUE, check_units = TRUE)
}
\arguments{
\item{data}{3D profile/point data to validate against the geometry contract.}
\item{geometry}{A 3D GeometrySpec from geom_3d() (or depth_function()).}
\item{check_duplicates}{If TRUE (default), duplicated x-y-z locations are an error.}
\item{check_units}{If TRUE (default), check the declared depth units/scale contract.}
}
\value{
A GeoStatDiagnostics object with PASS/FAIL checks; contract violations are errors.
}
\description{
Validate 3D soil-profile data against the declared geometry contract.
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}, \code{\link{gs_section}}
}
\references{
Chen, C. et al. (2015). Three-dimensional mapping of soil organic carbon by combining kriging method with profile depth function. PLOS ONE, 10, e0129038 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
d$depth_cm <- rep(c(5, 15, 30), length.out = nrow(d))
gs_validate_3d(d, geom_3d(depth_cm, z_units = "cm"))
}
