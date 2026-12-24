\name{gs_balance}
\alias{gs_balance}
\title{Assess spatial balance of a realised sample against reference designs}
\usage{
gs_balance(design,
    reference = c("srs",
    "random"),
    metrics = c("spread",
    "balance"),
    nsim = 199,
    seed = NULL)
}
\arguments{
\item{design}{A GeoStatDesign object (realised sample) whose spatial balance is assessed.}
\item{reference}{Reference design simulated for comparison: "srs" (default) or "random".}
\item{metrics}{Balance metrics to report: "spread" and/or "balance".}
\item{nsim}{Number of simulations (in gs_balance() reference-design simulations; small values such as 19 suit examples).}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
}
\value{
A GeoStatDiagnostics object with balance metrics.
}
\description{
Assess spatial balance of a realised sample against reference designs.
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_partition}}, \code{\link{gs_next_campaign}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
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
design <- gs_sample(d, n = 12, method = "regular", seed = 1)
gs_balance(design, nsim = 19, seed = 1)
}
