\name{gs_inclusion_probs}
\alias{gs_inclusion_probs}
\title{Compute first-order inclusion probabilities from auxiliary covariates}
\usage{
gs_inclusion_probs(x, formula = NULL, weights = NULL, n = NULL, normalize = TRUE)
}
\arguments{
\item{x}{Candidate population: sf points (or data frame with coordinates).}
\item{formula}{One-sided auxiliary-variable formula, e.g. ~ elevation + ndvi.}
\item{weights}{Non-negative covariate weights, one per formula variable.}
\item{n}{Target sample size the inclusion probabilities must sum to (NULL = population size).}
\item{normalize}{If TRUE, normalise as declared (recorded in provenance).}
}
\value{
A numeric vector of inclusion probabilities over the candidate population.
}
\description{
Compute first-order inclusion probabilities from auxiliary covariates.
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
}
\references{
Stevens, D.L. & Olsen, A.R. (2004). Spatially balanced sampling of natural resources. JASA, 99, 262-278. doi:10.1198/016214504000000250
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_inclusion_probs(d, ~pH, n = 12)
}
