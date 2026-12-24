\name{decluster}
\alias{decluster}
\title{Declare declustering cells for preferential-sampling weights}
\usage{
decluster(cell = NULL, aspect = 1, angle = 0, origin = NULL)
}
\arguments{
\item{cell}{Declustering cell size/declaration.}
\item{aspect}{Cell aspect ratio.}
\item{angle}{Declustering cell rotation angle in degrees.}
\item{origin}{Grid/cell origin.}
}
\value{
A DeclusterSpec object.
}
\description{
Declare declustering cells for preferential-sampling weights.
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}, \code{\link{DeclusterSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
decluster(cell = 100)
}
