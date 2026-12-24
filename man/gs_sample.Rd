\name{gs_sample}
\alias{gs_sample}
\title{Draw a spatial sample under a declared design}
\usage{
gs_sample(x,
    n = NULL,
    method = c("random",
    "regular",
    "hexagonal",
    "balanced",
    "clhs",
    "annealing"),
    probs = NULL,
    covariates = NULL,
    legacy = NULL,
    cost = NULL,
    seed = NULL,
    ...)
}
\arguments{
\item{x}{Candidate population: sf points (or data frame with coordinates) to sample from.}
\item{n}{Sample size / number of items: sites to draw (gs_sample()/gs_next_campaign()/sampling_spec()), bootstrap replicates (gs_bootstrap()), or population size for inclusion probabilities.}
\item{method}{Sampling method: "random", "regular", "hexagonal", "balanced", "clhs" or "annealing".}
\item{probs}{Prescribed first-order inclusion probabilities over the candidate population (balanced designs require them to sum to n).}
\item{covariates}{Auxiliary variable names used for balancing/cLHS/annealing.}
\item{legacy}{Pre-existing (legacy) sites that must be retained: candidate row indices or an sf point object coinciding with candidates; in gs_next_campaign() existing sites protected by `protection_radius`.}
\item{cost}{Sampling cost declaration: a candidate column name or a numeric vector over the candidate population.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatDesign object.
}
\description{
Draw a spatial sample under a declared design.
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
}
\references{
Stevens, D.L. & Olsen, A.R. (2004). Spatially balanced sampling of natural resources. JASA, 99, 262-278. doi:10.1198/016214504000000250 Grafström, A., Lundström, N.L.P. & Schelin, L. (2012). Spatially balanced sampling through the pivotal method. Biometrics, 68, 514-520. doi:10.1111/j.1541-0420.2011.01699.x Minasny, B. & McBratney, A.B. (2006). A conditioned Latin hypercube method for sampling in the presence of ancillary information. Computers & Geosciences, 32, 1378-1388. doi:10.1016/j.cageo.2005.12.009
}
\examples{
set.seed(1)
d <- expand.grid(x = seq(0, 400, length.out = 8),
                 y = seq(0, 300, length.out = 6))
d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
  0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
  rnorm(nrow(d), 0, 0.04)
d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
gs_sample(d, n = 12, method = "regular", seed = 1)
}
