\name{gs_voxel_grid}
\alias{gs_voxel_grid}
\title{Build a 3D voxel prediction grid (predict onto it with a 3D fit)}
\usage{
gs_voxel_grid(data, nx = 100L, ny = 100L, z, geometry = NULL)
}
\arguments{
\item{data}{Spatial data (or a GeoStatFit) defining the voxel extent.}
\item{nx}{Number of grid cells in x.}
\item{ny}{Number of grid cells in y.}
\item{z}{Numeric depth values of the voxel layers (in the geometry z units).}
\item{geometry}{A 3D GeometrySpec from geom_3d().}
}
\value{
A stars x-y-z grid carrying the 3D geometry; the GeoStatVoxel product comes from gs_predict().
}
\description{
Build a 3D voxel prediction grid (predict onto it with a 3D fit).
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_slice}}, \code{\link{gs_section}}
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
d$depth_cm <- 5
gs_voxel_grid(d, nx = 5, ny = 4, z = c(5, 15, 30), geometry = geom_3d(depth_cm, z_units = "cm"))
}
