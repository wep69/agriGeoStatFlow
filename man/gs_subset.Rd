\name{gs_subset}
\alias{gs_subset}
\title{Split spatial data into train/test partitions by a declared scheme}
\usage{
gs_subset(data, p = 0.7, scheme = c("random", "spatial"), groups = NULL, seed = NULL)
}
\arguments{
\item{data}{Spatial data: an sf object, a data frame with coordinate columns, or a packaged teaching-dataset name where supported (on S7 result classes, the stored data/product).}
\item{p}{Training fraction in (0, 1) (default 0.7).}
\item{scheme}{Partition scheme: "random" or "spatial".}
\item{groups}{Optional grouping column name or vector; whole groups are assigned to train/test together.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
}
\value{
A GeoStatPartition object (train, test, assignment, scheme).
}
\description{
Split spatial data into train/test partitions by a declared scheme.
}
\details{
Module: Deterministic interpolation and subsets. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_idw}}, \code{\link{gs_polynomial}}, \code{\link{gs_rbf}}, \code{\link{gs_engine_fit}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_subset(d, p = 0.7, seed = 1)
}
