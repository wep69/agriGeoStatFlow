\name{gs_detrend}
\alias{gs_detrend}
\title{Remove a fitted spatial trend, returning residuals for variography}
\usage{
gs_detrend(data, response, formula = NULL, order = 1L, keep_trend = TRUE)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{formula}{Trend formula (NULL = polynomial trend of the declared order).}
\item{order}{Polynomial trend order (degree; default 1).}
\item{keep_trend}{If TRUE, keep the trend component in the returned product.}
}
\value{
A GeoStatDetrend object.
}
\description{
Remove a fitted spatial trend, returning residuals for variography.
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}, \code{\link{DeclusterSpec}}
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
