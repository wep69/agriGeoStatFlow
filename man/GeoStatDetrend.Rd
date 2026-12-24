\name{GeoStatDetrend}
\alias{GeoStatDetrend}
\title{S7 class storing detrended data, trend and residuals}
\usage{
GeoStatDetrend(data = NULL,
    model = NULL,
    trend = integer(0),
    residuals = integer(0),
    response = character(0),
    formula = NULL)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{model}{In st_cov()/STCovSpec the ST covariance family name ("separable", "product_sum", "metric", "sum_metric", "simple_sum_metric"); in GeoStatDetrend/GeoStatVariogramFit the stored fitted model.}
\item{trend}{Fitted trend surface/component.}
\item{residuals}{Residuals stored/computed by the verb.}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{formula}{Stored trend formula.}
}
\value{
A GeoStatDetrend object.
}
\description{
S7 class storing detrended data, trend and residuals.
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_detrend(d, "pH", order = 1)
}
