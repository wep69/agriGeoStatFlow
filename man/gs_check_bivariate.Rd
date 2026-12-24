\name{gs_check_bivariate}
\alias{gs_check_bivariate}
\title{Check the bivariate-Gaussian assumption for disjunctive kriging (Mardia statistics on normal scores)}
\usage{
gs_check_bivariate(object, pairs = NULL, simulations = 999L, seed = NULL)
}
\arguments{
\item{object}{A GeoStatFit, or sf point data with `pairs` naming the response first.}
\item{pairs}{For sf input, a character vector whose first element names the response column.}
\item{simulations}{Number of reference simulations for the bivariate diagnostic p-values (default 999; use a small number in examples).}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
}
\value{
A GeoStatDiagnostics object with simulation-reference p-values.
}
\description{
Check the bivariate-Gaussian assumption for disjunctive kriging (Mardia statistics on normal scores).
}
\details{
Module: Multivariate and advanced kriging. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_cross_variogram}}, \code{\link{gs_lmc}}, \code{\link{gs_interpolate_multi}}, \code{\link{gs_indicator}}, \code{\link{gs_probability}}, \code{\link{gs_disjunctive}}, \code{\link{GeoStatLMC}}
}
\references{
Ortiz, J.M., Oz, B. & Deutsch, C.V. (2005). A step by step guide to bi-Gaussian disjunctive kriging. In Geostatistics Banff 2004, Springer, 1097-1102. doi:10.1007/978-1-4020-3610-1_114
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_check_bivariate(d, pairs = "pH", simulations = 99, seed = 1)
}
