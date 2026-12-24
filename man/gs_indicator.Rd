\name{gs_indicator}
\alias{gs_indicator}
\title{Fit indicator kriging for threshold exceedance probabilities (predict with gs_predict())}
\usage{
gs_indicator(data, response, thresholds, ordered = TRUE, engine = "gstat", ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{thresholds}{User-declared numeric threshold(s) for indicator/disjunctive kriging.}
\item{ordered}{Logical (default TRUE): enforce monotone (isotonic) threshold probabilities at prediction.}
\item{engine}{Indicator-kriging engine name; only "gstat" is supported.}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatFit object (method "ik"); probabilities come from gs_predict(type = "probability").
}
\description{
Fit indicator kriging for threshold exceedance probabilities (predict with gs_predict()).
}
\details{
Module: Multivariate and advanced kriging. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_cross_variogram}}, \code{\link{gs_lmc}}, \code{\link{gs_interpolate_multi}}, \code{\link{gs_probability}}, \code{\link{gs_disjunctive}}, \code{\link{gs_check_bivariate}}, \code{\link{GeoStatLMC}}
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
gs_indicator(d, "pH", thresholds = 5.6)
}
