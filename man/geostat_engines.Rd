\name{geostat_engines}
\alias{geostat_engines}
\title{Inspect the engine registry (R and optional Python engines) by capability}
\usage{
geostat_engines(capability = NULL, python = NULL, available = NULL)
}
\arguments{
\item{capability}{Capability name filter.}
\item{python}{NULL for all engines, TRUE for Python engines only, FALSE for R engines only.}
\item{available}{NULL for all engines, TRUE for available only, FALSE for unavailable only.}
}
\value{
A tibble of registered engines and their capabilities.
}
\description{
Inspect the engine registry (R and optional Python engines) by capability.
}
\details{
Module: Registry and capabilities. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_capabilities}}, \code{\link{gs_blocks}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
head(geostat_engines(capability = "kriging"))
}
