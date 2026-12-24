\name{STSpec}
\alias{STSpec}
\title{S7 class storing a spatiotemporal specification}
\usage{
STSpec(time = character(0), units = character(0), regular = logical(0), geometry = NULL)
}
\arguments{
\item{time}{Stored time column name.}
\item{units}{Stored time units.}
\item{regular}{Logical: whether the space-time data are regular in time (declared, checked against the data).}
\item{geometry}{Stored spatial geometry specification.}
}
\value{
An STSpec object.
}
\description{
S7 class storing a spatiotemporal specification.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_spec}}, \code{\link{st_cov}}, \code{\link{gs_variogram_st}}, \code{\link{gs_fit_st}}, \code{\link{gs_predict_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
}
\references{
Gräler, B., Pebesma, E. & Heuvelink, G. (2016). Spatio-temporal interpolation using gstat. The R Journal, 8, 204-218. doi:10.32614/RJ-2016-014
}
\examples{
st_spec(date, units = "days")
}
