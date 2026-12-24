\name{nst_options}
\alias{nst_options}
\title{Declare normal-score transform options (approximation and tail behaviour)}
\usage{
nst_options(approx = c("direct",
    "linear",
    "gaussian"),
    tails = c("linear",
    "none"),
    decluster_weights = NULL)
}
\arguments{
\item{approx}{Normal-score transform approximation: "direct", "linear" or "gaussian".}
\item{tails}{Tail-extrapolation declaration for the normal-score transform (linear by default).}
\item{decluster_weights}{Optional declustering weights used by the normal-score transform.}
}
\value{
A list of NST options for transform_spec("nst").
}
\description{
Declare normal-score transform options (approximation and tail behaviour).
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}, \code{\link{DeclusterSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
nst_options()
}
