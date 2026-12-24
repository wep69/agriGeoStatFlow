\name{Anisotropy3DSpec}
\alias{Anisotropy3DSpec}
\title{S7 class storing 3D anisotropy declarations}
\usage{
Anisotropy3DSpec(azimuth = integer(0),
    dip = integer(0),
    roll = integer(0),
    ratio_h = integer(0),
    ratio_v = integer(0),
    allow_roll = logical(0))
}
\arguments{
\item{azimuth}{Azimuth in degrees, clockwise from north.}
\item{dip}{Dip angle in degrees.}
\item{roll}{Roll angle in degrees around the major axis (requires allow_roll = TRUE when non-zero).}
\item{ratio_h}{Horizontal anisotropy ratio.}
\item{ratio_v}{Vertical anisotropy ratio.}
\item{allow_roll}{If TRUE, allow the rolling variant.}
}
\value{
An Anisotropy3DSpec object.
}
\description{
S7 class storing 3D anisotropy declarations.
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}
}
\references{
Chen, C. et al. (2015). Three-dimensional mapping of soil organic carbon by combining kriging method with profile depth function. PLOS ONE, 10, e0129038 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
aniso_3d(ratio_v = 0.2)
}
