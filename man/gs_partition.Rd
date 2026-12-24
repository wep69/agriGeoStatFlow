\name{gs_partition}
\alias{gs_partition}
\title{Partition data into train/test under a spatial scheme (anti-leakage aware)}
\usage{
gs_partition(data, n_groups, min_n = 1L, compact = TRUE, seed = NULL)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{n_groups}{Number of groups.}
\item{min_n}{Minimum number of observations per partition group.}
\item{compact}{If TRUE (default), use more k-means starts so partitions are spatially compact.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
}
\value{
A GeoStatPartition object.
}
\description{
Partition data into train/test under a spatial scheme (anti-leakage aware).
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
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
