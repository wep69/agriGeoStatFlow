\name{meas_error}
\alias{meas_error}
\title{Declare measurement-error variance for filtered (latent-signal) prediction}
\usage{
meas_error(variance = NULL, fraction = NULL, known = FALSE)
}
\arguments{
\item{variance}{Variance declaration (>= 0).}
\item{fraction}{Declared fraction in [0, 1].}
\item{known}{Known (fixed) values declaration.}
}
\value{
A MeasurementErrorSpec object.
}
\description{
Declare measurement-error variance for filtered (latent-signal) prediction.
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{gs_transform}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{TransformSpec}}, \code{\link{DeclusterSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
meas_error(fraction = 0.1)
}
