\name{auto_search}
\alias{auto_search}
\title{Declare an auditable automated model-search space}
\usage{
auto_search(transforms = c("none",
    "log",
    "nst"),
    models = c("Sph",
    "Exp",
    "Mat"),
    anisotropy = c(FALSE,
    TRUE),
    methods = "ok",
    engines = "gstat",
    max_candidates = 100L)
}
\arguments{
\item{transforms}{Transformation names to consider.}
\item{models}{Variogram model structure name(s) (e.g. "Sph", "Exp", "Mat"); nested structures are declared explicitly.}
\item{anisotropy}{Logical vector declaring whether anisotropic candidates are included in the search space.}
\item{methods}{Method names to consider.}
\item{engines}{Engine names to consider.}
\item{max_candidates}{Maximum number of candidate models evaluated.}
}
\value{
An AutoSearchSpec object.
}
\description{
Declare an auditable automated model-search space.
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_auto}}, \code{\link{gs_rank_models}}, \code{\link{gs_py_status}}, \code{\link{gs_py_install}}, \code{\link{gs_provenance}}, \code{\link{AutoSearchSpec}}, \code{\link{GeoStatAuto}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
auto_search(max_candidates = 20)
}
