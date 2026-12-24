\name{GeoStatDesign}
\alias{GeoStatDesign}
\title{S7 class storing a realised/proposed design and diagnostics}
\usage{
GeoStatDesign(sites = NULL,
    method = character(0),
    inference = character(0),
    inclusion_probs = integer(0),
    seed = integer(0),
    engine_object = NULL,
    diagnostics = NULL,
    provenance = NULL)
}
\arguments{
\item{sites}{Candidate/selected site locations.}
\item{method}{Stored sampling method label.}
\item{inference}{Stored inferential target of the design (design-based/model-based), derived from the sampling method.}
\item{inclusion_probs}{First-order inclusion probabilities.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{engine_object}{Stored engine object (backend fit/mesh), retained for provenance.}
\item{diagnostics}{Diagnostics stored with the object.}
\item{provenance}{Provenance record stored with the object.}
}
\value{
A GeoStatDesign object.
}
\description{
S7 class storing a realised/proposed design and diagnostics.
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatPartition}}
}
\references{
Stevens, D.L. & Olsen, A.R. (2004). Spatially balanced sampling of natural resources. JASA, 99, 262-278. doi:10.1198/016214504000000250 Grafström, A., Lundström, N.L.P. & Schelin, L. (2012). Spatially balanced sampling through the pivotal method. Biometrics, 68, 514-520. doi:10.1111/j.1541-0420.2011.01699.x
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
