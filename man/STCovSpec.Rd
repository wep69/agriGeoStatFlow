\name{STCovSpec}
\alias{STCovSpec}
\title{S7 class storing a spatiotemporal covariance specification}
\usage{
STCovSpec(model = character(0),
    space = NULL,
    time = NULL,
    joint = NULL,
    sill = integer(0),
    nugget = integer(0),
    st_ani = integer(0),
    k = integer(0))
}
\arguments{
\item{model}{In st_cov()/STCovSpec the ST covariance family name ("separable", "product_sum", "metric", "sum_metric", "simple_sum_metric"); in GeoStatDetrend/GeoStatVariogramFit the stored fitted model.}
\item{space}{Spatial variogram component (VariogramSpec or gstat variogram model) of the ST covariance.}
\item{time}{Stored temporal variogram component.}
\item{joint}{Joint space-time variogram component (VariogramSpec or gstat variogram model), required by metric/sum-metric covariances.}
\item{sill}{Total sill variance (separable ST covariance).}
\item{nugget}{Nugget variance (>= 0); in prior_spec()/PriorSpec a nugget prior declaration.}
\item{st_ani}{Space-time anisotropy ratio (coordinate units per time unit) for metric covariances.}
\item{k}{Stored product-sum covariance constant k.}
}
\value{
An STCovSpec object.
}
\description{
S7 class storing a spatiotemporal covariance specification.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_spec}}, \code{\link{st_cov}}, \code{\link{gs_variogram_st}}, \code{\link{gs_fit_st}}, \code{\link{gs_predict_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STSpec}}, \code{\link{GeoStatVariogramST}}
}
\references{
Gräler, B., Pebesma, E. & Heuvelink, G. (2016). Spatio-temporal interpolation using gstat. The R Journal, 8, 204-218. doi:10.32614/RJ-2016-014
}
\examples{
st_cov("separable", sill = 4,
       space = vgm_spec("Exp", psill = 1, range = 100),
       time = vgm_spec("Exp", psill = 1, range = 2))
}
