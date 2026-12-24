\name{spcv_kmeans}
\alias{spcv_kmeans}
\title{Declare coordinate k-means cross-validation folds}
\usage{
spcv_kmeans(k = 5L, reps = 1L, scale = TRUE, seed = NULL, ...)
}
\arguments{
\item{k}{Number of cross-validation folds/groups (spcv_blocks()/spcv_kmeans()); in st_cov() the product-sum covariance constant (required for model = "product_sum").}
\item{reps}{Number of replicates.}
\item{scale}{Logical (default TRUE): scale coordinates before k-means fold construction.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A SpatialCVSpec object.
}
\description{
Declare coordinate k-means cross-validation folds.
}
\details{
Module: Resampling, simulation and uncertainty. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Calibration is labelled, not assumed: the predictive bootstrap covered at about 0.90 for a nominal 0.95 in known-truth simulation (Phase 1), and conformal coverage is marginal under the named exchangeability/estimand declaration only - never conditional on location, and it can collapse under regime shift. Interval source and estimand are stored and must be read before interpreting.
}
\seealso{
\code{\link{spcv_blocks}}, \code{\link{spcv_buffer}}, \code{\link{spcv_ltlo}}, \code{\link{gs_simulate}}, \code{\link{gs_bootstrap}}, \code{\link{gs_uncertainty}}, \code{\link{SpatialCVSpec}}, \code{\link{GeoStatSimulation}}
}
\references{
Roberts, D.R. et al. (2017). Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. Ecography, 40, 913-929 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
spcv_kmeans(k = 5, seed = 1)
}
