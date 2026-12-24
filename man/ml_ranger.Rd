\name{ml_ranger}
\alias{ml_ranger}
\title{Declare a ranger (quantile) random-forest learner specification}
\usage{
ml_ranger(mtry = NULL,
    min_node_size = NULL,
    num_trees = 1000L,
    quantiles = c(0.05,
    0.5,
    0.95),
    importance = "permutation",
    num_threads = 1L,
    replace = TRUE,
    sample_fraction = 1,
    ...)
}
\arguments{
\item{mtry}{Number of predictors sampled at each split.}
\item{min_node_size}{Minimum terminal-node size.}
\item{num_trees}{Number of trees in the forest.}
\item{quantiles}{Quantile-forest quantile levels in (0, 1).}
\item{importance}{Variable-importance mode ("permutation" stores importances used by gs_explain()).}
\item{num_threads}{Number of threads for the forest; recorded for reproducibility.}
\item{replace}{Logical: bootstrap resampling with replacement in the forest.}
\item{sample_fraction}{Fraction of rows sampled per tree, in (0, 1].}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
An MLSpec object.
}
\description{
Declare a ranger (quantile) random-forest learner specification.
}
\details{
Module: Geo machine learning. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Spatial resampling is mandatory by default; random CV would leak spatial structure. Predictions outside the area of applicability are extrapolations and are flagged, not hidden.
}
\seealso{
\code{\link{gs_ml}}, \code{\link{gs_ml_tune}}, \code{\link{gs_residual_kriging}}, \code{\link{gs_aoa}}, \code{\link{gs_explain}}, \code{\link{MLSpec}}, \code{\link{GeoStatExplain}}
}
\references{
Wright, M.N. & Ziegler, A. (2017). ranger: A fast implementation of random forests for high dimensional data in C++ and R. Journal of Statistical Software, 77, 1-17. doi:10.18637/jss.v077.i01 Meyer, H. et al. (2018). Improving performance of spatio-temporal machine learning models using forward feature selection and target-oriented validation. Environmental Modelling & Software (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
ml_ranger(num_trees = 500)
}
