\name{gs_next_campaign}
\alias{gs_next_campaign}
\title{Propose the next sampling campaign from current prediction uncertainty (candidate grid supplied via grid= in ...)}
\usage{
gs_next_campaign(fit,
    n,
    method = "balanced",
    target = c("variance",
    "se",
    "entropy"),
    legacy = NULL,
    protection_radius = 0,
    seed = NULL,
    ...)
}
\arguments{
\item{fit}{A GeoStatFit whose prediction uncertainty targets the next campaign.}
\item{n}{Sample size / number of items: sites to draw (gs_sample()/gs_next_campaign()/sampling_spec()), bootstrap replicates (gs_bootstrap()), or population size for inclusion probabilities.}
\item{method}{Design method for the proposed campaign (default "balanced").}
\item{target}{Targeting criterion: prediction "variance", "se" or "entropy" (entropy reserved; errors in this version).}
\item{legacy}{Pre-existing (legacy) sites that must be retained: candidate row indices or an sf point object coinciding with candidates; in gs_next_campaign() existing sites protected by `protection_radius`.}
\item{protection_radius}{Protection/exclusion radius around existing sites.}
\item{seed}{Integer random seed for reproducibility of stochastic steps (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatDesign object for the proposed campaign.
}
\description{
Propose the next sampling campaign from current prediction uncertainty (candidate grid supplied via grid= in ...).
}
\details{
Module: Spatial sampling design. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.
}
\seealso{
\code{\link{sampling_spec}}, \code{\link{gs_inclusion_probs}}, \code{\link{gs_sample}}, \code{\link{gs_balance}}, \code{\link{gs_partition}}, \code{\link{SamplingSpec}}, \code{\link{GeoStatDesign}}, \code{\link{GeoStatPartition}}
}
\references{
Stevens, D.L. & Olsen, A.R. (2004). Spatially balanced sampling of natural resources. JASA, 99, 262-278. doi:10.1198/016214504000000250 Grafström, A., Lundström, N.L.P. & Schelin, L. (2012). Spatially balanced sampling through the pivotal method. Biometrics, 68, 514-520. doi:10.1111/j.1541-0420.2011.01699.x
}
\examples{
## Runs when the optional Suggests package(s) BalancedSampling are installed; otherwise
## prints a declared SKIP. The balanced design step needs the optional Suggests package
## BalancedSampling.
if (requireNamespace("BalancedSampling", quietly = TRUE)) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  fit <- gs_fit(
  gs_spec(d, "pH", variogram = vgm_spec("Sph", nugget = 0.002, psill = 0.03, range = 180),
  method = "ok"))
  grid <- gs_prediction_grid(d, nx = 10, ny = 8)
  gs_next_campaign(fit, n = 5, grid = grid, seed = 1)
} else {
  message("SKIP (declared): gs_next_campaign example not run; ",
          "install BalancedSampling (Suggests) to run it.")
}
}
