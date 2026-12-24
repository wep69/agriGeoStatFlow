\name{sampling_spec}
\alias{sampling_spec}
\title{Declare a spatial sampling design (method, size, probabilities, inference)}
\usage{
sampling_spec(method,
    n = NULL,
    probs = NULL,
    covariates = NULL,
    legacy = NULL,
    cost = NULL,
    seed = NULL,
    ...)
}
\arguments{
\item{method}{Sampling method name (required; determines the stored inference target).}
\item{n}{Sample size / number of items: sites to draw (gs_sample()/gs_next_campaign()/sampling_spec()), bootstrap replicates (gs_bootstrap()), or population size for inclusion probabilities.}
\item{probs}{Prescribed first-order inclusion probabilities over the candidate population.}
\item{covariates}{Auxiliary variable names used for balancing/cLHS/annealing.}
\item{legacy}{Pre-existing (legacy) sites that must be retained: candidate row indices or an sf point object coinciding with candidates; in gs_next_campaign() existing sites protected by `protection_radius`.}
\item{cost}{Sampling cost declaration: a candidate column name or a numeric vector over the candidate population.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A SamplingSpec object.
}
\description{
Declare a spatial sampling design (method, size, probabilities, inference).
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
}
\references{
Stevens, D.L. & Olsen, A.R. (2004). Spatially balanced sampling of natural resources. JASA, 99, 262-278. doi:10.1198/016214504000000250 Grafström, A., Lundström, N.L.P. & Schelin, L. (2012). Spatially balanced sampling through the pivotal method. Biometrics, 68, 514-520. doi:10.1111/j.1541-0420.2011.01699.x
}
\examples{
sampling_spec("balanced", n = 20, seed = 1)
}
