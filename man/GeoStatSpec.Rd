\name{GeoStatSpec}
\alias{GeoStatSpec}
\title{S7 class storing a complete model specification}
\usage{
GeoStatSpec(data = NULL,
    response = character(0),
    covariates = character(0),
    geometry = NULL,
    variogram = NULL,
    neighborhood = NULL,
    transform = NULL,
    engine = character(0),
    options = NULL)
}
\arguments{
\item{data}{Stored spatial data (sf) the specification was built on.}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{covariates}{Names of covariate columns (in sampling verbs, auxiliary variables used for balancing/cLHS/annealing).}
\item{geometry}{Stored geometry specification.}
\item{variogram}{Variogram specification (vgm_spec()) or "auto" (fit from the data) / "auto.lmc" for cokriging, as accepted by the verb.}
\item{neighborhood}{Neighbourhood specification (see nb()).}
\item{transform}{Stored TransformSpec (or NULL).}
\item{engine}{Named engine/backend (stored label on S7 classes); optional engines live in Suggests and are required only when declared.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
A GeoStatSpec object.
}
\description{
S7 class storing a complete model specification.
}
\details{
Module: Specification grammar. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_spec}}, \code{\link{vgm_spec}}, \code{\link{nb}}, \code{\link{aniso}}, \code{\link{VariogramSpec}}, \code{\link{NeighborhoodSpec}}, \code{\link{AnisotropySpec}}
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
gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok")
}
