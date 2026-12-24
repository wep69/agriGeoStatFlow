\name{gs_spec}
\alias{gs_spec}
\title{Assemble a full geostatistical specification (data, response, variogram, neighbourhood, transform)}
\usage{
gs_spec(data,
    response,
    covariates = NULL,
    geometry = geom_2d(),
    variogram = NULL,
    neighborhood = NULL,
    transform = NULL,
    engine = "gstat",
    ...)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{covariates}{Names of covariate columns (universal kriging trend).}
\item{geometry}{Geometry specification from geom_2d() (default) or geom_3d().}
\item{variogram}{A VariogramSpec from vgm_spec() (NULL = declared later/default).}
\item{neighborhood}{Neighbourhood specification (see nb()).}
\item{transform}{Optional TransformSpec from transform_spec().}
\item{engine}{Engine name declared for fitting (default "gstat").}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatSpec object.
}
\description{
Assemble a full geostatistical specification (data, response, variogram, neighbourhood, transform).
}
\details{
Module: Specification grammar. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{vgm_spec}}, \code{\link{nb}}, \code{\link{aniso}}, \code{\link{GeoStatSpec}}, \code{\link{VariogramSpec}}, \code{\link{NeighborhoodSpec}}, \code{\link{AnisotropySpec}}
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
gs_spec(d, "pH", variogram = vgm_spec("Sph"), method = "ok")
}
