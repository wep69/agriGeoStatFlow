\name{gs_ml_tune}
\alias{gs_ml_tune}
\title{Tune ML hyperparameters under a spatial resampling plan (selection-bias labelled)}
\usage{
gs_ml_tune(object_or_spec,
    grid = NULL,
    metric = "rmse",
    resampling = NULL,
    seed = NULL,
    ...)
}
\arguments{
\item{object_or_spec}{A fitted object or a specification, as accepted by the verb.}
\item{grid}{Hyperparameter grid: data frame of candidate mtry/min_node_size rows (NULL = default grid).}
\item{metric}{Tuning metric name minimised over the grid (default "rmse").}
\item{resampling}{Spatial resampling plan for tuning (NULL = the fit stored plan).}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatCompare object with the tuning ledger.
}
\description{
Tune ML hyperparameters under a spatial resampling plan (selection-bias labelled).
}
\details{
Module: Geo machine learning. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Spatial resampling is mandatory by default; random CV would leak spatial structure. Predictions outside the area of applicability are extrapolations and are flagged, not hidden.
}
\seealso{
\code{\link{ml_ranger}}, \code{\link{gs_ml}}, \code{\link{gs_residual_kriging}}, \code{\link{gs_aoa}}, \code{\link{gs_explain}}, \code{\link{MLSpec}}, \code{\link{GeoStatExplain}}
}
\references{
Wright, M.N. & Ziegler, A. (2017). ranger: A fast implementation of random forests for high dimensional data in C++ and R. Journal of Statistical Software, 77, 1-17. doi:10.18637/jss.v077.i01 Meyer, H. et al. (2018). Improving performance of spatio-temporal machine learning models using forward feature selection and target-oriented validation. Environmental Modelling & Software (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
## Runs when the optional Suggests package(s) ranger are installed; otherwise prints a
## declared SKIP. Tuning refits the ranger backend under spatial resampling.
if (requireNamespace("ranger", quietly = TRUE)) {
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
  gs_ml_tune(ml, seed = 1)
} else {
  message("SKIP (declared): gs_ml_tune example not run; ",
          "install ranger (Suggests) to run it.")
}
}
