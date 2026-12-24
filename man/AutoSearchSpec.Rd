\name{AutoSearchSpec}
\alias{AutoSearchSpec}
\title{S7 class storing an automated-search specification}
\usage{
AutoSearchSpec(transforms = character(0),
    models = character(0),
    anisotropy = logical(0),
    methods = character(0),
    engines = character(0),
    max_candidates = integer(0),
    options = NULL)
}
\arguments{
\item{transforms}{Transformation names to consider.}
\item{models}{Variogram model structure name(s) (e.g. "Sph", "Exp", "Mat"); nested structures are declared explicitly.}
\item{anisotropy}{Stored logical vector: whether anisotropic candidates were searched.}
\item{methods}{Method names to consider.}
\item{engines}{Engine names to consider.}
\item{max_candidates}{Maximum number of candidate models evaluated.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
An AutoSearchSpec object.
}
\description{
S7 class storing an automated-search specification.
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{auto_search}}, \code{\link{gs_auto}}, \code{\link{gs_rank_models}}, \code{\link{gs_py_status}}, \code{\link{gs_py_install}}, \code{\link{gs_provenance}}, \code{\link{GeoStatAuto}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
auto_search(max_candidates = 20)
}
