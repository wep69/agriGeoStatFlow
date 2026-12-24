\name{GeoStatVariogramFit}
\alias{GeoStatVariogramFit}
\title{S7 class storing a fitted variogram model and diagnostics}
\usage{
GeoStatVariogramFit(model = NULL,
    backend_fit = NULL,
    spec = NULL,
    empirical = NULL,
    engine = character(0),
    diagnostics = NULL)
}
\arguments{
\item{model}{In st_cov()/STCovSpec the ST covariance family name ("separable", "product_sum", "metric", "sum_metric", "simple_sum_metric"); in GeoStatDetrend/GeoStatVariogramFit the stored fitted model.}
\item{backend_fit}{Backend fit object retained for the engine adapter.}
\item{spec}{A specification object: GeoStatSpec for gs_fit(), VariogramSpec for gs_fit_variogram(), TransformSpec for gs_transform(), DeclusterSpec for gs_decluster(); in gs_fit_st() a GeoStatVariogramST or a list(data, response, st, covariance).}
\item{empirical}{Stored empirical variogram the model was fitted to.}
\item{engine}{Named engine/backend (stored label on S7 classes); optional engines live in Suggests and are required only when declared.}
\item{diagnostics}{Diagnostics stored with the object.}
}
\value{
A GeoStatVariogramFit object.
}
\description{
S7 class storing a fitted variogram model and diagnostics.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatFit}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
emp <- gs_variogram(d, "pH", lag = 75, n_lags = 6)
gs_fit_variogram(vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180), emp)
}
