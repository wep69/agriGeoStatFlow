\name{GeoStatDecluster}
\alias{GeoStatDecluster}
\title{S7 class storing declustering weights and diagnostics}
\usage{
GeoStatDecluster(data = NULL,
    weights = integer(0),
    diagnostics = NULL,
    spec = NULL,
    response = character(0))
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{weights}{Weights entering the declared estimator; in gs_fit_variogram() the fitting-weight scheme name ("cressie" or "equal"), in gs_rank_models() criterion weights, in gs_inclusion_probs() covariate weights.}
\item{diagnostics}{Diagnostics stored with the object.}
\item{spec}{A specification object: GeoStatSpec for gs_fit(), VariogramSpec for gs_fit_variogram(), TransformSpec for gs_transform(), DeclusterSpec for gs_decluster(); in gs_fit_st() a GeoStatVariogramST or a list(data, response, st, covariance).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
}
\value{
A GeoStatDecluster object.
}
\description{
S7 class storing declustering weights and diagnostics.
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
gs_decluster(d, "pH", decluster(cell = 100))
}
