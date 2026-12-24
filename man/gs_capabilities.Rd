\name{gs_capabilities}
\alias{gs_capabilities}
\title{Report which optional engines and modules are installed and usable}
\usage{
gs_capabilities(module = NULL, engine = NULL, installed_only = FALSE)
}
\arguments{
\item{module}{Module name filter.}
\item{engine}{Optional engine name filter.}
\item{installed_only}{If TRUE, report only installed/usable engines.}
}
\value{
A tibble of capability rows (module, engine, installed, usable).
}
\description{
Report which optional engines and modules are installed and usable.
}
\details{
Module: Registry and capabilities. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_blocks}}, \code{\link{geostat_engines}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
head(gs_capabilities(installed_only = TRUE))
}
