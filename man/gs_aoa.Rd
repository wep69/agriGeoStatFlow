\name{gs_aoa}
\alias{gs_aoa}
\title{Area of applicability (AOA) / dissimilarity index for ML predictions (requires CAST)}
\usage{
gs_aoa(object, newdata, threshold = NULL, ...)
}
\arguments{
\item{object}{An ML or residual-kriging GeoStatFit.}
\item{newdata}{Prediction locations (sf or stars) whose applicability is assessed.}
\item{threshold}{Optional dissimilarity-index (DI) threshold overriding the CAST cross-validation threshold (NULL = CAST threshold).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatSurface object (type "aoa") with DI/AOA values.
}
\description{
Area of applicability (AOA) / dissimilarity index for ML predictions (requires CAST).
}
\details{
Module: Geo machine learning. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Spatial resampling is mandatory by default; random CV would leak spatial structure. Predictions outside the area of applicability are extrapolations and are flagged, not hidden.
}
\seealso{
\code{\link{ml_ranger}}, \code{\link{gs_ml}}, \code{\link{gs_ml_tune}}, \code{\link{gs_residual_kriging}}, \code{\link{gs_explain}}, \code{\link{MLSpec}}, \code{\link{GeoStatExplain}}
}
\references{
Meyer, H. & Pebesma, E. (2021). Predicting into unknown space? Estimating the area of applicability of spatial prediction models. Methods in Ecology and Evolution, 12, 1620-1633. doi:10.1111/2041-210X.13650
}
\examples{
## Runs when the optional Suggests package(s) ranger, CAST are installed; otherwise prints
## a declared SKIP. AOA/dissimilarity needs the optional Suggests packages ranger and CAST.
if (requireNamespace("ranger", quietly = TRUE) && requireNamespace("CAST", quietly = TRUE)) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  d$clay <- 300 + 20 * (d$pH - 5.4) + 5 * sin(d$y / 90)
  ml <- gs_ml(d, "pH", predictors = "clay",
              learner = ml_ranger(num_trees = 100),
              resampling = spcv_blocks(k = 3, seed = 1), seed = 1)
  gs_aoa(ml, d[1:10, ])
} else {
  message("SKIP (declared): gs_aoa example not run; ",
          "install ranger, CAST (Suggests) to run it.")
}
}
