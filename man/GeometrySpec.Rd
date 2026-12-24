\name{GeometrySpec}
\alias{GeometrySpec}
\title{S7 class storing declared geometry (dimension, axes, units, depth conventions)}
\usage{
GeometrySpec(dimension = integer(0),
    x = character(0),
    y = character(0),
    units = character(0),
    z = character(0),
    z_sign = character(0),
    z_units = character(0),
    z_scale = integer(0),
    mode = character(0),
    depths = integer(0),
    method = character(0),
    extrapolate = logical(0))
}
\arguments{
\item{dimension}{Geometry dimension (2 or 3).}
\item{x}{Stored x coordinate column name.}
\item{y}{Y coordinate column or values.}
\item{units}{Stored coordinate units.}
\item{z}{Stored depth column name (3D geometries).}
\item{z_sign}{Depth sign convention declaration.}
\item{z_units}{Depth units declaration.}
\item{z_scale}{Depth scale factor relative to horizontal units.}
\item{mode}{Stored geometry mode ("2d", "3d" or "depth_function").}
\item{depths}{Stored standard depth values (depth-function geometries).}
\item{method}{Stored depth-standardisation method (depth-function geometries).}
\item{extrapolate}{Logical: whether depth standardisation may extrapolate beyond the observed profile.}
}
\value{
A GeometrySpec object.
}
\description{
S7 class storing declared geometry (dimension, axes, units, depth conventions).
}
\details{
Module: Data, CRS and geometry. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_data}}, \code{\link{gs_validate_data}}, \code{\link{gs_crs_check}}, \code{\link{geom_2d}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
geom_2d()
}
