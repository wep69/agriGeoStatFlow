\name{MLSpec}
\alias{MLSpec}
\title{S7 class storing an ML learner specification}
\usage{
MLSpec(mtry = NULL,
    min_node_size = NULL,
    num_trees = integer(0),
    quantiles = integer(0),
    importance = character(0),
    engine = character(0),
    num_threads = integer(0),
    replace = logical(0),
    sample_fraction = integer(0),
    options = NULL)
}
\arguments{
\item{mtry}{Number of predictors sampled at each split.}
\item{min_node_size}{Minimum terminal-node size.}
\item{num_trees}{Number of trees in the forest.}
\item{quantiles}{Stored quantile levels.}
\item{importance}{Variable-importance mode ("permutation" stores importances used by gs_explain()).}
\item{engine}{Named engine/backend (stored label on S7 classes); optional engines live in Suggests and are required only when declared.}
\item{num_threads}{Number of threads for the forest; recorded for reproducibility.}
\item{replace}{Logical: bootstrap resampling with replacement in the forest.}
\item{sample_fraction}{Fraction of rows sampled per tree, in (0, 1].}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
An MLSpec object.
}
\description{
S7 class storing an ML learner specification.
}
\details{
Module: Geo machine learning. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Spatial resampling is mandatory by default; random CV would leak spatial structure. Predictions outside the area of applicability are extrapolations and are flagged, not hidden.
}
\seealso{
\code{\link{ml_ranger}}, \code{\link{gs_ml}}, \code{\link{gs_ml_tune}}, \code{\link{gs_residual_kriging}}, \code{\link{gs_aoa}}, \code{\link{gs_explain}}, \code{\link{GeoStatExplain}}
}
\references{
Wright, M.N. & Ziegler, A. (2017). ranger: A fast implementation of random forests for high dimensional data in C++ and R. Journal of Statistical Software, 77, 1-17. doi:10.18637/jss.v077.i01 Meyer, H. et al. (2018). Improving performance of spatio-temporal machine learning models using forward feature selection and target-oriented validation. Environmental Modelling & Software (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
ml_ranger(num_trees = 500)
}
