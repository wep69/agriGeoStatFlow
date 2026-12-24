\name{gs_interpolate}
\alias{gs_interpolate}
\title{One-step interpolation: specify, fit and predict on a grid}
\usage{
gs_interpolate(data,
    response,
    method = c("ok",
    "sk",
    "uk",
    "block",
    "idw"),
    variogram = "auto",
    engine = "gstat",
    geometry = NULL,
    neighborhood = NULL,
    covariates = NULL,
    ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{method}{Interpolation method: "ok", "sk", "uk", "block" or "idw".}
\item{variogram}{Variogram declaration: "auto" (default, fit from data) or a VariogramSpec.}
\item{engine}{Interpolation engine name (default "gstat").}
\item{geometry}{Optional geometry specification (NULL = 2D default).}
\item{neighborhood}{Neighbourhood specification (see nb()).}
\item{covariates}{Names of covariate columns (universal kriging trend).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatSurface object.
}
\description{
One-step interpolation: specify, fit and predict on a grid.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}, \code{\link{GeoStatFit}}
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
gs_interpolate(d, "pH", method = "ok",
  variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180))
}
