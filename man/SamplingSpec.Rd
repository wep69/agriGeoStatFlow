\name{SamplingSpec}
\alias{SamplingSpec}
\title{S7 class storing a sampling-design specification}
\usage{
SamplingSpec(method = character(0),
    n = integer(0),
    probs = NULL,
    covariates = character(0),
    legacy = NULL,
    cost = NULL,
    seed = integer(0),
    inference = character(0),
    options = NULL)
}
\arguments{
\item{method}{Stored sampling method name.}
\item{n}{Sample size / number of items: sites to draw (gs_sample()/gs_next_campaign()/sampling_spec()), bootstrap replicates (gs_bootstrap()), or population size for inclusion probabilities.}
\item{probs}{Stored prescribed inclusion probabilities.}
\item{covariates}{Names of covariate columns (in sampling verbs, auxiliary variables used for balancing/cLHS/annealing).}
\item{legacy}{Pre-existing (legacy) sites that must be retained: candidate row indices or an sf point object coinciding with candidates; in gs_next_campaign() existing sites protected by `protection_radius`.}
\item{cost}{Sampling cost declaration: a candidate column name or a numeric vector over the candidate population.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{inference}{Stored inferential target of the design (design-based/model-based), derived from the sampling method.}
\item{options}{Named list of declared options stored with the specification; unknown options are an error where the verb validates them.}
}
\value{
A SamplingSpec object.
}
\description{
S7 class storing a sampling-design specification.
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
}
\references{
Stevens, D.L. & Olsen, A.R. (2004). Spatially balanced sampling of natural resources. JASA, 99, 262-278. doi:10.1198/016214504000000250 Grafström, A., Lundström, N.L.P. & Schelin, L. (2012). Spatially balanced sampling through the pivotal method. Biometrics, 68, 514-520. doi:10.1111/j.1541-0420.2011.01699.x
}
\examples{
sampling_spec("balanced", n = 20, seed = 1)
}
