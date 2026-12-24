\name{transform_spec}
\alias{transform_spec}
\title{Declare a response transformation (log, Box-Cox, normal-score, etc.)}
\usage{
transform_spec(method = c("none",
    "log",
    "boxcox",
    "arcsine",
    "nst"),
    lambda = NULL,
    backtransform = c("naive",
    "bias_corrected"),
    options = NULL)
}
\arguments{
\item{method}{Transformation name: "none", "log", "boxcox", "arcsine" or "nst".}
\item{lambda}{Box-Cox/power transformation parameter.}
\item{backtransform}{Declared back-transformation behaviour; out-of-domain values become NA with a counted warning.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
A TransformSpec object.
}
\description{
Declare a response transformation (log, Box-Cox, normal-score, etc.).
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}, \code{\link{DeclusterSpec}}
}
\references{
Box, G.E.P. & Cox, D.R. (1964). An analysis of transformations. JRSS-B, 26, 211-243. doi:10.1111/j.2517-6161.1964.tb00553.x
}
\examples{
transform_spec("log")
}
