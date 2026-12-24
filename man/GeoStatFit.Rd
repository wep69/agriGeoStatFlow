\name{GeoStatFit}
\alias{GeoStatFit}
\title{S7 class storing a fitted model, engine object and provenance}
\usage{
GeoStatFit(spec = NULL,
    engine_fit = NULL,
    engine = character(0),
    method = character(0),
    data = NULL,
    response = character(0),
    variogram_fit = NULL,
    provenance = NULL)
}
\arguments{
\item{spec}{A specification object: GeoStatSpec for gs_fit(), VariogramSpec for gs_fit_variogram(), TransformSpec for gs_transform(), DeclusterSpec for gs_decluster(); in gs_fit_st() a GeoStatVariogramST or a list(data, response, st, covariance).}
\item{engine_fit}{Stored engine fit object.}
\item{engine}{Named engine/backend (stored label on S7 classes); optional engines live in Suggests and are required only when declared.}
\item{method}{Stored model method label (e.g. "ok", "ml", "ik").}
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{variogram_fit}{Fitted variogram stored with the model.}
\item{provenance}{Provenance record stored with the object.}
}
\value{
A GeoStatFit object.
}
\description{
S7 class storing a fitted model, engine object and provenance.
}
\details{
Module: Variography, fitting and prediction. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_variogram}}, \code{\link{gs_fit_variogram}}, \code{\link{gs_fit}}, \code{\link{gs_predict}}, \code{\link{gs_interpolate}}, \code{\link{gs_prediction_grid}}, \code{\link{GeoStatVariogram}}, \code{\link{GeoStatVariogramFit}}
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
fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
grid <- gs_prediction_grid(d, nx = 10, ny = 8)
fit
}
