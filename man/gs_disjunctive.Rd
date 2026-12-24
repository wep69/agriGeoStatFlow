\name{gs_disjunctive}
\alias{gs_disjunctive}
\title{Fit experimental bi-Gaussian disjunctive kriging (allow_experimental = TRUE required)}
\usage{
gs_disjunctive(data, response, thresholds, n_hermite = 20L, check_bivariate = TRUE, ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{thresholds}{User-declared numeric threshold(s) for indicator/disjunctive kriging.}
\item{n_hermite}{Number of Hermite expansion terms (2-40) for disjunctive kriging.}
\item{check_bivariate}{Logical (default TRUE): run the bivariate-Gaussian check and store it with the fit.}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatFit object (method "dk", status experimental); predict with gs_predict().
}
\description{
Fit experimental bi-Gaussian disjunctive kriging (allow_experimental = TRUE required).
}
\details{
Module: Multivariate and advanced kriging. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Experimental: the verb itself refuses to run without allow_experimental = TRUE, and its independent numerical release gate has not been executed. The example therefore runs only under the heavy-example opt-in.
}
\seealso{
\code{\link{gs_cross_variogram}}, \code{\link{gs_lmc}}, \code{\link{gs_interpolate_multi}}, \code{\link{gs_indicator}}, \code{\link{gs_probability}}, \code{\link{gs_check_bivariate}}, \code{\link{GeoStatLMC}}
}
\references{
Ortiz, J.M., Oz, B. & Deutsch, C.V. (2005). A step by step guide to bi-Gaussian disjunctive kriging. In Geostatistics Banff 2004, Springer, 1097-1102. doi:10.1007/978-1-4020-3610-1_114
}
\examples{
## Declared skip: Experimental verb: it refuses to run without allow_experimental = TRUE
## and its independent numerical release gate has not been executed. The real call below
## runs only under AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true.
if (identical(Sys.getenv("AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES"), "true")) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  gs_disjunctive(d, "pH", thresholds = 5.6, n_hermite = 5,
                 allow_experimental = TRUE)
} else {
  message("SKIP (declared): gs_disjunctive example not run; ",
          "set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true to run it.")
}
}
