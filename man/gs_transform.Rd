\name{gs_transform}
\alias{gs_transform}
\title{Apply or invert a declared response transformation (domain-checked back-transform)}
\usage{
gs_transform(data, response, spec, inverse = FALSE)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{response}{Response variable: a column name (character) or unquoted symbol, as accepted by the verb.}
\item{spec}{A TransformSpec from transform_spec().}
\item{inverse}{If TRUE, apply the inverse (back-)transformation with domain checking.}
}
\value{
The input data with the response column transformed and the transform state attached as an attribute.
}
\description{
Apply or invert a declared response transformation (domain-checked back-transform).
}
\details{
Module: Preprocessing: transform, decluster, detrend. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{transform_spec}}, \code{\link{nst_options}}, \code{\link{decluster}}, \code{\link{gs_decluster}}, \code{\link{gs_detrend}}, \code{\link{meas_error}}, \code{\link{TransformSpec}}, \code{\link{DeclusterSpec}}
}
\references{
Box, G.E.P. & Cox, D.R. (1964). An analysis of transformations. JRSS-B, 26, 211-243. doi:10.1111/j.2517-6161.1964.tb00553.x
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_transform(d, "pH", transform_spec("log"))
}
