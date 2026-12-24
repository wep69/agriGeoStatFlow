\name{gs_py_install}
\alias{gs_py_install}
\title{Explicit opt-in installation of optional Python engines (side effect: creates/installs a Python environment)}
\usage{
gs_py_install(envname = "r-agrigeostatflow",
    method = c("virtualenv",
    "conda"),
    packages = NULL,
    recreate = FALSE)
}
\arguments{
\item{envname}{Python environment name to create (explicit opt-in installation).}
\item{method}{Python environment method: "virtualenv" or "conda".}
\item{packages}{Python packages to install (explicit opt-in only).}
\item{recreate}{If TRUE, recreate the Python environment if it already exists.}
}
\value{
Invisibly, a list(environment, method, packages, status).
}
\description{
Explicit opt-in installation of optional Python engines (side effect: creates/installs a Python environment).
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

This verb installs a Python environment (a side effect). Its help example is reference-only and is not executed in examples, even under the heavy-example opt-in; run it explicitly yourself if wanted.
}
\seealso{
\code{\link{auto_search}}, \code{\link{gs_auto}}, \code{\link{gs_rank_models}}, \code{\link{gs_py_status}}, \code{\link{gs_provenance}}, \code{\link{AutoSearchSpec}}, \code{\link{GeoStatAuto}}
}
\references{
Müller, S. et al. (2022). GSTools v1.3: a toolbox for geostatistical modelling in Python. Geoscientific Model Development, 15, 3161-3182. doi:10.5194/gmd-15-3161-2022
}
\examples{
## Declared skip, reference only: Installing a Python environment is a side effect that
## must never happen from a help example. The call below is shown as a reference signature
## and is NOT executed in examples, even under AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true.
## gs_py_install(envname = "r-agrigeostatflow")  # reference only; not executed in examples
message("SKIP (declared): gs_py_install example not run (reference only); ",
          "see the reason above.")
}
