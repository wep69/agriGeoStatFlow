\name{TransformSpec}
\alias{TransformSpec}
\title{S7 class storing a transformation specification and state}
\usage{
TransformSpec(method = character(0),
    lambda = integer(0),
    backtransform = character(0),
    options = NULL,
    state = NULL)
}
\arguments{
\item{method}{Stored transformation name.}
\item{lambda}{Box-Cox/power transformation parameter.}
\item{backtransform}{Declared back-transformation behaviour; out-of-domain values become NA with a counted warning.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
\item{state}{Transformation state (fitted parameters) stored for inversion.}
}
\value{
A TransformSpec object.
}
\description{
S7 class storing a transformation specification and state.
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{DeclusterSpec}}
}
\references{
Box, G.E.P. & Cox, D.R. (1964). An analysis of transformations. JRSS-B, 26, 211-243. doi:10.1111/j.2517-6161.1964.tb00553.x
}
\examples{
transform_spec("log")
}
