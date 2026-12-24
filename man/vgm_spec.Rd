\name{vgm_spec}
\alias{vgm_spec}
\title{Declare a variogram model specification (structures, nugget, sill, range, anisotropy)}
\usage{
vgm_spec(models = "Sph",
    nugget = NULL,
    psill = NULL,
    range = NULL,
    kappa = NULL,
    anisotropy = NULL,
    fit = TRUE)
}
\arguments{
\item{models}{Variogram model structure name(s) (e.g. "Sph", "Exp", "Mat"); nested structures are declared explicitly.}
\item{nugget}{Nugget variance (>= 0); in prior_spec()/PriorSpec a nugget prior declaration.}
\item{psill}{Partial sill variance (> 0).}
\item{range}{Practical range in coordinate units (starting value when fit = TRUE).}
\item{kappa}{Matern smoothness parameter where applicable.}
\item{anisotropy}{Anisotropy specification (see aniso()); in auto_search() a logical vector declaring whether anisotropic candidates are searched.}
\item{fit}{Logical (default TRUE): fit nugget/psill/range to the empirical variogram; FALSE holds the declared values fixed.}
}
\value{
A VariogramSpec object.
}
\description{
Declare a variogram model specification (structures, nugget, sill, range, anisotropy).
}
\details{
Module: Specification grammar. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_spec}}, \code{\link{nb}}, \code{\link{aniso}}, \code{\link{GeoStatSpec}}, \code{\link{VariogramSpec}}, \code{\link{NeighborhoodSpec}}, \code{\link{AnisotropySpec}}
}
\references{
Pebesma, E.J. (2004). Multivariable geostatistics in S: the gstat package. Computers & Geosciences, 30, 683-691. doi:10.1016/j.cageo.2004.03.012
}
\examples{
vgm_spec("Sph")
}
