\name{st_cov}
\alias{st_cov}
\title{Declare a spatiotemporal covariance structure}
\usage{
st_cov(model = c("separable",
    "product_sum",
    "metric",
    "sum_metric",
    "simple_sum_metric"),
    space = NULL,
    time = NULL,
    joint = NULL,
    sill = NULL,
    nugget = NULL,
    st_ani = NULL,
    k = NULL)
}
\arguments{
\item{model}{In st_cov()/STCovSpec the ST covariance family name ("separable", "product_sum", "metric", "sum_metric", "simple_sum_metric"); in GeoStatDetrend/GeoStatVariogramFit the stored fitted model.}
\item{space}{Spatial variogram component (VariogramSpec or gstat variogram model) of the ST covariance.}
\item{time}{Temporal variogram component (VariogramSpec or gstat variogram model).}
\item{joint}{Joint space-time variogram component (VariogramSpec or gstat variogram model), required by metric/sum-metric covariances.}
\item{sill}{Total sill variance (separable ST covariance).}
\item{nugget}{Nugget variance (required for simple-sum-metric covariance).}
\item{st_ani}{Space-time anisotropy ratio (coordinate units per time unit) for metric covariances.}
\item{k}{Product-sum covariance constant k (required for model = "product_sum"); not a fold count.}
}
\value{
An STCovSpec object.
}
\description{
Declare a spatiotemporal covariance structure.
}
\details{
Module: Spatiotemporal geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{st_spec}}, \code{\link{gs_variogram_st}}, \code{\link{gs_fit_st}}, \code{\link{gs_predict_st}}, \code{\link{gs_temporal_grid}}, \code{\link{STSpec}}, \code{\link{STCovSpec}}, \code{\link{GeoStatVariogramST}}
}
\references{
Gräler, B., Pebesma, E. & Heuvelink, G. (2016). Spatio-temporal interpolation using gstat. The R Journal, 8, 204-218. doi:10.32614/RJ-2016-014
}
\examples{
st_cov("separable", sill = 4,
       space = vgm_spec("Exp", psill = 1, range = 100),
       time = vgm_spec("Exp", psill = 1, range = 2))
}
