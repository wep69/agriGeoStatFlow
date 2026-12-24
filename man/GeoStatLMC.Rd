\name{GeoStatLMC}
\alias{GeoStatLMC}
\title{S7 class storing an LMC fit, eigenvalues and diagnostics}
\usage{
GeoStatLMC(empirical = NULL,
    gstat_object = NULL,
    variables = character(0),
    models = character(0),
    eigenvalues = NULL,
    diagnostics = NULL)
}
\arguments{
\item{empirical}{Stored empirical cross-variogram.}
\item{gstat_object}{Stored gstat object from the delegated kernel.}
\item{variables}{Stored LMC variable names.}
\item{models}{Variogram model structure name(s) (e.g. "Sph", "Exp", "Mat"); nested structures are declared explicitly.}
\item{eigenvalues}{Eigenvalues of the coregionalization matrices (positive-definiteness check).}
\item{diagnostics}{Diagnostics stored with the object.}
}
\value{
A GeoStatLMC object.
}
\description{
S7 class storing an LMC fit, eigenvalues and diagnostics.
}
\details{
Module: Multivariate and advanced kriging. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_cross_variogram}}, \code{\link{gs_lmc}}, \code{\link{gs_interpolate_multi}}, \code{\link{gs_indicator}}, \code{\link{gs_probability}}, \code{\link{gs_disjunctive}}, \code{\link{gs_check_bivariate}}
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
d$clay <- 300 + 20 * (d$pH - 5.4) + 5 * sin(d$y / 90)
cross <- gs_cross_variogram(d, "pH", "clay", lag = 75, n_lags = 6)
gs_lmc(cross)
}
