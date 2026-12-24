\name{gs_blocks}
\alias{gs_blocks}
\title{List the conceptual workflow blocks of the package, optionally filtered}
\usage{
gs_blocks(pattern = NULL, version = NULL)
}
\arguments{
\item{pattern}{Regular expression or name pattern used as a filter.}
\item{version}{Package/workflow version filter.}
}
\value{
A tibble of workflow blocks.
}
\description{
List the conceptual workflow blocks of the package, optionally filtered.
}
\details{
Module: Registry and capabilities. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_capabilities}}, \code{\link{geostat_engines}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
head(gs_blocks())
}
