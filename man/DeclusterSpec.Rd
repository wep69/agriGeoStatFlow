\name{DeclusterSpec}
\alias{DeclusterSpec}
\title{S7 class storing a declustering specification}
\usage{
DeclusterSpec(cell = integer(0),
    aspect = integer(0),
    angle = integer(0),
    origin = integer(0))
}
\arguments{
\item{cell}{Declustering cell size/declaration.}
\item{aspect}{Cell aspect ratio.}
\item{angle}{Stored cell rotation angle in degrees.}
\item{origin}{Grid/cell origin.}
}
\value{
A DeclusterSpec object.
}
\description{
S7 class storing a declustering specification.
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
decluster(cell = 100)
}
