\name{dirs_3d}
\alias{dirs_3d}
\title{Declare 3D variogram directions}
\usage{
dirs_3d(azimuth, dip, tol_hor = NULL, tol_ver = NULL)
}
\arguments{
\item{azimuth}{Azimuth in degrees, clockwise from north.}
\item{dip}{Dip angle in degrees.}
\item{tol_hor}{Horizontal angular tolerance in degrees.}
\item{tol_ver}{Vertical angular tolerance in degrees.}
}
\value{
A Direction3DSpec object.
}
\description{
Declare 3D variogram directions.
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{aniso_3d}}, \code{\link{depth_function}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}, \code{\link{gs_section}}
}
\references{
Chen, C. et al. (2015). Three-dimensional mapping of soil organic carbon by combining kriging method with profile depth function. PLOS ONE, 10, e0129038 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
dirs_3d(azimuth = c(0, 90), dip = c(0, 90))
}
