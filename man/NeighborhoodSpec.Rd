\name{NeighborhoodSpec}
\alias{NeighborhoodSpec}
\title{S7 class storing a neighbourhood specification}
\usage{
NeighborhoodSpec(shape = character(0),
    radius = integer(0),
    min_n = integer(0),
    max_n = integer(0),
    sectors = integer(0),
    major = integer(0),
    minor = integer(0),
    angle = integer(0))
}
\arguments{
\item{shape}{Neighbourhood shape declaration.}
\item{radius}{Neighbourhood search radius in coordinate units (in spcv_buffer() the exclusion-buffer radius around held-out points).}
\item{min_n}{Minimum number of neighbours required (in gs_partition() the minimum group size).}
\item{max_n}{Maximum number of neighbours used.}
\item{sectors}{Number of search sectors for sector neighbourhoods.}
\item{major}{Major-axis length/radius.}
\item{minor}{Minor-axis length/radius.}
\item{angle}{Stored ellipse major-axis azimuth in degrees.}
}
\value{
A NeighborhoodSpec object.
}
\description{
S7 class storing a neighbourhood specification.
}
\details{
Module: Specification grammar. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_spec}}, \code{\link{vgm_spec}}, \code{\link{nb}}, \code{\link{aniso}}, \code{\link{GeoStatSpec}}, \code{\link{VariogramSpec}}, \code{\link{AnisotropySpec}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
nb(radius = 250, max_n = 20)
}
