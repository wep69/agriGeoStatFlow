\name{geom_3d}
\alias{geom_3d}
\title{Declare three-dimensional geometry (axes, depth sign/units/scale)}
\usage{
geom_3d(z, z_sign = c("down", "up"), z_units = NULL, z_scale = NULL)
}
\arguments{
\item{z}{Depth column (name or unquoted symbol).}
\item{z_sign}{Depth sign convention declaration.}
\item{z_units}{Depth units declaration.}
\item{z_scale}{Depth scale factor relative to horizontal units.}
}
\value{
A GeometrySpec object (3D).
}
\description{
Declare three-dimensional geometry (axes, depth sign/units/scale).
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}, \code{\link{gs_section}}
}
\references{
Chen, C. et al. (2015). Three-dimensional mapping of soil organic carbon by combining kriging method with profile depth function. PLOS ONE, 10, e0129038 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
geom_3d(depth_cm, z_units = "cm")
}
