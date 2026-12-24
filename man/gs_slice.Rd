\name{gs_slice}
\alias{gs_slice}
\title{Extract a horizontal slice from a voxel product}
\usage{
gs_slice(object, depth, tolerance = NULL)
}
\arguments{
\item{object}{A GeoStatVoxel product from 3D prediction.}
\item{depth}{Depth value(s) at which to extract horizontal slice(s), in the voxel z units.}
\item{tolerance}{Maximum distance from the requested depth to a voxel layer (NULL = half the layer spacing).}
}
\value{
A stars slice at the requested depth.
}
\description{
Extract a horizontal slice from a voxel product.
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_section}}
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
g3 <- geom_3d(depth_cm, z_units = "cm")
fit3 <- gs_fit(
  gs_spec(d, "pH",
  variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180,
                       fit = FALSE),
  method = "ok", geometry = g3))
vox <- gs_predict(fit3, gs_voxel_grid(d, nx = 5, ny = 4, z = c(5, 15, 30),
                                      geometry = g3))
gs_slice(vox, depth = 15)
}
