\name{gs_pp_check}
\alias{gs_pp_check}
\title{Posterior predictive checks (engine-gated check types are declared errors)}
\usage{
gs_pp_check(object,
    type = c("distribution",
    "residual",
    "spatial",
    "coverage"),
    ndraws = 200L,
    level = 0.95,
    ...)
}
\arguments{
\item{object}{A Bayesian GeoStatFit.}
\item{type}{Check type: "distribution", "residual", "spatial" or "coverage".}
\item{ndraws}{Number of posterior predictive draws to simulate for the check.}
\item{level}{Nominal interval/coverage level in (0, 1); realised coverage is labelled, not assumed equal to nominal (stored on S7 result classes).}
\item{...}{Additional declared options for this verb; unknown or inapplicable arguments are an error, never silently ignored.}
}
\value{
A GeoStatDiagnostics object.
}
\description{
Posterior predictive checks (engine-gated check types are declared errors).
}
\details{
Module: Bayesian model-based geostatistics. Part of the frozen 1.x public API (100 functions + 39 S7 classes = 139 exports). Unsupported combinations are explicit errors, never silent no-ops; provenance and estimand labels are stored on returned objects.

Prior meaning is engine-specific: the same prior_spec() is a PC prior on practical range in INLA/sdmTMB, a lognormal on the GP length scale in brms, and inverse-gamma variance priors in spBayes. Declared priors an engine cannot honour are errors unless explicitly allowed. INLA posterior surfaces are latent/response-mean posteriors (observation noise excluded). FAILED diagnostics warn downstream.
}
\seealso{
\code{\link{prior_spec}}, \code{\link{mesh_auto}}, \code{\link{gs_bayes}}, \code{\link{gs_prior_predictive}}, \code{\link{gs_posterior_predict}}, \code{\link{gs_loo}}, \code{\link{gs_bayes_diagnostics}}, \code{\link{PriorSpec}}
}
\references{
Full verified bibliography: inst/references/agriGeoStatFlow_verified.bib in the installed package.
}
\examples{
## Declared skip: Needs a Bayesian fit; the residual check is the INLA-supported type
## (distribution checks are gated to brms). The real call below runs only under
## AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true with INLA installed.
if (identical(Sys.getenv("AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES"),
            "true") && requireNamespace("INLA", quietly = TRUE)) {
  set.seed(1)
  d <- expand.grid(x = seq(0, 400, length.out = 8),
                   y = seq(0, 300, length.out = 6))
  d$pH <- 5.4 + 0.5 * exp(-((d$x - 120)^2 + (d$y - 80)^2) / (2 * 100^2)) +
    0.4 * exp(-((d$x - 300)^2 + (d$y - 220)^2) / (2 * 90^2)) +
    rnorm(nrow(d), 0, 0.04)
  d <- gs_data(d, "pH", coords = c("x", "y"), crs = 31985)
  pr <- prior_spec(range = list(value = 800, prob = 0.05), sigma = 1.5)
  mesh <- mesh_auto(d, strategy = "balanced")
  fit_b <- gs_bayes(d, "pH", engine = "inla-spde", priors = pr, mesh = mesh,
                    seed = 1)
  gs_pp_check(fit_b, type = "residual", ndraws = 50)
} else {
  message("SKIP (declared): gs_pp_check example not run; ",
          "set AGRIGEOSTATFLOW_RUN_HEAVY_EXAMPLES=true with INLA installed to run it.")
}
}
