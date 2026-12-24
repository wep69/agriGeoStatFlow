\name{GeoStatPartition}
\alias{GeoStatPartition}
\title{S7 class storing a train/test partition and scheme}
\usage{
GeoStatPartition(train = NULL,
    test = NULL,
    assignment = integer(0),
    scheme = character(0),
    seed = integer(0),
    metadata = NULL)
}
\arguments{
\item{train}{Training partition.}
\item{test}{Stored test/withheld partition.}
\item{assignment}{Fold/partition assignment.}
\item{scheme}{Stored partition scheme label.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{metadata}{Provenance/metadata list stored with the object.}
}
\value{
A GeoStatPartition object.
}
\description{
S7 class storing a train/test partition and scheme.
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}
}
\references{
Roberts, D.R. et al. (2017). Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure. Ecography, 40, 913-929 (see inst/references/agriGeoStatFlow_verified.bib).
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_partition(d, n_groups = 4, seed = 1)
}
