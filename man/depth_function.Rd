\name{depth_function}
\alias{depth_function}
\title{Declare a depth-function geometry route for profile standardisation}
\usage{
depth_function(depths,
    method = c("equal_area_spline",
    "layerwise"),
    extrapolate = FALSE)
}
\arguments{
\item{depths}{Standard depth values (cm) of the depth-function geometry.}
\item{method}{Depth-standardisation method: "equal_area_spline" or "layerwise".}
\item{extrapolate}{Logical: whether depth standardisation may extrapolate beyond the observed profile.}
}
\value{
A GeometrySpec object (3D, mode "depth_function").
}
\description{
Declare a depth-function geometry route for profile standardisation.
}
\details{
Module: Three-dimensional soil geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{geom_3d}}, \code{\link{dirs_3d}}, \code{\link{aniso_3d}}, \code{\link{gs_depth_standardise}}, \code{\link{gs_validate_3d}}, \code{\link{gs_voxel_grid}}, \code{\link{gs_slice}}, \code{\link{gs_section}}
}
\references{
Bishop, T.F.A., McBratney, A.B. & Laslett, G.M. (1999). Modelling soil attribute depth functions with equal-area quadratic smoothing splines. Geoderma, 91, 27-45. doi:10.1016/S0016-7061(99)00003-8
}
\examples{
depth_function(depths = c(0, 10, 20, 30))
}
