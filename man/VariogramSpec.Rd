\name{VariogramSpec}
\alias{VariogramSpec}
\title{S7 class storing a variogram model specification}
\usage{
VariogramSpec(models = character(0),
    nugget = integer(0),
    psill = integer(0),
    range = integer(0),
    kappa = integer(0),
    anisotropy = NULL,
    fit = logical(0))
}
\arguments{
\item{models}{Variogram model structure name(s) (e.g. "Sph", "Exp", "Mat"); nested structures are declared explicitly.}
\item{nugget}{Nugget variance (>= 0); in prior_spec()/PriorSpec a nugget prior declaration.}
\item{psill}{Partial sill variance (> 0).}
\item{range}{Stored practical range in coordinate units.}
\item{kappa}{Matern smoothness parameter where applicable.}
\item{anisotropy}{Anisotropy specification (see aniso()); in auto_search() a logical vector declaring whether anisotropic candidates are searched.}
\item{fit}{Stored logical: whether variogram parameters are fitted (TRUE) or held at declared values (FALSE).}
}
\value{
A VariogramSpec object.
}
\description{
S7 class storing a variogram model specification.
}
\details{
Module: Specification grammar. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_spec}}, \code{\link{vgm_spec}}, \code{\link{nb}}, \code{\link{aniso}}, \code{\link{GeoStatSpec}}, \code{\link{NeighborhoodSpec}}, \code{\link{AnisotropySpec}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180)
}
