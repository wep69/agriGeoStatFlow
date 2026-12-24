\name{SpatialCVSpec}
\alias{SpatialCVSpec}
\title{S7 class storing a spatial resampling specification}
\usage{
SpatialCVSpec(method = character(0),
    size = integer(0),
    k = integer(0),
    reps = integer(0),
    buffer = integer(0),
    scale = logical(0),
    leave_one = logical(0),
    space_group = character(0),
    time_group = character(0),
    buffer_space = integer(0),
    buffer_time = integer(0),
    seed = integer(0),
    options = NULL)
}
\arguments{
\item{method}{Stored resampling method label.}
\item{size}{Spatial block size in coordinate units (alternative to declaring `k` folds).}
\item{k}{Number of cross-validation folds/groups (spcv_blocks()/spcv_kmeans()); in st_cov() the product-sum covariance constant (required for model = "product_sum").}
\item{reps}{Number of replicates.}
\item{buffer}{Exclusion buffer distance in coordinate units.}
\item{scale}{Stored logical: whether coordinates were scaled for fold construction.}
\item{leave_one}{Logical: leave-one-out (buffered) folds when TRUE.}
\item{space_group}{Name of the spatial grouping column for leave-location-out folds.}
\item{time_group}{Name of the temporal grouping column for leave-time-out folds.}
\item{buffer_space}{Spatial exclusion buffer distance around held-out groups.}
\item{buffer_time}{Temporal exclusion buffer width around held-out groups.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
A SpatialCVSpec object.
}
\description{
S7 class storing a spatial resampling specification.
}
\details{
Module: Resampling, simulation and uncertainty. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Calibration is labelled, not assumed: the predictive bootstrap covered at about 0.90 for a nominal 0.95 in known-truth simulation (Phase 1), and conformal coverage is marginal under the named exchangeability/estimand declaration only - never conditional on location, and it can collapse under regime shift. Interval source and estimand are stored and must be read before interpreting.
}
\seealso{
\code{\link{spcv_blocks}}, \code{\link{spcv_kmeans}}, \code{\link{spcv_buffer}}, \code{\link{spcv_ltlo}}, \code{\link{gs_simulate}}, \code{\link{gs_bootstrap}}, \code{\link{gs_uncertainty}}, \code{\link{GeoStatSimulation}}
}
\references{
Roberts, D.R. et al. (2017). Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. Ecography, 40, 913-929 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
spcv_blocks(k = 5, seed = 1)
}
