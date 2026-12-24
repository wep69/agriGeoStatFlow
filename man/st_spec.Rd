\name{st_spec}
\alias{st_spec}
\title{Declare a spatiotemporal model specification}
\usage{
st_spec(time, units = NULL, regular = NULL, geometry = geom_2d())
}
\arguments{
\item{time}{Time column (name or unquoted symbol) declaring the temporal axis.}
\item{units}{Time units declaration (e.g. "days"); must match the time column.}
\item{regular}{Logical: whether the space-time data are regular in time (declared, checked against the data).}
\item{geometry}{Spatial geometry specification (default geom_2d()).}
}
\value{
An STSpec object.
}
\description{
Declare a spatiotemporal model specification.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_cov}}, \code{\link{gs_variogram_st}}, \code{\link{gs_fit_st}}, \code{\link{gs_predict_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STSpec}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
}
\references{
Gräler, B., Pebesma, E. & Heuvelink, G. (2016). Spatio-temporal interpolation using gstat. The R Journal, 8, 204-218. doi:10.32614/RJ-2016-014
}
\examples{
st_spec(date, units = "days")
}
