\name{geom_2d}
\alias{geom_2d}
\title{Declare two-dimensional geometry (coordinate columns and units)}
\usage{
geom_2d(x = NULL, y = NULL, units = "m")
}
\arguments{
\item{x}{Name of the x coordinate column (NULL = "x").}
\item{y}{Y coordinate column or values.}
\item{units}{Coordinate units declaration (default "m").}
}
\value{
A GeometrySpec object.
}
\description{
Declare two-dimensional geometry (coordinate columns and units).
}
\details{
Module: Data, CRS and geometry. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_data}}, \code{\link{gs_validate_data}}, \code{\link{gs_crs_check}}, \code{\link{GeometrySpec}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
geom_2d()
}
