\name{gs_py_status}
\alias{gs_py_status}
\title{Report optional Python interoperability status (never imported on load)}
\usage{
gs_py_status(envname = NULL)
}
\arguments{
\item{envname}{Python environment name to inspect (NULL = default environment).}
}
\value{
A tibble of Python engine packages and availability.
}
\description{
Report optional Python interoperability status (never imported on load).
}
\details{
Module: Automation, Python and provenance. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{auto_search}}, \code{\link{gs_auto}}, \code{\link{gs_rank_models}}, \code{\link{gs_py_install}}, \code{\link{gs_provenance}}, \code{\link{AutoSearchSpec}}, \code{\link{GeoStatAuto}}
}
\references{
Müller, S. et al. (2022). GSTools v1.3: a toolbox for geostatistical modelling in Python. Geoscientific Model Development, 15, 3161-3182. doi:10.5194/gmd-15-3161-2022
}
\examples{
gs_py_status()
}
