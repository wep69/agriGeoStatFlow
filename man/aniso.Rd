\name{aniso}
\alias{aniso}
\title{Declare geometric anisotropy (azimuth of the major axis, range ratio)}
\usage{
aniso(range_ratio = 1, rotation = 0)
}
\arguments{
\item{range_ratio}{Ratio of minor to major range, in (0, 1].}
\item{rotation}{Azimuth of the major axis, clockwise from north; held fixed and recorded.}
}
\value{
An AnisotropySpec object.
}
\description{
Declare geometric anisotropy (azimuth of the major axis, range ratio).
}
\details{
Module: Specification grammar. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_spec}}, \code{\link{vgm_spec}}, \code{\link{nb}}, \code{\link{GeoStatSpec}}, \code{\link{VariogramSpec}}, \code{\link{NeighborhoodSpec}}, \code{\link{AnisotropySpec}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
aniso(range_ratio = 0.6, rotation = 45)
}
